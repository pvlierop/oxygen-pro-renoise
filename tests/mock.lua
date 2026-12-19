--[[============================================================================
Mock of the parts of the Renoise Lua API that main.lua uses, so the tool can
be tested outside Renoise (luajit or lua 5.1).

  local env = mock.new()   -- fresh Renoise + freshly loaded main.lua
  env.press_encoder()      -- send MIDI as the keyboard would
  env.tick()               -- run Renoise's idle loop (LEDs, sync)
  env.expect(cond, "what") -- fail the test with a message

Every test gets its own env: main.lua is loaded again each time, so no state
leaks between tests.
============================================================================]]--

local M = {}

-- Folder of the tool (this file is in <tool>/tests/)
local TESTS_DIR = (debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$")) or "."
local TOOL_DIR = TESTS_DIR .. "/.."

M.TOOL_DIR = TOOL_DIR

-- Renoise's extra math functions (used by the fader volume scale)
local function install_renoise_math()
  math.lin2db = function(v) if v <= 0 then return -200 end return 20 * math.log10(v) end
  math.db2lin = function(db) return 10 ^ (db / 20) end
  math.db2fader = function(min_db, max_db, db)
    if db <= min_db then return 0 end
    return (db - min_db) / (max_db - min_db)
  end
  math.fader2db = function(min_db, max_db, f) return min_db + f * (max_db - min_db) end
end

local NOTE_EMPTY, INSTRUMENT_EMPTY = 121, 255

local function note_column()
  local c = {}
  function c:clear()
    self.note_value = NOTE_EMPTY
    self.instrument_value = INSTRUMENT_EMPTY
    self.volume_value = 255
    self.panning_value = 255
    self.delay_value = 0
    self.effect_number_value = 0
    self.effect_amount_value = 0
  end
  function c:copy_from(other)
    for _, key in ipairs({ "note_value", "instrument_value", "volume_value", "panning_value",
      "delay_value", "effect_number_value", "effect_amount_value" }) do
      self[key] = other[key]
    end
  end
  c:clear()
  -- effect_number_string mirrors effect_number_value ("0S" <-> 0x001C)
  return setmetatable(c, {
    __index = function(t, k)
      if k == "effect_number_string" then
        local v = rawget(t, "effect_number_value")
        return M.fx_string(v)
      end
    end,
    __newindex = function(t, k, v)
      if k == "effect_number_string" then
        rawset(t, "effect_number_value", M.fx_value(v))
      else
        rawset(t, k, v)
      end
    end,
  })
end

-- Effect command strings: two characters 0-9 A-Z, value = c1 * 256 + c2
local CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
function M.fx_value(s)
  local a = CHARS:find(s:sub(1, 1), 1, true) - 1
  local b = CHARS:find(s:sub(2, 2), 1, true) - 1
  return a * 256 + b
end
function M.fx_string(v)
  local a, b = math.floor(v / 256), v % 256
  return CHARS:sub(a + 1, a + 1) .. CHARS:sub(b + 1, b + 1)
end

local function effect_column()
  local e = { number_string = "00", amount_value = 0 }
  function e:clear() self.number_string = "00"; self.amount_value = 0 end
  -- number_value mirrors number_string, both readable and writable
  setmetatable(e, {
    __index = function(t, k)
      if k == "number_value" then return M.fx_value(rawget(t, "number_string")) end
    end,
    __newindex = function(t, k, v)
      if k == "number_value" then rawset(t, "number_string", M.fx_string(v)) else rawset(t, k, v) end
    end,
  })
  return e
end

local function pattern_line()
  local l = { note_columns = {}, effect_columns = {} }
  for i = 1, 12 do l.note_columns[i] = note_column() end
  for i = 1, 8 do l.effect_columns[i] = effect_column() end
  function l:clear()
    for _, c in ipairs(self.note_columns) do c:clear() end
    for _, e in ipairs(self.effect_columns) do e:clear() end
  end
  function l:copy_from(other)
    for i, c in ipairs(self.note_columns) do c:copy_from(other.note_columns[i]) end
    for i, e in ipairs(self.effect_columns) do
      e.number_string = other.effect_columns[i].number_string
      e.amount_value = other.effect_columns[i].amount_value
    end
  end
  function l:note_column(i) return self.note_columns[i] end
  function l:effect_column(i) return self.effect_columns[i] end
  return l
end

local function parameter(name, value, min, max)
  return { name = name, value = value, value_min = min or 0, value_max = max or 1 }
end

local function track(kind, name, color)
  local t = {
    type = kind, name = name, color = color,
    mute_state = 1, solo_state = false,
    visible_note_columns = (kind == 1) and 2 or 0,
    visible_effect_columns = 1,
    min_note_columns = (kind == 1) and 1 or 0, max_note_columns = (kind == 1) and 12 or 0,
    min_effect_columns = (kind == 1) and 0 or 1, max_effect_columns = 8,
    volume_column_visible = false, panning_column_visible = false,
    delay_column_visible = false, sample_effects_column_visible = false,
    postfx_volume = parameter("Volume", 1, 0, 1.4125),
    postfx_panning = parameter("Panning", 0.5),
    devices = {},
  }
  function t:swap_devices_at(a, b) self.devices[a], self.devices[b] = self.devices[b], self.devices[a] end
  function t:mute() self.mute_state = 3 end
  function t:unmute() self.mute_state = 1 end
  return t
end

--- A fresh Renoise with a small song, and main.lua loaded into it.
--- opts.sequence: list of pattern indexes (default { 1, 2, 3, 1 })
function M.new(opts)
  opts = opts or {}
  local env = {
    statuses = {}, logs = {}, sent = {}, calls = {}, timers = {},
    idle = {}, theme_notifiers = {}, now = 1000,
    virtual_ms = 0, timer_ms = {}, timer_due = {},
    frame = 1, matrix_visible = false, mixer_detached = false, editor_detached = false,
    upper_visible = true, lower_visible = true, right_visible = true,
    theme_rgb = { 241, 106, 50 },   -- Renoise default theme "Selection_Back"
    platform = opts.platform or "LINUX", menu = {}, dialogs = {},
  }
  install_renoise_math()

  -- song ---------------------------------------------------------------------
  local SEQUENCER, MASTER = 1, 2
  local tracks = {
    track(SEQUENCER, "Drums", { 255, 0, 0 }),
    track(SEQUENCER, "Bass", { 0, 0, 255 }),
    track(MASTER, "Master", { 128, 128, 128 }),
  }
  local patterns = {}
  for p = 1, 4 do
    local pattern = { name = "", number_of_lines = (p == 2) and 16 or 64, lines = {} }
    for t = 1, #tracks do
      pattern.lines[t] = {}
      for l = 1, pattern.number_of_lines do pattern.lines[t][l] = pattern_line() end
    end
    patterns[p] = pattern
  end
  patterns[3].name = "drop"

  local transport = {
    playing = false, edit_mode = false, loop_pattern = false, metronome_enabled = false,
    edit_step = 1, octave = 4, playback_pos = { sequence = 1, line = 1 },
  }
  local function call(text) env.calls[#env.calls + 1] = text end
  function transport:start() self.playing = true; call("start") end
  function transport:stop() self.playing = false; call("stop") end
  function transport:start_at(pos)
    self.playing = true
    self.playback_pos = { sequence = pos[1], line = pos[2] }
    call(("start_at %d:%d"):format(pos[1], pos[2]))
  end
  function transport:trigger_sequence(p)
    self.playing = true
    self.playback_pos = { sequence = p, line = 1 }
    call("trigger " .. p)
  end
  function transport:set_scheduled_sequence(p) call("schedule " .. p) end
  function transport:add_scheduled_sequence(p) call("add " .. p) end

  local function instrument(name, macro_names)
    local macros = {}
    for i = 1, 8 do
      macros[i] = setmetatable({ name = macro_names and macro_names[i] or "", value = 0.5 }, {
        __index = function(t, k)
          if k == "value_string" then return ("%.1f"):format(rawget(t, "value") * 100) end
        end,
      })
    end
    return { name = name, macros = macros, macros_visible = false }
  end

  local sel = { note = 1, fx = 0 }
  local song = {
    tracks = tracks,
    patterns = patterns,
    instruments = {
      instrument("kick", { "click from", "body from", "click rate", "body rate",
        "release time", "release curve", "dist dry/wet", "LP freq" }),
      instrument("snare"), instrument("hat"),
    },
    transport = transport,
    sequencer = { pattern_sequence = opts.sequence or { 1, 2, 3, 1 } },
    selected_track_index = 1,
    selected_instrument_index = 1,
    selected_sequence_index = 1,
    selected_line_index = 1,
    selected_track_device_index = 0,
    undo_count = 0, redo_count = 0, triggered_line = nil,
  }
  function song:can_undo() return true end
  function song:undo() self.undo_count = self.undo_count + 1 end
  function song:can_redo() return true end
  function song:redo() self.redo_count = self.redo_count + 1 end
  function song:trigger_pattern_line(line)
    if transport.playing then error("playing") end
    self.triggered_line = line
  end

  local function current_lines()
    local pattern = patterns[song.sequencer.pattern_sequence[song.selected_sequence_index]]
    return pattern.lines[song.selected_track_index], pattern
  end

  setmetatable(song, {
    __index = function(t, k)
      if k == "selected_track" then return tracks[t.selected_track_index]
      elseif k == "selected_instrument" then return t.instruments[t.selected_instrument_index]
      elseif k == "selected_pattern_index" then return t.sequencer.pattern_sequence[t.selected_sequence_index]
      elseif k == "selected_pattern" then return select(2, current_lines())
      elseif k == "selected_pattern_track" then
        local lines = current_lines()
        return { line = function(_, i) return lines[i] end }
      elseif k == "selected_line" then return current_lines()[t.selected_line_index]
      elseif k == "selected_note_column_index" then return sel.note
      elseif k == "selected_effect_column_index" then return sel.fx
      elseif k == "selected_note_column" then
        if sel.fx > 0 or sel.note == 0 then return nil end
        return current_lines()[t.selected_line_index].note_columns[sel.note]
      elseif k == "selected_effect_column" then
        if sel.fx == 0 then return nil end
        return current_lines()[t.selected_line_index].effect_columns[sel.fx]
      elseif k == "selected_track_device" then
        return tracks[t.selected_track_index].devices[t.selected_track_device_index]
      end
    end,
    __newindex = function(t, k, v)
      if k == "selected_note_column_index" then sel.note = v; sel.fx = 0
      elseif k == "selected_effect_column_index" then sel.fx = v; sel.note = 0
      else rawset(t, k, v) end
    end,
  })
  env.song, env.transport, env.tracks, env.patterns, env.sel = song, transport, tracks, patterns, sel

  -- sequencer: clone (as an alias, like Renoise before make_range_unique),
  -- make unique (real copy), insert new empty pattern
  local function new_pattern(lines)
    local pattern = { name = "", number_of_lines = lines or 64, lines = {} }
    for t = 1, #tracks do
      pattern.lines[t] = {}
      for l = 1, 512 do pattern.lines[t][l] = pattern_line() end
    end
    patterns[#patterns + 1] = pattern
    return #patterns
  end
  local seq = song.sequencer
  function seq:clone_range(from, to)
    for i = to, from, -1 do table.insert(self.pattern_sequence, to + 1, self.pattern_sequence[i]) end
    call(("clone_range %d %d"):format(from, to))
  end
  function seq:make_range_unique(from, to)
    for i = from, to do
      local source = patterns[self.pattern_sequence[i]]
      local index = new_pattern(source.number_of_lines)
      for t = 1, #tracks do
        for l = 1, source.number_of_lines do patterns[index].lines[t][l]:copy_from(source.lines[t][l]) end
      end
      self.pattern_sequence[i] = index
    end
  end
  function seq:insert_new_pattern_at(position)
    local index = new_pattern(64)
    table.insert(self.pattern_sequence, position, index)
    return index
  end

  -- line access for tests: env.line(n) = line n of the selected track/pattern
  function env.line(n, track_index, sequence_index)
    local pattern = patterns[song.sequencer.pattern_sequence[sequence_index or song.selected_sequence_index]]
    return pattern.lines[track_index or song.selected_track_index][n]
  end

  -- application ----------------------------------------------------------------
  local window = setmetatable({}, {
    __index = function(_, k)
      if k == "active_middle_frame" then return env.frame
      elseif k == "pattern_matrix_is_visible" then return env.matrix_visible
      elseif k == "upper_frame_is_visible" then return env.upper_visible
      elseif k == "lower_frame_is_visible" then return env.lower_visible
      elseif k == "mixer_view_is_detached" then return env.mixer_detached
      elseif k == "instrument_editor_is_detached" then return env.editor_detached
      elseif k == "right_frame_is_visible" then return env.right_visible end
    end,
    __newindex = function(_, k, v)
      if k == "active_middle_frame" then env.frame = v
      elseif k == "pattern_matrix_is_visible" then env.matrix_visible = v
      elseif k == "upper_frame_is_visible" then env.upper_visible = v
      elseif k == "lower_frame_is_visible" then env.lower_visible = v
      elseif k == "right_frame_is_visible" then env.right_visible = v end
    end,
  })
  local app = {
    window = window,
    theme = setmetatable({}, { __index = function(_, k)
      if k == "colors" then
        return { selection_back = { env.theme_rgb[1], env.theme_rgb[2], env.theme_rgb[3] } }
      end
    end }),
    theme_observable = { add_notifier = function(_, f) env.theme_notifiers[#env.theme_notifiers + 1] = f end },
  }
  function app:show_status(text) env.statuses[#env.statuses + 1] = text end
  function app:show_custom_dialog(title, content)
    local dialog = { title = title, content = content, visible = true }
    function dialog:show() self.visible = true end
    function dialog:close() self.visible = false end
    env.dialogs[#env.dialogs + 1] = dialog
    return dialog
  end

  local function observable() return { add_notifier = function() end } end

  local function output_device(name)
    return {
      is_open = true,
      close = function(self) self.is_open = false end,
      send = function(_, message) env.sent[#env.sent + 1] = { port = name, message = message } end,
    }
  end

  local prefs_doc
  _G.renoise = {
    Track = { MUTE_STATE_ACTIVE = 1, TRACK_TYPE_SEQUENCER = 1, TRACK_TYPE_MASTER = 2,
      TRACK_TYPE_SEND = 3, TRACK_TYPE_GROUP = 4 },
    Transport = { PLAYMODE_CONTINUE_PATTERN = 2 },
    SongPos = function(sequence, line) return { sequence, line } end,
    Document = { create = function() return function(defaults)
      local doc = {}
      for k, v in pairs(defaults) do doc[k] = { value = v } end
      for k, v in pairs(opts.prefs or {}) do doc[k].value = v end   -- as if loaded from preferences.xml
      prefs_doc = doc
      return doc
    end end },
    song = function() return song end,
    app = function() return app end,
    Midi = {
      available_input_devices = function()
        return { "Oxygen Pro 49 USB MIDI", "Oxygen Pro 49 Mackie/HUI" }
      end,
      available_output_devices = function()
        return opts.outputs or { "Oxygen Pro 49 Mackie/HUI", "Midi Through Port-0" }
      end,
      create_input_device = function(name, callback)
        if name:find("Mackie", 1, true) then env.midi_in = callback end
        return { is_open = true, close = function(self) self.is_open = false end }
      end,
      create_output_device = output_device,
      devices_changed_observable = function() return observable() end,
    },
  }
  local tool = {
    -- not a folder: the tool's log file can't be written, so tests leave
    -- no oxygen.log behind (log() also prints; the mock collects that)
    bundle_path = "/dev/null/oxygen-tests",
    app_idle_observable = { add_notifier = function(_, f) env.idle[#env.idle + 1] = f end },
    app_new_document_observable = observable(),
    app_release_document_observable = observable(),
    add_menu_entry = function(_, entry) env.menu[entry.name] = entry end,
    add_keybinding = function() end,
    add_timer = function(_, f, ms)
      env.timers[f] = true
      env.timer_ms[f] = ms or 0
      env.timer_due[f] = env.virtual_ms + (ms or 0)
    end,
    remove_timer = function(_, f) env.timers[f] = nil; env.timer_due[f] = nil end,
    has_timer = function(_, f) return env.timers[f] ~= nil end,
  }
  renoise.tool = function() return tool end
  -- a generic ViewBuilder: every view is a plain table with its properties and
  -- children; views with an id are found in vb.views
  renoise.ViewBuilder = function()
    local vb = { views = {} }
    return setmetatable(vb, { __index = function(_, name)
      return function(_, props)
        props = props or {}
        props.kind = name
        if props.id then vb.views[props.id] = props end
        return props
      end
    end })
  end
  os.platform = function() return env.platform end

  -- clock and output under test control
  os.time = function() return env.now end
  _G.print = function(...) env.logs[#env.logs + 1] = table.concat({ ... }, " ") end

  -- like Renoise: modules are found in the tool folder, and every test loads them fresh
  package.path = TOOL_DIR .. "/?.lua;" .. package.path
  for name in pairs(package.loaded) do
    if name:find("^oxygen_pro%.") then package.loaded[name] = nil end
  end
  dofile(TOOL_DIR .. "/main.lua")
  env.prefs = prefs_doc

  -- helpers ------------------------------------------------------------------

  -- Renoise's idle loop; several rounds because the tool sends at most a few
  -- LED messages per round
  function env.tick(rounds)
    for _ = 1, rounds or 8 do
      for _, f in ipairs(env.idle) do f() end
    end
  end

  -- run (and remove) every pending timer: "the time ran out"
  -- let time pass: timers that are due fire (and repeat, as Renoise timers do,
  -- unless their handler removes them)
  function env.advance(ms)
    local target = env.virtual_ms + ms
    while true do
      local next_f, next_due
      for f, due in pairs(env.timer_due) do
        if env.timers[f] and due <= target and (not next_due or due < next_due) then next_f, next_due = f, due end
      end
      if not next_f then break end
      env.virtual_ms = math.max(env.virtual_ms, next_due)
      env.timer_due[next_f] = next_due + math.max(1, env.timer_ms[next_f])   -- repeats unless removed
      next_f()
    end
    env.virtual_ms = target
  end

  function env.fire_timers()
    local list = {}
    for f in pairs(env.timers) do list[#list + 1] = f end
    for _, f in ipairs(list) do f() end
  end

  function env.midi(message) env.midi_in(message) end
  function env.cc(number, value, channel)
    env.midi_in({ 0xB0 + (channel or 1) - 1, number, value })
  end
  function env.pad(note) env.midi_in({ 0x90, note, 100 }); env.midi_in({ 0x80, note, 0 }) end
  function env.pad_down(note) env.midi_in({ 0x90, note, 100 }) end
  function env.pad_up(note) env.midi_in({ 0x80, note, 0 }) end
  function env.knob(k, value) env.cc(21 + k, value) end
  function env.fader(f, value) env.cc(11 + f, value) end
  function env.turn(clicks) for _ = 1, math.abs(clicks) do env.cc(103, clicks > 0 and 65 or 63) end end
  function env.press_encoder() env.cc(102, 127); env.cc(102, 0) end
  function env.hold(cc, fn, channel) env.cc(cc, 127, channel); fn(); env.cc(cc, 0, channel) end
  function env.set_mode(mode)
    for _ = 1, 3 do
      if env.status():find("Pads: " .. mode:sub(1, 1):upper() .. mode:sub(2), 1, true) then return end
      env.press_encoder()
    end
    error("could not reach " .. mode .. " mode")
  end

  function env.status() return env.statuses[#env.statuses] or "" end

  -- the settings window: opens it and returns every text in it, and the views by id
  function env.open_settings()
    env.menu["Main Menu:Tools:Oxygen Pro:Settings..."].invoke()
    local dialog = env.dialogs[#env.dialogs]
    local texts, views = {}, {}
    local function walk(view)
      if type(view) ~= "table" then return end
      if view.id then views[view.id] = view end
      if view.kind == "text" and view.text then texts[#texts + 1] = view end
      for _, child in ipairs(view) do walk(child) end
    end
    walk(dialog.content)
    env.tick()    -- the idle loop refreshes the window
    return dialog, texts, views
  end
  function env.last_call() return env.calls[#env.calls] end

  -- last LED value sent for a pad note (channel 1 = normal, 3 = DAW layer)
  function env.led(note, channel)
    local status_byte = 0x90 + (channel or 1) - 1
    local value
    for _, s in ipairs(env.sent) do
      local m = s.message
      if s.port:find("Mackie", 1, true) and m[1] == status_byte and m[2] == note then value = m[3] end
    end
    return value
  end

  -- messages forwarded to Midi Through (pad notes)
  function env.forwarded()
    local list = {}
    for _, s in ipairs(env.sent) do
      if not s.port:find("Mackie", 1, true) then list[#list + 1] = s.message end
    end
    return list
  end

  function env.expect(condition, message)
    if not condition then
      error(("%s\n      status: %s\n      last call: %s"):format(
        message, env.status(), tostring(env.last_call())), 2)
    end
  end

  env.tick()   -- connect
  if not opts.allow_unconnected then
    env.expect(env.midi_in ~= nil, "tool did not connect to the keyboard")
  end
  return env
end

-- Pad notes as the keyboard sends them: top row left to right, then bottom row
M.TOP = { 40, 41, 42, 43, 48, 49, 50, 51 }
M.BOTTOM = { 36, 37, 38, 39, 44, 45, 46, 47 }

-- Pad colour values (the keyboard's palette)
M.COLOUR = { off = 0, red = 3, orange = 11, green = 12, chartreuse = 14, yellow = 15,
  rose = 35, azure = 44, blue = 48, violet = 50, magenta = 51, cyan = 56, aqua = 60,
  white = 63, blink = 64 }

return M
