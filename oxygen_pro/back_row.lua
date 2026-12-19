--[[ Back layer: the pads select and manage devices; instrument editor check. ]]

local M_constants = require("oxygen_pro.constants")
local M_state = require("oxygen_pro.state")
local M_util = require("oxygen_pro.util")
local M_scaling = require("oxygen_pro.scaling")
local M_bank = require("oxygen_pro.bank")

local BANK_SIZE, PAD_BLUE, PAD_CYAN, PAD_GREEN = M_constants.BANK_SIZE, M_constants.PAD_BLUE, M_constants.PAD_CYAN, M_constants.PAD_GREEN
local PAD_MAGENTA, PAD_OFF, PAD_ORANGE, PAD_ROSE = M_constants.PAD_MAGENTA, M_constants.PAD_OFF, M_constants.PAD_ORANGE, M_constants.PAD_ROSE
local PAD_WHITE = M_constants.PAD_WHITE
local state = M_state.state
local status, log = M_util.status, M_util.log
local LINEAR_SCALE = M_scaling.LINEAR_SCALE
local select_param_page, send_amount, sync_param_page = M_bank.select_param_page, M_bank.send_amount, M_bank.sync_param_page

-- The instrument editor (Sampler tab: Phrases, Keyzones, Waveform,
-- Modulation, Effects) is showing.
local function instrument_editor_showing()
  local ok, frame = pcall(function() return renoise.app().window.active_middle_frame end)
  return ok and frame >= 3 and frame <= 7
end

-- The instrument editor is a separate window (detached) in its own right
local function instrument_editor_detached()
  local ok, detached = pcall(function() return renoise.app().window.instrument_editor_is_detached end)
  return ok and detached == true
end

local function mixer_detached()
  local ok, detached = pcall(function() return renoise.app().window.mixer_view_is_detached end)
  return ok and detached == true
end

-- The instrument editor is on screen: a Sampler tab in the main window (attached),
-- or its own window (detached)
local function sampler_visible()
  return instrument_editor_showing() or instrument_editor_detached()
end

-- The knobs are the instrument macros: only while they are switched on (toggle in
-- the Shift layer, or the automatic setting) AND the instrument editor is on screen.
local function macros_active()
  return state.macros_on and sampler_visible()
end

-- One status line with both modes, shown whenever one of them changes:
--   Pads: Edit (pads edit, encoder = cursor) | Knobs: Pan
-- `pad_hint` (optional) is the short explanation after the pad mode.
local PAD_NAMES = { instrument = "Instrument", edit = "Edit", pattern = "Pattern" }
local KNOB_NAMES = { volume = "Volume", pan = "Pan", device = "Device", sends = "Sends" }
local function show_modes(pad_hint, note)
  local knobs
  if macros_active() then
    knobs = "Sampler macros"
  elseif state.pad_mode == "edit" then
    knobs = "Edit (then " .. (KNOB_NAMES[state.knob_mode] or state.knob_mode) .. ")"
  else
    knobs = KNOB_NAMES[state.knob_mode] or state.knob_mode
  end
  local pads = (PAD_NAMES[state.pad_mode] or state.pad_mode) .. (pad_hint and (" (" .. pad_hint .. ")") or "")
  status(("Pads: %s | Knobs: %s%s"):format(pads, knobs, note and (" " .. note) or ""))
end

-- Shift layer pad (CC 0): knobs <-> instrument macros. Only with the instrument
-- editor on screen.
local function toggle_macros()
  if state.macros_on then
    state.macros_on = false
    state.takeover = {}   -- the knobs change function: fresh takeover
    show_modes()
  elseif sampler_visible() then
    state.macros_on = true
    state.takeover = {}
    show_modes()
  else
    status("open a Sampler tab first")
  end
end

-- Called on every idle tick.
--  * Off when the instrument editor is no longer on screen (a Sampler tab left by
--    the encoder, the mouse, edit mode...): the knobs go back to the mode they had.
--  * Attached editor: on when a Sampler tab appears (automatic). The toggle still
--    works inside the tab; it stays as you set it until you leave the tabs. A detached
--    editor is always on screen, so there the toggle is the only way.
--  * Logs when the mixer or the instrument editor is detached or attached.
local function sync_macros()
  local tab = instrument_editor_showing()
  local detached = instrument_editor_detached()
  if state.macros_on and not (tab or detached) then
    state.macros_on = false
    state.takeover = {}
    show_modes()
  end
  if not detached and tab and not state.sampler_tab_before and not state.macros_on then
    state.macros_on = true
    state.takeover = {}
    show_modes(nil, "(automatic)")
  end
  state.sampler_tab_before = tab

  local mixer = mixer_detached()
  if state.mixer_detached ~= mixer or state.editor_detached ~= detached then
    log(("mixer %s, instrument editor %s"):format(
      mixer and "detached" or "attached", detached and "detached" or "attached"))
    state.mixer_detached, state.editor_detached = mixer, detached
  end
end

-- Colour of each knob mode, the same as on the locked DAW pads (Shift layer)
local MODE_COLOUR = { pan = PAD_CYAN, device = PAD_BLUE, sends = PAD_MAGENTA }

-- Bottom row of the Back layer: what you can do next in the current knob
-- mode, in the colour of that mode, so you see the mode the moment you press
-- Back. The row follows the knobs: it is dark while the knobs are the macros.
-- In edit mode (the knobs edit the pattern) it is the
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
    if state.pad_mode == "edit" or macros_active() then return nil end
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

return {
  MODE_COLOUR = MODE_COLOUR,
  back_row_colour = back_row_colour,
  back_row_press = back_row_press,
  back_row_turn = back_row_turn,
  instrument_editor_showing = instrument_editor_showing,
  macros_active = macros_active,
  show_modes = show_modes,
  sampler_visible = sampler_visible,
  toggle_macros = toggle_macros,
  sync_macros = sync_macros,
}
