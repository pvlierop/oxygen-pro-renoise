--[[ Main loop: idle work, timers, song and preference notifiers. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_output = require("oxygen_pro.output")
local M_bank = require("oxygen_pro.bank")
local M_led_update = require("oxygen_pro.led_update")
local M_pads = require("oxygen_pro.pads")
local M_back_row = require("oxygen_pro.back_row")
local M_connection = require("oxygen_pro.connection")

local CONNECT_RETRY_SECONDS = M_constants.CONNECT_RETRY_SECONDS
local prefs = M_prefs.prefs
local state = M_state.state
local bankable_tracks, current_song, log, max_bank = M_util.bankable_tracks, M_util.current_song, M_util.log, M_util.max_bank
local drain_output, refill_output_budget = M_output.drain_output, M_output.refill_output_budget
local follow_selection, set_bank = M_bank.follow_selection, M_bank.set_bank
local update_leds = M_led_update.update_leds
local release_sounding_notes = M_pads.release_sounding_notes
local sync_macros = M_back_row.sync_macros
local connect, is_connected, request_reconnect = M_connection.connect, M_connection.is_connected, M_connection.request_reconnect

--------------------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------------------

-- Settings window (built further below)
local settings_ui = {}   -- dialog, refresh_ports, refresh_status: filled in by the settings window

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
    sync_macros()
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
  if settings_ui.dialog and settings_ui.dialog.visible and settings_ui.refresh_status then
    settings_ui.refresh_status()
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
  if settings_ui.dialog and settings_ui.dialog.visible and settings_ui.refresh_ports then
    settings_ui.refresh_ports()
  end
end)

return {
  settings_ui = settings_ui,
}
