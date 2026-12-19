-- Edit mode pads
--   top:    Note-off | Delete | Insert line | Delete line | Transpose -1 | Transpose +1 | Clone pattern | Redo
--   bottom: Record   | Play line | Step - | Step + | Copy line | Paste line | New pattern | Undo
--   buttons right of the pads: upper = previous track, lower = next track

local function setup(env)
  env.set_mode("edit")
  return function(row, n) return (row == "top" and require("mock").TOP or require("mock").BOTTOM)[n] end
end

return {
  { "pads in edit mode play no notes", function(env)
    local pad = setup(env)
    env.pad(pad("top", 1))
    env.expect(#env.forwarded() == 0, "no notes forwarded")
  end },

  { "note-off writes OFF and moves down by the edit step", function(env)
    local pad = setup(env)
    env.transport.edit_step = 2
    env.pad(pad("top", 1))
    env.expect(env.line(1).note_columns[1].note_value == 120, "note-off on line 1")
    env.expect(env.song.selected_line_index == 3, "moved 2 lines (edit step)")
  end },

  { "delete clears the note column and moves down", function(env)
    local pad = setup(env)
    env.line(1).note_columns[1].note_value = 48
    env.pad(pad("top", 2))
    env.expect(env.line(1).note_columns[1].note_value == 121, "note cleared")
    env.expect(env.song.selected_line_index == 2, "moved down")
  end },

  { "insert line shifts the track down, delete line shifts up", function(env)
    local pad = setup(env)
    env.line(3).note_columns[1].note_value = 60
    env.line(4).note_columns[1].note_value = 61
    env.song.selected_line_index = 3
    env.pad(pad("top", 3))
    env.expect(env.line(3).note_columns[1].note_value == 121, "line 3 empty after insert")
    env.expect(env.line(4).note_columns[1].note_value == 60 and env.line(5).note_columns[1].note_value == 61,
      "lines moved down")
    env.pad(pad("top", 4))
    env.expect(env.line(3).note_columns[1].note_value == 60 and env.line(4).note_columns[1].note_value == 61,
      "lines moved back up")
  end },

  { "transpose -1 / +1, note-off and empty stay", function(env)
    local pad = setup(env)
    env.line(1).note_columns[1].note_value = 48
    env.pad(pad("top", 6))
    env.expect(env.line(1).note_columns[1].note_value == 49, "+1")
    env.pad(pad("top", 5)); env.pad(pad("top", 5))
    env.expect(env.line(1).note_columns[1].note_value == 47, "-1 twice")
    env.line(2).note_columns[1].note_value = 120
    env.song.selected_line_index = 2
    env.pad(pad("top", 6))
    env.expect(env.line(2).note_columns[1].note_value == 120, "note-off is not transposed")
  end },

  { "buttons right of the pads: upper = previous, lower = next track; stop at the ends", function(env)
    setup(env)
    env.cc(108, 127); env.cc(108, 0)
    env.expect(env.song.selected_track_index == 2, "lower = next track")
    for _ = 1, 3 do env.cc(108, 127); env.cc(108, 0) end
    env.expect(env.song.selected_track_index == 3, "stops at the last track (master)")
    for _ = 1, 4 do env.cc(107, 127); env.cc(107, 0) end
    env.expect(env.song.selected_track_index == 1, "upper = previous, stops at the first")
    env.expect(env.prefs.pad_base.value == 36, "no octave change in edit mode")
  end },

  { "clone pattern: a real copy at the next position, cursor goes there", function(env)
    local pad = setup(env)
    env.line(5).note_columns[1].note_value = 48
    env.song.selected_line_index = 5
    env.pad(pad("top", 7))
    local seq = env.song.sequencer.pattern_sequence
    env.expect(#seq == 5, "one position more")
    env.expect(env.song.selected_sequence_index == 2, "moved to the clone")
    env.expect(seq[2] ~= seq[1], "the clone is a new pattern, not an alias")
    env.expect(env.line(5).note_columns[1].note_value == 48, "content copied")
    env.expect(env.song.selected_line_index == 5, "cursor line kept")
    env.line(5).note_columns[1].note_value = 50
    env.expect(env.line(5, nil, 1).note_columns[1].note_value == 48, "editing the clone leaves the original")
  end },

  { "new pattern: empty, same length, after the current, cursor goes there", function(env)
    local pad = setup(env)
    env.song.selected_sequence_index = 2   -- pattern 2 has 16 lines
    env.pad(pad("bottom", 7))
    local seq = env.song.sequencer.pattern_sequence
    env.expect(#seq == 5 and env.song.selected_sequence_index == 3, "inserted at position 3, selected")
    local pattern = env.patterns[seq[3]]
    env.expect(pattern.number_of_lines == 16, "same length as the current pattern (16)")
    env.expect(env.line(1).note_columns[1].note_value == 121, "empty")
  end },

  { "clone / new pads are yellow", function(env, mock)
    local pad = setup(env)
    env.tick()
    env.expect(env.led(pad("top", 7)) == mock.COLOUR.yellow and env.led(pad("bottom", 7)) == mock.COLOUR.yellow,
      "both yellow")
  end },

  { "redo / undo", function(env)
    local pad = setup(env)
    env.pad(pad("top", 8)); env.pad(pad("bottom", 8)); env.pad(pad("bottom", 8))
    env.expect(env.song.redo_count == 1 and env.song.undo_count == 2, "1 redo, 2 undo")
  end },

  { "record pad toggles edit mode and blinks red while on", function(env, mock)
    local pad = setup(env)
    env.pad(pad("bottom", 1))
    env.expect(env.transport.edit_mode, "edit mode on")
    env.tick()
    env.expect(env.led(pad("bottom", 1)) == mock.COLOUR.red + mock.COLOUR.blink, "record pad blinks red")
    env.pad(pad("bottom", 1))
    env.tick()
    env.expect(env.led(pad("bottom", 1)) == mock.COLOUR.white, "record pad white when off")
  end },

  { "play line plays the cursor line and moves down; refused while playing", function(env)
    local pad = setup(env)
    env.song.selected_line_index = 5
    env.pad(pad("bottom", 2))
    env.expect(env.song.triggered_line == 5 and env.song.selected_line_index == 6, "line 5 played, cursor on 6")
    env.transport.playing = true
    env.pad(pad("bottom", 2))
    env.expect(env.status():find("stop playback", 1, true), "refused while playing")
  end },

  { "edit step - / + clamped at 0", function(env)
    local pad = setup(env)
    env.pad(pad("bottom", 4))
    env.expect(env.transport.edit_step == 2, "step +")
    env.pad(pad("bottom", 3)); env.pad(pad("bottom", 3)); env.pad(pad("bottom", 3))
    env.expect(env.transport.edit_step == 0, "clamped at 0")
  end },

  { "copy / paste line: snapshot, all columns, paste moves by the edit step", function(env)
    local pad = setup(env)
    env.pad(pad("bottom", 6))
    env.expect(env.status():find("nothing copied", 1, true), "paste before copy: message")
    local src = env.line(1)
    src.note_columns[1].note_value = 48
    src.note_columns[1].volume_value = 0x40
    src.note_columns[2].note_value = 55
    src.effect_columns[1].number_string = "0B"
    src.effect_columns[1].amount_value = 1
    env.pad(pad("bottom", 5))
    src.note_columns[1].volume_value = 0x10   -- changed after copying
    env.transport.edit_step = 2
    env.song.selected_line_index = 5
    env.pad(pad("bottom", 6))
    local dst = env.line(5)
    env.expect(dst.note_columns[1].note_value == 48 and dst.note_columns[1].volume_value == 0x40,
      "note + volume pasted from the snapshot")
    env.expect(dst.note_columns[2].note_value == 55, "second note column pasted")
    env.expect(dst.effect_columns[1].number_string == "0B" and dst.effect_columns[1].amount_value == 1,
      "effect column pasted")
    env.expect(env.song.selected_line_index == 7, "moved by the edit step")
  end },

  { "a held edit pad lights white", function(env, mock)
    local pad = setup(env)
    env.tick()
    env.pad_down(pad("top", 3))
    env.tick()
    env.expect(env.led(pad("top", 3)) == mock.COLOUR.white, "white while held")
    env.pad_up(pad("top", 3))
    env.tick()
    env.expect(env.led(pad("top", 3)) == mock.COLOUR.green, "back to green (insert line)")
  end },
}
