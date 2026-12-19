--[[ Settings window. ]]

local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_connection = require("oxygen_pro.connection")
local M_main_loop = require("oxygen_pro.main_loop")

local prefs = M_prefs.prefs
local state = M_state.state
local platform_name = M_util.platform_name
local PORT_AUTO, PORT_NONE, auto_control_port, auto_through_port = M_connection.PORT_AUTO, M_connection.PORT_NONE, M_connection.auto_control_port, M_connection.auto_through_port
local contains, disconnect, is_connected, request_reconnect = M_connection.contains, M_connection.disconnect, M_connection.is_connected, M_connection.request_reconnect
local settings_ui = M_main_loop.settings_ui

--------------------------------------------------------------------------------
-- Settings window
--------------------------------------------------------------------------------

-- Popup entries for a port choice: labels shown, values saved in prefs
local function port_choices(saved, names, auto, auto_label, allow_off)
  local labels, values = {}, {}
  local found = auto(names)
  labels[1] = ("Automatic (%s)"):format(found or (auto_label .. " not found"))
  values[1] = PORT_AUTO
  if allow_off then
    labels[#labels + 1] = "Off (pads do not play notes)"
    values[#values + 1] = PORT_NONE
  end
  for _, name in ipairs(names) do
    labels[#labels + 1] = name
    values[#values + 1] = name
  end
  -- a saved port that is not connected right now stays selectable
  if saved ~= PORT_AUTO and saved ~= PORT_NONE and not contains(names, saved) then
    labels[#labels + 1] = saved .. " (not connected)"
    values[#values + 1] = saved
  end
  local selected = 1
  for i, value in ipairs(values) do
    if value == saved then selected = i end
  end
  return labels, values, selected
end

-- The connection indicator at the top of the settings window: text and colour
local function connection_indicator()
  if not prefs.enabled.value then return "Disabled", { 150, 150, 150 } end
  if is_connected() then return "Connected", { 90, 200, 110 } end
  return "Not connected: " .. (state.problem or "waiting for the keyboard"), { 230, 100, 100 }
end

-- Only a problem is shown for the pads: a port you picked is visible in the list
local function pad_problem_text()
  if not is_connected() then return nil end
  if state.pad_name or prefs.pad_port.value == PORT_NONE then return nil end
  return state.pad_problem or "no pad notes port"
end

-- The ports to add as MIDI inputs in Renoise's preferences, named for this system
local PAD_PORT_FALLBACK = {
  LINUX = "Midi Through Port-0", MACINTOSH = "IAC Driver Bus 1", WINDOWS = "your loopMIDI port",
}

local function keys_port_hint()
  for _, name in ipairs(renoise.Midi.available_input_devices()) do
    if name:find("Oxygen Pro", 1, true) and name:find("USB MIDI", 1, true) then return name end
  end
  return "Oxygen Pro ... USB MIDI"
end

local function pad_port_hint()
  return state.pad_name or PAD_PORT_FALLBACK[platform_name()] or "the virtual MIDI port"
end

-- Keyboard output method (settings window)
local OUTPUT_METHODS = { "renoise", "aseqsend" }
local OUTPUT_METHOD_LABELS = {
  "Renoise MIDI output",
  "aseqsend (outside Renoise)",
}
local OUTPUT_METHOD_TOOLTIP =
  "How the tool sends SysEx and LEDs to the keyboard (Linux only).\n" ..
  "Renoise MIDI output (default): through Renoise's own MIDI output. Switch OFF\n" ..
  "\"Use ALSA Sequencer for MIDI event scheduling\" in Renoise's\n" ..
  "MIDI preferences, or Renoise crashes when you quit.\n" ..
  "aseqsend (outside Renoise): needs the program aseqsend (package alsa-utils).\n" ..
  "Switch that setting ON, for tight timing of external MIDI hardware."

local function output_method_index()
  for i, method in ipairs(OUTPUT_METHODS) do
    if method == prefs.output_method.value then return i end
  end
  return 1
end

local PAD_OCTAVE_ITEMS = {}
for octave = 0, 8 do PAD_OCTAVE_ITEMS[#PAD_OCTAVE_ITEMS + 1] = ("C-%d .. D#%d"):format(octave, octave + 1) end

local function show_settings()
  if settings_ui.dialog and settings_ui.dialog.visible then
    settings_ui.dialog:show()
    return
  end

  local vb = renoise.ViewBuilder()
  local LABEL_WIDTH = 120
  local POPUP_WIDTH = 300
  local port_values = {}   -- popup id -> list of pref values
  local refreshing = false -- true while the tool itself updates the widgets

  -- Takeover mode (settings window): what a fader or knob does when its position
  -- doesn't match the value in Renoise
  local TAKEOVER_MODES = { "immediate", "catch", "scale" }
  local TAKEOVER_LABELS = {
    "Immediate (the value jumps to the control)",
    "Catch (wait until the control reaches the value)",
    "Scale (the value moves toward the control)",
  }
  local TAKEOVER_TOOLTIP =
    "What a fader or knob does when its position doesn't match the value in Renoise\n" ..
    "(after a bank change, a mouse edit or another track):\n" ..
    "Immediate: the value jumps to the position of the control.\n" ..
    "Catch: nothing happens until you move the control through the value.\n" ..
    "Scale: the value moves toward the control, and both reach the end of the\n" ..
    "range together. No jump, and no dead zone."

  local SPEED_LABELS = { "Normal", "Fast (x2)", "Faster (x3)", "Fastest (x4)" }
  local SPEED_TOOLTIP =
    "How far the cursor moves per encoder click in edit mode, like a mouse pointer speed.\n" ..
    "It multiplies all steps: a slow click moves 1, 2, 3 or 4 lines, and turning faster\n" ..
    "moves more. Pan and send amount (Back + turn) are not affected."
  local function speed_index()
    return math.max(1, math.min(#SPEED_LABELS, math.floor(prefs.encoder_speed.value)))
  end

  local function takeover_index()
    for i, mode in ipairs(TAKEOVER_MODES) do
      if mode == prefs.takeover_mode.value then return i end
    end
    return 2
  end


  local function port_row(label, id, pref, auto, auto_label, allow_off, tooltip)
    return vb:row {
      vb:text { text = label, width = LABEL_WIDTH, tooltip = tooltip },
      vb:popup {
        id = id,
        width = POPUP_WIDTH,
        tooltip = tooltip,
        notifier = function(index)
          if refreshing then return end
          local value = port_values[id] and port_values[id][index]
          if value ~= nil and value ~= pref.value then
            pref.value = value
            request_reconnect()
          end
        end,
      },
    }
  end

  -- The Keyboard connection group is built as a list too: the output method
  -- (aseqsend or Renoise) only exists on Linux, with an instruction for the
  -- ALSA MIDI scheduler that depends on the choice.
  local keyboard_group = {
    style = "group",
    margin = 8,
    spacing = 4,
    vb:row {
      spacing = 12,
      vb:text { text = "Keyboard connection", font = "bold" },
      vb:text { id = "connection", text = "", style = "custom", color = { 150, 150, 150 } },
    },
    port_row("Control input", "in_port", prefs.in_port, auto_control_port, "Mackie/HUI port", false,
      "Port the faders, knobs, buttons and pads arrive on.\nAutomatic picks 'Oxygen Pro ... Mackie/HUI'."),
    port_row("Control output", "out_port", prefs.out_port, auto_control_port, "Mackie/HUI port", false,
      "Port for the startup SysEx and the LEDs.\nAutomatic picks 'Oxygen Pro ... Mackie/HUI'."),
  }
  if platform_name() == "LINUX" then
    keyboard_group[#keyboard_group + 1] = vb:row {
      vb:text { text = "Keyboard output", width = LABEL_WIDTH, tooltip = OUTPUT_METHOD_TOOLTIP },
      vb:popup {
        id = "output_method",
        width = POPUP_WIDTH,
        items = OUTPUT_METHOD_LABELS,
        value = output_method_index(),
        tooltip = OUTPUT_METHOD_TOOLTIP,
        notifier = function(index)
          if refreshing then return end
          local method = OUTPUT_METHODS[index]
          if method and method ~= prefs.output_method.value then
            prefs.output_method.value = method
            request_reconnect()
          end
        end,
      },
    }
  end
  keyboard_group[#keyboard_group + 1] = vb:text { text = "Renoise MIDI setup (Edit > Preferences > MIDI)", style = "strong" }
  keyboard_group[#keyboard_group + 1] = vb:text { id = "keys_hint", text = "" }
  if platform_name() == "LINUX" then
    -- ON or OFF, depending on the Keyboard output choice
    keyboard_group[#keyboard_group + 1] = vb:text { id = "scheduler_hint", text = "" }
  end

  -- The Pads group is built as a list, because the extra instruction depends on
  -- the system (macOS: switch on the IAC driver; Windows: make a loopMIDI port)
  local pads_group = {
    style = "group",
    margin = 8,
    spacing = 4,
    vb:text { text = "Pads", font = "bold" },
    port_row("Pad notes output", "pad_port", prefs.pad_port, auto_through_port, "virtual MIDI port", true,
      "The tool forwards pad notes to this virtual MIDI port. Renoise must listen\n" ..
      "to the matching input port (see the instruction below) to play and record them.\n" ..
      "Linux: Midi Through.  macOS: IAC Driver.  Windows: a loopMIDI port."),
    vb:row {
      vb:text { text = "Pad range", width = LABEL_WIDTH },
      vb:popup {
        id = "pad_octave",
        width = POPUP_WIDTH,
        items = PAD_OCTAVE_ITEMS,
        tooltip = "Notes of the 16 pads (bottom-left pad first).\n" ..
                  "Also changed with the two buttons right of the pads.",
        notifier = function(index)
          if refreshing then return end
          prefs.pad_base.value = (index - 1) * 12
        end,
      },
    },
    vb:text { id = "pad_problem", text = "", style = "custom", color = { 230, 100, 100 }, visible = false },
  }
  -- First, once, outside Renoise (a separate program): make the virtual port exist
  local platform = platform_name()
  if platform == "MACINTOSH" then
    pads_group[#pads_group + 1] = vb:text {
      text = "Audio MIDI Setup app (Window > Show MIDI Studio > IAC Driver)", style = "strong" }
    pads_group[#pads_group + 1] = vb:text { text = "  - Check \"Device is online\"." }
    pads_group[#pads_group + 1] = vb:text { text = "  - Use the default bus, or add your own bus." }
  elseif platform == "WINDOWS" then
    pads_group[#pads_group + 1] = vb:text { text = "loopMIDI app (install it first)", style = "strong" }
    pads_group[#pads_group + 1] = vb:text { text = "  - Make a port." }
  end
  -- Then in Renoise
  pads_group[#pads_group + 1] = vb:text { text = "Renoise MIDI setup (Edit > Preferences > MIDI)", style = "strong" }
  pads_group[#pads_group + 1] = vb:text { id = "pad_hint", text = "" }

  local content = vb:column {
    margin = 10,
    spacing = 8,

    -- the switch for the whole tool: off = disconnected, LEDs off, nothing is handled
    vb:row {
      vb:checkbox {
        id = "enabled",
        value = prefs.enabled.value,
        notifier = function(value)
          if refreshing or value == prefs.enabled.value then return end
          prefs.enabled.value = value
          if value then request_reconnect() else disconnect() end
        end,
      },
      vb:text { text = "Enabled", font = "bold",
        tooltip = "Switches the whole tool on or off. Off: the tool disconnects from the\n" ..
                  "keyboard, the LEDs go out and the keyboard is just a MIDI keyboard." },
    },

    vb:column(keyboard_group),

    vb:column(pads_group),

    vb:column {
      style = "group",
      margin = 8,
      spacing = 4,
      vb:text { text = "Options", font = "bold" },
      vb:row {
        vb:text { text = "Encoder speed", width = LABEL_WIDTH, tooltip = SPEED_TOOLTIP },
        vb:popup {
          id = "encoder_speed",
          width = POPUP_WIDTH,
          items = SPEED_LABELS,
          value = speed_index(),
          tooltip = SPEED_TOOLTIP,
          notifier = function(index)
            if refreshing then return end
            prefs.encoder_speed.value = index
          end,
        },
      },
      vb:row {
        vb:text { text = "Takeover mode", width = LABEL_WIDTH, tooltip = TAKEOVER_TOOLTIP },
        vb:popup {
          id = "takeover_mode",
          width = POPUP_WIDTH,
          items = TAKEOVER_LABELS,
          value = takeover_index(),
          tooltip = TAKEOVER_TOOLTIP,
          notifier = function(index)
            if refreshing then return end
            local mode = TAKEOVER_MODES[index]
            if mode and mode ~= prefs.takeover_mode.value then
              prefs.takeover_mode.value = mode
              state.takeover = {}   -- start fresh with the new mode
            end
          end,
        },
      },
    },


    vb:horizontal_aligner {
      mode = "right",
      spacing = 4,
      vb:button {
        text = "Reconnect",
        width = 90,
        notifier = function() request_reconnect() end,
      },
      vb:button {
        text = "Close",
        width = 90,
        notifier = function() if settings_ui.dialog then settings_ui.dialog:close() end end,
      },
    },
  }

  -- (re)fill the port popups from the currently available ports
  settings_ui.refresh_ports = function()
    local inputs = renoise.Midi.available_input_devices()
    local outputs = renoise.Midi.available_output_devices()
    local function fill(id, saved, names, auto, auto_label, allow_off)
      local labels, values, selected = port_choices(saved, names, auto, auto_label, allow_off)
      port_values[id] = values
      vb.views[id].items = labels
      vb.views[id].value = selected
    end
    refreshing = true
    fill("in_port", prefs.in_port.value, inputs, auto_control_port, "Mackie/HUI port", false)
    fill("out_port", prefs.out_port.value, outputs, auto_control_port, "Mackie/HUI port", false)
    fill("pad_port", prefs.pad_port.value, outputs, auto_through_port, "virtual MIDI port", true)
    refreshing = false
  end

  -- live status, called from the idle loop while the window is open
  settings_ui.refresh_status = function()
    local text, colour = connection_indicator()
    vb.views.connection.text = text
    vb.views.connection.color = colour
    local problem = pad_problem_text()
    vb.views.pad_problem.text = problem or ""
    vb.views.pad_problem.visible = problem ~= nil
    vb.views.keys_hint.text = ("  - Add '%s' as MIDI input device."):format(keys_port_hint())
    vb.views.pad_hint.text = ("  - Add '%s' as MIDI input device."):format(pad_port_hint())
    refreshing = true
    local octave_index = math.floor(prefs.pad_base.value / 12) + 1
    if vb.views.pad_octave.value ~= octave_index then
      vb.views.pad_octave.value = octave_index
    end
    if vb.views.encoder_speed.value ~= speed_index() then
      vb.views.encoder_speed.value = speed_index()
    end
    if vb.views.takeover_mode.value ~= takeover_index() then
      vb.views.takeover_mode.value = takeover_index()
    end
    if vb.views.enabled.value ~= prefs.enabled.value then
      vb.views.enabled.value = prefs.enabled.value
    end
    if vb.views.output_method then   -- Linux only
      if vb.views.output_method.value ~= output_method_index() then
        vb.views.output_method.value = output_method_index()
      end
      if prefs.output_method.value == "renoise" then
        vb.views.scheduler_hint.text = "  - Switch OFF \"Use ALSA Sequencer for MIDI event scheduling\""
      else
        vb.views.scheduler_hint.text = "  - Switch ON \"Use ALSA Sequencer for MIDI event scheduling\""
      end
    end
    refreshing = false
  end

  settings_ui.refresh_ports()
  settings_ui.refresh_status()
  settings_ui.dialog = renoise.app():show_custom_dialog("Oxygen Pro", content)
end

return {
  show_settings = show_settings,
}
