-- Knob mode presses (CC 85 pan, 86 device, 87 sends on ch 16) and the view

local PAN, DEVICE, SENDS = 85, 86, 87

local function press(env, cc) env.cc(cc, 127, 16) end

return {
  { "Pan and Sends switch to the Mixer", function(env)
    env.frame = 5
    press(env, PAN)
    env.expect(env.frame == 2, "Pan: Mixer, got frame " .. env.frame)
    env.expect(env.status():find("knobs: pan", 1, true), "status: knobs: pan")
    env.frame = 1
    press(env, SENDS)
    env.expect(env.frame == 2, "Sends: Mixer")
  end },

  { "pressing Pan again also goes to the Mixer", function(env)
    press(env, PAN)
    env.frame = 1
    press(env, PAN)
    env.expect(env.frame == 2, "same mode pressed again: Mixer")
  end },

  { "Device: from the instrument editor to the Pattern Editor, otherwise stays", function(env)
    env.frame = 5
    press(env, DEVICE)
    env.expect(env.frame == 1, "from the Sampler: Pattern Editor")
    env.frame = 2
    press(env, DEVICE)
    env.expect(env.frame == 2, "from the Mixer: stays")
  end },

  { "edit mode: no view switch", function(env)
    env.set_mode("edit")
    env.expect(env.frame == 1, "edit mode in the Pattern Editor")
    press(env, PAN)
    env.expect(env.frame == 1, "Pan in edit mode: stays in the Pattern Editor")
    env.expect(env.status():find("knobs: pan", 1, true), "knob mode still changed")
  end },

  { "pattern mode switches like instrument mode", function(env)
    env.set_mode("pattern")
    press(env, SENDS)
    env.expect(env.frame == 2, "Sends in pattern mode: Mixer")
  end },

  { "after Pan from the Sampler the knobs control panning, not the macros", function(env)
    env.frame = 5
    press(env, PAN)
    local macro = env.song.selected_instrument.macros[1]
    local pan = env.tracks[1].postfx_panning
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "macro untouched")
    env.expect(pan.value == 1, "track 1 panned right")
  end },
}
