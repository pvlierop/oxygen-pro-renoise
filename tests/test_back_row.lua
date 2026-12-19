-- Bottom row of the Back layer: follows the knob mode, in the mode colour
--   Device: parameter pages (blue)   Pan: pan bar from the centre (cyan)
--   Sends: send amount of the selected track as a level bar (magenta)

local DEVICE, PAN, SENDS = 86, 85, 87

local function send_device(amount)
  return {
    display_name = "Send", device_path = "Audio/Effects/Native/#Send", is_active = true,
    parameters = { { name = "Amount", value = amount or 0, value_min = 0, value_max = 1 } },
    presets = {}, active_preset = 0,
  }
end

local function near(a, b) return math.abs(a - b) < 1e-6 end

local function back(env) env.cc(104, 127) end

return {
  { "the row has the colour of the knob mode: Device blue, Pan cyan, Sends magenta", function(env, mock)
    local C = mock.COLOUR
    local params = {}
    for i = 1, 20 do params[i] = { name = "p" .. i, value = 0, value_min = 0, value_max = 1 } end
    env.tracks[1].devices = { { display_name = "Mixer", device_path = "x/TrackVolPan", is_active = true,
      parameters = params, presets = {}, active_preset = 0 }, send_device(0.5) }
    env.song.selected_track_device_index = 1
    back(env)
    env.tick()
    env.expect(env.led(mock.BOTTOM[1]) == C.blue, "Device: current page blue")
    env.cc(PAN, 127, 16); env.tick()
    env.expect(env.led(mock.BOTTOM[4]) == C.cyan, "Pan: selected position cyan")
    env.cc(SENDS, 127, 16); env.tick()
    env.expect(env.led(mock.BOTTOM[4]) == C.magenta, "Sends: the level bar in magenta")
    -- the same colours as the Shift layer pads
    env.cc(105, 127, 13); env.cc(104, 0); env.tick()
    env.expect(env.led(36, 3) == C.cyan and env.led(37, 3) == C.blue and env.led(38, 3) == C.magenta + C.blink,
      "Shift layer: Pan cyan, Device blue, Sends magenta (blinking = the active mode)")
  end },

  { "Pan row: 7 positions, centre on pad 4, tapping a pad sets that position", function(env, mock)
    local C = mock.COLOUR
    local pan = env.tracks[1].postfx_panning
    env.cc(PAN, 127, 16)
    back(env); env.tick()
    env.expect(env.led(mock.BOTTOM[8]) == C.off, "pad 8 dark")
    env.pad(mock.BOTTOM[1])
    env.expect(near(pan.value, 0) and env.status():find("left 100%", 1, true), "pad 1: hard left")
    env.pad(mock.BOTTOM[2]); env.expect(near(pan.value, 1/6), "pad 2: left 67%")
    env.pad(mock.BOTTOM[3]); env.expect(near(pan.value, 1/3), "pad 3: left 33%")
    env.pad(mock.BOTTOM[4]); env.expect(near(pan.value, 0.5), "pad 4: centre")
    env.pad(mock.BOTTOM[5]); env.expect(near(pan.value, 2/3), "pad 5: right 33%")
    env.pad(mock.BOTTOM[7]); env.expect(near(pan.value, 1), "pad 7: hard right")
    env.pad(mock.BOTTOM[8])
    env.expect(near(pan.value, 1), "pad 8 does nothing")
  end },

  { "Pan row: a bar from the centre to the left or to the right", function(env, mock)
    local C = mock.COLOUR
    local pan = env.tracks[1].postfx_panning
    env.cc(PAN, 127, 16)
    back(env)
    local function lit()
      env.tick()
      local list = {}
      for n = 1, 7 do if env.led(mock.BOTTOM[n]) == C.cyan then list[#list + 1] = n end end
      return table.concat(list, ",")
    end
    env.expect(lit() == "4", "centred: only the centre pad")
    env.pad(mock.BOTTOM[5]); env.expect(lit() == "4,5", "right 33%: pads 4-5")
    env.pad(mock.BOTTOM[7]); env.expect(lit() == "4,5,6,7", "hard right: pads 4-7")
    env.pad(mock.BOTTOM[3]); env.expect(lit() == "3,4", "left 33%: pads 3-4")
    env.pad(mock.BOTTOM[1]); env.expect(lit() == "1,2,3,4", "hard left: pads 1-4")
    for n = 1, 7 do
      if env.led(mock.BOTTOM[n]) ~= C.cyan then
        env.expect(env.led(mock.BOTTOM[n]) == C.white, "pad " .. n .. " not lit: white")
      end
    end
    pan.value = 0.75      -- right 50% set with the knob: pad 5 (33%) reached, pad 6 (67%) not
    env.expect(lit() == "4,5", "right 50%: pads 4-5")
    pan.value = 0.3       -- left 40%
    env.expect(lit() == "3,4", "left 40%: pads 3-4")
    pan.value = 0.52      -- a hair off centre: only the centre pad
    env.expect(lit() == "4", "almost centred: only pad 4")
  end },

  { "Pan row works on the selected track only", function(env, mock)
    env.cc(PAN, 127, 16)
    env.song.selected_track_index = 2
    back(env)
    env.pad(mock.BOTTOM[1])
    env.expect(near(env.tracks[2].postfx_panning.value, 0), "track 2 panned left")
    env.expect(near(env.tracks[1].postfx_panning.value, 0.5), "track 1 untouched")
  end },

  { "Sends row: pad 1 = 0%, pad 8 = 100%, 7 equal steps; tapping again changes nothing", function(env, mock)
    local send = send_device(0.9)
    env.tracks[1].devices = { { display_name = "Mixer", device_path = "x/TrackVolPan", is_active = true,
      parameters = {}, presets = {}, active_preset = 0 }, send }
    local amount = send.parameters[1]
    env.cc(SENDS, 127, 16)
    back(env)
    env.pad(mock.BOTTOM[1]); env.expect(near(amount.value, 0), "pad 1: 0% (send off)")
    env.expect(env.status():find("0.0%", 1, true), "status shows the level")
    env.pad(mock.BOTTOM[2]); env.expect(near(amount.value, 1 / 7), "pad 2: 14.3%")
    env.pad(mock.BOTTOM[4]); env.expect(near(amount.value, 3 / 7), "pad 4: 42.9%")
    env.expect(env.status():find("42.9%", 1, true), "status: 42.9%")
    env.pad(mock.BOTTOM[5]); env.expect(near(amount.value, 4 / 7), "pad 5: 57.1%")
    env.pad(mock.BOTTOM[8]); env.expect(near(amount.value, 1.0), "pad 8: 100%")
    env.pad(mock.BOTTOM[4]); env.pad(mock.BOTTOM[4]); env.pad(mock.BOTTOM[4])
    env.expect(near(amount.value, 3 / 7), "tapping the same pad again changes nothing")
  end },

  { "Sends row: a level bar, every pad up to the level is lit, 0% shows nothing", function(env, mock)
    local C = mock.COLOUR
    local send = send_device(0.8)
    env.tracks[1].devices = { { display_name = "Mixer", device_path = "x/TrackVolPan", is_active = true,
      parameters = {}, presets = {}, active_preset = 0 }, send }
    local amount = send.parameters[1]
    env.cc(SENDS, 127, 16)
    back(env); env.tick()
    local function lit()
      env.tick()
      local list = {}
      for n = 1, 8 do if env.led(mock.BOTTOM[n]) == C.magenta then list[#list + 1] = n end end
      for n = 1, 8 do
        local v = env.led(mock.BOTTOM[n])
        env.expect(v == C.magenta or v == C.white, "pad " .. n .. " is lit or white")
      end
      return table.concat(list, ",")
    end
    env.expect(lit() == "1,2,3,4,5,6", "80%: pads 1-6")
    amount.value = 0.5;  env.expect(lit() == "1,2,3,4", "50%: pads 1-4")
    amount.value = 1.0;  env.expect(lit() == "1,2,3,4,5,6,7,8", "100%: all pads")
    amount.value = 0.1;  env.expect(lit() == "1", "10%: pad 1 only")
    amount.value = 0.02; env.expect(lit() == "1", "2%: pad 1 (there is a send)")
    amount.value = 0.0;  env.expect(lit() == "", "0%: nothing lit (the send is off)")
  end },

  { "Sends row: the bar follows a pad tap and the knob", function(env, mock)
    local C = mock.COLOUR
    local send = send_device(0)
    env.tracks[1].devices = { { display_name = "Mixer", device_path = "x/TrackVolPan", is_active = true,
      parameters = {}, presets = {}, active_preset = 0 }, send }
    env.cc(SENDS, 127, 16)
    back(env)
    env.pad(mock.BOTTOM[6]); env.tick()
    env.expect(env.led(mock.BOTTOM[6]) == C.magenta and env.led(mock.BOTTOM[7]) == C.white, "tap pad 6: bar to 71.4%")
    env.knob(1, 80); env.knob(1, 127)    -- turn the knob of track 1 up through the level (pick-up)
    env.tick()
    env.expect(env.led(mock.BOTTOM[8]) == C.magenta, "knob to 100%: the whole bar lit")
  end },

  { "Sends row: a track without a send device has a dark row and says so", function(env, mock)
    local C = mock.COLOUR
    env.cc(SENDS, 127, 16)
    back(env); env.tick()
    for n = 1, 8 do env.expect(env.led(mock.BOTTOM[n]) == C.off, "pad " .. n .. " dark") end
    env.pad(mock.BOTTOM[3])
    env.expect(env.status():find("no send device", 1, true), "status explains")
  end },

  { "Back + turn in Pan mode pans the selected track, not the device presets", function(env, mock)
    local devices = { { display_name = "Filter", device_path = "x/Filter", is_active = true,
      parameters = {}, presets = { "A", "B" }, active_preset = 0 } }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 1
    local pan = env.tracks[1].postfx_panning
    env.cc(PAN, 127, 16)
    back(env)
    env.turn(1); env.fire_timers()
    env.expect(near(pan.value, 0.52) and env.status():find("pan: right 4%", 1, true), "right: 0.52 (right 4%)")
    env.turn(-1); env.fire_timers()
    env.expect(near(pan.value, 0.5) and env.status():find("centre", 1, true), "back to the centre")
    env.turn(-1); env.fire_timers()
    env.expect(near(pan.value, 0.48) and env.status():find("pan: left 4%", 1, true), "left: 0.48")
    env.expect(devices[1].active_preset == 0, "the device presets were not touched")
    env.expect(env.tracks[2].postfx_panning.value == 0.5, "only the selected track")
  end },

  { "Back + turn in Pan mode stops at the centre when crossing it", function(env, mock)
    local pan = env.tracks[1].postfx_panning
    pan.value = 0.51
    env.cc(PAN, 127, 16)
    back(env)
    env.turn(-1)
    env.expect(near(pan.value, 0.5), "from 0.51 one click left lands on the centre")
    env.fire_timers()
    env.turn(-1)
    env.expect(near(pan.value, 0.48), "the next click goes on")
    pan.value = 0.0
    env.fire_timers()
    env.turn(-1)
    env.expect(near(pan.value, 0), "stops at hard left")
  end },

  { "Back + turn in Pan mode turns faster when you turn fast", function(env, mock)
    local pan = env.tracks[1].postfx_panning
    env.cc(PAN, 127, 16)
    back(env)
    env.turn(5)    -- 5 fast clicks: x1, then x4 four times = 17 steps
    env.expect(near(pan.value, 0.5 + 17 * 0.02), "5 fast clicks = 17 steps, got " .. pan.value)
    env.fire_timers()
    pan.value = 0.5
    env.turn(1); env.advance(250); env.turn(1)   -- a normal turn: x1, then x2
    env.expect(near(pan.value, 0.5 + 3 * 0.02), "normal speed: the second click counts double, got " .. pan.value)
  end },

  { "Back + turn in Sends mode changes the send amount of the selected track", function(env, mock)
    local send = send_device(0.5)
    local devices = { { display_name = "Filter", device_path = "x/Filter", is_active = true,
      parameters = {}, presets = { "A" }, active_preset = 0 }, send }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 1
    local amount = send.parameters[1]
    env.cc(SENDS, 127, 16)
    back(env)
    env.turn(1); env.fire_timers()
    env.expect(near(amount.value, 0.52) and env.status():find("send: 52%", 1, true), "up: 52%")
    env.turn(-3); env.fire_timers()
    env.expect(near(amount.value, 0.34), "down 3 fast clicks = 1 + 4 + 4 steps: 34%")
    env.expect(devices[1].active_preset == 0, "the device presets were not touched")
    amount.value = 0.99
    env.fire_timers()
    env.turn(1)
    env.expect(near(amount.value, 1.0), "stops at 100%")
    env.tick()
    env.expect(env.led(mock.BOTTOM[8]) == mock.COLOUR.magenta, "the bar follows: all pads lit")
    amount.value = 0.01
    env.fire_timers()
    env.turn(-1)
    env.expect(near(amount.value, 0), "stops at 0%")
  end },

  { "Back + turn in Sends mode on a track without a send says so", function(env, mock)
    env.cc(SENDS, 127, 16)
    back(env)
    env.turn(1)
    env.expect(env.status():find("no send device", 1, true), "status explains")
  end },

  { "Back + turn is for presets in Device mode, edit mode and the Sampler tabs", function(env, mock)
    local devices = { { display_name = "Filter", device_path = "x/Filter", is_active = true,
      parameters = {}, presets = { "A", "B" }, active_preset = 0 } }
    env.tracks[1].devices = devices
    env.song.selected_track_device_index = 1
    back(env)
    env.turn(1); env.fire_timers()
    env.expect(devices[1].active_preset == 1, "Device mode: presets")
    env.cc(PAN, 127, 16)
    env.cc(104, 0)
    env.set_mode("edit")                 -- the knobs edit the pattern: Pan is not active
    env.cc(104, 127)
    env.turn(1); env.fire_timers()
    env.expect(devices[1].active_preset == 2, "edit mode (knob mode Pan): presets")
    env.expect(near(env.tracks[1].postfx_panning.value, 0.5), "pan untouched")
    env.cc(104, 0)
    env.set_mode("pattern"); env.set_mode("instrument")
    env.frame = 5                        -- a Sampler tab, macros off: Device mode works as everywhere
    env.cc(DEVICE, 127, 16)
    env.cc(104, 127)
    env.turn(-1); env.fire_timers()
    env.expect(devices[1].active_preset == 1, "Sampler tab, Device mode: presets")
    env.cc(104, 0)
    env.cc(0, 127)                       -- macros on
    env.cc(104, 127)
    env.turn(1); env.fire_timers()
    env.expect(devices[1].active_preset == 2, "Sampler tab, macros on: presets")
  end },

  { "the row follows the knob mode: Device pages come back", function(env, mock)
    local params = {}
    for i = 1, 20 do params[i] = { name = "p" .. i, value = 0, value_min = 0, value_max = 1 } end
    env.tracks[1].devices = { { display_name = "Filter", device_path = "x/Filter", is_active = true,
      parameters = params, presets = {}, active_preset = 0 } }
    env.song.selected_track_device_index = 1
    env.cc(PAN, 127, 16)
    env.cc(DEVICE, 127, 16)
    back(env)
    env.pad(mock.BOTTOM[2])
    env.expect(env.status():find("parameters 9-16", 1, true), "Device mode: pages work again")
  end },
}
