-- Encoder, pad modes, Back button

return {
  { "the tool starts in instrument mode: pads play notes, nothing is edited", function(env, mock)
    env.pad(mock.BOTTOM[1])
    env.expect(#env.forwarded() == 2, "the pad plays a note (on + off)")
    env.pad(mock.TOP[1])   -- the note-off pad in edit mode
    env.expect(env.line(1).note_columns[1].note_value == 121, "pattern untouched")
    env.knob(3, 100)
    env.expect(env.line(1).note_columns[1].volume_value == 255, "knobs don't edit the pattern")
  end },

  { "edit mode is chosen: knob mode presses don't switch the view there", function(env)
    env.press_encoder()   -- edit mode
    env.frame = 1
    env.cc(85, 127, 16)   -- Pan
    env.expect(env.frame == 1, "stays in the Pattern Editor")
  end },

  { "short press cycles instrument -> edit -> pattern -> instrument", function(env)
    env.press_encoder()
    env.expect(env.status():find("Pads: Edit", 1, true), "1st press: edit mode")
    env.press_encoder()
    env.expect(env.status():find("Pads: Pattern", 1, true), "2nd press: pattern mode")
    env.press_encoder()
    env.expect(env.status():find("Pads: Instrument", 1, true), "3rd press: instrument mode")
  end },

  { "the status line shows both modes, whenever one of them changes", function(env)
    env.cc(85, 127, 16)    -- Pan
    env.expect(env.status():find("Pads: Instrument | Knobs: Pan", 1, true), env.status())
    env.press_encoder()
    env.expect(env.status():find("Pads: Edit (pads edit, encoder = cursor) | Knobs: Edit (then Pan)", 1, true), env.status())
    env.press_encoder()
    env.expect(env.status():find("Pads: Pattern (tap = queue, double tap = now) | Knobs: Pan", 1, true), env.status())
    env.cc(87, 127, 16)    -- Sends
    env.expect(env.status():find("Pads: Pattern | Knobs: Sends", 1, true), env.status())
  end },

  { "edit mode opens the Pattern Editor", function(env)
    env.frame = 2
    env.set_mode("edit")
    env.expect(env.frame == 1, "Pattern Editor (frame 1) expected, got " .. env.frame)
  end },

  { "pattern mode opens the Pattern Editor with the Pattern Matrix", function(env)
    env.frame = 2
    env.set_mode("pattern")
    env.expect(env.frame == 1 and env.matrix_visible, "Pattern Editor + Pattern Matrix expected")
  end },

  { "hold + turn selects the instrument, without a mode change", function(env)
    env.cc(102, 127); env.turn(1); env.cc(102, 0)
    env.expect(env.song.selected_instrument_index == 2, "instrument 2 expected")
    env.expect(env.status():find("instrument", 1, true), "status shows the instrument")
  end },

  { "turn = views in note and pattern mode", function(env)
    env.frame = 1
    env.turn(1)
    env.expect(env.frame == 2, "instrument mode: next view (Mixer)")
    env.set_mode("pattern")
    env.frame = 2
    env.turn(1)
    env.expect(env.frame == 3, "pattern mode: next view")
  end },

  { "encoder speed 3: a slow click moves 3 lines", function(env)
    env.set_mode("edit")
    env.prefs.encoder_speed.value = 3
    env.song.selected_line_index = 1
    env.turn(1); env.fire_timers()
    env.expect(env.song.selected_line_index == 4, "line 4 expected, got " .. env.song.selected_line_index)
  end },

  { "edit mode: turn moves the cursor, clamped", function(env)
    env.set_mode("edit")
    env.turn(1); env.fire_timers(); env.turn(1); env.fire_timers()
    env.expect(env.song.selected_line_index == 3, "line 3 expected, got " .. env.song.selected_line_index)
    for _ = 1, 5 do env.turn(-1); env.fire_timers() end
    env.expect(env.song.selected_line_index == 1, "clamped at line 1")
  end },

  { "edit mode: fast turning accelerates, slow does not", function(env)
    env.set_mode("edit")
    for _ = 1, 3 do env.turn(1); env.fire_timers() end
    env.expect(env.song.selected_line_index == 4, "slow: 1 line per click")
    env.song.selected_line_index = 1
    env.turn(10)   -- fast: x1, x4 four times, x8 five times = 57 lines
    env.expect(env.song.selected_line_index == 58, "fast: +57 in 10 clicks, got line " .. env.song.selected_line_index)
    env.turn(-1)
    env.expect(env.song.selected_line_index == 57, "direction change: back to 1 line")
  end },

  { "acceleration depends on the speed of each click (measured encoder timing)", function(env)
    env.set_mode("edit")
    local function line() return env.song.selected_line_index end
    env.turn(1)
    env.expect(line() == 2, "first click: 1 line")
    env.advance(500); env.turn(1)
    env.expect(line() == 3, "slow (500 ms): x1")
    env.advance(250); env.turn(1)
    env.expect(line() == 5, "normal (250 ms): x2")
    env.advance(250); env.turn(1)
    env.expect(line() == 7, "normal again: x2")
    env.advance(80); env.turn(1)
    env.expect(line() == 11, "fast (80 ms): x4")
    env.advance(80); env.turn(1); env.advance(80); env.turn(1); env.advance(80); env.turn(1)
    env.expect(line() == 23, "three more fast clicks: x4 each")
    env.advance(80); env.turn(1)
    env.expect(line() == 31, "the 6th fast click in a row: x8")
    env.advance(500); env.turn(1)
    env.expect(line() == 32, "after a pause: back to x1")
    env.turn(-1)
    env.expect(line() == 31, "the other direction starts at x1")
  end },

  { "Back alone never changes the view (no Back tap)", function(env)
    env.frame = 1
    env.cc(104, 127); env.cc(104, 0)
    env.expect(env.frame == 1, "a quick tap: view unchanged")
    env.cc(104, 127)
    env.fire_timers()
    env.cc(104, 0)
    env.expect(env.frame == 1, "a long hold: view unchanged")
  end },

  { "Back + turn changes neither mode nor view", function(env)
    env.frame = 1
    env.cc(104, 127); env.turn(1); env.cc(104, 0)
    env.expect(env.frame == 1, "view unchanged")
    env.pad(36)
    env.expect(#env.forwarded() == 2, "still instrument mode: the pad plays a note (on + off)")
  end },

  { "the pads play notes again after Back is released", function(env)
    env.cc(104, 127); env.cc(104, 0)
    env.pad(36)
    env.expect(#env.forwarded() == 2, "pad plays a note")
  end },
}
