--[[ Parameter scaling and the takeover modes (immediate, catch, scale). ]]

local M_constants = require("oxygen_pro.constants")
local M_prefs = require("oxygen_pro.prefs")
local M_state = require("oxygen_pro.state")

local FADER_MIN_DB, PICKUP_RANGE = M_constants.FADER_MIN_DB, M_constants.PICKUP_RANGE
local prefs = M_prefs.prefs
local state = M_state.state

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

return {
  LINEAR_SCALE = LINEAR_SCALE,
  VOLUME_SCALE = VOLUME_SCALE,
  apply_control = apply_control,
  scaled_takeover = scaled_takeover,
}
