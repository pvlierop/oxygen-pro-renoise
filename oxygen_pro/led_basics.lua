--[[ LED helpers: button LEDs, pad colours, pad note numbers. ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")
local M_output = require("oxygen_pro.output")

local BANK_SIZE, CC_CH1, LED_OFF, LED_ON = M_constants.BANK_SIZE, M_constants.CC_CH1, M_constants.LED_OFF, M_constants.LED_ON
local MUTE_ACTIVE, PAD_AQUA, PAD_AZURE, PAD_BLUE = M_constants.MUTE_ACTIVE, M_constants.PAD_AQUA, M_constants.PAD_AZURE, M_constants.PAD_BLUE
local PAD_CHARTREUSE, PAD_CYAN, PAD_GREEN, PAD_MAGENTA = M_constants.PAD_CHARTREUSE, M_constants.PAD_CYAN, M_constants.PAD_GREEN, M_constants.PAD_MAGENTA
local PAD_ORANGE, PAD_RED, PAD_ROSE, PAD_VIOLET = M_constants.PAD_ORANGE, M_constants.PAD_RED, M_constants.PAD_ROSE, M_constants.PAD_VIOLET
local PAD_WHITE, PAD_YELLOW = M_constants.PAD_WHITE, M_constants.PAD_YELLOW
local prefs = M_prefs.prefs
local state = M_state.state
local send = M_output.send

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

return {
  button_lit = button_lit,
  pad_colour = pad_colour,
  pad_out_note = pad_out_note,
  set_led = set_led,
}
