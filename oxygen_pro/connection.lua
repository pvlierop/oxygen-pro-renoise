--[[ Connection to the keyboard: ports, connect, disconnect, reconnect. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_output = require("oxygen_pro.output")
local M_led_update = require("oxygen_pro.led_update")
local M_pads = require("oxygen_pro.pads")
local M_handlers = require("oxygen_pro.handlers")

local DEVICE_MATCH, INIT_SYSEX, PORT_MATCH, THROUGH_MATCHES = M_constants.DEVICE_MATCH, M_constants.INIT_SYSEX, M_constants.PORT_MATCH, M_constants.THROUGH_MATCHES
local prefs = M_prefs.prefs
local state = M_state.state
local log, output_method_in_use, status = M_util.log, M_util.output_method_in_use, M_util.status
local clear_output_queue, drain_output, output_available, send = M_output.clear_output_queue, M_output.drain_output, M_output.output_available, M_output.send
local all_leds_off = M_led_update.all_leds_off
local release_sounding_notes = M_pads.release_sounding_notes
local on_midi = M_handlers.on_midi

--------------------------------------------------------------------------------
-- Connection
--------------------------------------------------------------------------------

-- Port choices in the settings window. "" = automatic detection.
local PORT_AUTO = ""
local PORT_NONE = "-"   -- pad notes: do not forward

local function contains(names, wanted)
  for _, name in ipairs(names) do
    if name == wanted then return true end
  end
  return false
end

local function auto_control_port(names)
  for _, name in ipairs(names) do
    if name:find(DEVICE_MATCH, 1, true) and name:find(PORT_MATCH, 1, true) then
      return name
    end
  end
end

local function auto_through_port(names)
  for _, wanted in ipairs(THROUGH_MATCHES) do
    for _, name in ipairs(names) do
      if name:find(wanted, 1, true) then return name end
    end
  end
end

-- Resolve a saved port choice against the currently available ports.
-- Returns the port name, or nil plus a reason.
local function resolve_port(choice, names, auto)
  if choice == PORT_NONE then return nil, "off" end
  if choice ~= PORT_AUTO then
    if contains(names, choice) then return choice end
    return nil, "'" .. choice .. "' not available"
  end
  local name = auto(names)
  if name then return name end
  return nil, "not found automatically"
end

local function is_connected()
  return state.midi_in ~= nil and state.midi_in.is_open and output_available()
end

-- ALSA address ("24:2") of an output port, looked up by its port name with
-- "aseqsend -l". nil when aseqsend is missing or the port is not listed.
local function alsa_address(port_name)
  local ok, result = pcall(function()
    local pipe = io.popen("aseqsend -l 2>/dev/null")
    if not pipe then return nil end
    local found = nil
    for line in pipe:lines() do
      local trimmed = line:gsub("%s+$", "")
      if trimmed:sub(-#port_name) == port_name then
        found = trimmed:match("^%s*(%d+:%d+)")
        if found then break end
      end
    end
    pipe:close()
    return found
  end)
  if ok and result and result:match("^%d+:%d+$") then return result end
  return nil
end

local function disconnect()
  release_sounding_notes()
  state.encoder_held = false
  state.encoder_turned = false
  if output_available() then
    all_leds_off()
    drain_output()
  end
  if state.midi_in and state.midi_in.is_open then state.midi_in:close() end
  if state.midi_out and state.midi_out.is_open then state.midi_out:close() end
  if state.through_out and state.through_out.is_open then state.through_out:close() end
  clear_output_queue()
  state.midi_in = nil
  state.midi_out = nil
  state.out_address = nil
  state.output_via = nil
  state.through_out = nil
  state.in_name = nil
  state.out_name = nil
  state.pad_name = nil
  state.leds = {}
  state.pad_leds = {}
  state.daw_leds = {}
  state.pad_down = {}
  state.back_held = false
end

local function connect()
  disconnect()
  local inputs = renoise.Midi.available_input_devices()
  local outputs = renoise.Midi.available_output_devices()

  local in_name, in_reason = resolve_port(prefs.in_port.value, inputs, auto_control_port)
  local out_name, out_reason = resolve_port(prefs.out_port.value, outputs, auto_control_port)
  if not in_name or not out_name then
    state.problem = ("control %s: %s"):format(
      in_name and "output" or "input", (in_name and out_reason) or in_reason)
    return false
  end

  local ok, err = pcall(function()
    state.midi_in = renoise.Midi.create_input_device(in_name, on_midi)
  end)
  if not ok then
    state.problem = "could not open " .. in_name .. ": " .. tostring(err)
    log(state.problem)
    disconnect()
    return false
  end

  -- output: via aseqsend if possible, Renoise's MIDI output as fallback.
  -- The Renoise output device is opened in both cases: ALSA only keeps the
  -- keyboard's output open while some client uses the port, and without it
  -- the short-lived aseqsend calls never reach the keyboard. On the aseqsend
  -- path nothing is ever sent through it (sending through Renoise is what
  -- breaks its ALSA scheduler).
  local out_ok, out_err = pcall(function()
    state.midi_out = renoise.Midi.create_output_device(out_name)
  end)
  if not out_ok then
    state.problem = "could not open " .. out_name .. ": " .. tostring(out_err)
    log(state.problem)
    disconnect()
    return false
  end
  state.out_address = nil
  local method = output_method_in_use()
  if method ~= "renoise" then
    state.out_address = alsa_address(out_name)
  end
  if state.out_address then
    state.output_via = "aseqsend " .. state.out_address
  elseif method == "renoise" then
    state.output_via = "Renoise MIDI output"
  else
    state.output_via = "Renoise (aseqsend not available - may crash Renoise on exit)"
    log("aseqsend not available, using Renoise's MIDI output")
  end
  state.in_name, state.out_name = in_name, out_name

  -- pad notes: optional, everything else works without it
  local pad_name, pad_reason = resolve_port(prefs.pad_port.value, outputs, auto_through_port)
  state.pad_problem = nil
  if pad_name and pad_name == out_name then
    -- would send the pad notes back to the keyboard instead of Renoise
    pad_name, pad_reason = nil, "same port as the control output"
  end
  if pad_name then
    local pad_ok, pad_err = pcall(function()
      state.through_out = renoise.Midi.create_output_device(pad_name)
    end)
    if pad_ok then
      state.pad_name = pad_name
    else
      state.pad_problem = "could not open " .. pad_name .. ": " .. tostring(pad_err)
    end
  elseif pad_reason ~= "off" then
    state.pad_problem = pad_reason
    if pad_reason == "not found automatically" then
      state.pad_problem = "no virtual MIDI port found: set one up (see below), then press Reconnect"
      log("pad notes: no virtual MIDI port found. macOS: switch on the IAC Driver in "
        .. "Audio MIDI Setup. Windows: install loopMIDI. Linux: Midi Through.")
    end
  end
  if state.pad_problem then
    log("pad notes: " .. state.pad_problem)
  end

  -- startup SysEx: one burst, like Bitwig (the identity request must be part
  -- of it). On the Renoise path it bypasses the rate limit, so the burst is
  -- never split over several idle ticks.
  if state.out_address then
    for _, message in ipairs(INIT_SYSEX) do
      send(message)
    end
    drain_output()
  elseif state.midi_out and state.midi_out.is_open then
    for _, message in ipairs(INIT_SYSEX) do
      state.midi_out:send(message)
    end
  end
  -- the keyboard starts in these modes after the startup SysEx
  state.button_mode = "rec"
  state.knob_mode = "device"
  state.shift = false
  state.leds = {}
  state.takeover = {}
  state.problem = nil
  log(("connected: in %s, out %s, output via %s"):format(in_name, out_name, state.output_via or "-"))
  status("connected to " .. in_name)
  return true
end

-- Reconnect on the next idle tick (after a settings change)
local function request_reconnect()
  state.force_reconnect = true
  state.last_connect_try = -math.huge
end

return {
  PORT_AUTO = PORT_AUTO,
  PORT_NONE = PORT_NONE,
  auto_control_port = auto_control_port,
  auto_through_port = auto_through_port,
  connect = connect,
  contains = contains,
  disconnect = disconnect,
  is_connected = is_connected,
  request_reconnect = request_reconnect,
}
