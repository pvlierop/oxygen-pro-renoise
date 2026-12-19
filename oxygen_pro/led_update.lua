--[[ Pad and DAW-layer LED colours, sent only when they changed. ]]

local M_constants = require("oxygen_pro.constants")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_output = require("oxygen_pro.output")
local M_led_basics = require("oxygen_pro.led_basics")
local M_edit = require("oxygen_pro.edit")
local M_pattern = require("oxygen_pro.pattern")
local M_back_row = require("oxygen_pro.back_row")

local BANK_SIZE, CC_BUTTON_FIRST, CC_CH1, CC_LOOP = M_constants.BANK_SIZE, M_constants.CC_BUTTON_FIRST, M_constants.CC_CH1, M_constants.CC_LOOP
local CC_METRONOME, CC_PLAY, CC_RECORD, CC_STOP = M_constants.CC_METRONOME, M_constants.CC_PLAY, M_constants.CC_RECORD, M_constants.CC_STOP
local LED_OFF, LED_RESYNC_SECONDS, NOTE_ON_CH1, NOTE_ON_CH3 = M_constants.LED_OFF, M_constants.LED_RESYNC_SECONDS, M_constants.NOTE_ON_CH1, M_constants.NOTE_ON_CH3
local PAD_BLINK, PAD_CHARTREUSE, PAD_GREEN, PAD_NOTES = M_constants.PAD_BLINK, M_constants.PAD_CHARTREUSE, M_constants.PAD_GREEN, M_constants.PAD_NOTES
local PAD_OFF, PAD_ORANGE, PAD_RED, PAD_WHITE = M_constants.PAD_OFF, M_constants.PAD_ORANGE, M_constants.PAD_RED, M_constants.PAD_WHITE
local PAD_YELLOW = M_constants.PAD_YELLOW
local state = M_state.state
local slot_track_index, status = M_util.slot_track_index, M_util.status
local send = M_output.send
local button_lit, pad_colour, set_led = M_led_basics.button_lit, M_led_basics.pad_colour, M_led_basics.set_led
local edit_pad_colour = M_edit.edit_pad_colour
local pattern_pad_colour, pattern_sync = M_pattern.pattern_pad_colour, M_pattern.pattern_sync
local MODE_COLOUR, back_row_colour, instrument_editor_showing = M_back_row.MODE_COLOUR, M_back_row.back_row_colour, M_back_row.instrument_editor_showing

-- Software blink between two colours: the keyboard's own blink (+64) always
-- goes to white. The phase flips twice a second; the pad colour follows on
-- the next idle tick.
state.blink_phase = false
renoise.tool():add_timer(function() state.blink_phase = not state.blink_phase end, 500)

local function desired_pad_colour(song, pad)
  if state.back_held then
    local track = song.selected_track
    if pad <= BANK_SIZE then
      -- top row: devices of the selected track
      local device = track.devices[pad]
      if not device then return PAD_OFF end
      -- selected = orange (blinking orange <-> red when it is bypassed); the
      -- others white, red when bypassed
      if pad == song.selected_track_device_index then
        return device.is_active and PAD_ORANGE or (state.blink_phase and PAD_ORANGE or PAD_RED)
      end
      return device.is_active and PAD_WHITE or PAD_RED
    else
      -- bottom row: follows the knob mode (see back_row_colour)
      return back_row_colour(song, pad - BANK_SIZE)
    end
  end
  local note = PAD_NOTES[pad]
  if state.pad_mode == "edit" then
    -- white while pressed: shows the pad was taken
    if state.pad_down[note] then return PAD_WHITE end
    return edit_pad_colour(song, pad)
  end
  if state.pad_mode == "pattern" then
    return pattern_pad_colour(song, pad)
  end
  -- white while the pad is held
  if state.pad_down[note] then return PAD_WHITE end
  return pad_colour(song.selected_track.color)
end

local function update_pad_leds(song)
  for pad, note in ipairs(PAD_NOTES) do
    local colour = desired_pad_colour(song, pad)
    if state.pad_leds[note] ~= colour then
      send({ NOTE_ON_CH1, note, colour })
      state.pad_leds[note] = colour
    end
  end
end

-- Locked DAW pad layer (Shift + bank right): the keyboard keeps the pad
-- functions, the tool only sets the colours, on MIDI channel 3. Bottom row
-- left to right; the active knob mode blinks. Bottom pad 4 and the whole top
-- row send one shared message (CC 0): fold / unfold the upper and right frame.
-- Only top pad 7 (above View) shows that state: yellow = unfolded, blinking =
-- folded. Bottom pad 4 (red) and top pad 4 (green) are only lights, for what
-- the knobs do besides the three knob modes: bottom pad 4 blinks in edit mode
-- (the knobs edit the pattern), top pad 4 blinks when the Sampler tab shows
-- (the knobs are the instrument macros). Only one light blinks at a time.
local DAW_PAD_COLOURS = {
  [36] = MODE_COLOUR.pan,     -- 1 Pan
  [37] = MODE_COLOUR.device,  -- 2 Device
  [38] = MODE_COLOUR.sends,   -- 3 Sends
  [39] = PAD_RED,         -- 4 only a light: red, blinking in edit mode
  [43] = PAD_GREEN,       -- top 4 only a light: Sampler, blinking when the knobs are the macros
  [50] = PAD_YELLOW,      -- top 7 (above View): fold / unfold frames
  [44] = PAD_WHITE,       -- 5 Save (Ctrl+S)
  [45] = PAD_CHARTREUSE,  -- 6 Quantize (Ctrl+U)
  [46] = PAD_WHITE,       -- 7 View (Tab)
  [47] = PAD_RED,         -- 8 Undo (Ctrl+Z)
}
local DAW_PAD_KNOB_MODE = { [36] = "pan", [37] = "device", [38] = "sends" }
local FOLD_PAD_NOTE = 50
-- Bottom pad 4 has no function of its own (it shares CC 0 with the fold pads),
-- so it is only a light: red, and blinking red while the pad mode is edit
-- mode, where the knobs edit the pattern and the knob mode pads (1-3) don't
-- apply.
local EDIT_INDICATOR_NOTE = 39
local SAMPLER_INDICATOR_NOTE = 43   -- top pad 4, above it

-- Fold the upper frame (scopes) and the right frame (disk browser, instrument
-- box) for more room, e.g. in edit mode or with many mixer faders. The state
-- is read from the window, so it also follows changes made with the mouse:
-- folded = both frames hidden. Unfolding brings back what was visible before.
local function frames_folded()
  local ok, folded = pcall(function()
    local window = renoise.app().window
    return not window.upper_frame_is_visible and not window.right_frame_is_visible
  end)
  return ok and folded
end

local function toggle_frames_fold()
  local window = renoise.app().window
  if frames_folded() then
    local before = state.frames_before or { upper = true, right = true }
    window.upper_frame_is_visible = before.upper
    window.right_frame_is_visible = before.right
    state.frames_before = nil
    status("frames: unfolded")
  else
    state.frames_before = { upper = window.upper_frame_is_visible, right = window.right_frame_is_visible }
    window.upper_frame_is_visible = false
    window.right_frame_is_visible = false
    status("frames: folded (upper and right frame hidden)")
  end
end

local function update_daw_pad_leds()
  for _, note in ipairs(PAD_NOTES) do
    local colour = DAW_PAD_COLOURS[note] or PAD_OFF
    -- What the knobs do right now; that one light blinks, the others are solid.
    -- The macros win over edit mode (see handle_knob), then edit mode, then
    -- the knob mode chosen with Shift + pad.
    local target = state.knob_mode
    if instrument_editor_showing() then
      target = "macros"
    elseif state.pad_mode == "edit" then
      target = "edit"
    end
    if (DAW_PAD_KNOB_MODE[note] == target)
      or (note == EDIT_INDICATOR_NOTE and target == "edit")
      or (note == SAMPLER_INDICATOR_NOTE and target == "macros")
    then
      colour = colour + PAD_BLINK
    end
    if note == FOLD_PAD_NOTE and frames_folded() then
      colour = colour + PAD_BLINK
    end
    if state.daw_leds[note] ~= colour then
      send({ NOTE_ON_CH3, note, colour })
      state.daw_leds[note] = colour
    end
  end
end

-- Send only LEDs that changed since the last update
local function update_leds(song, list)
  if os.time() - state.last_resync >= LED_RESYNC_SECONDS then
    state.leds = {}
    state.pad_leds = {}
    state.daw_leds = {}
    state.last_resync = os.time()
  end
  -- CC 105 ch13 stays at 127 while the DAW pads are locked: paint only the
  -- layer that is showing, so the other layer can't overwrite it
  pattern_sync(song)
  if state.shift then
    update_daw_pad_leds()
  else
    update_pad_leds(song)
  end
  for slot = 1, BANK_SIZE do
    set_led(CC_BUTTON_FIRST + slot - 1, button_lit(song, slot_track_index(list, slot)))
  end
  local transport = song.transport
  set_led(CC_PLAY, transport.playing)
  set_led(CC_STOP, false)
  set_led(CC_RECORD, transport.edit_mode)
  set_led(CC_LOOP, transport.loop_pattern)
  set_led(CC_METRONOME, transport.metronome_enabled)
end

local function all_leds_off()
  for slot = 1, BANK_SIZE do
    send({ CC_CH1, CC_BUTTON_FIRST + slot - 1, LED_OFF })
  end
  for _, cc in ipairs({ CC_PLAY, CC_STOP, CC_RECORD, CC_LOOP, CC_METRONOME }) do
    send({ CC_CH1, cc, LED_OFF })
  end
  for _, note in ipairs(PAD_NOTES) do
    send({ NOTE_ON_CH1, note, PAD_OFF })
    send({ NOTE_ON_CH3, note, PAD_OFF })
  end
  state.leds = {}
  state.pad_leds = {}
  state.daw_leds = {}
end

return {
  all_leds_off = all_leds_off,
  toggle_frames_fold = toggle_frames_fold,
  update_leds = update_leds,
}
