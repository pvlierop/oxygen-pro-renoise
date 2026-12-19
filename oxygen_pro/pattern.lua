--[[ Pattern mode: the 16 pads are sequence positions. ]]

local M_constants = require("oxygen_pro.constants")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_led_basics = require("oxygen_pro.led_basics")

local PAD_BLINK, PAD_OFF, PAD_ORANGE, PAD_RED = M_constants.PAD_BLINK, M_constants.PAD_OFF, M_constants.PAD_ORANGE, M_constants.PAD_RED
local PAD_WHITE = M_constants.PAD_WHITE
local state = M_state.state
local status = M_util.status
local pad_colour = M_led_basics.pad_colour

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

return {
  pattern_enter = pattern_enter,
  pattern_pad = pattern_pad,
  pattern_pad_colour = pattern_pad_colour,
  pattern_page_step = pattern_page_step,
  pattern_sync = pattern_sync,
}
