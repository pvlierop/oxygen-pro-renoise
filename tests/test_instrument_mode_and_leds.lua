-- Instrument mode pads, pad LEDs, the locked DAW pad layer, mixer, faders, transport

-- last value sent for a CC on channel 1 (button LEDs)
local function cc_led(env, number)
  local value
  for _, s in ipairs(env.sent) do
    local m = s.message
    if s.port:find("Mackie", 1, true) and m[1] == 0xB0 and m[2] == number then value = m[3] end
  end
  return value
end

return {
  { "startup SysEx: identity request + 5 commands", function(env)
    local sysex = {}
    for _, s in ipairs(env.sent) do
      if s.message[1] == 0xF0 then sysex[#sysex + 1] = s.message end
    end
    env.expect(#sysex == 6, "6 SysEx messages expected, got " .. #sysex)
    env.expect(sysex[1][2] == 0x7E and sysex[1][5] == 0x01, "first is the identity request")
  end },

  { "the pad notes find the virtual MIDI port on Linux, macOS and Windows", function(_, mock)
    local cases = {
      { "Linux", { "Oxygen Pro 49 Mackie/HUI", "Midi Through Port-0" }, "Midi Through Port-0" },
      { "macOS", { "Oxygen Pro 49 Mackie/HUI", "IAC Driver Bus 1" }, "IAC Driver Bus 1" },
      { "Windows", { "Oxygen Pro 49 Mackie/HUI", "loopMIDI Port" }, "loopMIDI Port" },
    }
    for _, case in ipairs(cases) do
      local env = mock.new({ outputs = case[2] })
      env.pad(mock.BOTTOM[1])
      local notes = env.forwarded()
      env.expect(#notes == 2 and notes[1][1] == 0x90, case[1] .. ": the pad plays a note through " .. case[3])
    end
  end },

  { "no virtual MIDI port: the pads stay silent and the settings say what to do", function(_, mock)
    local env = mock.new({ outputs = { "Oxygen Pro 49 Mackie/HUI" } })
    env.pad(mock.BOTTOM[1])
    env.expect(#env.forwarded() == 0, "no note forwarded")
    local found = false
    for _, line in ipairs(env.logs) do
      if line:find("IAC Driver", 1, true) and line:find("loopMIDI", 1, true) then found = true end
    end
    env.expect(found, "the log tells what to do (IAC Driver, loopMIDI)")
  end },

  { "pads play notes: bottom-left = C-3, octave buttons shift", function(env, mock)
    env.pad(mock.BOTTOM[1])
    local notes = env.forwarded()
    env.expect(notes[1][1] == 0x90 and notes[1][2] == 36, "note on 36 (C-3)")
    env.expect(notes[2][1] == 0x80 and notes[2][2] == 36, "note off 36")
    env.pad(mock.TOP[1])
    env.expect(env.forwarded()[3][2] == 44, "top-left = 9th note (G#3 = 44)")
    env.cc(107, 127); env.cc(107, 0)
    env.pad(mock.BOTTOM[1])
    env.expect(env.forwarded()[5][2] == 48, "octave up: C-4")
  end },

  { "a note held while the octave changes gets the right note-off", function(env, mock)
    env.pad_down(mock.BOTTOM[1])
    env.cc(107, 127); env.cc(107, 0)
    env.pad_up(mock.BOTTOM[1])
    local notes = env.forwarded()
    env.expect(notes[2][1] == 0x80 and notes[2][2] == 36, "note-off for the note that was played")
  end },

  { "pad LEDs: track colour, white while held", function(env, mock)
    local C = mock.COLOUR
    env.tick()
    env.expect(env.led(mock.BOTTOM[1]) == C.red, "track 1 is red")
    env.song.selected_track_index = 2
    env.tick()
    env.expect(env.led(mock.BOTTOM[1]) == C.blue, "track 2 is blue")
    env.pad_down(mock.BOTTOM[2]); env.tick()
    env.expect(env.led(mock.BOTTOM[2]) == C.white, "held pad white")
  end },

  { "locked DAW pads (CC 105 ch 13 = 127): only the ch 3 layer is painted", function(env, mock)
    local C = mock.COLOUR
    env.cc(105, 127, 13)
    env.sent = {}
    env.tick()
    env.expect(env.led(mock.BOTTOM[1], 3) ~= nil, "DAW layer painted (ch 3)")
    env.expect(env.led(mock.BOTTOM[1], 1) == nil, "normal layer not painted while locked")
    env.expect(env.led(mock.BOTTOM[2], 3) == C.blue + C.blink, "device knob mode (pad 2) blinks")
    env.cc(105, 0, 13)
    env.sent = {}
    env.tick()
    env.expect(env.led(mock.BOTTOM[1], 1) == C.red, "unlocked: track colours repainted at once")
    env.expect(env.led(mock.BOTTOM[1], 3) == nil, "DAW layer not painted while unlocked")
  end },

  { "locked DAW pads in edit mode: knob mode pads solid, pad 4 blinks red", function(env, mock)
    local C = mock.COLOUR
    env.cc(105, 127, 13)   -- lock the DAW pads
    env.tick()
    env.expect(env.led(37, 3) == C.blue + C.blink, "instrument mode: the active knob mode (Device) blinks")
    env.expect(env.led(39, 3) == C.red, "instrument mode: pad 4 red")
    env.set_mode("edit")
    env.tick()
    env.expect(env.led(36, 3) == C.cyan, "edit mode: Pan lit, solid")
    env.expect(env.led(37, 3) == C.blue, "edit mode: Device lit, solid (no blinking mode)")
    env.expect(env.led(38, 3) == C.magenta, "edit mode: Sends lit, solid")
    env.expect(env.led(39, 3) == C.red + C.blink, "edit mode: pad 4 blinks red")
    env.cc(85, 127, 16)    -- pick Pan in edit mode: still no blinking knob mode
    env.tick()
    env.expect(env.led(36, 3) == C.cyan and env.led(39, 3) == C.red + C.blink, "Pan chosen: still solid, pad 4 blinks red")
    env.set_mode("pattern")
    env.tick()
    env.expect(env.led(39, 3) == C.red, "pattern mode: pad 4 solid red again")
    env.expect(env.led(36, 3) == C.cyan + C.blink, "pattern mode: the active knob mode (Pan) blinks again")
  end },

  { "locked DAW pads: the Sampler light (top pad 4) is solid green, blinking when the knobs are the macros", function(env, mock)
    local C = mock.COLOUR
    env.cc(105, 127, 13)   -- lock the DAW pads
    env.frame = 1
    env.tick()
    env.expect(env.led(43, 3) == C.green, "Pattern Editor: Sampler light solid green")
    env.expect(env.led(37, 3) == C.blue + C.blink, "the knob mode Device is the active one")
    env.expect(env.led(39, 3) == C.red, "pad 4 red, solid")
    env.frame = 5          -- the Sampler tab: the knobs are the macros
    env.tick()
    env.expect(env.led(43, 3) == C.green + C.blink, "Sampler tab: the Sampler light blinks")
    env.expect(env.led(36, 3) == C.cyan and env.led(37, 3) == C.blue and env.led(38, 3) == C.magenta,
      "the knob mode pads are solid (the knobs are not in a knob mode)")
    env.frame = 3          -- any instrument editor tab
    env.tick()
    env.expect(env.led(43, 3) == C.green + C.blink, "Phrases tab: still blinking")
    env.frame = 2          -- the Mixer
    env.tick()
    env.expect(env.led(43, 3) == C.green, "Mixer: solid again")
    env.expect(env.led(37, 3) == C.blue + C.blink, "and the knob mode blinks again")
  end },

  { "only one light blinks: edit mode and the Sampler tab", function(env, mock)
    local C = mock.COLOUR
    env.cc(105, 127, 13)
    env.set_mode("edit")
    env.frame = 1
    env.tick()
    env.expect(env.led(39, 3) == C.red + C.blink, "edit mode, Pattern Editor: pad 4 blinks")
    env.expect(env.led(43, 3) == C.green, "Sampler light solid")
    env.frame = 5          -- the macros win over edit mode
    env.tick()
    env.expect(env.led(43, 3) == C.green + C.blink, "edit mode + Sampler tab: the Sampler light blinks")
    env.expect(env.led(39, 3) == C.red, "and pad 4 does not: the knobs are not editing the pattern")
    env.expect(env.led(37, 3) == C.blue, "knob mode pads solid")
  end },

  { "pad 4 in edit mode is only a light: it still folds like the top row", function(env, mock)
    env.set_mode("edit")
    env.cc(0, 127)
    env.expect(not env.upper_visible and not env.right_visible, "CC 0 folds, as on the top row")
  end },

  { "DAW pads (CC 0) fold the upper and right frame, press again unfolds", function(env)
    env.cc(0, 127)
    env.expect(not env.upper_visible and not env.right_visible, "upper and right frame hidden")
    env.expect(env.lower_visible, "lower frame (DSP chain) stays")
    env.expect(env.status():find("folded", 1, true), "status says folded")
    env.cc(0, 0)   -- release: nothing
    env.expect(not env.upper_visible, "release changes nothing")
    env.cc(0, 127)
    env.expect(env.upper_visible and env.right_visible, "both frames back")
    env.expect(env.status():find("unfolded", 1, true), "status says unfolded")
  end },

  { "unfolding restores what was visible before (a frame you had hidden stays hidden)", function(env)
    env.right_visible = false   -- hidden by the user
    env.cc(0, 127)
    env.expect(not env.upper_visible and not env.right_visible, "folded")
    env.cc(0, 127)
    env.expect(env.upper_visible and not env.right_visible, "upper back, right still hidden")
  end },

  { "fold works in every pad mode and keeps the view", function(env)
    for _, mode in ipairs({ "edit", "pattern" }) do
      env.set_mode(mode)
      local frame = env.frame
      env.upper_visible, env.right_visible = true, true
      env.cc(0, 127)
      env.expect(not env.upper_visible and env.frame == frame, mode .. " mode: folded, view unchanged")
      env.cc(0, 127)
    end
  end },

  { "fold pad light: yellow when unfolded, blinking when folded; follows the mouse", function(env, mock)
    local C = mock.COLOUR
    env.cc(105, 127, 13)   -- lock the DAW pads
    env.tick()
    env.expect(env.led(50, 3) == C.yellow, "top pad 7: yellow (unfolded)")
    env.expect(env.led(39, 3) == C.red, "bottom pad 4 is red (only a light)")
    env.cc(0, 127); env.tick()
    env.expect(env.led(50, 3) == C.yellow + C.blink, "folded: blinks")
    env.upper_visible = true   -- the user shows the upper frame with the mouse
    env.tick()
    env.expect(env.led(50, 3) == C.yellow, "not folded any more: solid again")
    env.cc(0, 127)
    env.expect(not env.upper_visible and not env.right_visible, "next press folds again")
  end },

  { "Back + pads: devices on top (selected orange), pages on the bottom (current page blue)", function(env, mock)
    local C = mock.COLOUR
    local params = {}
    for i = 1, 20 do params[i] = { name = "p" .. i, value = 0, value_min = 0, value_max = 1 } end
    env.tracks[1].devices = {
      { display_name = "Mixer", device_path = "Audio/Effects/Native/TrackVolPan", is_active = true, parameters = params },
      { display_name = "Delay", device_path = "Audio/Effects/Native/Delay", is_active = false, parameters = params },
      { display_name = "Reverb", device_path = "Audio/Effects/Native/Reverb", is_active = true, parameters = params },
    }
    env.song.selected_track_device_index = 1
    env.cc(104, 127)
    env.tick()
    env.expect(env.led(mock.TOP[1]) == C.orange, "selected device orange")
    env.expect(env.led(mock.TOP[3]) == C.white, "unselected device white")
    env.expect(env.led(mock.TOP[2]) == C.red, "unselected bypassed device red")
    env.expect(env.led(mock.TOP[4]) == C.off, "no device: off")
    env.expect(env.led(mock.BOTTOM[1]) == C.blue, "current page blue (the Device mode colour)")
    env.expect(env.led(mock.BOTTOM[3]) == C.white, "page 3 selectable (20 parameters): white")
    env.expect(env.led(mock.BOTTOM[4]) == C.off, "page 4 not available")
    env.pad(mock.TOP[2])
    env.expect(env.song.selected_track_device_index == 2, "device 2 selected")
    env.tick()
    local first = env.led(mock.TOP[2])
    env.expect(first == C.orange or first == C.red, "selected bypassed device: orange or red")
    env.fire_timers(); env.tick()        -- the software blink flips (twice a second)
    local second = env.led(mock.TOP[2])
    env.expect((second == C.orange or second == C.red) and second ~= first,
      "selected bypassed device blinks orange <-> red, not the keyboard's white")
    env.expect(env.led(mock.TOP[1]) == C.white, "device 1 now unselected: white")
    env.pad(mock.BOTTOM[3])
    env.tick()
    env.expect(env.led(mock.BOTTOM[3]) == C.blue and env.led(mock.BOTTOM[1]) == C.white,
      "page 3 selected: blue, page 1 white")
    env.cc(104, 0)
    env.expect(#env.forwarded() == 0, "Back + pad played no note")
  end },

  { "mixer buttons in mute mode mute, the LED follows", function(env)
    env.cc(60, 127, 16)   -- button mode: mute
    env.cc(32, 127)       -- button 1
    env.expect(env.tracks[1].mute_state ~= 1, "track 1 muted")
    env.tick()
    env.expect(cc_led(env, 32) == 127, "LED on")
    env.cc(32, 0)
    env.expect(env.tracks[1].mute_state == 1, "unmuted")
    env.tick()
    env.expect(cc_led(env, 32) == 0, "LED off")
  end },

  { "fader with soft takeover: no jump until it passes the volume", function(env)
    local volume = env.tracks[1].postfx_volume
    env.fader(1, 0)
    env.expect(volume.value == 1, "first touch far below: no jump")
    for v = 0, 127, 8 do env.fader(1, v) end
    env.expect(volume.value ~= 1, "passed the volume: follows the fader")
  end },

  { "fader in takeover mode Immediate jumps", function(env)
    env.prefs.takeover_mode.value = "immediate"
    env.fader(1, 0)
    env.expect(env.tracks[1].postfx_volume.value == 0, "volume 0")
  end },

  { "transport: play toggles, record = edit mode, LEDs follow", function(env)
    env.cc(118, 127)
    env.expect(env.transport.playing, "playing")
    env.cc(119, 127)
    env.expect(env.transport.edit_mode, "edit mode on")
    env.tick()
    env.expect(cc_led(env, 118) == 127 and cc_led(env, 119) == 127, "play + record LEDs on")
    env.cc(118, 127)
    env.expect(not env.transport.playing, "stopped")
  end },

  { "<< / >> step through the sequence, nothing at the ends", function(env)
    env.cc(116, 127)
    env.expect(env.song.selected_sequence_index == 2, ">> = next position")
    env.cc(115, 127); env.cc(115, 127)
    env.expect(env.song.selected_sequence_index == 1, "<< stops at the first")
  end },
}
