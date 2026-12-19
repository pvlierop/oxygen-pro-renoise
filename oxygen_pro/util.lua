--[[ Logging, status line and song helpers. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")

local BANK_SIZE, TRACK_MASTER = M_constants.BANK_SIZE, M_constants.TRACK_MASTER
local prefs = M_prefs.prefs
local state = M_state.state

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

return {
  bankable_tracks = bankable_tracks,
  current_song = current_song,
  log = log,
  master_track_index = master_track_index,
  max_bank = max_bank,
  output_method_in_use = output_method_in_use,
  platform_name = platform_name,
  slot_track_index = slot_track_index,
  status = status,
}
