--[[ Preferences (stored in this tool's preferences.xml). ]]

--------------------------------------------------------------------------------
-- Preferences (stored in this tool's preferences.xml)
--------------------------------------------------------------------------------

-- (the document name is the XML root of preferences.xml: it keeps its old name, so
-- settings saved by earlier versions still load)
local prefs = renoise.Document.create("OxygenProPreferences") {
  enabled = true,
  takeover_mode = "catch",   -- "immediate", "catch" or "scale"
  encoder_speed = 1,         -- edit mode cursor: lines per click are multiplied by this (1-4)
  soft_takeover = true,      -- old checkbox, only read once (see the migration below)
  pad_base = 36,   -- note of the bottom-left pad (36 = C-3 in Renoise)
  in_port = "",    -- control input  ("" = automatic: "Oxygen Pro ... Mackie/HUI")
  out_port = "",   -- control output ("" = automatic)
  pad_port = "",   -- pad notes output ("" = automatic: a virtual MIDI port, "-" = off)
  output_method = "renoise",   -- keyboard output: "renoise" or "aseqsend"
}
renoise.tool().preferences = prefs

-- Earlier versions had a checkbox "soft takeover"; off meant that the controls
-- jump. That is now the takeover mode "immediate". The old key stays in the
-- document, so the saved file keeps loading.
if not prefs.soft_takeover.value then
  prefs.takeover_mode.value = "immediate"
  prefs.soft_takeover.value = true
end

return {
  prefs = prefs,
}
