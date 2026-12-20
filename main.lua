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
  Knob mode         CC 85 pan, 86 device, 87 sends (ch 16); CC 83 = volume is
                    accepted too, but no pad of the keyboard sends it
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
                          others white; dark while the knobs are the macros.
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
  macros  the 8 instrument macros: automatic while a Sampler tab shows
          (editor attached); with a detached instrument editor, and inside
          a tab, a Shift layer pad (CC 0: top row or bottom pad 4) toggles
          them. Pan / Device / Sends switch them off. Wins over edit mode.
  pan     post-FX panning of the 8 tracks in the bank
  sends   "Amount" of the first send device on each of the 8 tracks
  device  parameters 1-8 of the selected device in the DSP chain (the first
          effect is selected when none is);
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

-- The parts of the tool, in dependency order (each one is in oxygen_pro/).
package.path = renoise.tool().bundle_path .. "?.lua;" .. package.path
for name in pairs(package.loaded) do   -- a tool reload starts from the files on disk
  if name:find("^oxygen_pro%.") then package.loaded[name] = nil end
end
require("oxygen_pro.constants")
require("oxygen_pro.prefs")
require("oxygen_pro.state")
require("oxygen_pro.util")
require("oxygen_pro.output")
require("oxygen_pro.scaling")
require("oxygen_pro.bank")
require("oxygen_pro.led_basics")
require("oxygen_pro.edit")
require("oxygen_pro.pattern")
require("oxygen_pro.back_row")
require("oxygen_pro.led_update")
require("oxygen_pro.pads")
require("oxygen_pro.handlers")
require("oxygen_pro.connection")
require("oxygen_pro.main_loop")
require("oxygen_pro.settings_window")

local M_prefs = require("oxygen_pro.prefs")
local M_util = require("oxygen_pro.util")
local M_connection = require("oxygen_pro.connection")
local M_settings_window = require("oxygen_pro.settings_window")
local prefs = M_prefs.prefs
local status = M_util.status
local disconnect, request_reconnect = M_connection.disconnect, M_connection.request_reconnect
local show_settings = M_settings_window.show_settings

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
