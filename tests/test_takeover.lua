-- Takeover mode: what a fader or knob does when its position doesn't match the
-- value in Renoise.
--   immediate  the value jumps to the control
--   catch      nothing happens until the control meets the value (the default)
--   scale      the value moves toward the control; both reach the end together

local PAN = 85   -- knob mode Pan: knob n pans track n

local function near(a, b) return math.abs(a - b) < 1e-6 end

local function pan_mode(env)
  env.cc(PAN, 127, 16)
  return env.tracks[1].postfx_panning   -- value 0..1, starts at the centre 0.5
end

return {
  { "the default is Catch", function(env)
    env.expect(env.prefs.takeover_mode.value == "catch", "default: catch")
  end },

  { "Immediate: the value jumps to the position of the control", function(env)
    env.prefs.takeover_mode.value = "immediate"
    local pan = pan_mode(env)
    env.knob(1, 127)
    env.expect(near(pan.value, 1), "jumped to the far right at the first touch")
    env.knob(1, 0)
    env.expect(near(pan.value, 0), "and follows")
  end },

  { "Catch: nothing until the control passes the value", function(env)
    local pan = pan_mode(env)
    env.knob(1, 127)
    env.expect(near(pan.value, 0.5), "first touch far away: no jump")
    env.knob(1, 100)
    env.expect(near(pan.value, 0.5), "still above the value: nothing")
    env.knob(1, 40)                      -- passes 0.5 (knob 64)
    env.expect(near(pan.value, 40 / 127), "crossed the value: it follows the control")
  end },

  { "Scale: the first touch changes nothing, then the value moves toward the control", function(env)
    env.prefs.takeover_mode.value = "scale"
    local pan = pan_mode(env)
    env.knob(1, 127)
    env.expect(near(pan.value, 0.5), "the first touch only learns the position")
    env.knob(1, 64)                      -- the control goes down 0.496 of its way
    env.expect(near(pan.value, 0.5 + (64 / 127 - 1) * 0.5 / 1), "the value goes down by the same share of the way left")
    env.expect(pan.value > 0 and pan.value < 0.5, "between the old value and the end")
  end },

  { "Scale: the value and the control reach both ends together", function(env)
    env.prefs.takeover_mode.value = "scale"
    local pan = pan_mode(env)
    env.knob(1, 90); env.knob(1, 0)
    env.expect(near(pan.value, 0), "control at the bottom: value at the bottom")
    env.knob(1, 127)
    env.expect(near(pan.value, 1), "control at the top: value at the top")
  end },

  { "Scale: it never jumps and always moves the way the control moves", function(env)
    env.prefs.takeover_mode.value = "scale"
    local pan = pan_mode(env)
    env.knob(1, 20)
    local last = pan.value
    for position = 21, 127 do
      env.knob(1, position)
      env.expect(pan.value >= last - 1e-9, "upward: never down, at " .. position)
      env.expect(pan.value - last < 0.05, "no jump, at " .. position)
      last = pan.value
    end
    env.expect(near(pan.value, 1), "at the top")
    for position = 126, 0, -1 do
      env.knob(1, position)
      env.expect(pan.value <= last + 1e-9, "downward: never up, at " .. position)
      last = pan.value
    end
    env.expect(near(pan.value, 0), "at the bottom")
  end },

  { "Scale: once they meet, the value follows the control one to one", function(env)
    env.prefs.takeover_mode.value = "scale"
    local pan = pan_mode(env)
    pan.value = 64 / 127                 -- exactly where the knob will be
    env.knob(1, 64)
    env.knob(1, 80)
    env.expect(near(pan.value, 80 / 127), "equal at the start: it follows exactly")
  end },

  { "Scale: a value changed in Renoise is scaled from where it is now", function(env)
    env.prefs.takeover_mode.value = "scale"
    local pan = pan_mode(env)
    env.knob(1, 64)
    env.knob(1, 80)
    pan.value = 0.2                      -- changed with the mouse
    env.knob(1, 127)
    env.expect(pan.value > 0.2 and pan.value <= 1, "moves up from 0.2, no jump to the control")
    env.expect(near(pan.value, 0.2 + (1 - 80 / 127) * (1 - 0.2) / (1 - 80 / 127)), "it reaches the top with the control")
  end },

  { "the edit knobs have the three modes too (Scale): the value moves toward the knob", function(env)
    env.prefs.takeover_mode.value = "scale"
    env.set_mode("edit")
    local column = env.line(1).note_columns[1]
    column.volume_value = 0x20           -- a value at the cursor: 0.25 of the range
    env.knob(3, 100)
    env.expect(column.volume_value == 0x20, "the first touch changes nothing")
    env.knob(3, 127)
    env.expect(column.volume_value == 0x80, "the knob at the top: the value at the top, without a jump on the way")
    env.knob(3, 0)
    env.expect(column.volume_value == 0, "the knob at the bottom: the value at the bottom")
  end },

  { "Scale on a value with few steps: small moves are not lost to rounding", function(env)
    env.prefs.takeover_mode.value = "scale"
    env.set_mode("edit")
    local column = env.line(1).note_columns[1]
    column.instrument_value = 0          -- 3 instruments: 0, 1, 2
    env.knob(2, 0)
    local last = column.instrument_value
    for position = 1, 127 do
      env.knob(2, position)
      env.expect(column.instrument_value >= last, "never down at " .. position)
      last = column.instrument_value
    end
    env.expect(column.instrument_value == 2, "the knob at the top: the last instrument")
  end },

  { "empty values are written at once in every mode", function(env)
    for _, mode in ipairs({ "immediate", "catch", "scale" }) do
      env.prefs.takeover_mode.value = mode
      env.set_mode("edit")
      env.song.selected_line_index = 1
      local column = env.line(1).note_columns[1]
      column:clear()
      env.knob(3, 64)
      env.expect(column.volume_value ~= 255, mode .. ": an empty volume is written straight away")
      env.set_mode("instrument")
    end
  end },

  { "an old 'soft takeover off' in the saved preferences becomes Immediate", function(_, mock)
    local env = mock.new({ prefs = { soft_takeover = false } })
    env.expect(env.prefs.takeover_mode.value == "immediate", "migrated to Immediate")
    env.expect(env.prefs.soft_takeover.value == true, "the old key is reset: migrated only once")
    local env2 = mock.new({ prefs = { soft_takeover = true } })
    env2.expect(env2.prefs.takeover_mode.value == "catch", "soft takeover on: Catch")
  end },

  { "the settings window: a Takeover mode list instead of the checkbox", function(env)
    local _, _, views = env.open_settings()
    env.expect(views.takeover_mode ~= nil and views.soft_takeover == nil, "the list is there, the checkbox is gone")
    env.expect(#views.takeover_mode.items == 3, "three modes")
    env.expect(views.takeover_mode.value == 2, "Catch is selected")
    views.takeover_mode.notifier(3)
    env.expect(env.prefs.takeover_mode.value == "scale", "choosing the third sets Scale")
    views.takeover_mode.notifier(1)
    env.expect(env.prefs.takeover_mode.value == "immediate", "the first sets Immediate")
  end },

  { "changing the mode starts fresh", function(env)
    local pan = pan_mode(env)
    env.knob(1, 127)                     -- Catch: first touch, nothing picked up
    local _, _, views = env.open_settings()
    views.takeover_mode.notifier(1)      -- Immediate
    env.knob(1, 127)
    env.expect(near(pan.value, 1), "the new mode works at once")
  end },
}
