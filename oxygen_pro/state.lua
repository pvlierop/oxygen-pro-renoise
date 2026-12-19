--[[ State shared by all parts of the tool. ]]

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------

local state = {
  midi_in = nil,
  midi_out = nil,
  through_out = nil,      -- virtual MIDI port output for pad notes
  bank = 0,               -- offset into the bankable track list (0, 8, 16, ...)
  button_mode = "rec",    -- the keyboard starts in rec mode (as in Bitwig)
  knob_mode = "device",   -- ... and in device knob mode
  sampler_tab_before = false, -- a Sampler tab showed at the last idle tick (automatic macros)
  mixer_detached = nil,   -- last seen, for the log
  editor_detached = nil,
  macros_on = false,      -- knobs = the 8 instrument macros (toggle; only while a Sampler tab shows)
  param_page = 0,         -- device mode: offset of the first parameter (0, 8, ...)
  param_device = nil,     -- device mode: "track:device" the page belongs to
  shift = false,
  back_held = false,      -- Back held: pads control devices
  pad_down = {},          -- pad note -> true while pressed
  sounding = {},          -- pad note -> true while forwarded as note-on
  pad_mode = "instrument", -- start mode. "instrument" = play notes, "edit" = edit functions, "pattern" = sequence
  pattern_queue = nil,      -- pattern mode: { list = positions in order, from, line }
  pattern_page = 0,         -- pattern mode: page of 16 positions on the pads (0 = 00-15)
  pattern_follow = true,    -- pattern mode: pads follow the playing pattern's page
  pattern_add_held = false, -- pattern mode: upper button right of the pads held
  pattern_line_held = false,-- pattern mode: lower button right of the pads held
  encoder_held = false,   -- encoder pushed down right now
  encoder_turned = false, -- turned while pushed (hold + turn = instruments)
  leds = {},              -- button CC -> last value sent
  pad_leds = {},          -- pad note -> last colour sent
  daw_leds = {},          -- locked DAW pad layer: pad note -> last colour sent
  takeover = {},          -- control name -> soft takeover state
  last_selected = nil,
  last_resync = 0,
  last_connect_try = -math.huge,
  force_reconnect = false,
}

return {
  state = state,
}
