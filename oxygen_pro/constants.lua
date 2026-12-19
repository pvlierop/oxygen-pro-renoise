--[[ Constants: port names, MIDI numbers, pad colours, startup SysEx. ]]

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
local CC_SAMPLER_TOGGLE = 0       -- bottom pad 4 and the whole top row of the Shift/DAW pads (127 on press)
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

return {
  BANK_SIZE = BANK_SIZE,
  BUTTON_MODE_BY_CC = BUTTON_MODE_BY_CC,
  CC_BACK = CC_BACK,
  CC_BANK_LEFT = CC_BANK_LEFT,
  CC_BANK_RIGHT = CC_BANK_RIGHT,
  CC_BUTTON_FIRST = CC_BUTTON_FIRST,
  CC_CH1 = CC_CH1,
  CC_CH13 = CC_CH13,
  CC_CH16 = CC_CH16,
  CC_ENCODER = CC_ENCODER,
  CC_ENCODER_PUSH = CC_ENCODER_PUSH,
  CC_FADER_FIRST = CC_FADER_FIRST,
  CC_SAMPLER_TOGGLE = CC_SAMPLER_TOGGLE,
  CC_FORWARD = CC_FORWARD,
  CC_KNOB_FIRST = CC_KNOB_FIRST,
  CC_LOOP = CC_LOOP,
  CC_MASTER = CC_MASTER,
  CC_METRONOME = CC_METRONOME,
  CC_PAD_OCTAVE_DOWN = CC_PAD_OCTAVE_DOWN,
  CC_PAD_OCTAVE_UP = CC_PAD_OCTAVE_UP,
  CC_PLAY = CC_PLAY,
  CC_RECORD = CC_RECORD,
  CC_REWIND = CC_REWIND,
  CC_SHIFT = CC_SHIFT,
  CC_STOP = CC_STOP,
  CHANNEL_AT_CH1 = CHANNEL_AT_CH1,
  CONNECT_RETRY_SECONDS = CONNECT_RETRY_SECONDS,
  DEVICE_MATCH = DEVICE_MATCH,
  FADER_MIN_DB = FADER_MIN_DB,
  INIT_SYSEX = INIT_SYSEX,
  KNOB_MODE_BY_CC = KNOB_MODE_BY_CC,
  LED_OFF = LED_OFF,
  LED_ON = LED_ON,
  LED_RESYNC_SECONDS = LED_RESYNC_SECONDS,
  MUTE_ACTIVE = MUTE_ACTIVE,
  NOTE_OFF_CH1 = NOTE_OFF_CH1,
  NOTE_ON_CH1 = NOTE_ON_CH1,
  NOTE_ON_CH3 = NOTE_ON_CH3,
  PAD_AQUA = PAD_AQUA,
  PAD_AZURE = PAD_AZURE,
  PAD_BASE_MAX = PAD_BASE_MAX,
  PAD_BASE_MIN = PAD_BASE_MIN,
  PAD_BLINK = PAD_BLINK,
  PAD_BLUE = PAD_BLUE,
  PAD_CHARTREUSE = PAD_CHARTREUSE,
  PAD_CYAN = PAD_CYAN,
  PAD_GREEN = PAD_GREEN,
  PAD_INDEX = PAD_INDEX,
  PAD_MAGENTA = PAD_MAGENTA,
  PAD_NOTES = PAD_NOTES,
  PAD_OFF = PAD_OFF,
  PAD_ORANGE = PAD_ORANGE,
  PAD_RED = PAD_RED,
  PAD_ROSE = PAD_ROSE,
  PAD_VIOLET = PAD_VIOLET,
  PAD_WHITE = PAD_WHITE,
  PAD_YELLOW = PAD_YELLOW,
  PICKUP_RANGE = PICKUP_RANGE,
  POLY_AT_CH1 = POLY_AT_CH1,
  PORT_MATCH = PORT_MATCH,
  THROUGH_MATCHES = THROUGH_MATCHES,
  TRACK_MASTER = TRACK_MASTER,
}
