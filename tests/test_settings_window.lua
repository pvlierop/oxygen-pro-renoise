-- The settings window: the connection indicator, the two Renoise MIDI setup
-- instructions (keys and pads), the extra instruction per system.

local function all_text(texts)
  local list = {}
  for _, view in ipairs(texts) do list[#list + 1] = view.text end
  return table.concat(list, "\n")
end

local function count(text, pattern)
  local n = 0
  for _ in text:gmatch(pattern) do n = n + 1 end
  return n
end

return {
  { "the connection is an indicator: green Connected, no debug line", function(env)
    local _, texts, views = env.open_settings()
    env.expect(views.connection.text == "Connected", "indicator says Connected")
    env.expect(views.connection.style == "custom" and views.connection.color[2] > views.connection.color[1],
      "in green")
    local text = all_text(texts)
    env.expect(not text:find("output via", 1, true) and not text:find("in: ", 1, true),
      "the old line with ports and output method is gone")
  end },

  { "not connected: a red indicator with the reason; disabled: grey", function(_, mock)
    local env = mock.new({ outputs = { "Midi Through Port-0" }, allow_unconnected = true })   -- no control output
    local _, _, views = env.open_settings()
    env.expect(views.connection.text:find("Not connected", 1, true), "Not connected: " .. views.connection.text)
    env.expect(views.connection.color[1] > views.connection.color[2], "in red")
    env.prefs.enabled.value = false
    env.tick()
    env.expect(views.connection.text == "Disabled", "Disabled")
  end },

  { "Linux: the instruction names Midi Through, no extra instruction", function(env)
    local _, texts, views = env.open_settings()
    env.expect(views.pad_hint.text == "  - Add 'Midi Through Port-0' as MIDI input device.", views.pad_hint.text)
    env.expect(views.keys_hint.text == "  - Add 'Oxygen Pro 49 USB MIDI' as MIDI input device.", views.keys_hint.text)
    local text = all_text(texts)
    env.expect(not text:find("IAC", 1, true) and not text:find("loopMIDI", 1, true), "no Mac or Windows lines")
  end },

  { "macOS: the instruction names the IAC Driver, with the extra instruction", function(_, mock)
    local env = mock.new({ platform = "MACINTOSH", outputs = { "Oxygen Pro 49 Mackie/HUI", "IAC Driver Bus 1" } })
    local _, texts, views = env.open_settings()
    env.expect(views.pad_hint.text == "  - Add 'IAC Driver Bus 1' as MIDI input device.", views.pad_hint.text)
    local text = all_text(texts)
    env.expect(text:find("Audio MIDI Setup app", 1, true), "the extra instruction is there")
    env.expect(text:find("Show MIDI Studio", 1, true) and text:find("Device is online", 1, true), "with the steps")
  end },

  { "macOS without the IAC driver: the instruction still names it, and a problem shows", function(_, mock)
    local env = mock.new({ platform = "MACINTOSH", outputs = { "Oxygen Pro 49 Mackie/HUI" } })
    local _, _, views = env.open_settings()
    env.expect(views.pad_hint.text == "  - Add 'IAC Driver Bus 1' as MIDI input device.", views.pad_hint.text)
    env.expect(views.pad_problem.visible == true and views.pad_problem.text:find("no virtual MIDI port", 1, true),
      "the problem line is shown")
  end },

  { "Windows: a loopMIDI instruction", function(_, mock)
    local env = mock.new({ platform = "WINDOWS", outputs = { "Oxygen Pro 49 Mackie/HUI", "loopMIDI Port" } })
    local _, texts, views = env.open_settings()
    env.expect(views.pad_hint.text == "  - Add 'loopMIDI Port' as MIDI input device.", views.pad_hint.text)
    env.expect(all_text(texts):find("loopMIDI app", 1, true), "the extra instruction is there")
  end },

  { "Linux: the Keyboard output row and ONE scheduler line that follows the choice", function(env)
    local _, texts, views = env.open_settings()
    env.expect(views.output_method ~= nil, "the Keyboard output row is there")
    env.expect(views.scheduler_hint.text == '  - Switch OFF "Use ALSA Sequencer for MIDI event scheduling"',
      "Renoise MIDI output: switch it OFF, got " .. views.scheduler_hint.text)
    env.prefs.output_method.value = "aseqsend"
    env.tick()
    env.expect(views.scheduler_hint.text == '  - Switch ON "Use ALSA Sequencer for MIDI event scheduling"',
      "aseqsend (outside Renoise): switch it ON, got " .. views.scheduler_hint.text)
    env.prefs.output_method.value = "renoise"
    env.tick()
    env.expect(views.scheduler_hint.text:find("Switch OFF", 1, true), "back to OFF")
    local text = all_text(texts)
    env.expect(count(text, "Use ALSA Sequencer") == 1, "only one of the two lines is shown at a time")
  end },

  { "the keyboard instruction: one heading, the keys line, then the scheduler line (Linux)", function(env)
    local _, texts, views = env.open_settings()
    local order = {}
    for _, view in ipairs(texts) do
      if view.text:find("Renoise MIDI setup", 1, true) or view.text:find("Add 'Oxygen Pro", 1, true)
        or view.text:find("Use ALSA Sequencer", 1, true) then
        order[#order + 1] = view.text
      end
    end
    env.expect(#order == 4, "4 lines (the 4th is the heading of the pads group), got " .. #order)
    env.expect(order[1] == "Renoise MIDI setup (Edit > Preferences > MIDI)", "heading first")
    env.expect(order[2]:find("Add 'Oxygen Pro 49 USB MIDI'", 1, true), "then the keys port")
    env.expect(order[3]:find("Switch OFF", 1, true), "then the scheduler line")
    env.expect(order[4] == order[1], "the pads group has its own heading")
  end },

  { "macOS and Windows: no Keyboard output row and nothing about ALSA", function(_, mock)
    for _, platform in ipairs({ "MACINTOSH", "WINDOWS" }) do
      local env = mock.new({ platform = platform })
      local _, texts, views = env.open_settings()
      env.expect(views.output_method == nil, platform .. ": no Keyboard output row")
      env.expect(views.scheduler_hint == nil and views.scheduler_note == nil, platform .. ": no scheduler instruction")
      env.expect(not all_text(texts):find("ALSA", 1, true), platform .. ": the word ALSA doesn't appear")
      env.expect(views.in_port ~= nil and views.out_port ~= nil, platform .. ": the control ports are there")
    end
  end },

  { "off Linux the output always goes through Renoise, whatever the saved setting says", function(_, mock)
    local env = mock.new({ platform = "MACINTOSH" })
    env.prefs.output_method.value = "aseqsend"      -- e.g. preferences copied from a Linux machine
    env.sent = {}
    env.menu["Main Menu:Tools:Oxygen Pro:Reconnect"].invoke()
    env.tick()
    local sysex = 0
    for _, s in ipairs(env.sent) do if s.message[1] == 0xF0 then sysex = sysex + 1 end end
    env.expect(sysex == 6, "the 6 startup SysEx messages went through Renoise's MIDI output, got " .. sysex)
  end },

  { "the pad line 'Pad notes go to' is gone; the problem line only shows a problem", function(env)
    local _, texts, views = env.open_settings()
    env.expect(not all_text(texts):find("Pad notes go to", 1, true), "no confirmation line")
    env.expect(views.pad_problem.visible == false, "no problem: the line is hidden")
  end },

  { "exactly two instructions, and the box at the bottom is gone", function(env)
    local _, texts = env.open_settings()
    local text = all_text(texts)
    env.expect(count(text, "Renoise MIDI setup %(Edit > Preferences > MIDI%)") == 2,
      "the heading appears twice: keys and pads")
    env.expect(count(text, "as MIDI input device%.") == 2, "two 'Add ... as MIDI input device' lines")
    env.expect(not text:find("Do not add the control port", 1, true), "the old box is gone")
  end },

  { "the Enabled switch is the first thing in the window, above the groups", function(env)
    local _, texts = env.open_settings()
    local position = {}
    for i, view in ipairs(texts) do position[view.text] = position[view.text] or i end
    env.expect(position["Enabled"] ~= nil, "there is an Enabled text")
    env.expect(position["Enabled"] < position["Keyboard connection"], "above Keyboard connection")
    env.expect(position["Keyboard connection"] < position["Pads"] and position["Pads"] < position["Options"],
      "then the groups in order")
  end },

  { "Enabled switches the whole tool: off disconnects, on reconnects", function(env)
    local _, _, views = env.open_settings()
    env.expect(views.enabled.value == true, "on at the start")
    views.enabled.notifier(false)
    env.tick()
    env.expect(env.prefs.enabled.value == false, "the preference is off")
    env.expect(views.connection.text == "Disabled", "the indicator says Disabled")
    env.sent = {}
    env.pad(36)
    env.tick()
    env.expect(#env.forwarded() == 0, "disabled: the pads no longer play through the tool")
    views.enabled.notifier(true)
    env.tick()
    env.expect(views.connection.text == "Connected", "on again: Connected")
  end },

  { "the Options group has the Takeover mode (the Enabled switch is no longer in it)", function(env)
    local _, _, views = env.open_settings()
    env.expect(views.takeover_mode ~= nil, "Takeover mode is in the window")
    env.expect(views.enabled ~= nil, "and the Enabled switch is too, at the top")
  end },

  { "the keyboard rows and the options are still there", function(env)
    local _, texts, views = env.open_settings()
    for _, id in ipairs({ "in_port", "out_port", "output_method", "pad_port", "pad_octave", "enabled", "takeover_mode" }) do
      env.expect(views[id] ~= nil, id .. " is in the window")
    end
  end },
}
