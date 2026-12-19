--[[ MIDI input handlers: faders, knobs, buttons, encoder, transport, on_midi. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_output = require("oxygen_pro.output")
local M_scaling = require("oxygen_pro.scaling")
local M_bank = require("oxygen_pro.bank")
local M_edit = require("oxygen_pro.edit")
local M_pattern = require("oxygen_pro.pattern")
local M_back_row = require("oxygen_pro.back_row")
local M_led_update = require("oxygen_pro.led_update")
local M_pads = require("oxygen_pro.pads")

local BANK_SIZE, BUTTON_MODE_BY_CC, CC_BACK, CC_BANK_LEFT = M_constants.BANK_SIZE, M_constants.BUTTON_MODE_BY_CC, M_constants.CC_BACK, M_constants.CC_BANK_LEFT
local CC_BANK_RIGHT, CC_BUTTON_FIRST, CC_CH1, CC_CH13 = M_constants.CC_BANK_RIGHT, M_constants.CC_BUTTON_FIRST, M_constants.CC_CH1, M_constants.CC_CH13
local CC_CH16, CC_ENCODER, CC_ENCODER_PUSH, CC_FADER_FIRST = M_constants.CC_CH16, M_constants.CC_ENCODER, M_constants.CC_ENCODER_PUSH, M_constants.CC_FADER_FIRST
local CC_FOLD_FRAMES, CC_FORWARD, CC_KNOB_FIRST, CC_LOOP = M_constants.CC_FOLD_FRAMES, M_constants.CC_FORWARD, M_constants.CC_KNOB_FIRST, M_constants.CC_LOOP
local CC_MASTER, CC_METRONOME, CC_PAD_OCTAVE_DOWN, CC_PAD_OCTAVE_UP = M_constants.CC_MASTER, M_constants.CC_METRONOME, M_constants.CC_PAD_OCTAVE_DOWN, M_constants.CC_PAD_OCTAVE_UP
local CC_PLAY, CC_RECORD, CC_REWIND, CC_SHIFT = M_constants.CC_PLAY, M_constants.CC_RECORD, M_constants.CC_REWIND, M_constants.CC_SHIFT
local CC_STOP, CHANNEL_AT_CH1, KNOB_MODE_BY_CC, MUTE_ACTIVE = M_constants.CC_STOP, M_constants.CHANNEL_AT_CH1, M_constants.KNOB_MODE_BY_CC, M_constants.MUTE_ACTIVE
local NOTE_OFF_CH1, NOTE_ON_CH1, POLY_AT_CH1 = M_constants.NOTE_OFF_CH1, M_constants.NOTE_ON_CH1, M_constants.POLY_AT_CH1
local prefs = M_prefs.prefs
local state = M_state.state
local bankable_tracks, current_song, log, master_track_index = M_util.bankable_tracks, M_util.current_song, M_util.log, M_util.master_track_index
local slot_track_index, status = M_util.slot_track_index, M_util.status
local drain_output, forward = M_output.drain_output, M_output.forward
local LINEAR_SCALE, VOLUME_SCALE, apply_control = M_scaling.LINEAR_SCALE, M_scaling.VOLUME_SCALE, M_scaling.apply_control
local send_amount, set_bank, sync_param_page = M_bank.send_amount, M_bank.set_bank, M_bank.sync_param_page
local MIXER_FRAME, PATTERN_EDITOR_FRAME, edit_track, handle_edit_knob = M_edit.MIXER_FRAME, M_edit.PATTERN_EDITOR_FRAME, M_edit.edit_track, M_edit.handle_edit_knob
local move_line = M_edit.move_line
local pattern_enter, pattern_page_step = M_pattern.pattern_enter, M_pattern.pattern_page_step
local back_row_turn, instrument_editor_showing = M_back_row.back_row_turn, M_back_row.instrument_editor_showing
local toggle_frames_fold = M_led_update.toggle_frames_fold
local handle_pad_off, handle_pad_on, release_sounding_notes, shift_pad_octave = M_pads.handle_pad_off, M_pads.handle_pad_on, M_pads.release_sounding_notes, M_pads.shift_pad_octave
local step_preset = M_pads.step_preset

-- Back: held = the pads control devices (see the device layer above). There
-- is no Back tap: a view change you didn't ask for hides the device chain.
local function handle_back(held)
  if held == state.back_held then return end
  state.back_held = held
  state.pad_leds = {}   -- redraw the pads for the new function
end

local function handle_fader(fader, input)
  local song = current_song()
  if not song then return end
  local index
  if fader > BANK_SIZE then
    index = master_track_index(song)
  else
    index = slot_track_index(bankable_tracks(song), fader)
  end
  if not index then return end
  apply_control("fader " .. fader, "volume " .. index,
    song.tracks[index].postfx_volume, VOLUME_SCALE, input)
end

-- Instrument editor showing (the Sampler tab: Phrases, Keyzones, Waveform,
-- Modulation, Effects): the knobs control the instrument's 8 macros, the row
-- of knobs at the top of that screen. Knob n = macro n, with pick-up.
local handle_macro_knob
do
  local MACRO_SCALE = {   -- macro values are 0..1 already
    to_norm = function(_, value) return value end,
    from_norm = function(_, f) return f end,
  }

  -- true when it handled the knob
  function handle_macro_knob(song, knob, input)
    if not instrument_editor_showing() then return false end
    local instrument = song.selected_instrument
    local macro = instrument and instrument.macros and instrument.macros[knob]
    if not macro then return true end
    if not instrument.macros_visible then instrument.macros_visible = true end
    apply_control("knob " .. knob, ("macro %d:%d"):format(song.selected_instrument_index, knob),
      macro, MACRO_SCALE, input)
    local name = (macro.name ~= "" and macro.name) or ("macro " .. knob)
    status(("%s: %s"):format(name, macro.value_string))
    return true
  end
end

local function handle_knob(knob, input)
  local song = current_song()
  if not song then return end
  local control = "knob " .. knob
  local mode = state.knob_mode

  if handle_macro_knob(song, knob, input) then return end
  if state.pad_mode == "edit" then
    handle_edit_knob(song, knob, input)
    return
  end
  if mode == "device" then
    local device, id = sync_param_page(song)
    if not device then return end
    local number = state.param_page + knob
    local param = device.parameters[number]
    if not param then return end
    apply_control(control, ("device %s:%d"):format(id, number), param, LINEAR_SCALE, input)
    return
  end

  local index = slot_track_index(bankable_tracks(song), knob)
  if not index then return end
  local track = song.tracks[index]

  if mode == "volume" then
    apply_control(control, "volume " .. index, track.postfx_volume, VOLUME_SCALE, input)
  elseif mode == "pan" then
    apply_control(control, "pan " .. index, track.postfx_panning, LINEAR_SCALE, input)
  elseif mode == "sends" then
    local param = send_amount(track)
    if param then
      apply_control(control, "send " .. index, param, LINEAR_SCALE, input)
    end
  end
end

-- One message per press (the keyboard alternates 127 and 0 itself)
local function handle_track_button(slot)
  local cc = CC_BUTTON_FIRST + slot - 1
  -- the keyboard toggles its own LED on press: always resend ours
  state.leds[cc] = nil

  local song = current_song()
  if not song then return end
  local index = slot_track_index(bankable_tracks(song), slot)
  if not index then return end
  local track = song.tracks[index]
  local mode = state.button_mode

  if mode == "rec" then
    local transport = song.transport
    if transport.edit_mode and song.selected_track_index == index then
      transport.edit_mode = false
    else
      song.selected_track_index = index
      transport.edit_mode = true
    end
  elseif mode == "select" then
    song.selected_track_index = index
  elseif mode == "mute" then
    if track.mute_state == MUTE_ACTIVE then
      track:mute()
    else
      track:unmute()
    end
  elseif mode == "solo" then
    track.solo_state = not track.solo_state
  end
end

-- Bank buttons: previous/next bank of 8 tracks, on press. The first track of
-- the new bank gets selected, so Renoise visibly jumps there and the bank
-- does not snap back to the old selection.
-- (Back + bank cannot be used: the keyboard suppresses Back then.)
local function handle_bank(direction, pressed)
  if not pressed then return end
  local song = current_song()
  if not song then return end
  local list = bankable_tracks(song)
  local before = state.bank
  set_bank(list, state.bank + direction * BANK_SIZE)
  if state.bank ~= before and list[state.bank + 1] then
    song.selected_track_index = list[state.bank + 1]
    state.last_selected = song.selected_track_index
  end
end

-- Previous/next pattern in the sequence. At the first/last position nothing
-- happens (no restart of the current pattern).
local function move_sequence(song, direction)
  local transport = song.transport
  local count = #song.sequencer.pattern_sequence
  local current = transport.playing and transport.playback_pos.sequence
    or song.selected_sequence_index
  local target = current + direction
  if target < 1 or target > count then return end
  if transport.playing then
    transport:start_at(renoise.SongPos(target, 1))
  else
    song.selected_sequence_index = target
  end
  status(("pattern %d of %d in the sequence"):format(target, count))
end

-- Previous/next instrument (encoder)
local function step_instrument(song, direction)
  local target = song.selected_instrument_index + direction
  if target < 1 or target > #song.instruments then return end
  song.selected_instrument_index = target
  local name = song.instruments[target].name
  if name == "" then name = "(untitled)" end
  -- Renoise shows instrument numbers in hex, starting at 00
  status(("instrument %02X: %s"):format(target - 1, name))
end

--------------------------------------------------------------------------------
-- Encoder: turn = views (edit mode: cursor up/down), hold + turn =
-- instruments, short press = next pad mode (instrument -> edit -> pattern)
--------------------------------------------------------------------------------

local VIEWS = {
  { frame = 1, name = "Pattern Editor" },
  { frame = 2, name = "Mixer" },
  { frame = 3, name = "Phrases" },
  { frame = 4, name = "Keyzones" },
  { frame = 5, name = "Sampler" },
  { frame = 6, name = "Modulation" },
  { frame = 7, name = "Effects" },
  { frame = 8, name = "Plugin" },
  { frame = 9, name = "MIDI" },
}

local function view_name(frame)
  for _, view in ipairs(VIEWS) do
    if view.frame == frame then return view.name end
  end
  return tostring(frame)
end

-- Previous/next main view; views Renoise does not allow right now are skipped
local function step_view(direction)
  local window = renoise.app().window
  local current = window.active_middle_frame
  for step = 1, #VIEWS do
    local frame = (current - 1 + direction * step) % #VIEWS + 1
    pcall(function() window.active_middle_frame = frame end)
    if window.active_middle_frame == frame then
      status("view: " .. view_name(frame))
      return
    end
  end
end

-- Pad modes, cycled with the encoder press. Edit mode opens the Pattern
-- Editor, where the edit pads work.
local PAD_MODES = { "instrument", "edit", "pattern" }
local PAD_MODE_TEXT = {
  instrument = "pads: INSTRUMENT mode - pads play notes, encoder = views",
  edit = "pads: EDIT mode - pads edit, encoder moves the cursor",
  pattern = "pads: PATTERN mode - tap = queue pattern, double tap = now",
}

local function step_pad_mode(direction)
  local index = 1
  for i, mode in ipairs(PAD_MODES) do
    if mode == state.pad_mode then index = i end
  end
  local mode = PAD_MODES[(index - 1 + direction) % #PAD_MODES + 1]
  release_sounding_notes()
  state.pad_down = {}
  state.pad_leds = {}
  state.takeover = {}   -- knobs change function: fresh soft takeover
  state.pad_mode = mode
  state.pattern_add_held = false
  state.pattern_line_held = false
  local window = renoise.app().window
  if mode == "edit" then
    pcall(function() window.active_middle_frame = PATTERN_EDITOR_FRAME end)
  elseif mode == "pattern" then
    -- the Pattern Matrix shows the sequence positions x tracks
    pcall(function()
      window.active_middle_frame = PATTERN_EDITOR_FRAME
      window.pattern_matrix_is_visible = true
    end)
    local song = current_song()
    if song then pattern_enter(song) end
  end
  status(PAD_MODE_TEXT[mode])
end

-- Encoder push: held while turning = instruments; a short press without
-- turning = next pad mode (instrument -> edit -> pattern -> instrument)
local function handle_encoder_push(pressed)
  if pressed then
    state.encoder_held = true
    state.encoder_turned = false
    return
  end
  if not state.encoder_held then return end
  state.encoder_held = false
  if state.encoder_turned then return end   -- it was hold + turn
  step_pad_mode(1)
end

-- Encoder acceleration (edit mode cursor, Back + turn in Pan / Sends mode).
-- The keyboard sends the same value for every click, so the speed is the time
-- since the previous click (measured on a real encoder: a fast spin gives a
-- click every ~80 ms, a normal turn 240-320 ms, a slow turn 400 ms or more):
--   within 120 ms   fast       x4, and x8 from the 6th fast click on
--   within 300 ms   normal     x2
--   otherwise       slow       x1
-- Turning the other way starts again at x1.
local encoder_lines
do
  local FAST_MS, NORMAL_MS = 120, 300
  local FAST_RUN = 5            -- fast clicks in a row before x8
  local fast, normal, run, last_direction = false, false, 0, 0
  local fast_timer, normal_timer

  local function stop(timer)
    if timer and renoise.tool():has_timer(timer) then renoise.tool():remove_timer(timer) end
  end
  local function expire_fast()   stop(fast_timer);   fast_timer = nil;   fast = false; run = 0 end
  local function expire_normal() stop(normal_timer); normal_timer = nil; normal = false end

  function encoder_lines(direction)
    if direction ~= last_direction then
      expire_fast(); expire_normal()
      last_direction = direction
    end
    local multiplier
    if fast then
      run = run + 1
      multiplier = (run >= FAST_RUN) and 8 or 4
    elseif normal then
      run = 0
      multiplier = 2
    else
      run = 0
      multiplier = 1
    end
    -- both windows restart from this click
    stop(fast_timer);   fast_timer = expire_fast;     renoise.tool():add_timer(fast_timer, FAST_MS);     fast = true
    stop(normal_timer); normal_timer = expire_normal; renoise.tool():add_timer(normal_timer, NORMAL_MS); normal = true
    return multiplier
  end
end

local function handle_encoder(direction)
  if direction == 0 then return end
  local song = current_song()
  if not song then return end
  if state.back_held then
    -- Back + turn: pan / send amount of the selected track in Pan / Sends
    -- mode, otherwise the presets of the selected device
    if not back_row_turn(song, direction, encoder_lines(direction)) then
      step_preset(song, direction)
    end
  elseif state.encoder_held then
    state.encoder_turned = true
    step_instrument(song, direction)
  elseif state.pad_mode == "edit" then
    -- the speed (a setting, like a mouse pointer speed) multiplies the steps
    move_line(song, direction * encoder_lines(direction) * prefs.encoder_speed.value)
  else
    -- note and pattern mode: views (look at the mixer etc. while performing)
    step_view(direction)
  end
end

local function handle_transport(cc)
  local song = current_song()
  if not song then return end
  local transport = song.transport
  -- the keyboard may light the button itself: always resend our LED
  state.leds[cc] = nil

  if cc == CC_PLAY then
    if transport.playing then
      transport:stop()
    else
      transport:start(renoise.Transport.PLAYMODE_CONTINUE_PATTERN)
    end
  elseif cc == CC_STOP then
    transport:stop()   -- when already stopped this stops all playing notes
  elseif cc == CC_RECORD then
    transport.edit_mode = not transport.edit_mode
  elseif cc == CC_LOOP then
    transport.loop_pattern = not transport.loop_pattern
  elseif cc == CC_METRONOME then
    transport.metronome_enabled = not transport.metronome_enabled
  elseif cc == CC_REWIND or cc == CC_FORWARD then
    local direction = (cc == CC_FORWARD) and 1 or -1
    if state.pad_mode == "pattern" then
      pattern_page_step(song, direction)   -- previous / next page of 16
    else
      move_sequence(song, direction)
    end
  end
end

local TRANSPORT_CC = {
  [CC_PLAY] = true, [CC_STOP] = true, [CC_RECORD] = true, [CC_LOOP] = true,
  [CC_METRONOME] = true, [CC_REWIND] = true, [CC_FORWARD] = true,
}

local function set_button_mode(mode)
  if mode ~= state.button_mode then
    state.button_mode = mode
    status("buttons: " .. mode)
  end
  state.leds = {}   -- redraw the button LEDs for the new mode
end

-- Knob mode (Shift + pad, or the locked DAW pads). Every press also shows
-- the view where you see what the knobs do: Pan / Sends -> Mixer, Device
-- from the instrument editor -> Pattern Editor (the DSP lane shows there;
-- in the instrument editor the knobs would be the macros). Not in edit
-- mode: there the knobs edit the pattern, so the Pattern Editor stays.
local function set_knob_mode(mode)
  if mode ~= state.knob_mode then
    state.knob_mode = mode
    status("knobs: " .. mode)
  end
  if state.pad_mode == "edit" then return end
  pcall(function()
    local window = renoise.app().window
    local frame = window.active_middle_frame
    if mode == "pan" or mode == "sends" then
      window.active_middle_frame = MIXER_FRAME
    elseif mode == "device" and frame >= 3 and frame <= 7 then
      window.active_middle_frame = PATTERN_EDITOR_FRAME
    end
  end)
end

local function on_midi(message)
  local status_byte, cc, value = message[1], message[2], message[3]

  -- channel aftertouch from the pads is a 2-byte message
  if status_byte == CHANNEL_AT_CH1 then
    if next(state.sounding) then forward(message) end
    return
  end
  if not cc or not value then return end

  local ok, err = pcall(function()
    if status_byte == NOTE_ON_CH1 then
      if value > 0 then
        handle_pad_on(cc, value)
      else
        handle_pad_off(cc)
      end
    elseif status_byte == NOTE_OFF_CH1 then
      handle_pad_off(cc)
    elseif status_byte == POLY_AT_CH1 then
      local out_note = state.sounding[cc]
      if out_note then forward({ POLY_AT_CH1, out_note, value }) end
    elseif status_byte == CC_CH1 then
      if cc >= CC_FADER_FIRST and cc < CC_FADER_FIRST + BANK_SIZE then
        handle_fader(cc - CC_FADER_FIRST + 1, value / 127)
      elseif cc == CC_MASTER then
        handle_fader(BANK_SIZE + 1, value / 127)
      elseif cc >= CC_KNOB_FIRST and cc < CC_KNOB_FIRST + BANK_SIZE then
        handle_knob(cc - CC_KNOB_FIRST + 1, value / 127)
      elseif cc >= CC_BUTTON_FIRST and cc < CC_BUTTON_FIRST + BANK_SIZE then
        handle_track_button(cc - CC_BUTTON_FIRST + 1)
      elseif cc == CC_ENCODER then
        handle_encoder((value > 64 and 1) or (value < 64 and -1) or 0)
      elseif cc == CC_FOLD_FRAMES and value > 0 then
        toggle_frames_fold()
      elseif cc == CC_ENCODER_PUSH then
        handle_encoder_push(value > 0)
      elseif cc == CC_BANK_LEFT then
        handle_bank(-1, value > 0)
      elseif cc == CC_BANK_RIGHT then
        handle_bank(1, value > 0)
      elseif cc == CC_BACK then
        handle_back(value > 0)
      elseif cc == CC_PAD_OCTAVE_UP or cc == CC_PAD_OCTAVE_DOWN then
        -- pattern mode: hold buttons (upper + pads = queue several, lower +
        -- pad = play now from the current line); edit mode: previous /
        -- next track (upper / lower); instrument mode: pad octave
        local held = value > 0
        if cc == CC_PAD_OCTAVE_UP then state.pattern_add_held = held and state.pad_mode == "pattern"
        else state.pattern_line_held = held and state.pad_mode == "pattern" end
        if held and state.pad_mode == "edit" then
          local song = current_song()
          if song then edit_track(song, (cc == CC_PAD_OCTAVE_UP) and -1 or 1) end
        elseif held and state.pad_mode == "instrument" then
          shift_pad_octave((cc == CC_PAD_OCTAVE_UP) and 1 or -1)
        end
      elseif TRANSPORT_CC[cc] and value > 0 then
        handle_transport(cc)
      end
    elseif status_byte == CC_CH13 and cc == CC_SHIFT then
      local locked = value > 0
      if locked ~= state.shift then
        state.shift = locked
        -- layer switched: repaint the layer that is now showing
        state.pad_leds = {}
        state.daw_leds = {}
        log(locked and "DAW pads locked" or "DAW pads unlocked")
      end
    elseif status_byte == CC_CH16 and value > 0 then
      if BUTTON_MODE_BY_CC[cc] then
        set_button_mode(BUTTON_MODE_BY_CC[cc])
      elseif KNOB_MODE_BY_CC[cc] then
        set_knob_mode(KNOB_MODE_BY_CC[cc])
      end
    end
  end)
  if not ok then
    log("MIDI error: " .. tostring(err))
  end
  drain_output()   -- LED feedback for this control right away
end

return {
  on_midi = on_midi,
}
