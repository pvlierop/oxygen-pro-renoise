--[[ Output to the keyboard: queue, aseqsend and Renoise MIDI output. ]]

local M_state = require("oxygen_pro.state")

local state = M_state.state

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

return {
  clear_output_queue = clear_output_queue,
  drain_output = drain_output,
  forward = forward,
  output_available = output_available,
  refill_output_budget = refill_output_budget,
  send = send,
}
