-- Knobs = instrument macros while the instrument editor (Sampler tab) shows

local SAMPLER = 5   -- Waveform; frames 3-7 are the instrument editor

return {
  { "in the Sampler the knobs set the macros, status shows the name", function(env)
    env.frame = SAMPLER
    local macros = env.song.selected_instrument.macros
    env.knob(1, 64)    -- 0.5 = current value: picked up at once
    env.knob(1, 127)
    env.expect(macros[1].value == 1, "macro 1 = 1.0, got " .. macros[1].value)
    env.expect(env.status():find("click from: 100.0", 1, true), "status: name and value")
    env.knob(8, 64); env.knob(8, 0)
    env.expect(macros[8].value == 0, "knob 8 = macro 8 (LP freq)")
    env.expect(env.song.selected_instrument.macros_visible, "macro row shown")
  end },

  { "macros use pick-up like the other knobs", function(env)
    env.frame = SAMPLER
    local macro = env.song.selected_instrument.macros[2]
    env.knob(2, 0)     -- far from 0.5
    env.expect(macro.value == 0.5, "no jump on the first touch")
    for v = 0, 127, 8 do env.knob(2, v) end
    env.expect(macro.value ~= 0.5, "passed the value: follows")
  end },

  { "all instrument editor tabs (frames 3-7), not the other views", function(env)
    local macro = env.song.selected_instrument.macros[3]
    for _, frame in ipairs({ 3, 4, 6, 7 }) do
      env.frame = frame
      macro.value = 0.5
      env.knob(3, 64); env.knob(3, 127)
      env.expect(macro.value == 1, "frame " .. frame .. ": macro set")
    end
    macro.value = 0.5
    env.frame = 2   -- Mixer
    env.knob(3, 64); env.knob(3, 127)
    env.expect(macro.value == 0.5, "Mixer: knobs are not the macros")
  end },

  { "the macros follow the selected instrument", function(env)
    env.frame = SAMPLER
    env.song.selected_instrument_index = 2
    env.knob(1, 64); env.knob(1, 127)
    env.expect(env.song.instruments[2].macros[1].value == 1, "instrument 2's macro")
    env.expect(env.song.instruments[1].macros[1].value == 0.5, "instrument 1 untouched")
  end },

  { "macros win over edit mode while the Sampler shows", function(env)
    env.set_mode("edit")
    env.frame = SAMPLER
    env.knob(3, 64); env.knob(3, 127)
    env.expect(env.song.selected_instrument.macros[3].value == 1, "macro set")
    env.expect(env.line(1).note_columns[1].volume_value == 255, "pattern untouched")
  end },
}
