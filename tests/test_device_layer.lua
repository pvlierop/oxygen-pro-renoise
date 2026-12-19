-- Back layer: device pads (select, double tap = bypass, hold + tap = swap)
-- and Back + encoder turn = presets of the selected device

local function device(name, presets)
  return {
    display_name = name, device_path = "Audio/Effects/Native/" .. name,
    is_active = true, parameters = {}, presets = presets or {}, active_preset = 0,
  }
end

-- track 1 chain: Mixer, Filter, Delay, Reverb
local function setup(env)
  local devices = { device("Mixer"), device("Filter"), device("Delay"), device("Reverb") }
  env.tracks[1].devices = devices
  env.song.selected_track_device_index = 1
  env.cc(104, 127)   -- Back held
  return devices
end

local function names(env)
  local list = {}
  for i, d in ipairs(env.tracks[1].devices) do list[i] = d.display_name end
  return table.concat(list, ",")
end

return {
  { "tap selects a device", function(env, mock)
    setup(env)
    env.pad(mock.TOP[3])
    env.expect(env.song.selected_track_device_index == 3, "device 3 selected")
  end },

  { "double tap bypasses and un-bypasses; the pad turns red", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2]); env.pad(mock.TOP[2])
    env.expect(devices[2].is_active == false, "bypassed")
    env.expect(env.status():find("bypassed", 1, true), "status says bypassed")
    env.tick()
    env.pad(mock.TOP[3])   -- select another so the colour shows unselected
    env.tick()
    env.expect(env.led(mock.TOP[2]) == mock.COLOUR.red, "bypassed device red")
    env.fire_timers()
    env.pad(mock.TOP[2]); env.pad(mock.TOP[2])
    env.expect(devices[2].is_active == true, "second double tap: on again")
  end },

  { "a slow second tap only selects again", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2]); env.fire_timers(); env.pad(mock.TOP[2])
    env.expect(devices[2].is_active == true, "not bypassed")
  end },

  { "taps on different pads never bypass", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2]); env.pad(mock.TOP[3]); env.pad(mock.TOP[2])
    env.expect(devices[2].is_active and devices[3].is_active, "nothing bypassed")
  end },

  { "hold one pad and tap another: the two devices swap places, the others stay", function(env, mock)
    setup(env)
    env.pad_down(mock.TOP[2])        -- hold Filter
    env.pad(mock.TOP[4])             -- tap Reverb
    env.pad_up(mock.TOP[2])
    env.expect(names(env) == "Mixer,Reverb,Delay,Filter", "swapped: " .. names(env))
    env.expect(env.song.selected_track_device_index == 4, "the held device keeps the selection (now at 4)")
    env.expect(env.status():find("swapped Filter and Reverb", 1, true), "status")
    env.fire_timers()
    env.pad_down(mock.TOP[4])
    env.pad(mock.TOP[2])             -- and swap back
    env.pad_up(mock.TOP[4])
    env.expect(names(env) == "Mixer,Filter,Delay,Reverb", "swapped back: " .. names(env))
  end },

  { "neighbouring devices swap too", function(env, mock)
    setup(env)
    env.pad_down(mock.TOP[3]); env.pad(mock.TOP[2]); env.pad_up(mock.TOP[3])
    env.expect(names(env) == "Mixer,Delay,Filter,Reverb", "swapped: " .. names(env))
  end },

  { "the Mixer device stays first, nothing swaps beyond the last device", function(env, mock)
    setup(env)
    env.pad_down(mock.TOP[1]); env.pad(mock.TOP[3]); env.pad_up(mock.TOP[1])
    env.expect(names(env) == "Mixer,Filter,Delay,Reverb", "Mixer device not swapped")
    env.fire_timers()
    env.pad_down(mock.TOP[3]); env.pad(mock.TOP[1]); env.pad_up(mock.TOP[3])
    env.expect(names(env) == "Mixer,Filter,Delay,Reverb", "nothing swapped into position 1")
    env.fire_timers()
    env.pad_down(mock.TOP[2]); env.pad(mock.TOP[6]); env.pad_up(mock.TOP[2])
    env.expect(names(env) == "Mixer,Filter,Delay,Reverb", "not beyond the last device")
    env.expect(env.status():find("can't swap", 1, true), "status explains")
  end },

  { "tap to select, then hold the same pad and tap another: a swap, no bypass", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2])                 -- select Filter
    env.pad_down(mock.TOP[2])            -- press it again at once, and hold
    env.pad(mock.TOP[4])                 -- tap the target
    env.pad_up(mock.TOP[2])
    env.expect(names(env) == "Mixer,Reverb,Delay,Filter", "swapped: " .. names(env))
    env.expect(devices[2].is_active, "Filter not bypassed")
    env.expect(devices[1].is_active and devices[3].is_active and devices[4].is_active, "nothing bypassed")
  end },

  { "a long second press is no bypass", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2])
    env.pad_down(mock.TOP[2])
    env.fire_timers()                    -- held longer than the double tap time
    env.pad_up(mock.TOP[2])
    env.expect(devices[2].is_active, "not bypassed")
  end },

  { "the bypass happens on the release of the second press", function(env, mock)
    local devices = setup(env)
    env.pad(mock.TOP[2])
    env.pad_down(mock.TOP[2])
    env.expect(devices[2].is_active, "still on while the second press is held")
    env.pad_up(mock.TOP[2])
    env.expect(not devices[2].is_active, "bypassed on release")
  end },

  { "a swap is not a double tap", function(env, mock)
    local devices = setup(env)
    env.pad_down(mock.TOP[2]); env.pad(mock.TOP[3]); env.pad_up(mock.TOP[2])
    env.pad(mock.TOP[3])
    env.expect(devices[1].is_active and devices[2].is_active and devices[3].is_active
      and devices[4].is_active, "nothing bypassed by the swap")
  end },

  { "Back + turn steps through the presets, stops at the ends", function(env, mock)
    local devices = setup(env)
    devices[2].presets = { "Warm", "Bright", "Dark" }
    env.pad(mock.TOP[2])
    env.turn(1)
    env.expect(devices[2].active_preset == 1 and env.status():find("preset 1/3  Warm", 1, true),
      "first turn: preset 1")
    env.turn(2)
    env.expect(devices[2].active_preset == 3, "preset 3")
    env.turn(1)
    env.expect(devices[2].active_preset == 3 and env.status():find("last preset", 1, true), "stops at the last")
    env.turn(-2)
    env.expect(devices[2].active_preset == 1, "back to preset 1")
    env.turn(-1)
    env.expect(devices[2].active_preset == 1 and env.status():find("first preset", 1, true), "stops at the first")
  end },

  { "presets: with nothing selected the first effect is taken; devices without presets say so", function(env, mock)
    setup(env)
    env.song.selected_track_device_index = 0
    env.turn(1)
    env.expect(env.song.selected_track_device_index == 2, "the first effect (device 2) was selected")
    env.pad(mock.TOP[3])
    env.turn(1)
    env.expect(env.status():find("no presets", 1, true), "no presets")
  end },

  { "the bottom row is dark while the knobs are the macros", function(env, mock)
    local C = mock.COLOUR
    local params = {}
    for i = 1, 20 do params[i] = { name = "p" .. i, value = 0, value_min = 0, value_max = 1 } end
    local devices = setup(env)
    for _, d in ipairs(devices) do d.parameters = params end
    env.song.selected_track_device_index = 2

    env.tick()
    env.pad(mock.BOTTOM[2])
    env.expect(env.status():find("parameters 9-16", 1, true), "Device mode: page 2 selected")
    env.pad(mock.BOTTOM[1])
    env.cc(104, 0)
    env.frame = 5                          -- a Sampler tab, macros on: the knobs are macros
    env.cc(0, 127)
    env.cc(104, 127)
    env.tick()
    for n = 1, 8 do env.expect(env.led(mock.BOTTOM[n]) == C.off, "pad " .. n .. " dark") end
    env.pad(mock.BOTTOM[2])
    env.expect(env.status():find("follows the knob mode", 1, true), "status explains")
    env.expect(not env.status():find("parameters 9-16", 1, true), "page not changed")
  end },

  { "the Back layer works in the Sampler tabs too: top row, bottom row pages", function(env, mock)
    local C = mock.COLOUR
    local params = {}
    for i = 1, 20 do params[i] = { name = "p" .. i, value = 0, value_min = 0, value_max = 1 } end
    local devices = setup(env)
    for _, d in ipairs(devices) do d.parameters = params end
    env.song.selected_track_device_index = 1
    env.frame = 5                          -- a Sampler tab: macros on by themselves
    env.tick()
    env.cc(0, 127)                         -- toggle them off
    env.cc(104, 127)
    env.tick()
    env.expect(env.led(mock.TOP[1]) ~= C.off, "top pad 1 lit")
    env.expect(env.led(mock.BOTTOM[1]) ~= C.off, "bottom row lit in Device mode")
    env.pad(mock.TOP[3])
    env.expect(env.song.selected_track_device_index == 3, "device 3 selected")
    env.pad(mock.BOTTOM[2])
    env.expect(env.status():find("parameters 9-16", 1, true), "page 2")
  end },

  { "the top row works in every knob mode (also edit mode)", function(env, mock)
    local devices = setup(env)
    env.cc(85, 127, 16)                    -- Pan
    env.pad(mock.TOP[3])
    env.expect(env.song.selected_track_device_index == 3, "Pan mode: select")
    env.fire_timers()
    env.pad(mock.TOP[3]); env.pad(mock.TOP[3])
    env.expect(not devices[3].is_active, "Pan mode: bypass")
    env.cc(104, 0)
    env.set_mode("edit")
    env.cc(104, 127)
    env.pad(mock.TOP[2])
    env.expect(env.song.selected_track_device_index == 2, "edit mode: select")
    devices[2].presets = { "A", "B" }
    env.turn(1)
    env.expect(devices[2].active_preset == 1, "edit mode: Back + turn presets")
  end },

  { "Back + turn changes no view", function(env, mock)
    setup(env)
    env.frame = 1
    env.turn(2)
    env.cc(104, 0)
    env.expect(env.frame == 1, "view unchanged")
  end },
}
