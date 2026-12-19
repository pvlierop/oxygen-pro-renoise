--[[ Bank of 8 tracks and device mode helpers. ]]

local M_constants = require("oxygen_pro.constants")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")

local BANK_SIZE = M_constants.BANK_SIZE
local state = M_state.state
local max_bank, status = M_util.max_bank, M_util.status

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

-- Nothing selected (a track you have not looked at, or the first time): select the
-- first effect, so the Device knobs, the page pads and the presets work at once.
-- The first device of every track is its Mixer device; the first real effect is the
-- second one. With no effect the Mixer device is used.
local function ensure_selected_device(song)
  if song.selected_track_device then return song.selected_track_device end
  local devices = song.selected_track.devices
  local index = (devices[2] and 2) or (devices[1] and 1) or nil
  if index and select_device(song, index) then
    return song.selected_track_device
  end
  return nil
end

-- Selected device in the DSP chain, plus an id so the parameter page can be
-- reset when another device gets selected
local function selected_device(song)
  local device = ensure_selected_device(song)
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

return {
  ensure_selected_device = ensure_selected_device,
  follow_selection = follow_selection,
  select_device = select_device,
  select_param_page = select_param_page,
  send_amount = send_amount,
  set_bank = set_bank,
  sync_param_page = sync_param_page,
}
