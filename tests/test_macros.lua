-- Knobs = instrument macros: switched on with the toggle (CC 0, the Shift layer
-- pads) and only while a Sampler tab (frames 3-7) shows

local SAMPLER = 5   -- Waveform; frames 3-7 are the instrument editor
local PAN = 85

local function toggle(env) env.cc(0, 127) end
local function macros_on(env, frame)
  env.frame = frame or SAMPLER
  toggle(env)
end

return {
  { "an attached Sampler tab switches the macros on by itself (automatic)", function(env)
    env.frame = SAMPLER
    env.tick()
    env.expect(env.status():find("automatic", 1, true), "status: " .. env.status())
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 1, "the knobs are the macros without a toggle")
  end },

  { "toggle on: the knobs set the macros, status shows the name", function(env)
    macros_on(env)
    local macros = env.song.selected_instrument.macros
    env.knob(1, 64)    -- 0.5 = current value: picked up at once
    env.knob(1, 127)
    env.expect(macros[1].value == 1, "macro 1 = 1.0, got " .. macros[1].value)
    env.expect(env.status():find("click from: 100.0", 1, true), "status: name and value")
    env.knob(8, 64); env.knob(8, 0)
    env.expect(macros[8].value == 0, "knob 8 = macro 8 (LP freq)")
    env.expect(env.song.selected_instrument.macros_visible, "macro row shown")
  end },

  { "toggle again: back to the knob mode", function(env)
    macros_on(env)
    env.expect(env.status():find("instrument macros", 1, true), "status: instrument macros")
    toggle(env)
    env.expect(env.status():find("knobs: device", 1, true), "status names the knob mode again")
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "macros are not touched any more")
  end },

  { "the toggle outside a Sampler tab is ignored, with a message", function(env)
    env.frame = 1
    toggle(env)
    env.expect(env.status():find("open a Sampler tab first", 1, true), "status: " .. env.status())
    env.frame = SAMPLER
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "still off after switching to the Sampler")
  end },

  { "macros use pick-up like the other knobs", function(env)
    macros_on(env)
    local macro = env.song.selected_instrument.macros[2]
    env.knob(2, 0)     -- far from 0.5
    env.expect(macro.value == 0.5, "no jump on the first touch")
    for v = 0, 127, 8 do env.knob(2, v) end
    env.expect(macro.value ~= 0.5, "passed the value: follows")
  end },

  { "all instrument editor tabs (frames 3-7), not the other views", function(env)
    local macro = env.song.selected_instrument.macros[3]
    env.frame = 3
    toggle(env)
    for _, frame in ipairs({ 3, 4, 6, 7 }) do
      env.frame = frame
      env.tick()
      macro.value = 0.5
      env.knob(3, 64); env.knob(3, 127)
      env.expect(macro.value == 1, "frame " .. frame .. ": macro set")
    end
  end },

  { "leaving the Sampler tabs switches the macros off: the knobs go back to their mode", function(env)
    macros_on(env)
    env.frame = 2   -- Mixer (the encoder, the mouse, ...)
    env.tick()
    env.expect(env.status():find("knobs: device", 1, true), "status: " .. env.status())
    local macro = env.song.selected_instrument.macros[3]
    env.knob(3, 64); env.knob(3, 127)
    env.expect(macro.value == 0.5, "Mixer: knobs are not the macros")
    env.frame = SAMPLER
    env.tick()
    env.knob(3, 64); env.knob(3, 127)
    env.expect(macro.value == 1, "back in the Sampler: on again by itself (automatic)")
  end },

  { "pressing Pan switches the macros off and sets the mode, without a view change", function(env)
    macros_on(env)
    env.cc(PAN, 127, 16)
    env.expect(env.status():find("knobs: pan", 1, true), "status: " .. env.status())
    env.expect(env.frame == SAMPLER, "the view stays, got frame " .. env.frame)
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "macro untouched: the knobs are Pan")
  end },

  { "edit mode: the pad mode jumps to the Pattern Editor, which switches the macros off", function(env)
    macros_on(env)
    env.press_encoder()       -- instrument -> edit
    env.expect(env.frame == 1, "edit mode shows the Pattern Editor")
    env.tick()
    env.cc(0, 127)
    env.expect(env.status():find("open a Sampler tab first", 1, true), "no toggle outside the Sampler")
  end },

  { "the macros win over edit mode while on in a Sampler tab", function(env)
    env.set_mode("edit")
    macros_on(env)
    env.knob(3, 64); env.knob(3, 127)
    env.expect(env.song.selected_instrument.macros[3].value == 1, "macro set")
    env.expect(env.line(1).note_columns[1].volume_value == 255, "pattern untouched")
  end },

  { "the macros follow the selected instrument", function(env)
    macros_on(env)
    env.song.selected_instrument_index = 2
    env.knob(1, 64); env.knob(1, 127)
    env.expect(env.song.instruments[2].macros[1].value == 1, "instrument 2's macro")
    env.expect(env.song.instruments[1].macros[1].value == 0.5, "instrument 1 untouched")
  end },

  -- detached instrument editor -----------------------------------------------------

  { "detached instrument editor: the toggle works from any view, and the macros stay on", function(env)
    env.editor_detached = true
    env.frame = 1
    env.tick()
    toggle(env)
    env.expect(env.status():find("instrument macros", 1, true), "toggle accepted: " .. env.status())
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 1, "macro set from the Pattern Editor")
    env.frame = 2
    env.tick()
    env.knob(1, 64); env.knob(1, 0)
    env.expect(macro.value == 0, "still on in the Mixer: the editor is a window of its own")
    env.cc(PAN, 127, 16)
    env.expect(env.status():find("knobs: pan", 1, true), "Pan switches the macros off")
    env.tick()
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0, "macro untouched after Pan")
  end },

  { "attaching the instrument editor again (no Sampler tab) switches the macros off", function(env)
    env.editor_detached = true
    env.frame = 1
    toggle(env)
    env.editor_detached = false
    env.tick()
    env.expect(env.status():find("knobs: device", 1, true), "off: " .. env.status())
  end },

  { "the log tells when the mixer and the instrument editor are detached or attached", function(env)
    local function logged(text)
      for _, line in ipairs(env.logs) do if line:find(text, 1, true) then return true end end
    end
    env.tick()
    env.expect(logged("mixer attached, instrument editor attached"), "start state logged")
    env.mixer_detached = true
    env.tick()
    env.expect(logged("mixer detached, instrument editor attached"), "mixer detached logged")
    env.editor_detached = true
    env.tick()
    env.expect(logged("mixer detached, instrument editor detached"), "both detached logged")
  end },

  -- automatic (attached Sampler) --------------------------------------------------

  { "automatic: macros on when a Sampler tab appears, off when it goes", function(env)
    env.frame = 1
    env.tick()
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "Pattern Editor: knobs are not the macros")
    env.frame = 5
    env.tick()
    env.expect(env.status():find("automatic", 1, true), "status: " .. env.status())
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 1, "Sampler tab: macros on by themselves")
    env.frame = 2
    env.tick()
    macro.value = 0.5
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "Mixer: off again")
  end },

  { "automatic does not depend on the mixer being detached or attached", function(env)
    local macro = env.song.selected_instrument.macros[1]
    for _, detached in ipairs({ false, true }) do
      env.mixer_detached = detached
      env.frame = 1; env.tick()
      env.frame = 5; env.tick()
      macro.value = 0.5
      env.knob(1, 64); env.knob(1, 127)
      env.expect(macro.value == 1, "mixer detached = " .. tostring(detached) .. ": macros on")
    end
  end },

  { "automatic: the toggle and Pan work inside the tab and the choice stays until you leave", function(env)
    env.frame = 5
    env.tick()                       -- on (automatic)
    toggle(env)                      -- off
    env.tick(); env.tick()
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "toggled off: stays off in the tab")
    toggle(env)                      -- on again
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 1, "toggled on")
    env.cc(PAN, 127, 16)
    env.tick(); env.tick()
    macro.value = 0.5
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "Pan: off, and not switched on again by itself")
    env.frame = 2; env.tick()
    env.frame = 3; env.tick()
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 1, "leaving and coming back: on again")
  end },

  { "a detached instrument editor is never automatic", function(env)
    env.editor_detached = true
    env.frame = 1
    env.tick()
    env.frame = 5
    env.tick()
    local macro = env.song.selected_instrument.macros[1]
    env.knob(1, 64); env.knob(1, 127)
    env.expect(macro.value == 0.5, "detached: only the toggle switches them on")
  end },
}
