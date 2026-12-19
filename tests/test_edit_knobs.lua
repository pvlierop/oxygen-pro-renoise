-- Edit mode knobs: 1 note  2 instrument  3 volume  4 panning  5 delay
-- 6 effect command  7 effect amount  8 column. Absolute, with pick-up.

local function col(env, line) return env.line(line or env.song.selected_line_index).note_columns[1] end

return {
  { "instrument mode knobs don't edit the pattern", function(env)
    env.knob(3, 64)
    env.expect(col(env).volume_value == 255, "volume untouched")
  end },

  { "empty values: knobs write straight away", function(env)
    env.set_mode("edit")
    env.knob(1, 64)
    env.expect(col(env).note_value == 60, "knob 1 halfway = C-5 (60), got " .. col(env).note_value)
    env.expect(col(env).instrument_value == 0, "new note gets the selected instrument (00)")
    env.knob(3, 64)
    env.expect(col(env).volume_value == 0x40, "knob 3 halfway = volume 40")
    env.expect(env.song.selected_track.volume_column_visible, "volume column shown")
    env.knob(4, 64)
    env.expect(col(env).panning_value == 0x40 and env.status():find("center", 1, true), "panning 40 = center")
    env.knob(5, 127)
    env.expect(col(env).delay_value == 0xFF and env.song.selected_track.delay_column_visible, "delay FF")
  end },

  { "instrument knob covers the existing instruments", function(env)
    env.set_mode("edit")
    env.knob(2, 0)
    env.expect(col(env).instrument_value == 0, "far left = 00")
    env.knob(2, 127)
    env.expect(col(env).instrument_value == 2, "far right = last instrument (02)")
  end },

  { "effect command and amount in the local FX column", function(env)
    env.set_mode("edit")
    env.knob(6, 0)
    env.expect(env.status():find("none", 1, true), "far left = no command")
    env.knob(6, 7)
    env.expect(col(env).effect_number_string == "0A", "low = 0A, got " .. col(env).effect_number_string)
    env.knob(6, 127)
    env.expect(col(env).effect_number_string == "0R", "far right = 0R")
    env.knob(7, 127)
    env.expect(col(env).effect_amount_value == 0xFF, "amount FF")
    env.expect(env.song.selected_track.sample_effects_column_visible, "local FX column shown")
  end },

  { "pick-up: a value at the cursor is only written after the knob passes it", function(env)
    env.set_mode("edit")
    env.line(2).note_columns[1].volume_value = 0x20
    env.song.selected_line_index = 2
    env.knob(3, 63)
    env.expect(col(env).volume_value == 0x20, "no jump")
    env.expect(env.status():find("pick up", 1, true) and env.status():find("left", 1, true), "hint: turn left")
    env.knob(3, 50)
    env.expect(col(env).volume_value == 0x20, "still above: no write")
    env.knob(3, 20)   -- passes 0x20
    env.expect(col(env).volume_value == math.floor(20 / 127 * 128), "passed: picked up and written")
    env.knob(3, 40)
    env.expect(col(env).volume_value == math.floor(40 / 127 * 128), "follows after pick-up")
  end },

  { "pick-up: the exact value picks up at once", function(env)
    env.set_mode("edit")
    env.line(1).note_columns[1].panning_value = 0x40
    env.knob(4, 64)
    env.expect(not env.status():find("pick up", 1, true), "picked up at the same value")
    env.knob(4, 70)
    env.expect(col(env).panning_value == math.floor(70 / 127 * 128), "follows")
  end },

  { "pick-up again after a change elsewhere (typing, undo)", function(env)
    env.set_mode("edit")
    env.knob(3, 64)   -- empty: written, picked
    col(env).volume_value = 0x10   -- changed by Renoise
    env.knob(3, 70)
    env.expect(col(env).volume_value == 0x10 and env.status():find("pick up", 1, true), "must pick up again")
  end },

  { "pick-up for notes and effect commands", function(env)
    env.set_mode("edit")
    env.line(4).note_columns[1].note_value = 48
    env.line(4).note_columns[1].instrument_value = 0
    env.song.selected_line_index = 4
    env.knob(1, 127)
    env.expect(col(env).note_value == 48 and env.status():find("C-4", 1, true), "hint shows C-4")
    env.knob(1, 40)
    env.expect(col(env).note_value ~= 48, "passed C-4: written")
    env.line(6).note_columns[1].effect_number_string = "0S"
    env.song.selected_line_index = 6
    env.knob(6, 0)
    env.expect(col(env).effect_number_string == "0S" and env.status():find("right", 1, true), "hint: turn right")
    env.knob(6, 127)
    env.expect(col(env).effect_number_string == "0R", "passed 0S: written")
  end },

  { "column knob moves straight away (no pick-up)", function(env)
    env.set_mode("edit")
    env.knob(8, 127)
    env.expect(env.sel.fx == 1, "far right = effect column 1")
    env.knob(8, 64)
    env.expect(env.sel.note == 2, "middle = note column 2")
    env.knob(8, 0)
    env.expect(env.sel.note == 1, "far left = note column 1")
  end },

  { "in an effect column knobs 6 / 7 edit that column, 1-5 refuse", function(env)
    env.set_mode("edit")
    env.knob(8, 127)
    local fx = env.line(1).effect_columns[1]
    env.knob(6, 127)
    env.expect(fx.number_string == "ZD", "far right = ZD (all commands), got " .. fx.number_string)
    env.knob(7, 64)
    env.expect(fx.amount_value == 0x80, "amount 80")
    env.knob(6, 0)
    env.expect(fx.number_string == "00", "far left clears the command")
    env.knob(3, 10)
    env.expect(env.status():find("note column first", 1, true), "volume refused")
  end },

  { "regression: amount 00 after choosing a command needs no pick-up", function(env)
    env.set_mode("edit")
    env.knob(6, 60)                 -- choose a command; amount is 00
    env.knob(7, 100)                -- amount knob far from 00
    env.expect(col(env).effect_amount_value == math.floor(100 / 127 * 255),
      "written straight away, not 'turn left to pick up'")
  end },

  { "takeover mode Immediate: knobs write straight away", function(env)
    env.prefs.takeover_mode.value = "immediate"
    env.set_mode("edit")
    col(env).volume_value = 0x10
    env.knob(3, 127)
    env.expect(col(env).volume_value == 0x80, "jumped to 80")
  end },
}
