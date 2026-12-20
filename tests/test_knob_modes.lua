-- Knob mode presses (CC 85 pan, 86 device, 87 sends on ch 16): they only change the
-- knob mode. The view is never changed.

local PAN, DEVICE, SENDS = 85, 86, 87

local function press(env, cc) env.cc(cc, 127, 16) end

return {
  { "Pan, Device and Sends never change the view", function(env)
    for _, frame in ipairs({ 1, 2, 3, 5, 7, 8, 9 }) do
      for _, cc in ipairs({ PAN, DEVICE, SENDS }) do
        env.frame = frame
        press(env, cc)
        env.expect(env.frame == frame, ("cc %d in frame %d: the view changed to %d"):format(cc, frame, env.frame))
      end
    end
  end },

  { "the knob mode changes and is shown in the status", function(env)
    press(env, PAN)
    env.expect(env.status():find("Knobs: Pan", 1, true), "status: knobs: pan")
    press(env, SENDS)
    env.expect(env.status():find("Knobs: Sends", 1, true), "status: knobs: sends")
    press(env, DEVICE)
    env.expect(env.status():find("Knobs: Device", 1, true), "status: knobs: device")
  end },

  { "edit mode: the knob mode changes, the view stays", function(env)
    env.set_mode("edit")
    env.expect(env.frame == 1, "edit mode in the Pattern Editor")
    press(env, PAN)
    env.expect(env.frame == 1, "Pan in edit mode: stays in the Pattern Editor")
    env.expect(env.status():find("Knobs: Edit (then Pan)", 1, true), "edit mode keeps the knobs; Pan comes after: " .. env.status())
  end },

  { "pattern mode: the view stays too", function(env)
    env.set_mode("pattern")
    local frame = env.frame
    press(env, SENDS)
    env.expect(env.frame == frame, "Sends in pattern mode: no view change")
  end },

  { "in a Sampler tab with the macros off, the knobs are the knob mode (Pan)", function(env)
    env.frame = 5
    press(env, PAN)
    local macro = env.song.selected_instrument.macros[1]
    local pan = env.tracks[1].postfx_panning
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "macro untouched")
    env.expect(pan.value == 1, "track 1 panned right")
  end },

  -- nothing selected in the DSP chain: take the first effect ------------------------

  { "Device mode with nothing selected takes the first effect (not the Mixer device)", function(env)
    local function param(name) return { name = name, value = 0.5, value_min = 0, value_max = 1 } end
    local devices = {
      { display_name = "Mixer", device_path = "x/Mixer", is_active = true, parameters = { param("Volume") } },
      { display_name = "Filter", device_path = "x/Filter", is_active = true, parameters = { param("Cutoff") } },
      { display_name = "Delay", device_path = "x/Delay", is_active = true, parameters = { param("Time") } },
    }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 0
    env.cc(DEVICE, 127, 16)
    env.expect(env.song.selected_track_device_index == 2, "pressing Device selects device 2")
    env.song.selected_track_device_index = 0
    env.knob(1, 64); env.knob(1, 127)
    env.expect(env.song.selected_track_device_index == 2, "a knob twist selects it too")
    env.expect(devices[2].parameters[1].value == 1, "and the knob works at once: " .. devices[2].parameters[1].value)
    env.expect(devices[1].parameters[1].value == 0.5, "the Mixer device is untouched")
  end },

  { "Device mode with only the Mixer device uses it", function(env)
    local devices = { { display_name = "Mixer", device_path = "x/Mixer", is_active = true,
      parameters = { { name = "Volume", value = 0.5, value_min = 0, value_max = 1 } } } }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 0
    env.cc(DEVICE, 127, 16)
    env.expect(env.song.selected_track_device_index == 1, "device 1 (the Mixer device)")
  end },

  { "a track without devices: no error, the knobs do nothing", function(env)
    env.tracks[1].devices = {}
    env.song.selected_track_device_index = 0
    env.cc(DEVICE, 127, 16)
    env.knob(1, 64); env.knob(1, 127)
    env.expect(env.song.selected_track_device_index == 0, "nothing to select")
  end },

  { "a device that is already selected stays selected", function(env)
    local function param(name) return { name = name, value = 0.5, value_min = 0, value_max = 1 } end
    env.tracks[1].devices = {
      { display_name = "Mixer", device_path = "x/Mixer", is_active = true, parameters = { param("Volume") } },
      { display_name = "Filter", device_path = "x/Filter", is_active = true, parameters = { param("Cutoff") } },
      { display_name = "Delay", device_path = "x/Delay", is_active = true, parameters = { param("Time") } },
    }
    env.song.selected_track_device_index = 3
    env.cc(DEVICE, 127, 16)
    env.expect(env.song.selected_track_device_index == 3, "device 3 kept")
  end },

  { "there is no Volume knob mode: CC 83 does nothing, the faders are the volume", function(env)
    press(env, PAN)
    env.cc(83, 127, 16)
    env.expect(env.status():find("Knobs: Pan", 1, true), "knob mode unchanged: " .. env.status())
    env.knob(1, 64); env.knob(1, 127)
    env.expect(env.tracks[1].postfx_panning.value == 1, "the knobs still pan")
  end },
}
