-- Pattern mode: pads = sequence positions 00 (top left) .. 15 (bottom right)
-- The mock song has 4 positions: patterns 1, 2 (16 lines), 3 ("drop"), 1.

local function setup(env)
  env.set_mode("pattern")
  env.calls = {}
  return require("mock")
end

return {
  { "stopped: a tap starts playback at that position", function(env)
    local mock = setup(env)
    env.pad(mock.TOP[2])
    env.expect(env.last_call() == "start_at 2:1", "start at position 2 line 1")
  end },

  { "playing: tap queues, the pad blinks; positions and colours", function(env)
    local mock = setup(env)
    local C = mock.COLOUR
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 1, line = 10 }
    env.pad(mock.TOP[3])
    env.expect(env.last_call() == "schedule 3", "position 3 scheduled")
    env.expect(env.status():find("queued", 1, true) and env.status():find("drop", 1, true), "status with pattern name")
    env.tick()
    env.expect(env.led(mock.TOP[3]) == C.orange + C.blink, "queued pad blinks orange")
    env.expect(env.led(mock.TOP[1]) == C.orange, "playing pad orange")
    env.expect(env.led(mock.TOP[2]) == C.white, "other position white")
    env.expect(env.led(mock.TOP[5]) == C.off, "no position: off")
  end },

  { "double tap jumps now; a slow second tap queues again", function(env)
    local mock = setup(env)
    env.transport.playing = true
    env.pad(mock.TOP[2]); env.pad(mock.TOP[2])
    env.expect(env.last_call() == "trigger 2", "double tap = jump now")
    env.fire_timers()
    env.pad(mock.TOP[3]); env.fire_timers(); env.pad(mock.TOP[3])
    env.expect(env.last_call() == "schedule 3", "slow second tap = queue again")
  end },

  { "the queue clears when the pattern starts or playback stops", function(env)
    local mock = setup(env)
    local C = mock.COLOUR
    env.transport.playing = true
    env.pad(mock.TOP[3]); env.fire_timers()
    env.transport.playback_pos = { sequence = 3, line = 1 }
    env.tick()
    env.expect(env.led(mock.TOP[3]) == C.orange, "started: solid")
    env.pad(mock.TOP[3]); env.fire_timers()   -- queue the playing pattern again
    env.transport.playback_pos = { sequence = 3, line = 30 }; env.tick()
    env.expect(env.led(mock.TOP[3]) == C.orange + C.blink, "re-queued: blinks")
    env.transport.playback_pos = { sequence = 3, line = 2 }; env.tick()
    env.expect(env.led(mock.TOP[3]) == C.orange, "restarted: solid again")
    env.pad(mock.TOP[1]); env.fire_timers()
    env.transport.playing = false; env.tick()
    env.expect(env.led(mock.TOP[1]) ~= C.orange + C.blink, "stopped: queue cleared")
  end },

  { "lower button + pad: play now from the current line (clamped)", function(env)
    local mock = setup(env)
    env.song.selected_line_index = 7
    env.hold(108, function() env.pad(mock.TOP[1]) end)
    env.expect(env.last_call() == "start_at 1:7", "stopped: from the edit cursor line")
    env.transport.playback_pos = { sequence = 1, line = 40 }
    env.hold(108, function() env.pad(mock.TOP[2]) end)
    env.expect(env.last_call() == "start_at 2:16", "line 40 clamped to the 16-line pattern")
    env.transport.playback_pos = { sequence = 2, line = 12 }
    env.hold(108, function() env.pad(mock.TOP[3]) end)
    env.expect(env.last_call() == "start_at 3:12", "same line")
  end },

  { "upper button + pads: queue several in order, each stops blinking when it starts", function(env)
    local mock = setup(env)
    local C = mock.COLOUR
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 1, line = 5 }
    env.hold(107, function() env.pad(mock.TOP[3]); env.pad(mock.TOP[2]); env.pad(mock.TOP[4]) end)
    env.expect(env.calls[1] == "add 3" and env.calls[2] == "add 2" and env.calls[3] == "add 4", "added 3, 2, 4")
    env.expect(env.status():find("02 > 01 > 03", 1, true), "status shows the order")
    env.tick()
    for _, n in ipairs({ 2, 3, 4 }) do
      env.expect(env.led(mock.TOP[n]) == C.orange + C.blink, "position " .. n .. " blinks")
    end
    env.transport.playback_pos = { sequence = 3, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[3]) == C.orange and env.led(mock.TOP[2]) == C.orange + C.blink, "first started")
    env.transport.playback_pos = { sequence = 2, line = 1 }; env.tick()
    env.transport.playback_pos = { sequence = 4, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[4]) == C.orange and env.led(mock.TOP[3]) == C.white, "all started")
  end },

  { "an unexpected pattern (mouse, keyboard) forgets the queue", function(env)
    local mock = setup(env)
    local C = mock.COLOUR
    env.transport.playing = true
    env.hold(107, function() env.pad(mock.TOP[2]); env.pad(mock.TOP[3]) end)
    env.transport.playback_pos = { sequence = 4, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[2]) == C.white and env.led(mock.TOP[3]) == C.white, "no pad blinks")
  end },

  { "buttons right of the pads: octave in instrument mode, hold buttons in pattern mode", function(env)
    env.cc(107, 127); env.cc(107, 0)
    env.expect(env.prefs.pad_base.value == 48, "instrument mode: octave up")
    env.cc(108, 127); env.cc(108, 0)
    setup(env)
    env.cc(107, 127); env.cc(107, 0)
    env.expect(env.prefs.pad_base.value == 36, "pattern mode: no octave change")
  end },

  { "a held button doesn't stick across a mode change", function(env)
    local mock = setup(env)
    env.transport.playing = true
    env.cc(107, 127)
    env.press_encoder(); env.press_encoder()   -- note, edit
    env.cc(107, 0)
    env.press_encoder()                        -- pattern mode again
    env.pad(mock.TOP[2])
    env.expect(env.last_call() == "schedule 2", "plain tap queues (upper button not stuck)")
  end },

  { "<< / >> flip pages of 16; a pad on page 2 is position 16 + pad", function(env)
    local mock = setup(env)
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end   -- 40 positions: pages 00-15, 16-31, 32-39
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 3, line = 5 }
    env.cc(116, 127)
    env.expect(env.status():find("page 2 (16-31)", 1, true), "status: page 2 (16-31)")
    env.pad(mock.TOP[1])
    env.expect(env.last_call() == "schedule 17", "top-left pad on page 2 = position 16")
    env.fire_timers()
    env.pad(mock.BOTTOM[8])
    env.expect(env.last_call() == "schedule 32", "bottom-right pad on page 2 = position 31")
    env.fire_timers()
  end },

  { "the last page can be partly empty; no page after it, none before the first", function(env, mock)
    setup(env)
    local C = mock.COLOUR
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end
    env.cc(115, 127)
    env.expect(env.status():find("already the first page", 1, true), "<< on page 1: nothing")
    env.cc(116, 127); env.cc(116, 127)
    env.expect(env.status():find("page 3 (32-39)", 1, true), "page 3 = 32-39")
    env.tick()
    env.expect(env.led(mock.TOP[8]) == C.white and env.led(mock.BOTTOM[1]) == C.off,
      "position 39 white, the pads after it off")
    env.cc(116, 127)
    env.expect(env.status():find("already the last page", 1, true), ">> on the last page: nothing")
  end },

  { "the pads follow playback onto the next page", function(env, mock)
    setup(env)
    local C = mock.COLOUR
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 16, line = 60 }; env.tick()
    env.expect(env.led(mock.BOTTOM[8]) == C.orange, "position 15 playing on page 1")
    env.transport.playback_pos = { sequence = 17, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.orange, "position 16 playing: pads flipped to page 2")
  end },

  { "after flipping away the pads stay, until a pattern on that page plays", function(env, mock)
    setup(env)
    local C = mock.COLOUR
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 5, line = 1 }
    env.cc(116, 127)                                  -- look at page 2
    env.transport.playback_pos = { sequence = 6, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.white, "playback moved on page 1: the pads stay on page 2")
    env.pad(mock.TOP[2]); env.fire_timers()           -- queue position 17
    env.transport.playback_pos = { sequence = 18, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[2]) == C.orange, "queued pattern plays on page 2")
    env.transport.playback_pos = { sequence = 33, line = 1 }; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.orange, "following again: flipped to page 3 (32 playing)")
  end },

  { "stopped: flip a page and tap to start there", function(env, mock)
    setup(env)
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end
    env.cc(116, 127)
    env.pad(mock.TOP[3])
    env.expect(env.last_call() == "start_at 19:1", "stopped on page 2: pad 3 starts position 18")
  end },

  { "entering pattern mode shows the playing pattern's page", function(env, mock)
    local seq = env.song.sequencer.pattern_sequence
    for i = 5, 40 do seq[i] = 1 end
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 20, line = 1 }
    env.set_mode("pattern")
    env.tick()
    env.expect(env.led(mock.TOP[4]) == mock.COLOUR.orange, "page 2 with position 19 playing")
  end },

  { "<< / >> outside pattern mode still jump to the pattern", function(env)
    env.transport.playing = true
    env.transport.playback_pos = { sequence = 1, line = 9 }
    env.cc(116, 127)
    env.expect(env.last_call() == "start_at 2:1", "instrument mode: jump to the next pattern")
  end },

  { "Back + pads stays device control in pattern mode", function(env)
    local mock = setup(env)
    env.hold(104, function() env.pad(mock.TOP[2]) end)
    env.expect(#env.calls == 0, "no pattern mode action")
  end },

  { "playing colour follows the theme, also without a notification", function(env)
    local mock = setup(env)
    local C = mock.COLOUR
    env.now = env.now + 1; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.orange, "default theme: orange")
    env.theme_rgb = { 241, 50, 223 }   -- Default Pink, no notification
    env.now = env.now + 1; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.magenta, "pink theme: magenta")
    env.theme_rgb = { 120, 120, 120 }
    env.now = env.now + 1; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.orange, "grey theme: orange fallback")
    env.theme_rgb = { 230, 30, 30 }
    env.now = env.now + 1; env.tick()
    env.expect(env.led(mock.TOP[1]) == C.red, "red theme: red")
  end },
}
