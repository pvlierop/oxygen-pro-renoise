--[[ Edit mode (encoder press): pads and knobs edit the pattern at the cursor. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_scaling = require("oxygen_pro.scaling")

local PAD_AZURE, PAD_BLINK, PAD_BLUE, PAD_CHARTREUSE = M_constants.PAD_AZURE, M_constants.PAD_BLINK, M_constants.PAD_BLUE, M_constants.PAD_CHARTREUSE
local PAD_GREEN, PAD_MAGENTA, PAD_ORANGE, PAD_RED = M_constants.PAD_GREEN, M_constants.PAD_MAGENTA, M_constants.PAD_ORANGE, M_constants.PAD_RED
local PAD_ROSE, PAD_VIOLET, PAD_WHITE, PAD_YELLOW = M_constants.PAD_ROSE, M_constants.PAD_VIOLET, M_constants.PAD_WHITE, M_constants.PAD_YELLOW
local prefs = M_prefs.prefs
local state = M_state.state
local log, status = M_util.log, M_util.status
local scaled_takeover = M_scaling.scaled_takeover

--------------------------------------------------------------------------------
-- Edit mode (encoder press): pads = pattern editing at the cursor
--------------------------------------------------------------------------------

local NOTE_NAMES = { "C-", "C#", "D-", "D#", "E-", "F-", "F#", "G-", "G#", "A-", "A#", "B-" }
local function note_name(note)   -- Renoise notation: C-4 = 48
  return NOTE_NAMES[note % 12 + 1] .. math.floor(note / 12)
end

local NOTE_MAX = 119
local move_line, run_edit_pad, edit_pad_colour, edit_track
do   -- scoped: the main chunk is limited to 200 local variables

local NOTE_OFF_VALUE = 120

-- Cursor to an absolute line, clamped to the current pattern
local function set_line(song, line)
  local count = song.selected_pattern.number_of_lines
  line = math.max(1, math.min(count, line))
  song.selected_line_index = line
end

function move_line(song, lines)
  set_line(song, song.selected_line_index + lines)
end

-- After writing, move down by the edit step (like typing in Renoise)
local function advance(song)
  local step = song.transport.edit_step
  if step > 0 then move_line(song, step) end
end

local function need_note_column(song)
  local column = song.selected_note_column
  if not column then status("select a note column first") end
  return column
end

local function edit_note_off(song)
  local column = need_note_column(song)
  if not column then return end
  column:clear()
  column.note_value = NOTE_OFF_VALUE
  advance(song)
end

local function edit_delete(song)
  local column = song.selected_note_column or song.selected_effect_column
  if not column then return end
  column:clear()
  advance(song)
end

-- Insert / delete a line in the selected track (rest of the pattern shifts)
local function edit_insert_line(song)
  local pattern_track = song.selected_pattern_track
  local count = song.selected_pattern.number_of_lines
  local cursor = song.selected_line_index
  for line = count, cursor + 1, -1 do
    pattern_track:line(line):copy_from(pattern_track:line(line - 1))
  end
  pattern_track:line(cursor):clear()
end

local function edit_delete_line(song)
  local pattern_track = song.selected_pattern_track
  local count = song.selected_pattern.number_of_lines
  for line = song.selected_line_index, count - 1 do
    pattern_track:line(line):copy_from(pattern_track:line(line + 1))
  end
  pattern_track:line(count):clear()
end

local function edit_transpose(song, semitones)
  local column = need_note_column(song)
  if not column then return end
  local note = column.note_value
  if note > NOTE_MAX then return end   -- empty or note-off
  column.note_value = math.max(0, math.min(NOTE_MAX, note + semitones))
  status("note " .. note_name(column.note_value))
end

local function edit_toggle_record(song)
  local transport = song.transport
  transport.edit_mode = not transport.edit_mode
  status("edit mode (record) " .. (transport.edit_mode and "on" or "off"))
end

-- Play the line at the cursor, then go to the next line (like Renoise's
-- "Play Current Line"). Only while playback is stopped.
local function edit_play_line(song)
  if song.transport.playing then
    status("play line: stop playback first")
    return
  end
  song:trigger_pattern_line(song.selected_line_index)
  move_line(song, 1)
end

local function edit_step(song, direction)
  local transport = song.transport
  transport.edit_step = math.max(0, math.min(64, transport.edit_step + direction))
  status("edit step " .. transport.edit_step)
end

-- Copy / paste the line at the cursor, all columns of the selected track.
-- The copy is a snapshot of the values, so later edits don't change it.
-- Paste moves down by the edit step, so repeated pastes fill a beat.
local NOTE_FIELDS = { "note_value", "instrument_value", "volume_value", "panning_value",
  "delay_value", "effect_number_value", "effect_amount_value" }
local EFFECT_FIELDS = { "number_value", "amount_value" }

local function snapshot(columns, fields)
  local copy = {}
  for i, column in ipairs(columns) do
    local values = {}
    for _, field in ipairs(fields) do values[field] = column[field] end
    copy[i] = values
  end
  return copy
end

local function restore(columns, copy, fields)
  for i, column in ipairs(columns) do
    local values = copy[i]
    if values then
      for _, field in ipairs(fields) do
        if column[field] ~= values[field] then column[field] = values[field] end
      end
    end
  end
end

local function edit_copy(song)
  local line = song.selected_line
  state.line_clipboard = {
    notes = snapshot(line.note_columns, NOTE_FIELDS),
    effects = snapshot(line.effect_columns, EFFECT_FIELDS),
  }
  status(("copied line %d"):format(song.selected_line_index - 1))   -- Renoise counts lines from 00
end

local function edit_paste(song)
  local copy = state.line_clipboard
  if not copy then
    status("nothing copied yet - use the Copy pad first")
    return
  end
  local line = song.selected_line
  restore(line.note_columns, copy.notes, NOTE_FIELDS)
  restore(line.effect_columns, copy.effects, EFFECT_FIELDS)
  status(("pasted at line %d"):format(song.selected_line_index - 1))
  advance(song)
end

-- Previous/next track, like Shift+Tab / Tab in the Pattern Editor. All
-- tracks (also send tracks and the master). Stops at the first/last one.
-- In edit mode on the buttons right of the pads (upper = previous).
function edit_track(song, direction)
  local target = song.selected_track_index + direction
  if target < 1 or target > #song.tracks then return end
  song.selected_track_index = target
  local name = song.tracks[target].name
  status(("track %02d: %s"):format(target, name))
end

-- Clone the current pattern to the next sequence position (a real copy, not
-- an alias) and go there, keeping the cursor line
local function edit_clone_pattern(song)
  local sequencer = song.sequencer
  local position = song.selected_sequence_index
  sequencer:clone_range(position, position)
  sequencer:make_range_unique(position + 1, position + 1)
  song.selected_sequence_index = position + 1
  status(("cloned position %02d to %02d (pattern %02d)"):format(
    position - 1, position, sequencer.pattern_sequence[position + 1] - 1))
end

-- New empty pattern after the current one, same length, and go there
local function edit_new_pattern(song)
  local sequencer = song.sequencer
  local position = song.selected_sequence_index
  local lines = song.selected_pattern.number_of_lines
  local pattern_index = sequencer:insert_new_pattern_at(position + 1)
  song.patterns[pattern_index].number_of_lines = lines
  song.selected_sequence_index = position + 1
  status(("new pattern %02d at position %02d"):format(pattern_index - 1, position))
end

local function edit_undo(song)
  if song:can_undo() then song:undo() else status("nothing to undo") end
end

local function edit_redo(song)
  if song:can_redo() then song:redo() else status("nothing to redo") end
end

-- Pad number (1-8 top row, 9-16 bottom row, left to right) -> function
local EDIT_PADS = {
  { name = "note-off",     colour = PAD_ORANGE,     run = edit_note_off },
  { name = "delete",       colour = PAD_RED,        run = edit_delete },
  { name = "insert line",  colour = PAD_GREEN,      run = edit_insert_line },
  { name = "delete line",  colour = PAD_ROSE,       run = edit_delete_line },
  { name = "transpose -1", colour = PAD_AZURE,      run = function(s) edit_transpose(s, -1) end },
  { name = "transpose +1", colour = PAD_AZURE,      run = function(s) edit_transpose(s, 1) end },
  { name = "clone pattern", colour = PAD_YELLOW,    run = edit_clone_pattern },
  { name = "redo",         colour = PAD_VIOLET,     run = edit_redo },
  { name = "record",       colour = PAD_WHITE,      run = edit_toggle_record },   -- blinks red while on
  { name = "play line",    colour = PAD_CHARTREUSE, run = edit_play_line },
  { name = "edit step -",  colour = PAD_BLUE,       run = function(s) edit_step(s, -1) end },
  { name = "edit step +",  colour = PAD_BLUE,       run = function(s) edit_step(s, 1) end },
  { name = "copy line",    colour = PAD_MAGENTA,    run = edit_copy },
  { name = "paste line",   colour = PAD_MAGENTA,    run = edit_paste },
  { name = "new pattern",  colour = PAD_YELLOW,     run = edit_new_pattern },
  { name = "undo",         colour = PAD_VIOLET,     run = edit_undo },
}
local EDIT_PAD_RECORD = 9

function run_edit_pad(song, pad)
  local entry = EDIT_PADS[pad]
  if not entry then return end
  local ok, err = pcall(entry.run, song)
  if not ok then
    log("edit " .. entry.name .. ": " .. tostring(err))
    status(entry.name .. " not possible here")
  end
end

function edit_pad_colour(song, pad)
  if pad == EDIT_PAD_RECORD and song.transport.edit_mode then return PAD_RED + PAD_BLINK end
  return EDIT_PADS[pad].colour
end

end   -- do (edit mode pads)

local PATTERN_EDITOR_FRAME = 1
local MIXER_FRAME = 2

--------------------------------------------------------------------------------
-- Edit mode knobs: the sub columns at the cursor.
--   1 note  2 instrument  3 volume  4 panning  5 delay
--   6 effect command  7 effect amount  8 column (note columns, then effect columns)
-- In an effect column, knobs 6 / 7 edit that effect column instead.
-- The knobs are absolute (knob halfway = volume 40). With soft takeover on,
-- a knob first has to reach the value at the cursor (pick-up) before it
-- writes; after moving the cursor it has to pick up the new value. Empty
-- values have nothing to pick up: the knob writes straight away.
--------------------------------------------------------------------------------

local handle_edit_knob
do   -- scoped: the main chunk is limited to 200 local variables

-- Local FX column (in the note column): sample and instrument commands
local SAMPLE_FX = { "0A", "0U", "0D", "0G", "0V", "0I", "0O", "0T", "0C", "0S",
  "0B", "0E", "0N", "0M", "0Z", "0Q", "0Y", "0R" }
-- Master FX (effect) column: also device and global commands
local MASTER_FX = { "0A", "0U", "0D", "0G", "0V", "0I", "0O", "0T", "0C", "0S",
  "0B", "0E", "0N", "0M", "0Z", "0Q", "0Y", "0R", "0L", "0P", "0W", "0X", "0J",
  "ZT", "ZL", "ZK", "ZG", "ZB", "ZD" }
local EMPTY = 255   -- empty instrument / volume / panning

-- 0..1 -> integer 0..max, knob middle (64) = exactly half (40 for 0..80)
local function scaled(max)
  return function(input) return math.floor(input * max + 1e-6) end
end

-- 0..1 -> integer 0..max in equal steps (notes, instruments, lists)
local function stepped(max)
  return function(input) return math.min(max, math.floor(input * (max + 1))) end
end

-- the inverse of the two: an integer value back to a position 0..1 (the middle
-- of its step for stepped), for the "scale" takeover
local function scaled_norm(max)
  return function(value) return value / max end
end
local function stepped_norm(max)
  return function(value) return (value + 0.5) / (max + 1) end
end

local function hex(value) return ("%02X"):format(value) end

-- Write only when the value changes (no undo steps for nothing)
local function write(object, key, value)
  if object[key] ~= value then object[key] = value end
end

local function index_of(list, item)
  for i, entry in ipairs(list) do
    if entry == item then return i end
  end
  return nil
end

-- Each knob returns a description of what it edits at the cursor:
--   current  value now (nil = empty, no pick-up needed)
--   value    knob input 0..1 -> value
--   apply    writes a value
--   text     value -> status text
-- or nil plus a message when there is nothing to edit.

local function note_column_or_message(song)
  local column = song.selected_note_column
  if not column then return nil, "select a note column first" end
  return column
end

local function knob_note(song)
  local column, message = note_column_or_message(song)
  if not column then return nil, message end
  local note = column.note_value
  return {
    current = (note <= NOTE_MAX) and note or nil,
    value = stepped(NOTE_MAX),
    norm = stepped_norm(NOTE_MAX),
    apply = function(v)
      write(column, "note_value", v)
      -- a new note gets the selected instrument, like typing it
      if column.instrument_value == EMPTY then
        write(column, "instrument_value", song.selected_instrument_index - 1)
      end
    end,
    text = function(v) return "note " .. note_name(v) end,
  }
end

local function knob_instrument(song)
  local column, message = note_column_or_message(song)
  if not column then return nil, message end
  local current = column.instrument_value
  if current == EMPTY or current >= #song.instruments then current = nil end
  return {
    current = current,
    value = stepped(#song.instruments - 1),
    norm = stepped_norm(#song.instruments - 1),
    apply = function(v) write(column, "instrument_value", v) end,
    text = function(v)
      return ("instrument %s %s"):format(hex(v), song.instruments[v + 1].name)
    end,
  }
end

-- volume / panning: 00..80; higher values are commands or empty (no pick-up)
local function knob_level(song, key, visible, label)
  local column, message = note_column_or_message(song)
  if not column then return nil, message end
  local current = column[key]
  return {
    current = (current <= 0x80) and current or nil,
    value = scaled(0x80),
    norm = scaled_norm(0x80),
    apply = function(v)
      song.selected_track[visible] = true
      write(column, key, v)
    end,
    text = function(v)
      return label .. " " .. hex(v) .. ((key == "panning_value" and v == 0x40) and " (center)" or "")
    end,
  }
end

local function knob_volume(song) return knob_level(song, "volume_value", "volume_column_visible", "volume") end
local function knob_panning(song) return knob_level(song, "panning_value", "panning_column_visible", "panning") end

local function knob_delay(song)
  local column, message = note_column_or_message(song)
  if not column then return nil, message end
  local current = column.delay_value
  return {
    current = (current > 0) and current or nil,   -- 00 = no delay
    value = scaled(0xFF),
    norm = scaled_norm(0xFF),
    apply = function(v)
      song.selected_track.delay_column_visible = true
      write(column, "delay_value", v)
    end,
    text = function(v) return "delay " .. hex(v) end,
  }
end

-- Effect command: list position 0 = no command, 1.. = list entry
local function knob_fx_number(song)
  local effect = song.selected_effect_column
  if effect then
    return {
      current = index_of(MASTER_FX, effect.number_string),
      value = stepped(#MASTER_FX),
      norm = stepped_norm(#MASTER_FX),
      apply = function(v)
        if v == 0 then effect:clear() else write(effect, "number_string", MASTER_FX[v]) end
      end,
      text = function(v) return "effect " .. (MASTER_FX[v] or "(none)") end,
    }
  end
  local column, message = note_column_or_message(song)
  if not column then return nil, message end
  return {
    current = index_of(SAMPLE_FX, column.effect_number_string),
    value = stepped(#SAMPLE_FX),
    norm = stepped_norm(#SAMPLE_FX),
    apply = function(v)
      song.selected_track.sample_effects_column_visible = true
      if v == 0 then
        write(column, "effect_number_value", 0)
        write(column, "effect_amount_value", 0)
      else
        write(column, "effect_number_string", SAMPLE_FX[v])
      end
    end,
    text = function(v) return "effect " .. (SAMPLE_FX[v] or "(none)") end,
  }
end

local function knob_fx_amount(song)
  local effect = song.selected_effect_column
  local object, number_key, amount_key
  if effect then
    object, number_key, amount_key = effect, "number_string", "amount_value"
  else
    local column, message = note_column_or_message(song)
    if not column then return nil, message end
    object, number_key, amount_key = column, "effect_number_string", "effect_amount_value"
  end
  return {
    -- amount 00 counts as "not set yet" (e.g. a command just chosen with
    -- knob 6): nothing to pick up, the knob writes straight away
    current = (object[amount_key] > 0) and object[amount_key] or nil,
    value = scaled(0xFF),
    norm = scaled_norm(0xFF),
    apply = function(v)
      if not effect then song.selected_track.sample_effects_column_visible = true end
      write(object, amount_key, v)
    end,
    text = function(v) return ("effect %s%s"):format(object[number_key], hex(v)) end,
  }
end

-- Knob 8: column position inside the track (note columns, then effect columns)
local function knob_column(song)
  local track = song.selected_track
  local notes = track.visible_note_columns
  local total = notes + track.visible_effect_columns
  if total == 0 then return nil, "no columns" end
  local current
  if song.selected_effect_column then
    current = notes + song.selected_effect_column_index
  else
    current = song.selected_note_column_index
  end
  return {
    current = current,
    value = function(input) return math.min(total, math.floor(input * total) + 1) end,
    apply = function(v)
      if v == current then return end
      if v <= notes then
        song.selected_note_column_index = v
      else
        song.selected_effect_column_index = v - notes
      end
    end,
    text = function(v)
      if v <= notes then return "note column " .. v end
      return "effect column " .. (v - notes)
    end,
    -- moving the cursor is not an edit: the column knob never has to pick up
    no_pickup = true,
  }
end

local EDIT_KNOBS = { knob_note, knob_instrument, knob_volume, knob_panning, knob_delay,
  knob_fx_number, knob_fx_amount, knob_column }
local EDIT_KNOB_NAMES = { "note", "instrument", "volume", "panning", "delay",
  "effect", "effect amount", "column" }

-- What the knob edits: pattern, track, line and column at the cursor
local function cursor_key(song, knob)
  return ("%d:%d:%d:%d:%d:%d"):format(knob, song.selected_pattern_index,
    song.selected_track_index, song.selected_line_index,
    song.selected_note_column_index, song.selected_effect_column_index)
end

local function run_edit_knob(song, knob, input)
  local edit, message = EDIT_KNOBS[knob](song)
  if not edit then return message end

  local ts = state.takeover["edit knob " .. knob]
  if not ts then
    ts = {}
    state.takeover["edit knob " .. knob] = ts
  end
  local mode = prefs.takeover_mode.value
  local current = edit.current

  -- scale: the value moves toward the knob (empty values and the column knob
  -- have nothing to scale and are written at once, below)
  if mode == "scale" and not edit.no_pickup and current ~= nil then
    local previous = ts.last_input
    ts.last_input = input
    if previous == nil or input == previous then return edit.text(current) end
    -- the position without rounding, as long as the value is still the one we wrote
    local software = (ts.soft_value == current and ts.soft) or edit.norm(current)
    local new = scaled_takeover(software, previous, input)
    local wanted = edit.value(new)
    if wanted ~= current then edit.apply(wanted) end
    ts.soft, ts.soft_value = new, wanted
    return edit.text(wanted)
  end

  local wanted = edit.value(input)
  local target = cursor_key(song, knob)
  if ts.target ~= target or (ts.last_set and edit.current ~= ts.last_set) then
    -- other line or column, or changed elsewhere (typing, undo): pick up again
    ts.target = target
    ts.picked = false
    ts.last_set = nil
    ts.last_wanted = nil
  end

  if not ts.picked then
    if mode ~= "catch" or edit.no_pickup or current == nil
      or wanted == current
      or (ts.last_wanted and (ts.last_wanted - current) * (wanted - current) <= 0)
    then
      ts.picked = true
    end
  end
  ts.last_wanted = wanted

  if not ts.picked then
    return ("%s  -  turn %s to pick up"):format(edit.text(current),
      (wanted < current) and "right" or "left")
  end
  edit.apply(wanted)
  ts.last_set = wanted
  -- the column knob moves the cursor: keep it picked on the new column
  if edit.no_pickup then ts.target = cursor_key(song, knob) end
  return edit.text(wanted)
end

function handle_edit_knob(song, knob, input)
  local ok, result = pcall(run_edit_knob, song, knob, input)
  if not ok then
    log("edit knob " .. knob .. ": " .. tostring(result))
    status(EDIT_KNOB_NAMES[knob] .. " not possible here")
  elseif result then
    status(result)
  end
end

end   -- do (edit mode knobs)

return {
  MIXER_FRAME = MIXER_FRAME,
  PATTERN_EDITOR_FRAME = PATTERN_EDITOR_FRAME,
  edit_pad_colour = edit_pad_colour,
  edit_track = edit_track,
  handle_edit_knob = handle_edit_knob,
  move_line = move_line,
  note_name = note_name,
  run_edit_pad = run_edit_pad,
}
