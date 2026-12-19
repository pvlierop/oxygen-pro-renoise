--[[ Pad handling: device layer, pad on/off, octave shift. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_output = require("oxygen_pro.output")
local M_bank = require("oxygen_pro.bank")
local M_led_basics = require("oxygen_pro.led_basics")
local M_edit = require("oxygen_pro.edit")
local M_pattern = require("oxygen_pro.pattern")
local M_back_row = require("oxygen_pro.back_row")

local BANK_SIZE, NOTE_OFF_CH1, NOTE_ON_CH1, PAD_BASE_MAX = M_constants.BANK_SIZE, M_constants.NOTE_OFF_CH1, M_constants.NOTE_ON_CH1, M_constants.PAD_BASE_MAX
local PAD_BASE_MIN, PAD_INDEX, PAD_NOTES = M_constants.PAD_BASE_MIN, M_constants.PAD_INDEX, M_constants.PAD_NOTES
local prefs = M_prefs.prefs
local state = M_state.state
local current_song, log, status = M_util.current_song, M_util.log, M_util.status
local forward = M_output.forward
local select_device, ensure_selected_device = M_bank.select_device, M_bank.ensure_selected_device
local pad_out_note = M_led_basics.pad_out_note
local note_name, run_edit_pad = M_edit.note_name, M_edit.run_edit_pad
local pattern_pad = M_pattern.pattern_pad
local back_row_press = M_back_row.back_row_press

--------------------------------------------------------------------------------
-- Pads
--------------------------------------------------------------------------------

-- Stop every forwarded note (disconnect, or before switching to device control)
local function release_sounding_notes()
  for _, out_note in pairs(state.sounding) do
    forward({ NOTE_OFF_CH1, out_note, 0 })
  end
  state.sounding = {}
end

local function shift_pad_octave(direction)
  local base = prefs.pad_base.value + direction * 12
  if base < PAD_BASE_MIN or base > PAD_BASE_MAX then return end
  prefs.pad_base.value = base
  status(("pads: %s - %s"):format(note_name(base), note_name(base + 15)))
end

-- Back layer: device control on the top row of pads (device 1-8)
--   tap          select the device
--   double tap   bypass on / off
--   hold one pad and tap another: the two devices swap places
-- Back + encoder turn: previous / next preset of the selected device.
local device_pad, device_pad_release, step_preset
do   -- scoped: the main chunk is limited to 200 local variables

local DEVICE_DOUBLE_TAP_MS = 300
local last_device_tap = nil   -- { pad, timer } of the previous tap
local pending_bypass = nil    -- { pad, timer }: second press, decided on release

local function cancel_pending_bypass()
  if pending_bypass and renoise.tool():has_timer(pending_bypass.timer) then
    renoise.tool():remove_timer(pending_bypass.timer)
  end
  pending_bypass = nil
end

local function end_device_tap_window()
  if last_device_tap and renoise.tool():has_timer(last_device_tap.timer) then
    renoise.tool():remove_timer(last_device_tap.timer)
  end
  last_device_tap = nil
end

-- another top-row pad that is held down right now (the "drag" source)
local function held_other_pad(pad)
  for other = 1, BANK_SIZE do
    if other ~= pad and state.pad_down[PAD_NOTES[other]] then return other end
  end
  return nil
end

-- Swap two devices in the chain: the held one and the one tapped. All other
-- devices stay where they are. The first device (the track's Mixer device)
-- always stays first. The device you held keeps the selection.
local function swap_devices(song, from, to)
  local track = song.selected_track
  local count = #track.devices
  if from == to then return end
  if from < 2 or to < 2 or from > count or to > count then
    status("can't swap (the Mixer device stays first, and there is no device there)")
    return
  end
  local name_from = track.devices[from].display_name
  local name_to = track.devices[to].display_name
  local ok, err = pcall(function() track:swap_devices_at(from, to) end)
  if not ok then
    log("swap devices: " .. tostring(err))
    status("could not swap the devices")
    return
  end
  select_device(song, to)
  status(("swapped %s and %s"):format(name_from, name_to))
end

local function toggle_bypass(song, pad)
  local device = song.selected_track.devices[pad]
  if not device then return end
  local ok = pcall(function() device.is_active = not device.is_active end)
  if not ok then
    status(device.display_name .. ": can't be bypassed")
    return
  end
  status(("%s: %s"):format(device.display_name, device.is_active and "on" or "bypassed"))
end

function device_pad(song, pad)
  local source = held_other_pad(pad)
  if source then
    end_device_tap_window()
    cancel_pending_bypass()   -- hold + tap is a swap, never a bypass
    swap_devices(song, source, pad)
    return
  end
  local double = last_device_tap and last_device_tap.pad == pad
  end_device_tap_window()
  if double then
    -- second press: the bypass happens on release, and only after a short
    -- press (a hold that turns into a move, or a long press, is no bypass)
    cancel_pending_bypass()
    pending_bypass = { pad = pad }
    pending_bypass.timer = function() cancel_pending_bypass() end
    renoise.tool():add_timer(pending_bypass.timer, DEVICE_DOUBLE_TAP_MS)
    return
  end
  select_device(song, pad)
  last_device_tap = { pad = pad }
  last_device_tap.timer = function() end_device_tap_window() end
  renoise.tool():add_timer(last_device_tap.timer, DEVICE_DOUBLE_TAP_MS)
end

function device_pad_release(song, pad)
  if pending_bypass and pending_bypass.pad == pad then
    cancel_pending_bypass()
    toggle_bypass(song, pad)
  end
end

-- Presets of the selected device. From "no preset" the first turn selects
-- preset 1; at the first / last preset nothing happens.
function step_preset(song, direction)
  local device = ensure_selected_device(song)
  if not device then
    status("no device on this track")
    return
  end
  local presets = device.presets or {}
  local count = #presets
  if count == 0 then
    status(device.display_name .. ": no presets")
    return
  end
  local index = device.active_preset or 0
  local target = (index == 0) and 1 or (index + direction)
  if target < 1 or target > count then
    status(device.display_name .. (direction > 0 and ": last preset" or ": first preset"))
    return
  end
  local ok = pcall(function() device.active_preset = target end)
  if not ok then
    status(device.display_name .. ": could not load the preset")
    return
  end
  status(("%s: preset %d/%d  %s"):format(device.display_name, target, count, presets[target]))
end

end   -- do (device layer)

local function handle_pad_on(note, velocity)
  local pad = PAD_INDEX[note]
  if not pad then return end
  state.pad_down[note] = true
  state.pad_leds[note] = nil

  if not state.back_held and state.pad_mode == "edit" then
    local song = current_song()
    if song then run_edit_pad(song, pad) end
    return
  end

  if not state.back_held and state.pad_mode == "pattern" then
    local song = current_song()
    if song then pattern_pad(song, pad) end
    return
  end

  if not state.back_held then
    local out_note = pad_out_note(pad)
    forward({ NOTE_ON_CH1, out_note, velocity })
    -- remember the note actually played, so the octave can change while held
    state.sounding[note] = out_note
    return
  end

  local song = current_song()
  if not song then return end
  if pad <= BANK_SIZE then
    device_pad(song, pad)
  else
    back_row_press(song, pad - BANK_SIZE)
  end
end

local function handle_pad_off(note)
  state.pad_down[note] = nil
  local pad = PAD_INDEX[note]
  if pad and pad <= BANK_SIZE then
    local song = current_song()
    if song then device_pad_release(song, pad) end   -- second press of a double tap
  end
  state.pad_leds[note] = nil
  -- always release a note that was forwarded, even if Back is held now
  local out_note = state.sounding[note]
  if out_note then
    forward({ NOTE_OFF_CH1, out_note, 0 })
    state.sounding[note] = nil
  end
end

return {
  handle_pad_off = handle_pad_off,
  handle_pad_on = handle_pad_on,
  release_sounding_notes = release_sounding_notes,
  shift_pad_octave = shift_pad_octave,
  step_preset = step_preset,
}
