-- Edit mode, Back + bottom row: the column setup of the selected track
--   1-4 volume / panning / delay / local FX column on or off (green = visible)
--   5 / 6 fewer / more note columns (orange)   7 / 8 fewer / more effect columns (rose)

local function setup(env)
  env.set_mode("edit")
  env.cc(104, 127)         -- Back held
  env.tick()
end

return {
  { "the row shows the columns: green = visible, white = hidden", function(env, mock)
    local C = mock.COLOUR
    local track = env.tracks[1]
    track.volume_column_visible = true
    setup(env)
    env.expect(env.led(mock.BOTTOM[1]) == C.green, "volume column visible: green")
    env.expect(env.led(mock.BOTTOM[2]) == C.white, "panning column hidden: white")
    env.expect(env.led(mock.BOTTOM[3]) == C.white and env.led(mock.BOTTOM[4]) == C.white, "delay and local FX hidden: white")
    env.expect(env.led(mock.BOTTOM[5]) == C.orange and env.led(mock.BOTTOM[6]) == C.orange,
      "2 note columns: fewer and more both possible")
    env.expect(env.led(mock.BOTTOM[7]) == C.rose and env.led(mock.BOTTOM[8]) == C.rose,
      "1 effect column: fewer and more both possible")
  end },

  { "pads 1-4 show and hide the sub columns", function(env, mock)
    local C = mock.COLOUR
    local track = env.tracks[1]
    setup(env)
    local keys = { "volume_column_visible", "panning_column_visible", "delay_column_visible",
      "sample_effects_column_visible" }
    local names = { "volume column", "panning column", "delay column", "local FX column" }
    for n = 1, 4 do
      env.pad(mock.BOTTOM[n])
      env.expect(track[keys[n]] == true, names[n] .. " shown")
      env.expect(env.status():find(names[n] .. ": shown", 1, true), "status: " .. names[n] .. " shown")
      env.tick()
      env.expect(env.led(mock.BOTTOM[n]) == C.green, names[n] .. ": pad green")
      env.pad(mock.BOTTOM[n])
      env.expect(track[keys[n]] == false, names[n] .. " hidden again")
      env.tick()
      env.expect(env.led(mock.BOTTOM[n]) == C.white, names[n] .. ": pad white")
    end
  end },

  { "pads 5 / 6 change the number of note columns, within the limits", function(env, mock)
    local C = mock.COLOUR
    local track = env.tracks[1]
    setup(env)
    env.pad(mock.BOTTOM[5])
    env.expect(track.visible_note_columns == 1 and env.status():find("note columns: 1", 1, true), "fewer: 1")
    env.tick()
    env.expect(env.led(mock.BOTTOM[5]) == C.white, "at the minimum the pad is white")
    env.pad(mock.BOTTOM[5])
    env.expect(track.visible_note_columns == 1 and env.status():find("the fewest", 1, true), "not below 1")
    for _ = 1, 20 do env.pad(mock.BOTTOM[6]) end
    env.expect(track.visible_note_columns == 12, "not above 12")
    env.expect(env.status():find("the most", 1, true), "status: the most")
    env.tick()
    env.expect(env.led(mock.BOTTOM[6]) == C.white and env.led(mock.BOTTOM[5]) == C.orange, "at the maximum: pad 6 white")
  end },

  { "pads 7 / 8 change the number of effect columns, within the limits", function(env, mock)
    local C = mock.COLOUR
    local track = env.tracks[1]
    setup(env)
    env.pad(mock.BOTTOM[7])
    env.expect(track.visible_effect_columns == 0 and env.status():find("effect columns: 0", 1, true), "fewer: 0")
    env.tick()
    env.expect(env.led(mock.BOTTOM[7]) == C.white, "at the minimum the pad is white")
    for _ = 1, 12 do env.pad(mock.BOTTOM[8]) end
    env.expect(track.visible_effect_columns == 8, "not above 8")
    env.tick()
    env.expect(env.led(mock.BOTTOM[8]) == C.white, "at the maximum: pad 8 white")
  end },

  { "a track without note columns says so; the master keeps one effect column", function(env, mock)
    local master = env.tracks[3]
    env.song.selected_track_index = 3
    setup(env)
    env.pad(mock.BOTTOM[6])
    env.expect(env.status():find("no note columns", 1, true), "master: no note columns")
    env.expect(master.visible_note_columns == 0, "unchanged")
    env.pad(mock.BOTTOM[7])
    env.expect(master.visible_effect_columns == 1, "the master keeps at least one effect column")
  end },

  { "the row works on the selected track only", function(env, mock)
    env.song.selected_track_index = 2
    setup(env)
    env.pad(mock.BOTTOM[1])
    env.expect(env.tracks[2].volume_column_visible == true, "track 2")
    env.expect(env.tracks[1].volume_column_visible == false, "track 1 untouched")
  end },

  { "outside edit mode the row is not the column setup", function(env, mock)
    env.cc(104, 127)
    env.pad(mock.BOTTOM[1])
    env.expect(env.tracks[1].volume_column_visible == false, "instrument mode: volume column untouched")
  end },

  { "edit mode: the top row and Back + turn (presets) still work", function(env, mock)
    local devices = { { display_name = "Filter", device_path = "x/Filter", is_active = true,
      parameters = {}, presets = { "A", "B" }, active_preset = 0 } }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 1
    setup(env)
    env.pad(mock.TOP[1])
    env.expect(env.song.selected_track_device_index == 1, "top row: select")
    env.turn(1)
    env.expect(devices[1].active_preset == 1, "Back + turn: preset")
  end },
}
