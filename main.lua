--[[============================================================================
Oxygen Pro control surface for Renoise (tested on the M-Audio Oxygen Pro 49)

Uses the same protocol as Bitwig's and Ableton's own Oxygen Pro integration:
at connect the tool sends an identity request plus five M-Audio SysEx commands
that put the keyboard in DAW mode with software-controlled LEDs. No manual
DAW select is needed. All control data runs over the third MIDI port, which
ALSA names "Oxygen Pro 49 Mackie/HUI". Keys stay on "Oxygen Pro 49 USB MIDI"
and are configured in Renoise's own MIDI preferences as usual.

Protocol (verified on the hardware, see Bitwig's
com.bitwig.extensions.controllers.maudio.oxygenpro sources):
  Faders 1-8        CC 12-19, ch 1, 0-127  -> post-FX volume, tracks in bank
  Master fader      CC 41, ch 1, 0-127     -> master post-FX volume
  Knobs 1-8         CC 22-29, ch 1, 0-127  -> depends on knob mode
  Mixer buttons     CC 32-39, ch 1         -> one message per press (the
                                              keyboard alternates 127/0)
  Mixer button LEDs CC 32-39, ch 1, 127/0  -> sent by this tool
  Button mode       CC 57 off, 58 rec, 59 select, 60 mute, 61 solo (ch 16)
  Knob mode         CC 83 volume, 85 pan, 86 device, 87 sends (ch 16)
  Bank left/right   CC 110 / 111, ch 1, 127 = pressed, 0 = released
                    -> previous/next bank of 8 tracks (selects its first track)
  Transport         CC 114 loop, 115 rewind, 116 forward, 117 stop,
                    118 play, 119 record, 106 metronome (ch 1)
  Back              CC 104, ch 1 (127 held, 0 released)
  Shift             CC 105, ch 13 (127 held, 0 released)
  Pads              notes 40-43 48-51 (top row), 36-39 44-47 (bottom row),
                    ch 1; LED = note-on with velocity = colour
                    (R + 4*G + 16*B, each 0-3; +64 blinks)

Pads (encoder short press cycles the mode: instrument -> edit -> pattern -> instrument;
the tool starts in instrument mode):
  instrument  play notes in a linear layout: bottom row = 8 notes from the
              left, top row = the next 8 (default C-3 .. D#4 in Renoise
              notation). The two buttons right of the pads (CC 107 / 108)
              shift the pads an octave up / down; the setting is saved.
              The tool forwards the notes to a virtual MIDI port (Linux:
              "Midi Through", macOS: "IAC Driver", Windows: loopMIDI);
              add its input side as a MIDI input in Renoise so pads
              play and record like the keys (selected instrument, selected
              track). LEDs show the selected track's colour; white while a
              pad is held.
  edit mode   pattern editing at the cursor (switches to the Pattern Editor):
              top     Note-off | Delete | Insert line | Delete line |
                      Transpose -1 | Transpose +1 | Clone pattern | Redo
              bottom  Record on/off | Play line | Edit step - | Edit step + |
                      Copy line | Paste line | New pattern | Undo
              Buttons right of the pads = previous / next track (upper /
              lower), like Shift+Tab / Tab (knob 8 picks the column).
              Knobs (absolute, with soft takeover / pick-up) edit the cursor:
              1 note  2 instrument  3 volume  4 panning  5 delay
              6 effect command  7 effect amount  8 column
              (in an effect column, 6 / 7 edit that column)
  pattern mode  pads = a page of 16 sequence positions (page 1 = 00-15: 00 top
              left, 15 bottom right; page 2 = 16-31, ...):
              tap = queue (starts when the current pattern ends),
              double tap = jump now, stopped: tap = play from there.
              theme selection colour (orange) = playing, blinking = queued,
              white = other, off = beyond the end of the song.
              Lower button right of the pads + pad = play now from the
              current line; upper button + pads = schedule several.
              << / >> = previous / next page. The pads follow playback onto
              the next page, unless you flipped away yourself.
              The encoder = views.
  Back held   device control for the selected track:
              top row     select device 1-8 of the DSP chain
                          (orange = selected, white = others, red = bypassed)
                          double tap = bypass on / off (on release of the
                          second press); hold one pad and tap another =
                          the two devices swap places
              bottom row  follows the knob mode, selected pad in the mode
                          colour (Pan cyan, Device blue, Sends magenta),
                          others white; dark in the instrument editor.
                          Edit mode: column setup of the selected track
                          (volume / panning / delay / local FX column on or
                          off, note and effect columns fewer / more).
                          Device: parameter pages. Pan: pan of the
                          selected track as a bar from the centre (pad 4).
                          Sends: send amount of the selected track as a level
                          bar, pad 1 = 0% ... pad 8 = 100%; a tap sets that level.
              Back + turn Device mode: previous / next preset of the selected
                          device. Pan / Sends mode: pan / send amount of
                          the selected track (2% per click).

Button modes:
  rec     select the track and toggle edit mode (Renoise has no per-track
          record arm); LED = track being recorded into
  select  select the track; LED = selected track
  mute    toggle mute; LED = muted tracks
  solo    toggle solo; LED = soloed tracks
  off     buttons do nothing; LEDs off

Knob modes (all with soft takeover, the knobs are absolute):
  (instrument editor showing: the 8 instrument macros, in every mode)
  volume  post-FX volume of the 8 tracks in the bank
  pan     post-FX panning of the 8 tracks in the bank
  sends   "Amount" of the first send device on each of the 8 tracks
  device  parameters 1-8 of the selected device in the DSP chain;
          Back + bottom pads = parameter page

Encoder (CC 103, ch 1, >64 = right, <64 = left; push = CC 102):
  turn          instrument mode: previous/next main view (Pattern Editor, Mixer,
                Phrases, Keyzones, Sampler, Modulation, Effects, Plugin, MIDI)
                edit mode: cursor up/down (x1 slow, x2 normal, x4 fast, x8 very fast)
                pattern mode: views too (like instrument mode)
  hold + turn   previous/next instrument
  short press   (without turning) next pad mode: instrument -> edit -> pattern

Not usable (handled inside the keyboard, never sent to the computer):
  Shift + bank       arp lock / pad lock
  Shift + << / >>    sent as computer keystrokes (USB keyboard function)
  Back + any button  the keyboard swallows Back (Back + pads does work)

Transport:
  play    start / stop playback         stop     stop (again: panic)
  record  toggle edit mode              loop     toggle pattern loop
  rewind  previous pattern (sequence)   forward  next pattern (sequence)
          (nothing at the first/last pattern)
  metro   toggle metronome

LEDs are recalculated from the song on every idle tick and only changes are
sent, so mouse edits, undo, adding/removing tracks etc. are always reflected.
============================================================================]]--

--------------------------------------------------------------------------------
-- Constants
--------------------------------------------------------------------------------

local DEVICE_MATCH = "Oxygen Pro"
local PORT_MATCH = "Mackie/HUI"
-- Pad notes are forwarded to a virtual MIDI port that Renoise listens to as an
-- input. Looked for in this order: Linux (ALSA), macOS (IAC driver, to be
-- switched on in Audio MIDI Setup), Windows (loopMIDI, a separate program).
local THROUGH_MATCHES = { "Midi Through", "IAC Driver", "loopMIDI" }

local BANK_SIZE = 8

-- MIDI status bytes
local NOTE_OFF_CH1 = 0x80
local NOTE_ON_CH1 = 0x90
local NOTE_ON_CH3 = 0x92          -- pad LEDs of the locked DAW pad layer
local POLY_AT_CH1 = 0xA0
local CHANNEL_AT_CH1 = 0xD0
local CC_CH1 = 0xB0
local CC_CH13 = 0xBC
local CC_CH16 = 0xBF

-- Pads: top row left to right, then bottom row left to right
local PAD_NOTES = { 40, 41, 42, 43, 48, 49, 50, 51, 36, 37, 38, 39, 44, 45, 46, 47 }
local PAD_INDEX = {}
for i, note in ipairs(PAD_NOTES) do PAD_INDEX[note] = i end

-- Pad colours: the keyboard's fixed palette (tested on the hardware; other
-- values show as off, there are no brightness levels). +64 = blink.
local PAD_OFF = 0
local PAD_RED = 3
local PAD_ORANGE = 11
local PAD_GREEN = 12
local PAD_CHARTREUSE = 14
local PAD_YELLOW = 15
local PAD_ROSE = 35
local PAD_AZURE = 44
local PAD_BLUE = 48
local PAD_VIOLET = 50
local PAD_MAGENTA = 51
local PAD_CYAN = 56
local PAD_AQUA = 60
local PAD_WHITE = 63
local PAD_BLINK = 64

-- Pad note range: 16 pads, base note in whole octaves within 0..119
local PAD_BASE_MIN = 0
local PAD_BASE_MAX = 119 - 15

-- Channel 1 controllers
local CC_FADER_FIRST = 12        -- 12..19
local CC_KNOB_FIRST = 22         -- 22..29
local CC_MASTER = 41
local CC_BUTTON_FIRST = 32       -- 32..39
local CC_FOLD_FRAMES = 0         -- 4th pad and the whole top row of the Shift/DAW pads (127 on press)
local CC_ENCODER = 103
local CC_ENCODER_PUSH = 102
local CC_BACK = 104
local CC_METRONOME = 106
local CC_PAD_OCTAVE_UP = 107     -- upper button right of the pads
local CC_PAD_OCTAVE_DOWN = 108   -- lower button right of the pads
local CC_BANK_LEFT = 110
local CC_BANK_RIGHT = 111
local CC_LOOP = 114
local CC_REWIND = 115
local CC_FORWARD = 116
local CC_STOP = 117
local CC_PLAY = 118
local CC_RECORD = 119

-- Channel 13
local CC_SHIFT = 105

-- Channel 16: mixer button mode and knob mode
local BUTTON_MODE_BY_CC = {
  [57] = "off",
  [58] = "rec",
  [59] = "select",
  [60] = "mute",
  [61] = "solo",
}
local KNOB_MODE_BY_CC = {
  [83] = "volume",
  [85] = "pan",
  [86] = "device",
  [87] = "sends",
}

local LED_ON = 127
local LED_OFF = 0

-- Startup: identity request + DAW mode, control modes, LED control on,
-- LED mode = software (same sequence Bitwig sends)
local function oxygen_command(id, arg)
  return { 0xF0, 0x00, 0x01, 0x05, 0x7F, 0x00, 0x00, id, 0x00, 0x01, arg, 0xF7 }
end
local INIT_SYSEX = {
  { 0xF0, 0x7E, 0x7F, 0x06, 0x01, 0xF7 },
  oxygen_command(0x6D, 2),
  oxygen_command(0x6E, 2),
  oxygen_command(0x6E, 7),
  oxygen_command(0x6B, 1),
  oxygen_command(0x6C, 3),
}

-- Volume curve: dB-scaled like Renoise's mixer faders
local FADER_MIN_DB = -96

-- Soft takeover: a control grabs a parameter when it is this close (0..1)
-- or when it crosses the current value
local PICKUP_RANGE = 0.03

-- Resend all LEDs this often (seconds)
local LED_RESYNC_SECONDS = 3

-- Retry interval when the keyboard is not connected (seconds)
local CONNECT_RETRY_SECONDS = 2

local MUTE_ACTIVE = renoise.Track.MUTE_STATE_ACTIVE
local TRACK_MASTER = renoise.Track.TRACK_TYPE_MASTER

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

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------

local state = {
  midi_in = nil,
  midi_out = nil,
  through_out = nil,      -- virtual MIDI port output for pad notes
  bank = 0,               -- offset into the bankable track list (0, 8, 16, ...)
  button_mode = "rec",    -- the keyboard starts in rec mode (as in Bitwig)
  knob_mode = "device",   -- ... and in device knob mode
  param_page = 0,         -- device mode: offset of the first parameter (0, 8, ...)
  param_device = nil,     -- device mode: "track:device" the page belongs to
  shift = false,
  back_held = false,      -- Back held: pads control devices
  pad_down = {},          -- pad note -> true while pressed
  sounding = {},          -- pad note -> true while forwarded as note-on
  pad_mode = "instrument", -- start mode. "instrument" = play notes, "edit" = edit functions, "pattern" = sequence
  pattern_queue = nil,      -- pattern mode: { list = positions in order, from, line }
  pattern_page = 0,         -- pattern mode: page of 16 positions on the pads (0 = 00-15)
  pattern_follow = true,    -- pattern mode: pads follow the playing pattern's page
  pattern_add_held = false, -- pattern mode: upper button right of the pads held
  pattern_line_held = false,-- pattern mode: lower button right of the pads held
  encoder_held = false,   -- encoder pushed down right now
  encoder_turned = false, -- turned while pushed (hold + turn = instruments)
  leds = {},              -- button CC -> last value sent
  pad_leds = {},          -- pad note -> last colour sent
  daw_leds = {},          -- locked DAW pad layer: pad note -> last colour sent
  takeover = {},          -- control name -> soft takeover state
  last_selected = nil,
  last_resync = 0,
  last_connect_try = -math.huge,
  force_reconnect = false,
}

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- Messages and errors also go to a log file next to the tool, because
-- print() output only appears in Renoise's Scripting Terminal.
local LOG_FILE = (function()
  local base = renoise.tool().bundle_path or ""
  if base ~= "" and not base:match("[/\\]$") then base = base .. "/" end
  return base .. "oxygen.log"
end)()
local LOG_MAX_BYTES = 200000

local function log(text)
  print("Oxygen Pro: " .. text)
  pcall(function()
    local size = 0
    local probe = io.open(LOG_FILE, "r")
    if probe then size = probe:seek("end") or 0; probe:close() end
    local file = io.open(LOG_FILE, size > LOG_MAX_BYTES and "w" or "a")
    if file then
      file:write(os.date("%Y-%m-%d %H:%M:%S  ") .. text .. "\n")
      file:close()
    end
  end)
end

local function status(text)
  renoise.app():show_status("Oxygen Pro: " .. text)
end

-- "WINDOWS", "MACINTOSH" or "LINUX"
local function platform_name()
  local ok, name = pcall(os.platform)
  return ok and name or "LINUX"
end

-- How the tool sends to the keyboard. aseqsend only exists on Linux, so
-- everywhere else the output always goes through Renoise's MIDI output.
local function output_method_in_use()
  if platform_name() ~= "LINUX" then return "renoise" end
  return prefs.output_method.value
end

local function current_song()
  local ok, song = pcall(renoise.song)
  if ok then return song end
  return nil
end

-- All tracks except the master, in Renoise order (sequencer/group tracks,
-- then send tracks). The master has its own fader.
local function bankable_tracks(song)
  local list = {}
  for index, track in ipairs(song.tracks) do
    if track.type ~= TRACK_MASTER then
      list[#list + 1] = index
    end
  end
  return list
end

local function master_track_index(song)
  for index, track in ipairs(song.tracks) do
    if track.type == TRACK_MASTER then
      return index
    end
  end
end

local function max_bank(list)
  if #list == 0 then return 0 end
  return math.floor((#list - 1) / BANK_SIZE) * BANK_SIZE
end

local function slot_track_index(list, slot)
  return list[state.bank + slot]
end

-- Output to the keyboard does NOT go through Renoise's MIDI output.
-- Any script output to the keyboard port through Renoise makes Renoise's ALSA
-- scheduler fail ("Failed to flush the ALSA sequencer event queue: Bad
-- address", then "No space left on device"), and Renoise then crashes when it
-- closes the ALSA sequencer on exit. So messages are queued and written with
-- ALSA's "aseqsend" (alsa-utils): one synchronous call per flush with all
-- queued messages, which keeps them in order.
-- Fallback when aseqsend is not available: Renoise's MIDI output, rate
-- limited (OUTPUT_BUDGET per idle tick, a SysEx counts as SYSEX_COST).
local OUTPUT_BUDGET = 8
local SYSEX_COST = 4

local out_queue = {}
local out_queue_head = 1
local out_budget = OUTPUT_BUDGET

local function message_cost(message)
  return (message[1] == 0xF0) and SYSEX_COST or 1
end

local function messages_hex(messages, first, last)
  local bytes = {}
  for i = first, last do
    for _, byte in ipairs(messages[i]) do
      bytes[#bytes + 1] = ("%02X"):format(byte)
    end
  end
  return table.concat(bytes, " ")
end

-- write messages first..last of a list to the keyboard via aseqsend.
-- state.out_address is validated as digits:digits and the data is hex,
-- so the command line is shell-safe.
local function aseqsend_write(messages, first, last)
  if first > last then return true end
  local command = ("aseqsend -p %s '%s' >/dev/null 2>&1"):format(
    state.out_address, messages_hex(messages, first, last))
  local ok = pcall(os.execute, command)
  return ok
end

-- send queued messages: all at once via aseqsend, or within the budget of
-- this tick via Renoise
local function drain_output()
  local count = #out_queue   -- no holes: entries are never set to nil
  if out_queue_head > count then return end

  if state.out_address then
    aseqsend_write(out_queue, out_queue_head, count)
    out_queue = {}
    out_queue_head = 1
    return
  end

  while out_queue_head <= count do
    local message = out_queue[out_queue_head]
    local cost = message_cost(message)
    if cost > out_budget then return end
    out_budget = out_budget - cost
    out_queue_head = out_queue_head + 1
    if state.midi_out and state.midi_out.is_open then
      state.midi_out:send(message)
    end
  end
  out_queue = {}
  out_queue_head = 1
end

-- called at the start of every idle tick
local function refill_output_budget()
  out_budget = OUTPUT_BUDGET
  drain_output()
end

local function clear_output_queue()
  out_queue = {}
  out_queue_head = 1
end

local function output_available()
  return state.out_address ~= nil or (state.midi_out ~= nil and state.midi_out.is_open)
end

-- queue a message; it goes out at the next drain_output() (end of the MIDI
-- callback or idle tick), or right away on the Renoise fallback path
local function send(message)
  if not output_available() then return end
  out_queue[#out_queue + 1] = message
  if not state.out_address then drain_output() end
end

-- Pad notes to the virtual MIDI port (Renoise listens there). Not queued:
-- single notes, and their timing matters.
local function forward(message)
  if state.through_out and state.through_out.is_open then
    state.through_out:send(message)
  end
end

--------------------------------------------------------------------------------
-- Parameter scaling and soft takeover
--------------------------------------------------------------------------------

-- Volume parameters: dB-scaled fader law
local VOLUME_SCALE = {
  to_norm = function(param, value)
    if value <= 0 then return 0 end
    local max_db = math.lin2db(param.value_max)
    local f = math.db2fader(FADER_MIN_DB, max_db, math.lin2db(value))
    return math.max(0, math.min(1, f))
  end,
  from_norm = function(param, f)
    if f <= 0 then return 0 end
    local max_db = math.lin2db(param.value_max)
    local value = math.db2lin(math.fader2db(FADER_MIN_DB, max_db, f))
    return math.max(param.value_min, math.min(param.value_max, value))
  end,
}

-- Everything else: linear between value_min and value_max
local LINEAR_SCALE = {
  to_norm = function(param, value)
    local range = param.value_max - param.value_min
    if range <= 0 then return 0 end
    return (value - param.value_min) / range
  end,
  from_norm = function(param, f)
    return param.value_min + f * (param.value_max - param.value_min)
  end,
}

-- Apply a 0..1 control value to a parameter. `control` names the physical
-- control ("fader 3", "knob 1"), `target` identifies what it is attached to;
-- when the target changes or the value is changed elsewhere (mouse,
-- automation, undo) the control has to pick the value up again.
-- "Scale" takeover: when the control moves, the software value moves toward it
-- by the same share of the distance that is left, so that the control and the
-- value reach the end of the range together. software, previous and input are
-- positions 0..1 (software value, control before and after the move).
local function scaled_takeover(software, previous, input)
  local result = software
  if input > previous then
    if previous < 1 then result = software + (input - previous) * (1 - software) / (1 - previous) end
  elseif input < previous then
    if previous > 0 then result = software + (input - previous) * software / previous end
  end
  return math.max(0, math.min(1, result))
end

local function apply_control(control, target, param, scale, input)
  local ts = state.takeover[control]
  if not ts then
    ts = {}
    state.takeover[control] = ts
  end
  local mode = prefs.takeover_mode.value

  if mode == "immediate" then
    param.value = scale.from_norm(param, input)
    ts.last_input = input
    return
  end

  if mode == "scale" then
    local previous = ts.last_input
    ts.last_input = input
    if previous == nil then return end   -- the first touch only learns where the control is
    -- the position the value would have without rounding (a parameter with few
    -- steps would otherwise never get past its first step)
    local software = scale.to_norm(param, param.value)
    if ts.soft and ts.soft_value and math.abs(param.value - ts.soft_value) < 1e-9 then
      software = ts.soft
    end
    local new = scaled_takeover(software, previous, input)
    if math.abs(new - software) > 1e-9 then
      param.value = scale.from_norm(param, new)
      ts.soft, ts.soft_value = new, param.value
    end
    return
  end

  -- catch: wait until the control meets the value
  if ts.target ~= target
    or (ts.last_set and math.abs(param.value - ts.last_set) > 1e-4)
  then
    ts.target = target
    ts.picked = false
    ts.last_set = nil
  end

  if not ts.picked then
    local current = scale.to_norm(param, param.value)
    local crossed = ts.last_input
      and ((ts.last_input - current) * (input - current) <= 0)
    if crossed or math.abs(input - current) <= PICKUP_RANGE then
      ts.picked = true
    end
  end
  ts.last_input = input

  if ts.picked then
    param.value = scale.from_norm(param, input)
    ts.last_set = param.value
  end
end

--------------------------------------------------------------------------------
-- Bank
--------------------------------------------------------------------------------

local function describe_bank(list)
  if #list == 0 then return "no tracks" end
  local first = state.bank + 1
  local last = math.min(state.bank + BANK_SIZE, #list)
  return ("tracks %d-%d of %d"):format(first, last, #list)
end

local function set_bank(list, offset)
  offset = math.max(0, math.min(max_bank(list), offset))
  if offset ~= state.bank then
    state.bank = offset
    status(describe_bank(list))
  end
end

-- Move the bank so it contains the selected track (only when the selection
-- changes, so the bank buttons can still page away from it)
local function follow_selection(song, list)
  local selected = song.selected_track_index
  if selected == state.last_selected then return end
  state.last_selected = selected
  for pos, index in ipairs(list) do
    if index == selected then
      set_bank(list, math.floor((pos - 1) / BANK_SIZE) * BANK_SIZE)
      return
    end
  end
  -- master selected: keep the current bank
end

--------------------------------------------------------------------------------
-- Device mode
--------------------------------------------------------------------------------

-- Selected device in the DSP chain, plus an id so the parameter page can be
-- reset when another device gets selected
local function selected_device(song)
  local device = song.selected_track_device
  if not device then return nil end
  return device, ("%d:%d"):format(song.selected_track_index, song.selected_track_device_index)
end

local function sync_param_page(song)
  local device, id = selected_device(song)
  if id ~= state.param_device then
    state.param_device = id
    state.param_page = 0
  end
  return device, id
end

-- First send device on a track, and its "Amount" parameter
local function send_amount(track)
  for _, device in ipairs(track.devices) do
    if device.device_path:find("#Send", 1, true) then
      for _, param in ipairs(device.parameters) do
        if param.name == "Amount" then return param end
      end
      return device.parameters[1]
    end
  end
end

-- Select device `index` in the selected track's DSP chain. The API docs mark
-- the index as read-only, but it is writable in practice; fall back to the
-- older (deprecated) property if needed.
local function select_device(song, index)
  if not song.selected_track.devices[index] then return false end
  local ok = pcall(function() song.selected_track_device_index = index end)
  if not ok then
    ok = pcall(function() song.selected_device_index = index end)
  end
  if not ok then
    status("could not select device " .. index)
  end
  return ok
end

local function select_param_page(song, page_number)
  local device = sync_param_page(song)
  if not device then return end
  local count = #device.parameters
  local page = (page_number - 1) * BANK_SIZE
  if page >= count then return end
  state.param_page = page
  status(("%s: parameters %d-%d of %d"):format(
    device.display_name, page + 1, math.min(page + BANK_SIZE, count), count))
end

--------------------------------------------------------------------------------
-- LEDs
--------------------------------------------------------------------------------

local function button_lit(song, index)
  if not index then return false end
  local track = song.tracks[index]
  local mode = state.button_mode
  if mode == "rec" then
    return song.transport.edit_mode and song.selected_track_index == index
  elseif mode == "select" then
    return song.selected_track_index == index
  elseif mode == "mute" then
    return track.mute_state ~= MUTE_ACTIVE
  elseif mode == "solo" then
    return track.solo_state
  end
  return false
end

local function set_led(cc, on)
  local value = on and LED_ON or LED_OFF
  if state.leds[cc] ~= value then
    send({ CC_CH1, cc, value })
    state.leds[cc] = value
  end
end

-- Renoise colour {r, g, b} (0-255) -> pad colour. The pads only know a fixed
-- palette (no brightness), so like Bitwig the tool uses the hue: every
-- tinted colour becomes the palette colour with the nearest hue; only (near)
-- grey becomes white.
local PAD_GREY_SATURATION = 0.08

-- palette colours and their hue in degrees (from their R/G/B levels)
local PAD_HUES = {
  { PAD_RED, 0 }, { PAD_ORANGE, 40 }, { PAD_YELLOW, 60 }, { PAD_CHARTREUSE, 80 },
  { PAD_GREEN, 120 }, { PAD_AZURE, 160 }, { PAD_AQUA, 180 }, { PAD_CYAN, 200 },
  { PAD_BLUE, 240 }, { PAD_VIOLET, 280 }, { PAD_MAGENTA, 300 }, { PAD_ROSE, 320 },
}

local function pad_colour(rgb)
  local r, g, b = (rgb[1] or 0) / 255, (rgb[2] or 0) / 255, (rgb[3] or 0) / 255
  local max, min = math.max(r, g, b), math.min(r, g, b)
  if max <= 0 then return PAD_WHITE end
  local delta = max - min
  if delta / max < PAD_GREY_SATURATION then return PAD_WHITE end

  local hue
  if max == r then
    hue = ((g - b) / delta) % 6
  elseif max == g then
    hue = (b - r) / delta + 2
  else
    hue = (r - g) / delta + 4
  end
  hue = hue * 60

  local best, best_distance = PAD_WHITE, math.huge
  for _, entry in ipairs(PAD_HUES) do
    local distance = math.abs(hue - entry[2])
    distance = math.min(distance, 360 - distance)
    if distance < best_distance then
      best, best_distance = entry[1], distance
    end
  end
  return best
end

-- Note a pad plays: bottom row = first 8 notes from the left, top row = the
-- next 8, starting at the pad base note (default 36 = C-3 in Renoise)
local function pad_out_note(pad)
  local offset = (pad > BANK_SIZE) and (pad - BANK_SIZE - 1) or (pad - 1 + BANK_SIZE)
  return prefs.pad_base.value + offset
end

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

--------------------------------------------------------------------------------
-- Pattern mode: the 16 pads are sequence positions 1-16 (top row 1-8,
-- bottom row 9-16).
--   tap          queue: starts when the current pattern ends
--   double tap   (same pad within PATTERN_DOUBLE_TAP_MS) jump right away
--   stopped      a tap starts playback at that position
-- Renoise has no getter for the scheduled list, so the tool remembers the
-- queued position until it starts (or playback stops).
--------------------------------------------------------------------------------

local pattern_pad, pattern_pad_colour, pattern_sync, pattern_page_step, pattern_enter
do   -- scoped: the main chunk is limited to 200 local variables

local PATTERN_DOUBLE_TAP_MS = 300
local last_tap = nil   -- { position, timer } of the previous tap

-- Playing / queued pad colour: the theme's selection colour (orange in the
-- default theme, the colour of the selected sequence slot). A grey theme
-- colour would look like the white "other positions", so then orange.
local theme_colour = nil   -- cached pad colour, reset when the theme changes
local theme_rgb_key = nil  -- "r,g,b" the cached colour was made from

-- The theme's selection colour as RGB (nil when not available)
local function theme_rgb()
  local ok, rgb = pcall(function() return renoise.app().theme.colors["selection_back"] end)
  if ok and type(rgb) == "table" then return rgb end
  return nil
end

local function playing_colour()
  if theme_colour then return theme_colour end
  theme_colour = PAD_ORANGE
  pcall(function()
    local rgb = theme_rgb()
    if rgb then
      local colour = pad_colour(rgb)
      -- Renoise's orange (241,106,50: hue ~18) is nearer the pad red (0)
      -- than the pad orange (40) by hue, but looks orange: red with a
      -- clear green part counts as orange here
      if colour == PAD_RED and rgb[2] - rgb[3] > 0.15 * rgb[1] then
        colour = PAD_ORANGE
      end
      if colour ~= PAD_WHITE then theme_colour = colour end
    end
  end)
  return theme_colour
end

-- Renoise doesn't reliably report theme changes to tools, so pattern mode
-- compares the theme colour itself (once per second)
local last_theme_check = 0
local function check_theme()
  if os.time() == last_theme_check then return end
  last_theme_check = os.time()
  local rgb = theme_rgb()
  local key = rgb and table.concat({ rgb[1], rgb[2], rgb[3] }, ",") or "-"
  if key ~= theme_rgb_key then
    theme_rgb_key = key
    theme_colour = nil
    state.pad_leds = {}
  end
end

pcall(function()
  renoise.app().theme_observable:add_notifier(function()
    theme_colour = nil
    state.pad_leds = {}
  end)
end)

-- Pages of 16 sequence positions: page 0 = 00-15, page 1 = 16-31, ...
-- Pad 1 (top left) is the first position of the page, pad 16 the last.
local PAGE_SIZE = 16

local function pad_position(pad)
  return state.pattern_page * PAGE_SIZE + pad
end

local function last_page(song)
  return math.max(0, math.floor((#song.sequencer.pattern_sequence - 1) / PAGE_SIZE))
end

-- Page of the playing position (stopped: the selected position)
local function current_page(song)
  local transport = song.transport
  local position = transport.playing and transport.playback_pos.sequence
    or song.selected_sequence_index
  return math.floor((position - 1) / PAGE_SIZE)
end

-- The pads follow playback while they show the playing pattern's page: when
-- playback moves to the next page, the pads flip with it. After you flip to
-- another page yourself they stay there, until a pattern on that page plays.
local function follow_page(song)
  local page = current_page(song)
  if state.pattern_follow then
    if page ~= state.pattern_page then
      state.pattern_page = page
      state.pad_leds = {}
    end
  elseif page == state.pattern_page then
    state.pattern_follow = true
  end
  if state.pattern_page > last_page(song) then   -- the song got shorter
    state.pattern_page = last_page(song)
    state.pad_leds = {}
  end
end

-- Entering pattern mode: show the playing pattern's page and follow it
function pattern_enter(song)
  state.pattern_page = current_page(song)
  state.pattern_follow = true
end

local function end_tap_window()
  if last_tap and renoise.tool():has_timer(last_tap.timer) then
    renoise.tool():remove_timer(last_tap.timer)
  end
  last_tap = nil
end

local function position_name(song, position)
  local pattern_index = song.sequencer.pattern_sequence[position]
  local name = song.patterns[pattern_index].name
  -- Renoise shows sequence positions and pattern numbers from 00
  local text = ("position %02d (pattern %02d)"):format(position - 1, pattern_index - 1)
  if name ~= "" then text = text .. " " .. name end
  return text
end

-- The queue: positions scheduled with the pads, in playing order. Renoise
-- can't report its schedule, so the tool keeps this copy. "from" / "line"
-- are the playback position, to notice when the next pattern starts.
local function remember_playback(queue, transport)
  local pos = transport.playback_pos
  queue.from, queue.line = pos.sequence, pos.line
end

local function is_queued(position)
  local queue = state.pattern_queue
  if not queue then return false end
  for _, queued in ipairs(queue.list) do
    if queued == position then return true end
  end
  return false
end

-- Lower button + pad: jump now, staying on the current line (like a
-- right-click in Renoise's sequencer). Stopped: from the edit cursor line.
local function play_from_line(song, position)
  local transport = song.transport
  local line = transport.playing and transport.playback_pos.line or song.selected_line_index
  local pattern = song.patterns[song.sequencer.pattern_sequence[position]]
  line = math.max(1, math.min(line, pattern.number_of_lines))
  state.pattern_queue = nil
  transport:start_at(renoise.SongPos(position, line))
  status(("now from line %d: %s"):format(line - 1, position_name(song, position)))
end

-- Upper button + pads: add to the schedule (like Shift + click in Renoise)
local function add_to_queue(song, position)
  local transport = song.transport
  if not transport.playing then
    -- nothing plays yet: the first pad starts, the next ones queue up
    state.pattern_queue = nil
    transport:start_at(renoise.SongPos(position, 1))
    status("play " .. position_name(song, position) .. "  (more pads = queue after it)")
    return
  end
  transport:add_scheduled_sequence(position)
  local queue = state.pattern_queue
  if not queue then
    queue = { list = {} }
    remember_playback(queue, transport)
    state.pattern_queue = queue
  end
  queue.list[#queue.list + 1] = position
  local names = {}
  for i, queued in ipairs(queue.list) do names[i] = ("%02d"):format(queued - 1) end
  status("queue: " .. table.concat(names, " > "))
end

function pattern_pad(song, pad)
  local position = pad_position(pad)
  if position > #song.sequencer.pattern_sequence then return end
  local transport = song.transport

  if state.pattern_line_held then
    end_tap_window()
    play_from_line(song, position)
    return
  end
  if state.pattern_add_held then
    end_tap_window()
    add_to_queue(song, position)
    return
  end

  local double = last_tap and last_tap.position == position
  end_tap_window()

  if not transport.playing then
    state.pattern_queue = nil
    transport:start_at(renoise.SongPos(position, 1))
    status("play " .. position_name(song, position))
    return
  end

  if double then
    -- second tap: jump now, unless the queued pattern already started
    if transport.playback_pos.sequence ~= position or state.pattern_queue then
      state.pattern_queue = nil
      transport:trigger_sequence(position)
      status("now: " .. position_name(song, position))
    end
    return
  end

  transport:set_scheduled_sequence(position)
  local queue = { list = { position } }
  remember_playback(queue, transport)
  state.pattern_queue = queue
  status("queued: " .. position_name(song, position) .. "  (tap again = now)")
  last_tap = { position = position }
  last_tap.timer = function() end_tap_window() end
  renoise.tool():add_timer(last_tap.timer, PATTERN_DOUBLE_TAP_MS)
end

-- << / >> in pattern mode: previous / next page of 16 positions. Flipping
-- away from the playing pattern's page stops the pads following playback
-- (they stay where you're choosing); see follow_page.
function pattern_page_step(song, direction)
  local last = last_page(song)
  local page = state.pattern_page + direction
  if page < 0 or page > last then
    status(direction > 0 and "pattern mode: already the last page" or "pattern mode: already the first page")
    return
  end
  end_tap_window()
  state.pattern_page = page
  state.pattern_follow = (page == current_page(song))
  state.pad_leds = {}
  local count = #song.sequencer.pattern_sequence
  status(("pattern mode: page %d (%02d-%02d)"):format(page + 1, page * PAGE_SIZE,
    math.min(count, (page + 1) * PAGE_SIZE) - 1))
end

-- Follow the queue: when the next queued pattern starts, drop it from the
-- list. A pattern starting that isn't next in the list means something
-- else changed the playback (mouse, keyboard): forget the queue.
function pattern_sync(song)
  if state.pad_mode == "pattern" then
    check_theme()
    follow_page(song)
  end
  local queue = state.pattern_queue
  if not queue then return end
  local transport = song.transport
  if not transport.playing then
    state.pattern_queue = nil
    return
  end
  local pos = transport.playback_pos
  if pos.sequence ~= queue.from or pos.line < queue.line then
    -- a (new) pattern started
    if queue.list[1] == pos.sequence then
      table.remove(queue.list, 1)
      if #queue.list == 0 then
        state.pattern_queue = nil
        return
      end
    else
      state.pattern_queue = nil
      return
    end
  end
  remember_playback(queue, transport)
end

-- theme orange = playing (stopped: where playback starts), blinking = queued,
-- white = other positions, off = beyond the end of the song
function pattern_pad_colour(song, pad)
  local position = pad_position(pad)
  if position > #song.sequencer.pattern_sequence then return PAD_OFF end
  if is_queued(position) then return playing_colour() + PAD_BLINK end
  local transport = song.transport
  local current = transport.playing and transport.playback_pos.sequence
    or song.selected_sequence_index
  if position == current then return playing_colour() end
  return PAD_WHITE
end

end   -- do (pattern mode)

-- The instrument editor (Sampler tab: Phrases, Keyzones, Waveform,
-- Modulation, Effects) is showing: there the knobs are the instrument macros.
local function instrument_editor_showing()
  local ok, frame = pcall(function() return renoise.app().window.active_middle_frame end)
  return ok and frame >= 3 and frame <= 7
end

-- Colour of each knob mode, the same as on the locked DAW pads (Shift layer)
local MODE_COLOUR = { pan = PAD_CYAN, device = PAD_BLUE, sends = PAD_MAGENTA }

-- Bottom row of the Back layer: what you can do next in the current knob
-- mode, in the colour of that mode, so you see the mode the moment you press
-- Back. The row follows the knobs: it is dark in the instrument editor (the
-- knobs are the macros). In edit mode (the knobs edit the pattern) it is the
-- column setup of the selected track instead, see below.
--   Device  parameter pages of the selected device
--   Pan     pan of the selected track as a bar from the centre: left 100%,
--           67%, 33%, centre, right 33%, 67%, 100% (pad 8 dark). Pad 4 is
--           always lit; the pads between the centre and the pan are lit too.
--           A tap sets that position.
--   Sends   send amount of the selected track as a level bar: 8 pads from
--           0% (pad 1) to 100% (pad 8) in 7 equal steps of 14.3%. All pads
--           up to the current level are lit (80% = pads 1-6; pad 1 is lit
--           for any send above 0%, so at 0% nothing is lit). A tap sets the
--           level of that pad.
-- Lit pads are in the mode colour, the others white. Fine adjustment is for
-- the knobs.
local back_row_colour, back_row_press, back_row_turn
do
  local PAN_POSITIONS = { -1, -2 / 3, -1 / 3, 0, 1 / 3, 2 / 3, 1 }
  local PAN_NAMES = { "left 100%", "left 67%", "left 33%", "centre", "right 33%", "right 67%", "right 100%" }
  local SEND_STEPS = 7       -- pad 1 = 0%, pad 8 = 100%: 7 equal steps
  local TURN_STEP = 0.02     -- Back + encoder turn: 2% of the range per click

  local function row_mode()
    if state.pad_mode == "edit" or instrument_editor_showing() then return nil end
    local mode = state.knob_mode
    if mode == "device" or mode == "pan" or mode == "sends" then return mode end
    return nil
  end

  -- pan of the selected track, -1 (left) .. 1 (right)
  local function pan_now(song)
    local param = song.selected_track.postfx_panning
    return LINEAR_SCALE.to_norm(param, param.value) * 2 - 1
  end

  -- Level bar from the centre: pad 4 is always lit, and the pads between the
  -- centre and the current pan, to the left or to the right.
  local function pan_lit(song, n)
    local position, value = PAN_POSITIONS[n], pan_now(song)
    if position == 0 then return true end
    if position > 0 then return value >= position - 1e-6 end
    return value <= position + 1e-6
  end

  -- send amount of the first send device, in percent
  local function send_percent(param)
    return LINEAR_SCALE.to_norm(param, param.value) * 100
  end

  -- Edit mode: the row is the column setup of the selected track.
  --   1-4  show / hide the volume, panning, delay and local FX column
  --        (green = visible, white = hidden)
  --   5 / 6  fewer / more note columns      (orange; white at the limit)
  --   7 / 8  fewer / more effect columns    (rose; white at the limit)
  local COLUMN_TOGGLES = {
    { key = "volume_column_visible", name = "volume column" },
    { key = "panning_column_visible", name = "panning column" },
    { key = "delay_column_visible", name = "delay column" },
    { key = "sample_effects_column_visible", name = "local FX column" },
  }

  local function column_row_colour(song, n)
    local track = song.selected_track
    if n <= #COLUMN_TOGGLES then
      return track[COLUMN_TOGGLES[n].key] and PAD_GREEN or PAD_WHITE
    end
    local notes, effects = track.visible_note_columns, track.visible_effect_columns
    if n == 5 then return (notes > track.min_note_columns) and PAD_ORANGE or PAD_WHITE end
    if n == 6 then return (notes < track.max_note_columns) and PAD_ORANGE or PAD_WHITE end
    if n == 7 then return (effects > track.min_effect_columns) and PAD_ROSE or PAD_WHITE end
    return (effects < track.max_effect_columns) and PAD_ROSE or PAD_WHITE
  end

  local function column_row_press(song, n)
    local track = song.selected_track
    if n <= #COLUMN_TOGGLES then
      local toggle = COLUMN_TOGGLES[n]
      track[toggle.key] = not track[toggle.key]
      status(("%s: %s"):format(toggle.name, track[toggle.key] and "shown" or "hidden"))
      return
    end
    local key, label, step
    if n <= 6 then key, label = "note", "note columns" else key, label = "effect", "effect columns" end
    step = (n % 2 == 1) and -1 or 1                      -- 5, 7: fewer; 6, 8: more
    local visible = track["visible_" .. key .. "_columns"]
    local min, max = track["min_" .. key .. "_columns"], track["max_" .. key .. "_columns"]
    if max == 0 then
      status("this track has no " .. label)
      return
    end
    local target = math.max(min, math.min(max, visible + step))
    if target == visible then
      status(("%s: already %s (%d)"):format(label, step < 0 and "the fewest" or "the most", visible))
      return
    end
    track["visible_" .. key .. "_columns"] = target
    status(("%s: %d"):format(label, target))
  end

  function back_row_colour(song, n)
    if state.pad_mode == "edit" then return column_row_colour(song, n) end
    local mode = row_mode()
    if not mode then return PAD_OFF end
    local colour = MODE_COLOUR[mode]
    if mode == "device" then
      local device = sync_param_page(song)
      if not device then return PAD_OFF end
      local page = (n - 1) * BANK_SIZE
      if page >= #device.parameters then return PAD_OFF end
      return (page == state.param_page) and colour or PAD_WHITE
    elseif mode == "pan" then
      if n > #PAN_POSITIONS then return PAD_OFF end
      return pan_lit(song, n) and colour or PAD_WHITE
    end
    local param = send_amount(song.selected_track)
    if not param then return PAD_OFF end
    -- level bar: every pad up to the current level is lit; pad 1 (= 0%) lights
    -- for any send above 0%, so a send that is off shows no pad at all
    local percent = send_percent(param)
    local lit
    if n == 1 then
      lit = percent > 1e-6
    else
      lit = percent >= (n - 1) * 100 / SEND_STEPS - 1e-6
    end
    return lit and colour or PAD_WHITE
  end

  function back_row_press(song, n)
    if state.pad_mode == "edit" then
      column_row_press(song, n)
      return
    end
    local mode = row_mode()
    if not mode then
      status("this row follows the knob mode (Device, Pan, Sends); not in edit mode or the instrument editor")
      return
    end
    if mode == "device" then
      select_param_page(song, n)
    elseif mode == "pan" then
      local position = PAN_POSITIONS[n]
      if not position then return end
      local param = song.selected_track.postfx_panning
      param.value = LINEAR_SCALE.from_norm(param, (position + 1) / 2)
      status("pan: " .. PAN_NAMES[n])
    else
      local param = send_amount(song.selected_track)
      if not param then
        status("this track has no send device")
        return
      end
      local percent = (n - 1) * 100 / SEND_STEPS
      param.value = LINEAR_SCALE.from_norm(param, percent / 100)
      status(("send: %.1f%%"):format(percent))
    end
  end

  -- Back + encoder turn in Pan / Sends mode: fine adjustment of the selected
  -- track's pan or send amount, a little per click (more when turning fast).
  -- Returns false in the other cases (Device mode, edit mode, instrument
  -- editor): there Back + turn steps through the device presets.
  function back_row_turn(song, direction, multiplier)
    local mode = row_mode()
    if mode ~= "pan" and mode ~= "sends" then return false end
    local step = TURN_STEP * (multiplier or 1) * direction
    if mode == "pan" then
      local param = song.selected_track.postfx_panning
      local old = LINEAR_SCALE.to_norm(param, param.value)
      local new = math.max(0, math.min(1, old + step))
      if (old - 0.5) * (new - 0.5) < 0 then new = 0.5 end   -- stops at the centre
      param.value = LINEAR_SCALE.from_norm(param, new)
      local percent = (new * 2 - 1) * 100
      if math.abs(percent) < 0.5 then
        status("pan: centre")
      else
        status(("pan: %s %d%%"):format(percent < 0 and "left" or "right", math.floor(math.abs(percent) + 0.5)))
      end
    else
      local param = send_amount(song.selected_track)
      if not param then
        status("this track has no send device")
        return true
      end
      local old = LINEAR_SCALE.to_norm(param, param.value)
      local new = math.max(0, math.min(1, old + step))
      param.value = LINEAR_SCALE.from_norm(param, new)
      status(("send: %.0f%%"):format(new * 100))
    end
    return true
  end
end

-- Software blink between two colours: the keyboard's own blink (+64) always
-- goes to white. The phase flips twice a second; the pad colour follows on
-- the next idle tick.
state.blink_phase = false
renoise.tool():add_timer(function() state.blink_phase = not state.blink_phase end, 500)

local function desired_pad_colour(song, pad)
  if state.back_held then
    local track = song.selected_track
    if pad <= BANK_SIZE then
      -- top row: devices of the selected track
      local device = track.devices[pad]
      if not device then return PAD_OFF end
      -- selected = orange (blinking orange <-> red when it is bypassed); the
      -- others white, red when bypassed
      if pad == song.selected_track_device_index then
        return device.is_active and PAD_ORANGE or (state.blink_phase and PAD_ORANGE or PAD_RED)
      end
      return device.is_active and PAD_WHITE or PAD_RED
    else
      -- bottom row: follows the knob mode (see back_row_colour)
      return back_row_colour(song, pad - BANK_SIZE)
    end
  end
  local note = PAD_NOTES[pad]
  if state.pad_mode == "edit" then
    -- white while pressed: shows the pad was taken
    if state.pad_down[note] then return PAD_WHITE end
    return edit_pad_colour(song, pad)
  end
  if state.pad_mode == "pattern" then
    return pattern_pad_colour(song, pad)
  end
  -- white while the pad is held
  if state.pad_down[note] then return PAD_WHITE end
  return pad_colour(song.selected_track.color)
end

local function update_pad_leds(song)
  for pad, note in ipairs(PAD_NOTES) do
    local colour = desired_pad_colour(song, pad)
    if state.pad_leds[note] ~= colour then
      send({ NOTE_ON_CH1, note, colour })
      state.pad_leds[note] = colour
    end
  end
end

-- Locked DAW pad layer (Shift + bank right): the keyboard keeps the pad
-- functions, the tool only sets the colours, on MIDI channel 3. Bottom row
-- left to right; the active knob mode blinks. Bottom pad 4 and the whole top
-- row send one shared message (CC 0): fold / unfold the upper and right frame.
-- Only top pad 7 (above View) shows that state: yellow = unfolded, blinking =
-- folded. Bottom pad 4 (red) and top pad 4 (green) are only lights, for what
-- the knobs do besides the three knob modes: bottom pad 4 blinks in edit mode
-- (the knobs edit the pattern), top pad 4 blinks when the Sampler tab shows
-- (the knobs are the instrument macros). Only one light blinks at a time.
local DAW_PAD_COLOURS = {
  [36] = MODE_COLOUR.pan,     -- 1 Pan
  [37] = MODE_COLOUR.device,  -- 2 Device
  [38] = MODE_COLOUR.sends,   -- 3 Sends
  [39] = PAD_RED,         -- 4 only a light: red, blinking in edit mode
  [43] = PAD_GREEN,       -- top 4 only a light: Sampler, blinking when the knobs are the macros
  [50] = PAD_YELLOW,      -- top 7 (above View): fold / unfold frames
  [44] = PAD_WHITE,       -- 5 Save (Ctrl+S)
  [45] = PAD_CHARTREUSE,  -- 6 Quantize (Ctrl+U)
  [46] = PAD_WHITE,       -- 7 View (Tab)
  [47] = PAD_RED,         -- 8 Undo (Ctrl+Z)
}
local DAW_PAD_KNOB_MODE = { [36] = "pan", [37] = "device", [38] = "sends" }
local FOLD_PAD_NOTE = 50
-- Bottom pad 4 has no function of its own (it shares CC 0 with the fold pads),
-- so it is only a light: red, and blinking red while the pad mode is edit
-- mode, where the knobs edit the pattern and the knob mode pads (1-3) don't
-- apply.
local EDIT_INDICATOR_NOTE = 39
local SAMPLER_INDICATOR_NOTE = 43   -- top pad 4, above it

-- Fold the upper frame (scopes) and the right frame (disk browser, instrument
-- box) for more room, e.g. in edit mode or with many mixer faders. The state
-- is read from the window, so it also follows changes made with the mouse:
-- folded = both frames hidden. Unfolding brings back what was visible before.
local function frames_folded()
  local ok, folded = pcall(function()
    local window = renoise.app().window
    return not window.upper_frame_is_visible and not window.right_frame_is_visible
  end)
  return ok and folded
end

local function toggle_frames_fold()
  local window = renoise.app().window
  if frames_folded() then
    local before = state.frames_before or { upper = true, right = true }
    window.upper_frame_is_visible = before.upper
    window.right_frame_is_visible = before.right
    state.frames_before = nil
    status("frames: unfolded")
  else
    state.frames_before = { upper = window.upper_frame_is_visible, right = window.right_frame_is_visible }
    window.upper_frame_is_visible = false
    window.right_frame_is_visible = false
    status("frames: folded (upper and right frame hidden)")
  end
end

local function update_daw_pad_leds()
  for _, note in ipairs(PAD_NOTES) do
    local colour = DAW_PAD_COLOURS[note] or PAD_OFF
    -- What the knobs do right now; that one light blinks, the others are solid.
    -- The macros win over edit mode (see handle_knob), then edit mode, then
    -- the knob mode chosen with Shift + pad.
    local target = state.knob_mode
    if instrument_editor_showing() then
      target = "macros"
    elseif state.pad_mode == "edit" then
      target = "edit"
    end
    if (DAW_PAD_KNOB_MODE[note] == target)
      or (note == EDIT_INDICATOR_NOTE and target == "edit")
      or (note == SAMPLER_INDICATOR_NOTE and target == "macros")
    then
      colour = colour + PAD_BLINK
    end
    if note == FOLD_PAD_NOTE and frames_folded() then
      colour = colour + PAD_BLINK
    end
    if state.daw_leds[note] ~= colour then
      send({ NOTE_ON_CH3, note, colour })
      state.daw_leds[note] = colour
    end
  end
end

-- Send only LEDs that changed since the last update
local function update_leds(song, list)
  if os.time() - state.last_resync >= LED_RESYNC_SECONDS then
    state.leds = {}
    state.pad_leds = {}
    state.daw_leds = {}
    state.last_resync = os.time()
  end
  -- CC 105 ch13 stays at 127 while the DAW pads are locked: paint only the
  -- layer that is showing, so the other layer can't overwrite it
  pattern_sync(song)
  if state.shift then
    update_daw_pad_leds()
  else
    update_pad_leds(song)
  end
  for slot = 1, BANK_SIZE do
    set_led(CC_BUTTON_FIRST + slot - 1, button_lit(song, slot_track_index(list, slot)))
  end
  local transport = song.transport
  set_led(CC_PLAY, transport.playing)
  set_led(CC_STOP, false)
  set_led(CC_RECORD, transport.edit_mode)
  set_led(CC_LOOP, transport.loop_pattern)
  set_led(CC_METRONOME, transport.metronome_enabled)
end

local function all_leds_off()
  for slot = 1, BANK_SIZE do
    send({ CC_CH1, CC_BUTTON_FIRST + slot - 1, LED_OFF })
  end
  for _, cc in ipairs({ CC_PLAY, CC_STOP, CC_RECORD, CC_LOOP, CC_METRONOME }) do
    send({ CC_CH1, cc, LED_OFF })
  end
  for _, note in ipairs(PAD_NOTES) do
    send({ NOTE_ON_CH1, note, PAD_OFF })
    send({ NOTE_ON_CH3, note, PAD_OFF })
  end
  state.leds = {}
  state.pad_leds = {}
  state.daw_leds = {}
end

--------------------------------------------------------------------------------
-- Pads
--------------------------------------------------------------------------------

-- Stop every forwarded note (disconnect, or before switching to device control)
local function release_sounding_notes()
  for _, out_note in pairs(state.sounding) do
    forward({ NOTE_OFF_CH1, out_note, 0 })
  end
  state.sounding = {}
end

local function shift_pad_octave(direction)
  local base = prefs.pad_base.value + direction * 12
  if base < PAD_BASE_MIN or base > PAD_BASE_MAX then return end
  prefs.pad_base.value = base
  status(("pads: %s - %s"):format(note_name(base), note_name(base + 15)))
end

-- Back layer: device control on the top row of pads (device 1-8)
--   tap          select the device
--   double tap   bypass on / off
--   hold one pad and tap another: the two devices swap places
-- Back + encoder turn: previous / next preset of the selected device.
local device_pad, device_pad_release, step_preset
do   -- scoped: the main chunk is limited to 200 local variables

local DEVICE_DOUBLE_TAP_MS = 300
local last_device_tap = nil   -- { pad, timer } of the previous tap
local pending_bypass = nil    -- { pad, timer }: second press, decided on release

local function cancel_pending_bypass()
  if pending_bypass and renoise.tool():has_timer(pending_bypass.timer) then
    renoise.tool():remove_timer(pending_bypass.timer)
  end
  pending_bypass = nil
end

local function end_device_tap_window()
  if last_device_tap and renoise.tool():has_timer(last_device_tap.timer) then
    renoise.tool():remove_timer(last_device_tap.timer)
  end
  last_device_tap = nil
end

-- another top-row pad that is held down right now (the "drag" source)
local function held_other_pad(pad)
  for other = 1, BANK_SIZE do
    if other ~= pad and state.pad_down[PAD_NOTES[other]] then return other end
  end
  return nil
end

-- Swap two devices in the chain: the held one and the one tapped. All other
-- devices stay where they are. The first device (the track's Mixer device)
-- always stays first. The device you held keeps the selection.
local function swap_devices(song, from, to)
  local track = song.selected_track
  local count = #track.devices
  if from == to then return end
  if from < 2 or to < 2 or from > count or to > count then
    status("can't swap (the Mixer device stays first, and there is no device there)")
    return
  end
  local name_from = track.devices[from].display_name
  local name_to = track.devices[to].display_name
  local ok, err = pcall(function() track:swap_devices_at(from, to) end)
  if not ok then
    log("swap devices: " .. tostring(err))
    status("could not swap the devices")
    return
  end
  select_device(song, to)
  status(("swapped %s and %s"):format(name_from, name_to))
end

local function toggle_bypass(song, pad)
  local device = song.selected_track.devices[pad]
  if not device then return end
  local ok = pcall(function() device.is_active = not device.is_active end)
  if not ok then
    status(device.display_name .. ": can't be bypassed")
    return
  end
  status(("%s: %s"):format(device.display_name, device.is_active and "on" or "bypassed"))
end

function device_pad(song, pad)
  local source = held_other_pad(pad)
  if source then
    end_device_tap_window()
    cancel_pending_bypass()   -- hold + tap is a swap, never a bypass
    swap_devices(song, source, pad)
    return
  end
  local double = last_device_tap and last_device_tap.pad == pad
  end_device_tap_window()
  if double then
    -- second press: the bypass happens on release, and only after a short
    -- press (a hold that turns into a move, or a long press, is no bypass)
    cancel_pending_bypass()
    pending_bypass = { pad = pad }
    pending_bypass.timer = function() cancel_pending_bypass() end
    renoise.tool():add_timer(pending_bypass.timer, DEVICE_DOUBLE_TAP_MS)
    return
  end
  select_device(song, pad)
  last_device_tap = { pad = pad }
  last_device_tap.timer = function() end_device_tap_window() end
  renoise.tool():add_timer(last_device_tap.timer, DEVICE_DOUBLE_TAP_MS)
end

function device_pad_release(song, pad)
  if pending_bypass and pending_bypass.pad == pad then
    cancel_pending_bypass()
    toggle_bypass(song, pad)
  end
end

-- Presets of the selected device. From "no preset" the first turn selects
-- preset 1; at the first / last preset nothing happens.
function step_preset(song, direction)
  local device = song.selected_track_device
  if not device then
    status("no device selected")
    return
  end
  local presets = device.presets or {}
  local count = #presets
  if count == 0 then
    status(device.display_name .. ": no presets")
    return
  end
  local index = device.active_preset or 0
  local target = (index == 0) and 1 or (index + direction)
  if target < 1 or target > count then
    status(device.display_name .. (direction > 0 and ": last preset" or ": first preset"))
    return
  end
  local ok = pcall(function() device.active_preset = target end)
  if not ok then
    status(device.display_name .. ": could not load the preset")
    return
  end
  status(("%s: preset %d/%d  %s"):format(device.display_name, target, count, presets[target]))
end

end   -- do (device layer)

local function handle_pad_on(note, velocity)
  local pad = PAD_INDEX[note]
  if not pad then return end
  state.pad_down[note] = true
  state.pad_leds[note] = nil

  if not state.back_held and state.pad_mode == "edit" then
    local song = current_song()
    if song then run_edit_pad(song, pad) end
    return
  end

  if not state.back_held and state.pad_mode == "pattern" then
    local song = current_song()
    if song then pattern_pad(song, pad) end
    return
  end

  if not state.back_held then
    local out_note = pad_out_note(pad)
    forward({ NOTE_ON_CH1, out_note, velocity })
    -- remember the note actually played, so the octave can change while held
    state.sounding[note] = out_note
    return
  end

  local song = current_song()
  if not song then return end
  if pad <= BANK_SIZE then
    device_pad(song, pad)
  else
    back_row_press(song, pad - BANK_SIZE)
  end
end

local function handle_pad_off(note)
  state.pad_down[note] = nil
  local pad = PAD_INDEX[note]
  if pad and pad <= BANK_SIZE then
    local song = current_song()
    if song then device_pad_release(song, pad) end   -- second press of a double tap
  end
  state.pad_leds[note] = nil
  -- always release a note that was forwarded, even if Back is held now
  local out_note = state.sounding[note]
  if out_note then
    forward({ NOTE_OFF_CH1, out_note, 0 })
    state.sounding[note] = nil
  end
end

-- Back: held = the pads control devices (see the device layer above). There
-- is no Back tap: a view change you didn't ask for hides the device chain.
local function handle_back(held)
  if held == state.back_held then return end
  state.back_held = held
  state.pad_leds = {}   -- redraw the pads for the new function
end

local function handle_fader(fader, input)
  local song = current_song()
  if not song then return end
  local index
  if fader > BANK_SIZE then
    index = master_track_index(song)
  else
    index = slot_track_index(bankable_tracks(song), fader)
  end
  if not index then return end
  apply_control("fader " .. fader, "volume " .. index,
    song.tracks[index].postfx_volume, VOLUME_SCALE, input)
end

-- Instrument editor showing (the Sampler tab: Phrases, Keyzones, Waveform,
-- Modulation, Effects): the knobs control the instrument's 8 macros, the row
-- of knobs at the top of that screen. Knob n = macro n, with pick-up.
local handle_macro_knob
do
  local MACRO_SCALE = {   -- macro values are 0..1 already
    to_norm = function(_, value) return value end,
    from_norm = function(_, f) return f end,
  }

  -- true when it handled the knob
  function handle_macro_knob(song, knob, input)
    if not instrument_editor_showing() then return false end
    local instrument = song.selected_instrument
    local macro = instrument and instrument.macros and instrument.macros[knob]
    if not macro then return true end
    if not instrument.macros_visible then instrument.macros_visible = true end
    apply_control("knob " .. knob, ("macro %d:%d"):format(song.selected_instrument_index, knob),
      macro, MACRO_SCALE, input)
    local name = (macro.name ~= "" and macro.name) or ("macro " .. knob)
    status(("%s: %s"):format(name, macro.value_string))
    return true
  end
end

local function handle_knob(knob, input)
  local song = current_song()
  if not song then return end
  local control = "knob " .. knob
  local mode = state.knob_mode

  if handle_macro_knob(song, knob, input) then return end
  if state.pad_mode == "edit" then
    handle_edit_knob(song, knob, input)
    return
  end
  if mode == "device" then
    local device, id = sync_param_page(song)
    if not device then return end
    local number = state.param_page + knob
    local param = device.parameters[number]
    if not param then return end
    apply_control(control, ("device %s:%d"):format(id, number), param, LINEAR_SCALE, input)
    return
  end

  local index = slot_track_index(bankable_tracks(song), knob)
  if not index then return end
  local track = song.tracks[index]

  if mode == "volume" then
    apply_control(control, "volume " .. index, track.postfx_volume, VOLUME_SCALE, input)
  elseif mode == "pan" then
    apply_control(control, "pan " .. index, track.postfx_panning, LINEAR_SCALE, input)
  elseif mode == "sends" then
    local param = send_amount(track)
    if param then
      apply_control(control, "send " .. index, param, LINEAR_SCALE, input)
    end
  end
end

-- One message per press (the keyboard alternates 127 and 0 itself)
local function handle_track_button(slot)
  local cc = CC_BUTTON_FIRST + slot - 1
  -- the keyboard toggles its own LED on press: always resend ours
  state.leds[cc] = nil

  local song = current_song()
  if not song then return end
  local index = slot_track_index(bankable_tracks(song), slot)
  if not index then return end
  local track = song.tracks[index]
  local mode = state.button_mode

  if mode == "rec" then
    local transport = song.transport
    if transport.edit_mode and song.selected_track_index == index then
      transport.edit_mode = false
    else
      song.selected_track_index = index
      transport.edit_mode = true
    end
  elseif mode == "select" then
    song.selected_track_index = index
  elseif mode == "mute" then
    if track.mute_state == MUTE_ACTIVE then
      track:mute()
    else
      track:unmute()
    end
  elseif mode == "solo" then
    track.solo_state = not track.solo_state
  end
end

-- Bank buttons: previous/next bank of 8 tracks, on press. The first track of
-- the new bank gets selected, so Renoise visibly jumps there and the bank
-- does not snap back to the old selection.
-- (Back + bank cannot be used: the keyboard suppresses Back then.)
local function handle_bank(direction, pressed)
  if not pressed then return end
  local song = current_song()
  if not song then return end
  local list = bankable_tracks(song)
  local before = state.bank
  set_bank(list, state.bank + direction * BANK_SIZE)
  if state.bank ~= before and list[state.bank + 1] then
    song.selected_track_index = list[state.bank + 1]
    state.last_selected = song.selected_track_index
  end
end

-- Previous/next pattern in the sequence. At the first/last position nothing
-- happens (no restart of the current pattern).
local function move_sequence(song, direction)
  local transport = song.transport
  local count = #song.sequencer.pattern_sequence
  local current = transport.playing and transport.playback_pos.sequence
    or song.selected_sequence_index
  local target = current + direction
  if target < 1 or target > count then return end
  if transport.playing then
    transport:start_at(renoise.SongPos(target, 1))
  else
    song.selected_sequence_index = target
  end
  status(("pattern %d of %d in the sequence"):format(target, count))
end

-- Previous/next instrument (encoder)
local function step_instrument(song, direction)
  local target = song.selected_instrument_index + direction
  if target < 1 or target > #song.instruments then return end
  song.selected_instrument_index = target
  local name = song.instruments[target].name
  if name == "" then name = "(untitled)" end
  -- Renoise shows instrument numbers in hex, starting at 00
  status(("instrument %02X: %s"):format(target - 1, name))
end

--------------------------------------------------------------------------------
-- Encoder: turn = views (edit mode: cursor up/down), hold + turn =
-- instruments, short press = next pad mode (instrument -> edit -> pattern)
--------------------------------------------------------------------------------

local VIEWS = {
  { frame = 1, name = "Pattern Editor" },
  { frame = 2, name = "Mixer" },
  { frame = 3, name = "Phrases" },
  { frame = 4, name = "Keyzones" },
  { frame = 5, name = "Sampler" },
  { frame = 6, name = "Modulation" },
  { frame = 7, name = "Effects" },
  { frame = 8, name = "Plugin" },
  { frame = 9, name = "MIDI" },
}

local function view_name(frame)
  for _, view in ipairs(VIEWS) do
    if view.frame == frame then return view.name end
  end
  return tostring(frame)
end

-- Previous/next main view; views Renoise does not allow right now are skipped
local function step_view(direction)
  local window = renoise.app().window
  local current = window.active_middle_frame
  for step = 1, #VIEWS do
    local frame = (current - 1 + direction * step) % #VIEWS + 1
    pcall(function() window.active_middle_frame = frame end)
    if window.active_middle_frame == frame then
      status("view: " .. view_name(frame))
      return
    end
  end
end

-- Pad modes, cycled with the encoder press. Edit mode opens the Pattern
-- Editor, where the edit pads work.
local PAD_MODES = { "instrument", "edit", "pattern" }
local PAD_MODE_TEXT = {
  instrument = "pads: INSTRUMENT mode - pads play notes, encoder = views",
  edit = "pads: EDIT mode - pads edit, encoder moves the cursor",
  pattern = "pads: PATTERN mode - tap = queue pattern, double tap = now",
}

local function step_pad_mode(direction)
  local index = 1
  for i, mode in ipairs(PAD_MODES) do
    if mode == state.pad_mode then index = i end
  end
  local mode = PAD_MODES[(index - 1 + direction) % #PAD_MODES + 1]
  release_sounding_notes()
  state.pad_down = {}
  state.pad_leds = {}
  state.takeover = {}   -- knobs change function: fresh soft takeover
  state.pad_mode = mode
  state.pattern_add_held = false
  state.pattern_line_held = false
  local window = renoise.app().window
  if mode == "edit" then
    pcall(function() window.active_middle_frame = PATTERN_EDITOR_FRAME end)
  elseif mode == "pattern" then
    -- the Pattern Matrix shows the sequence positions x tracks
    pcall(function()
      window.active_middle_frame = PATTERN_EDITOR_FRAME
      window.pattern_matrix_is_visible = true
    end)
    local song = current_song()
    if song then pattern_enter(song) end
  end
  status(PAD_MODE_TEXT[mode])
end

-- Encoder push: held while turning = instruments; a short press without
-- turning = next pad mode (instrument -> edit -> pattern -> instrument)
local function handle_encoder_push(pressed)
  if pressed then
    state.encoder_held = true
    state.encoder_turned = false
    return
  end
  if not state.encoder_held then return end
  state.encoder_held = false
  if state.encoder_turned then return end   -- it was hold + turn
  step_pad_mode(1)
end

-- Encoder acceleration (edit mode cursor, Back + turn in Pan / Sends mode).
-- The keyboard sends the same value for every click, so the speed is the time
-- since the previous click (measured on a real encoder: a fast spin gives a
-- click every ~80 ms, a normal turn 240-320 ms, a slow turn 400 ms or more):
--   within 120 ms   fast       x4, and x8 from the 6th fast click on
--   within 300 ms   normal     x2
--   otherwise       slow       x1
-- Turning the other way starts again at x1.
local encoder_lines
do
  local FAST_MS, NORMAL_MS = 120, 300
  local FAST_RUN = 5            -- fast clicks in a row before x8
  local fast, normal, run, last_direction = false, false, 0, 0
  local fast_timer, normal_timer

  local function stop(timer)
    if timer and renoise.tool():has_timer(timer) then renoise.tool():remove_timer(timer) end
  end
  local function expire_fast()   stop(fast_timer);   fast_timer = nil;   fast = false; run = 0 end
  local function expire_normal() stop(normal_timer); normal_timer = nil; normal = false end

  function encoder_lines(direction)
    if direction ~= last_direction then
      expire_fast(); expire_normal()
      last_direction = direction
    end
    local multiplier
    if fast then
      run = run + 1
      multiplier = (run >= FAST_RUN) and 8 or 4
    elseif normal then
      run = 0
      multiplier = 2
    else
      run = 0
      multiplier = 1
    end
    -- both windows restart from this click
    stop(fast_timer);   fast_timer = expire_fast;     renoise.tool():add_timer(fast_timer, FAST_MS);     fast = true
    stop(normal_timer); normal_timer = expire_normal; renoise.tool():add_timer(normal_timer, NORMAL_MS); normal = true
    return multiplier
  end
end

local function handle_encoder(direction)
  if direction == 0 then return end
  local song = current_song()
  if not song then return end
  if state.back_held then
    -- Back + turn: pan / send amount of the selected track in Pan / Sends
    -- mode, otherwise the presets of the selected device
    if not back_row_turn(song, direction, encoder_lines(direction)) then
      step_preset(song, direction)
    end
  elseif state.encoder_held then
    state.encoder_turned = true
    step_instrument(song, direction)
  elseif state.pad_mode == "edit" then
    -- the speed (a setting, like a mouse pointer speed) multiplies the steps
    move_line(song, direction * encoder_lines(direction) * prefs.encoder_speed.value)
  else
    -- note and pattern mode: views (look at the mixer etc. while performing)
    step_view(direction)
  end
end

local function handle_transport(cc)
  local song = current_song()
  if not song then return end
  local transport = song.transport
  -- the keyboard may light the button itself: always resend our LED
  state.leds[cc] = nil

  if cc == CC_PLAY then
    if transport.playing then
      transport:stop()
    else
      transport:start(renoise.Transport.PLAYMODE_CONTINUE_PATTERN)
    end
  elseif cc == CC_STOP then
    transport:stop()   -- when already stopped this stops all playing notes
  elseif cc == CC_RECORD then
    transport.edit_mode = not transport.edit_mode
  elseif cc == CC_LOOP then
    transport.loop_pattern = not transport.loop_pattern
  elseif cc == CC_METRONOME then
    transport.metronome_enabled = not transport.metronome_enabled
  elseif cc == CC_REWIND or cc == CC_FORWARD then
    local direction = (cc == CC_FORWARD) and 1 or -1
    if state.pad_mode == "pattern" then
      pattern_page_step(song, direction)   -- previous / next page of 16
    else
      move_sequence(song, direction)
    end
  end
end

local TRANSPORT_CC = {
  [CC_PLAY] = true, [CC_STOP] = true, [CC_RECORD] = true, [CC_LOOP] = true,
  [CC_METRONOME] = true, [CC_REWIND] = true, [CC_FORWARD] = true,
}

local function set_button_mode(mode)
  if mode ~= state.button_mode then
    state.button_mode = mode
    status("buttons: " .. mode)
  end
  state.leds = {}   -- redraw the button LEDs for the new mode
end

-- Knob mode (Shift + pad, or the locked DAW pads). Every press also shows
-- the view where you see what the knobs do: Pan / Sends -> Mixer, Device
-- from the instrument editor -> Pattern Editor (the DSP lane shows there;
-- in the instrument editor the knobs would be the macros). Not in edit
-- mode: there the knobs edit the pattern, so the Pattern Editor stays.
local function set_knob_mode(mode)
  if mode ~= state.knob_mode then
    state.knob_mode = mode
    status("knobs: " .. mode)
  end
  if state.pad_mode == "edit" then return end
  pcall(function()
    local window = renoise.app().window
    local frame = window.active_middle_frame
    if mode == "pan" or mode == "sends" then
      window.active_middle_frame = MIXER_FRAME
    elseif mode == "device" and frame >= 3 and frame <= 7 then
      window.active_middle_frame = PATTERN_EDITOR_FRAME
    end
  end)
end

local function on_midi(message)
  local status_byte, cc, value = message[1], message[2], message[3]

  -- channel aftertouch from the pads is a 2-byte message
  if status_byte == CHANNEL_AT_CH1 then
    if next(state.sounding) then forward(message) end
    return
  end
  if not cc or not value then return end

  local ok, err = pcall(function()
    if status_byte == NOTE_ON_CH1 then
      if value > 0 then
        handle_pad_on(cc, value)
      else
        handle_pad_off(cc)
      end
    elseif status_byte == NOTE_OFF_CH1 then
      handle_pad_off(cc)
    elseif status_byte == POLY_AT_CH1 then
      local out_note = state.sounding[cc]
      if out_note then forward({ POLY_AT_CH1, out_note, value }) end
    elseif status_byte == CC_CH1 then
      if cc >= CC_FADER_FIRST and cc < CC_FADER_FIRST + BANK_SIZE then
        handle_fader(cc - CC_FADER_FIRST + 1, value / 127)
      elseif cc == CC_MASTER then
        handle_fader(BANK_SIZE + 1, value / 127)
      elseif cc >= CC_KNOB_FIRST and cc < CC_KNOB_FIRST + BANK_SIZE then
        handle_knob(cc - CC_KNOB_FIRST + 1, value / 127)
      elseif cc >= CC_BUTTON_FIRST and cc < CC_BUTTON_FIRST + BANK_SIZE then
        handle_track_button(cc - CC_BUTTON_FIRST + 1)
      elseif cc == CC_ENCODER then
        handle_encoder((value > 64 and 1) or (value < 64 and -1) or 0)
      elseif cc == CC_FOLD_FRAMES and value > 0 then
        toggle_frames_fold()
      elseif cc == CC_ENCODER_PUSH then
        handle_encoder_push(value > 0)
      elseif cc == CC_BANK_LEFT then
        handle_bank(-1, value > 0)
      elseif cc == CC_BANK_RIGHT then
        handle_bank(1, value > 0)
      elseif cc == CC_BACK then
        handle_back(value > 0)
      elseif cc == CC_PAD_OCTAVE_UP or cc == CC_PAD_OCTAVE_DOWN then
        -- pattern mode: hold buttons (upper + pads = queue several, lower +
        -- pad = play now from the current line); edit mode: previous /
        -- next track (upper / lower); instrument mode: pad octave
        local held = value > 0
        if cc == CC_PAD_OCTAVE_UP then state.pattern_add_held = held and state.pad_mode == "pattern"
        else state.pattern_line_held = held and state.pad_mode == "pattern" end
        if held and state.pad_mode == "edit" then
          local song = current_song()
          if song then edit_track(song, (cc == CC_PAD_OCTAVE_UP) and -1 or 1) end
        elseif held and state.pad_mode == "instrument" then
          shift_pad_octave((cc == CC_PAD_OCTAVE_UP) and 1 or -1)
        end
      elseif TRANSPORT_CC[cc] and value > 0 then
        handle_transport(cc)
      end
    elseif status_byte == CC_CH13 and cc == CC_SHIFT then
      local locked = value > 0
      if locked ~= state.shift then
        state.shift = locked
        -- layer switched: repaint the layer that is now showing
        state.pad_leds = {}
        state.daw_leds = {}
        log(locked and "DAW pads locked" or "DAW pads unlocked")
      end
    elseif status_byte == CC_CH16 and value > 0 then
      if BUTTON_MODE_BY_CC[cc] then
        set_button_mode(BUTTON_MODE_BY_CC[cc])
      elseif KNOB_MODE_BY_CC[cc] then
        set_knob_mode(KNOB_MODE_BY_CC[cc])
      end
    end
  end)
  if not ok then
    log("MIDI error: " .. tostring(err))
  end
  drain_output()   -- LED feedback for this control right away
end

--------------------------------------------------------------------------------
-- Connection
--------------------------------------------------------------------------------

-- Port choices in the settings window. "" = automatic detection.
local PORT_AUTO = ""
local PORT_NONE = "-"   -- pad notes: do not forward

local function contains(names, wanted)
  for _, name in ipairs(names) do
    if name == wanted then return true end
  end
  return false
end

local function auto_control_port(names)
  for _, name in ipairs(names) do
    if name:find(DEVICE_MATCH, 1, true) and name:find(PORT_MATCH, 1, true) then
      return name
    end
  end
end

local function auto_through_port(names)
  for _, wanted in ipairs(THROUGH_MATCHES) do
    for _, name in ipairs(names) do
      if name:find(wanted, 1, true) then return name end
    end
  end
end

-- Resolve a saved port choice against the currently available ports.
-- Returns the port name, or nil plus a reason.
local function resolve_port(choice, names, auto)
  if choice == PORT_NONE then return nil, "off" end
  if choice ~= PORT_AUTO then
    if contains(names, choice) then return choice end
    return nil, "'" .. choice .. "' not available"
  end
  local name = auto(names)
  if name then return name end
  return nil, "not found automatically"
end

local function is_connected()
  return state.midi_in ~= nil and state.midi_in.is_open and output_available()
end

-- ALSA address ("24:2") of an output port, looked up by its port name with
-- "aseqsend -l". nil when aseqsend is missing or the port is not listed.
local function alsa_address(port_name)
  local ok, result = pcall(function()
    local pipe = io.popen("aseqsend -l 2>/dev/null")
    if not pipe then return nil end
    local found = nil
    for line in pipe:lines() do
      local trimmed = line:gsub("%s+$", "")
      if trimmed:sub(-#port_name) == port_name then
        found = trimmed:match("^%s*(%d+:%d+)")
        if found then break end
      end
    end
    pipe:close()
    return found
  end)
  if ok and result and result:match("^%d+:%d+$") then return result end
  return nil
end

local function disconnect()
  release_sounding_notes()
  state.encoder_held = false
  state.encoder_turned = false
  if output_available() then
    all_leds_off()
    drain_output()
  end
  if state.midi_in and state.midi_in.is_open then state.midi_in:close() end
  if state.midi_out and state.midi_out.is_open then state.midi_out:close() end
  if state.through_out and state.through_out.is_open then state.through_out:close() end
  clear_output_queue()
  state.midi_in = nil
  state.midi_out = nil
  state.out_address = nil
  state.output_via = nil
  state.through_out = nil
  state.in_name = nil
  state.out_name = nil
  state.pad_name = nil
  state.leds = {}
  state.pad_leds = {}
  state.daw_leds = {}
  state.pad_down = {}
  state.back_held = false
end

local function connect()
  disconnect()
  local inputs = renoise.Midi.available_input_devices()
  local outputs = renoise.Midi.available_output_devices()

  local in_name, in_reason = resolve_port(prefs.in_port.value, inputs, auto_control_port)
  local out_name, out_reason = resolve_port(prefs.out_port.value, outputs, auto_control_port)
  if not in_name or not out_name then
    state.problem = ("control %s: %s"):format(
      in_name and "output" or "input", (in_name and out_reason) or in_reason)
    return false
  end

  local ok, err = pcall(function()
    state.midi_in = renoise.Midi.create_input_device(in_name, on_midi)
  end)
  if not ok then
    state.problem = "could not open " .. in_name .. ": " .. tostring(err)
    log(state.problem)
    disconnect()
    return false
  end

  -- output: via aseqsend if possible, Renoise's MIDI output as fallback.
  -- The Renoise output device is opened in both cases: ALSA only keeps the
  -- keyboard's output open while some client uses the port, and without it
  -- the short-lived aseqsend calls never reach the keyboard. On the aseqsend
  -- path nothing is ever sent through it (sending through Renoise is what
  -- breaks its ALSA scheduler).
  local out_ok, out_err = pcall(function()
    state.midi_out = renoise.Midi.create_output_device(out_name)
  end)
  if not out_ok then
    state.problem = "could not open " .. out_name .. ": " .. tostring(out_err)
    log(state.problem)
    disconnect()
    return false
  end
  state.out_address = nil
  local method = output_method_in_use()
  if method ~= "renoise" then
    state.out_address = alsa_address(out_name)
  end
  if state.out_address then
    state.output_via = "aseqsend " .. state.out_address
  elseif method == "renoise" then
    state.output_via = "Renoise MIDI output"
  else
    state.output_via = "Renoise (aseqsend not available - may crash Renoise on exit)"
    log("aseqsend not available, using Renoise's MIDI output")
  end
  state.in_name, state.out_name = in_name, out_name

  -- pad notes: optional, everything else works without it
  local pad_name, pad_reason = resolve_port(prefs.pad_port.value, outputs, auto_through_port)
  state.pad_problem = nil
  if pad_name and pad_name == out_name then
    -- would send the pad notes back to the keyboard instead of Renoise
    pad_name, pad_reason = nil, "same port as the control output"
  end
  if pad_name then
    local pad_ok, pad_err = pcall(function()
      state.through_out = renoise.Midi.create_output_device(pad_name)
    end)
    if pad_ok then
      state.pad_name = pad_name
    else
      state.pad_problem = "could not open " .. pad_name .. ": " .. tostring(pad_err)
    end
  elseif pad_reason ~= "off" then
    state.pad_problem = pad_reason
    if pad_reason == "not found automatically" then
      state.pad_problem = "no virtual MIDI port found: set one up (see below), then press Reconnect"
      log("pad notes: no virtual MIDI port found. macOS: switch on the IAC Driver in "
        .. "Audio MIDI Setup. Windows: install loopMIDI. Linux: Midi Through.")
    end
  end
  if state.pad_problem then
    log("pad notes: " .. state.pad_problem)
  end

  -- startup SysEx: one burst, like Bitwig (the identity request must be part
  -- of it). On the Renoise path it bypasses the rate limit, so the burst is
  -- never split over several idle ticks.
  if state.out_address then
    for _, message in ipairs(INIT_SYSEX) do
      send(message)
    end
    drain_output()
  elseif state.midi_out and state.midi_out.is_open then
    for _, message in ipairs(INIT_SYSEX) do
      state.midi_out:send(message)
    end
  end
  -- the keyboard starts in these modes after the startup SysEx
  state.button_mode = "rec"
  state.knob_mode = "device"
  state.shift = false
  state.leds = {}
  state.takeover = {}
  state.problem = nil
  log(("connected: in %s, out %s, output via %s"):format(in_name, out_name, state.output_via or "-"))
  status("connected to " .. in_name)
  return true
end

-- Reconnect on the next idle tick (after a settings change)
local function request_reconnect()
  state.force_reconnect = true
  state.last_connect_try = -math.huge
end

--------------------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------------------

-- Settings window (built further below)
local settings_dialog = nil
local settings_refresh_ports = nil
local settings_refresh_status = nil

local function on_idle_work()
  refill_output_budget()
  if not prefs.enabled.value then return end

  if state.force_reconnect or not is_connected() then
    if os.time() - state.last_connect_try < CONNECT_RETRY_SECONDS then return end
    state.last_connect_try = os.time()
    state.force_reconnect = false
    if not connect() then return end
  end

  local song = current_song()
  if not song then return end

  local ok, err = pcall(function()
    local list = bankable_tracks(song)
    if state.bank > max_bank(list) then
      set_bank(list, max_bank(list))
    end
    follow_selection(song, list)
    update_leds(song, list)
  end)
  drain_output()
  if not ok then
    log("update error: " .. tostring(err))
  end
end

local function on_idle()
  on_idle_work()
  -- after the connection work, so the window shows the current state
  if settings_dialog and settings_dialog.visible and settings_refresh_status then
    settings_refresh_status()
  end
end

renoise.tool().app_idle_observable:add_notifier(on_idle)

renoise.tool().app_new_document_observable:add_notifier(function()
  state.pattern_queue = nil
  state.pattern_page = 0
  state.pattern_follow = true
  state.bank = 0
  state.param_page = 0
  state.param_device = nil
  state.last_selected = nil
  state.leds = {}
  state.pad_leds = {}
  state.takeover = {}
end)

renoise.tool().app_release_document_observable:add_notifier(function()
  release_sounding_notes()
  state.leds = {}
  state.pad_leds = {}
end)

-- Keyboard plugged in again (or ports changed): reconnect so the startup
-- SysEx is resent, and refresh the port lists in the settings window
renoise.Midi.devices_changed_observable():add_notifier(function()
  request_reconnect()
  if settings_dialog and settings_dialog.visible and settings_refresh_ports then
    settings_refresh_ports()
  end
end)

--------------------------------------------------------------------------------
-- Settings window
--------------------------------------------------------------------------------

-- Popup entries for a port choice: labels shown, values saved in prefs
local function port_choices(saved, names, auto, auto_label, allow_off)
  local labels, values = {}, {}
  local found = auto(names)
  labels[1] = ("Automatic (%s)"):format(found or (auto_label .. " not found"))
  values[1] = PORT_AUTO
  if allow_off then
    labels[#labels + 1] = "Off (pads do not play notes)"
    values[#values + 1] = PORT_NONE
  end
  for _, name in ipairs(names) do
    labels[#labels + 1] = name
    values[#values + 1] = name
  end
  -- a saved port that is not connected right now stays selectable
  if saved ~= PORT_AUTO and saved ~= PORT_NONE and not contains(names, saved) then
    labels[#labels + 1] = saved .. " (not connected)"
    values[#values + 1] = saved
  end
  local selected = 1
  for i, value in ipairs(values) do
    if value == saved then selected = i end
  end
  return labels, values, selected
end

-- The connection indicator at the top of the settings window: text and colour
local function connection_indicator()
  if not prefs.enabled.value then return "Disabled", { 150, 150, 150 } end
  if is_connected() then return "Connected", { 90, 200, 110 } end
  return "Not connected: " .. (state.problem or "waiting for the keyboard"), { 230, 100, 100 }
end

-- Only a problem is shown for the pads: a port you picked is visible in the list
local function pad_problem_text()
  if not is_connected() then return nil end
  if state.pad_name or prefs.pad_port.value == PORT_NONE then return nil end
  return state.pad_problem or "no pad notes port"
end

-- The ports to add as MIDI inputs in Renoise's preferences, named for this system
local PAD_PORT_FALLBACK = {
  LINUX = "Midi Through Port-0", MACINTOSH = "IAC Driver Bus 1", WINDOWS = "your loopMIDI port",
}

local function keys_port_hint()
  for _, name in ipairs(renoise.Midi.available_input_devices()) do
    if name:find("Oxygen Pro", 1, true) and name:find("USB MIDI", 1, true) then return name end
  end
  return "Oxygen Pro ... USB MIDI"
end

local function pad_port_hint()
  return state.pad_name or PAD_PORT_FALLBACK[platform_name()] or "the virtual MIDI port"
end

-- Keyboard output method (settings window)
local OUTPUT_METHODS = { "renoise", "aseqsend" }
local OUTPUT_METHOD_LABELS = {
  "Renoise MIDI output",
  "aseqsend (outside Renoise)",
}
local OUTPUT_METHOD_TOOLTIP =
  "How the tool sends SysEx and LEDs to the keyboard (Linux only).\n" ..
  "Renoise MIDI output (default): through Renoise's own MIDI output. Switch OFF\n" ..
  "\"Use ALSA Sequencer for MIDI event scheduling\" in Renoise's\n" ..
  "MIDI preferences, or Renoise crashes when you quit.\n" ..
  "aseqsend (outside Renoise): needs the program aseqsend (package alsa-utils).\n" ..
  "Switch that setting ON, for tight timing of external MIDI hardware."

local function output_method_index()
  for i, method in ipairs(OUTPUT_METHODS) do
    if method == prefs.output_method.value then return i end
  end
  return 1
end

local PAD_OCTAVE_ITEMS = {}
for octave = 0, 8 do PAD_OCTAVE_ITEMS[#PAD_OCTAVE_ITEMS + 1] = ("C-%d .. D#%d"):format(octave, octave + 1) end

local function show_settings()
  if settings_dialog and settings_dialog.visible then
    settings_dialog:show()
    return
  end

  local vb = renoise.ViewBuilder()
  local LABEL_WIDTH = 120
  local POPUP_WIDTH = 300
  local port_values = {}   -- popup id -> list of pref values
  local refreshing = false -- true while the tool itself updates the widgets

  -- Takeover mode (settings window): what a fader or knob does when its position
  -- doesn't match the value in Renoise
  local TAKEOVER_MODES = { "immediate", "catch", "scale" }
  local TAKEOVER_LABELS = {
    "Immediate (the value jumps to the control)",
    "Catch (wait until the control reaches the value)",
    "Scale (the value moves toward the control)",
  }
  local TAKEOVER_TOOLTIP =
    "What a fader or knob does when its position doesn't match the value in Renoise\n" ..
    "(after a bank change, a mouse edit or another track):\n" ..
    "Immediate: the value jumps to the position of the control.\n" ..
    "Catch: nothing happens until you move the control through the value.\n" ..
    "Scale: the value moves toward the control, and both reach the end of the\n" ..
    "range together. No jump, and no dead zone."

  local SPEED_LABELS = { "Normal", "Fast (x2)", "Faster (x3)", "Fastest (x4)" }
  local SPEED_TOOLTIP =
    "How far the cursor moves per encoder click in edit mode, like a mouse pointer speed.\n" ..
    "It multiplies all steps: a slow click moves 1, 2, 3 or 4 lines, and turning faster\n" ..
    "moves more. Pan and send amount (Back + turn) are not affected."
  local function speed_index()
    return math.max(1, math.min(#SPEED_LABELS, math.floor(prefs.encoder_speed.value)))
  end

  local function takeover_index()
    for i, mode in ipairs(TAKEOVER_MODES) do
      if mode == prefs.takeover_mode.value then return i end
    end
    return 2
  end


  local function port_row(label, id, pref, auto, auto_label, allow_off, tooltip)
    return vb:row {
      vb:text { text = label, width = LABEL_WIDTH, tooltip = tooltip },
      vb:popup {
        id = id,
        width = POPUP_WIDTH,
        tooltip = tooltip,
        notifier = function(index)
          if refreshing then return end
          local value = port_values[id] and port_values[id][index]
          if value ~= nil and value ~= pref.value then
            pref.value = value
            request_reconnect()
          end
        end,
      },
    }
  end

  -- The Keyboard connection group is built as a list too: the output method
  -- (aseqsend or Renoise) only exists on Linux, with an instruction for the
  -- ALSA MIDI scheduler that depends on the choice.
  local keyboard_group = {
    style = "group",
    margin = 8,
    spacing = 4,
    vb:row {
      spacing = 12,
      vb:text { text = "Keyboard connection", font = "bold" },
      vb:text { id = "connection", text = "", style = "custom", color = { 150, 150, 150 } },
    },
    port_row("Control input", "in_port", prefs.in_port, auto_control_port, "Mackie/HUI port", false,
      "Port the faders, knobs, buttons and pads arrive on.\nAutomatic picks 'Oxygen Pro ... Mackie/HUI'."),
    port_row("Control output", "out_port", prefs.out_port, auto_control_port, "Mackie/HUI port", false,
      "Port for the startup SysEx and the LEDs.\nAutomatic picks 'Oxygen Pro ... Mackie/HUI'."),
  }
  if platform_name() == "LINUX" then
    keyboard_group[#keyboard_group + 1] = vb:row {
      vb:text { text = "Keyboard output", width = LABEL_WIDTH, tooltip = OUTPUT_METHOD_TOOLTIP },
      vb:popup {
        id = "output_method",
        width = POPUP_WIDTH,
        items = OUTPUT_METHOD_LABELS,
        value = output_method_index(),
        tooltip = OUTPUT_METHOD_TOOLTIP,
        notifier = function(index)
          if refreshing then return end
          local method = OUTPUT_METHODS[index]
          if method and method ~= prefs.output_method.value then
            prefs.output_method.value = method
            request_reconnect()
          end
        end,
      },
    }
  end
  keyboard_group[#keyboard_group + 1] = vb:text { text = "Renoise MIDI setup (Edit > Preferences > MIDI)", style = "strong" }
  keyboard_group[#keyboard_group + 1] = vb:text { id = "keys_hint", text = "" }
  if platform_name() == "LINUX" then
    -- ON or OFF, depending on the Keyboard output choice
    keyboard_group[#keyboard_group + 1] = vb:text { id = "scheduler_hint", text = "" }
  end

  -- The Pads group is built as a list, because the extra instruction depends on
  -- the system (macOS: switch on the IAC driver; Windows: make a loopMIDI port)
  local pads_group = {
    style = "group",
    margin = 8,
    spacing = 4,
    vb:text { text = "Pads", font = "bold" },
    port_row("Pad notes output", "pad_port", prefs.pad_port, auto_through_port, "virtual MIDI port", true,
      "The tool forwards pad notes to this virtual MIDI port. Renoise must listen\n" ..
      "to the matching input port (see the instruction below) to play and record them.\n" ..
      "Linux: Midi Through.  macOS: IAC Driver.  Windows: a loopMIDI port."),
    vb:row {
      vb:text { text = "Pad range", width = LABEL_WIDTH },
      vb:popup {
        id = "pad_octave",
        width = POPUP_WIDTH,
        items = PAD_OCTAVE_ITEMS,
        tooltip = "Notes of the 16 pads (bottom-left pad first).\n" ..
                  "Also changed with the two buttons right of the pads.",
        notifier = function(index)
          if refreshing then return end
          prefs.pad_base.value = (index - 1) * 12
        end,
      },
    },
    vb:text { id = "pad_problem", text = "", style = "custom", color = { 230, 100, 100 }, visible = false },
  }
  -- First, once, outside Renoise (a separate program): make the virtual port exist
  local platform = platform_name()
  if platform == "MACINTOSH" then
    pads_group[#pads_group + 1] = vb:text {
      text = "Audio MIDI Setup app (Window > Show MIDI Studio > IAC Driver)", style = "strong" }
    pads_group[#pads_group + 1] = vb:text { text = "  - Check \"Device is online\"." }
    pads_group[#pads_group + 1] = vb:text { text = "  - Use the default bus, or add your own bus." }
  elseif platform == "WINDOWS" then
    pads_group[#pads_group + 1] = vb:text { text = "loopMIDI app (install it first)", style = "strong" }
    pads_group[#pads_group + 1] = vb:text { text = "  - Make a port." }
  end
  -- Then in Renoise
  pads_group[#pads_group + 1] = vb:text { text = "Renoise MIDI setup (Edit > Preferences > MIDI)", style = "strong" }
  pads_group[#pads_group + 1] = vb:text { id = "pad_hint", text = "" }

  local content = vb:column {
    margin = 10,
    spacing = 8,

    -- the switch for the whole tool: off = disconnected, LEDs off, nothing is handled
    vb:row {
      vb:checkbox {
        id = "enabled",
        value = prefs.enabled.value,
        notifier = function(value)
          if refreshing or value == prefs.enabled.value then return end
          prefs.enabled.value = value
          if value then request_reconnect() else disconnect() end
        end,
      },
      vb:text { text = "Enabled", font = "bold",
        tooltip = "Switches the whole tool on or off. Off: the tool disconnects from the\n" ..
                  "keyboard, the LEDs go out and the keyboard is just a MIDI keyboard." },
    },

    vb:column(keyboard_group),

    vb:column(pads_group),

    vb:column {
      style = "group",
      margin = 8,
      spacing = 4,
      vb:text { text = "Options", font = "bold" },
      vb:row {
        vb:text { text = "Encoder speed", width = LABEL_WIDTH, tooltip = SPEED_TOOLTIP },
        vb:popup {
          id = "encoder_speed",
          width = POPUP_WIDTH,
          items = SPEED_LABELS,
          value = speed_index(),
          tooltip = SPEED_TOOLTIP,
          notifier = function(index)
            if refreshing then return end
            prefs.encoder_speed.value = index
          end,
        },
      },
      vb:row {
        vb:text { text = "Takeover mode", width = LABEL_WIDTH, tooltip = TAKEOVER_TOOLTIP },
        vb:popup {
          id = "takeover_mode",
          width = POPUP_WIDTH,
          items = TAKEOVER_LABELS,
          value = takeover_index(),
          tooltip = TAKEOVER_TOOLTIP,
          notifier = function(index)
            if refreshing then return end
            local mode = TAKEOVER_MODES[index]
            if mode and mode ~= prefs.takeover_mode.value then
              prefs.takeover_mode.value = mode
              state.takeover = {}   -- start fresh with the new mode
            end
          end,
        },
      },
    },


    vb:horizontal_aligner {
      mode = "right",
      spacing = 4,
      vb:button {
        text = "Reconnect",
        width = 90,
        notifier = function() request_reconnect() end,
      },
      vb:button {
        text = "Close",
        width = 90,
        notifier = function() if settings_dialog then settings_dialog:close() end end,
      },
    },
  }

  -- (re)fill the port popups from the currently available ports
  settings_refresh_ports = function()
    local inputs = renoise.Midi.available_input_devices()
    local outputs = renoise.Midi.available_output_devices()
    local function fill(id, saved, names, auto, auto_label, allow_off)
      local labels, values, selected = port_choices(saved, names, auto, auto_label, allow_off)
      port_values[id] = values
      vb.views[id].items = labels
      vb.views[id].value = selected
    end
    refreshing = true
    fill("in_port", prefs.in_port.value, inputs, auto_control_port, "Mackie/HUI port", false)
    fill("out_port", prefs.out_port.value, outputs, auto_control_port, "Mackie/HUI port", false)
    fill("pad_port", prefs.pad_port.value, outputs, auto_through_port, "virtual MIDI port", true)
    refreshing = false
  end

  -- live status, called from the idle loop while the window is open
  settings_refresh_status = function()
    local text, colour = connection_indicator()
    vb.views.connection.text = text
    vb.views.connection.color = colour
    local problem = pad_problem_text()
    vb.views.pad_problem.text = problem or ""
    vb.views.pad_problem.visible = problem ~= nil
    vb.views.keys_hint.text = ("  - Add '%s' as MIDI input device."):format(keys_port_hint())
    vb.views.pad_hint.text = ("  - Add '%s' as MIDI input device."):format(pad_port_hint())
    refreshing = true
    local octave_index = math.floor(prefs.pad_base.value / 12) + 1
    if vb.views.pad_octave.value ~= octave_index then
      vb.views.pad_octave.value = octave_index
    end
    if vb.views.encoder_speed.value ~= speed_index() then
      vb.views.encoder_speed.value = speed_index()
    end
    if vb.views.takeover_mode.value ~= takeover_index() then
      vb.views.takeover_mode.value = takeover_index()
    end
    if vb.views.enabled.value ~= prefs.enabled.value then
      vb.views.enabled.value = prefs.enabled.value
    end
    if vb.views.output_method then   -- Linux only
      if vb.views.output_method.value ~= output_method_index() then
        vb.views.output_method.value = output_method_index()
      end
      if prefs.output_method.value == "renoise" then
        vb.views.scheduler_hint.text = "  - Switch OFF \"Use ALSA Sequencer for MIDI event scheduling\""
      else
        vb.views.scheduler_hint.text = "  - Switch ON \"Use ALSA Sequencer for MIDI event scheduling\""
      end
    end
    refreshing = false
  end

  settings_refresh_ports()
  settings_refresh_status()
  settings_dialog = renoise.app():show_custom_dialog("Oxygen Pro", content)
end

--------------------------------------------------------------------------------
-- Menu and key binding
--------------------------------------------------------------------------------

renoise.tool():add_menu_entry {
  name = "Main Menu:Tools:Oxygen Pro:Settings...",
  invoke = show_settings,
}

renoise.tool():add_menu_entry {
  name = "Main Menu:Tools:Oxygen Pro:Enabled",
  selected = function() return prefs.enabled.value end,
  invoke = function()
    prefs.enabled.value = not prefs.enabled.value
    if prefs.enabled.value then
      request_reconnect()
      status("enabled")
    else
      disconnect()
      status("disabled")
    end
  end,
}

renoise.tool():add_menu_entry {
  name = "Main Menu:Tools:Oxygen Pro:Reconnect",
  invoke = request_reconnect,
}

renoise.tool():add_keybinding {
  name = "Global:Tools:Oxygen Pro Settings...",
  invoke = function(repeated) if not repeated then show_settings() end end,
}
