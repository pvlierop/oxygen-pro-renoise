# Reference

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

## LED colours

| Where | Colour | Meaning |
|---|---|---|
| Pads, normal | track colour | colour of the selected track. The hue is used, so soft colours still look different. Grey becomes white. |
| Pads, normal | white | pad held |
| Pads, edit mode | see [Edit mode](pads.md#edit-mode-pattern-editing) | one colour per function pair; white while held |
| Pads, pattern mode | see [Pattern mode](pads.md#pattern-mode-launching-patterns) | orange (theme) = playing, blinking = queued, white = other positions |
| Pads, Back held | see [Pads](pads.md#with-back-held-device-control) | devices / parameter pages |
| Mixer buttons | on / off | state of the current button mode |
| Transport | on / off | play, record (edit mode), loop, metronome |

The pads only know a fixed palette of 13 colours (see the
[technical reference](#messages)), with no brightness levels. Two tracks with
nearly the same hue show the same pad colour.

---

## Combinations that do not work

The keyboard handles these itself, and they never reach the tool:

| Combination | What the keyboard does |
|---|---|
| **Shift + bank ◄** / **►** | arpeggiator lock / pad lock |
| **Shift + <<** / **>>** | sent as **computer keystrokes**, likely arrow keys. The Oxygen is also a USB keyboard. They act in whichever window has focus. |
| **Back + << / >> / bank** | the keyboard swallows the Back press. Back + **pads** does work. |
| **Octave buttons** | shift the **keys** only, not the pads. Use the buttons right of the pads. |

## Technical reference

All control data goes through the `Mackie/HUI` port, which is the keyboard's third
MIDI port. The tool reads it through Renoise. How it writes to it (SysEx and LEDs)
depends on *Keyboard output*:

- **Renoise MIDI output** (default): through Renoise, at most 8 messages per idle
  tick. The startup burst goes out in one piece.
- **aseqsend**: one synchronous `aseqsend` call per idle tick or MIDI callback,
  holding all pending messages, so their order is kept. A Renoise output device on
  the port stays open, unused, so ALSA keeps the keyboard's output alive.

See [Linux: Renoise's ALSA MIDI scheduler](getting-started.md#linux-renoises-alsa-midi-scheduler) for
which one to use.

### Startup (sent on every connect)

Sent as one burst. With `aseqsend`, the ALSA address is looked up with
`aseqsend -l` from the chosen output port.

```
F0 7E 7F 06 01 F7                      identity request
F0 00 01 05 7F 00 00 6D 00 01 02 F7    DAW mode
F0 00 01 05 7F 00 00 6E 00 01 02 F7    control mode
F0 00 01 05 7F 00 00 6E 00 01 07 F7    control mode
F0 00 01 05 7F 00 00 6B 00 01 01 F7    LED control on
F0 00 01 05 7F 00 00 6C 00 01 03 F7    LED mode: software
```

The identity request has to be part of the same burst. Without it the keyboard
ignores the other commands.

### Messages

| Control | Message |
|---|---|
| Faders 1–8 | CC 12–19, ch 1, 0–127 |
| Master fader | CC 41, ch 1 |
| Knobs 1–8 | CC 22–29, ch 1, 0–127 (absolute) |
| Mixer buttons 1–8 | CC 32–39, ch 1. One message per press; the keyboard alternates 127 / 0. |
| Mixer button LEDs | CC 32–39, ch 1, 127 / 0 (sent by the tool) |
| Button mode | CC 57 off, 58 rec, 59 select, 60 mute, 61 solo, ch 16 |
| Knob mode | CC 85 pan, 86 device, 87 sends, ch 16 (the tool also accepts CC 83 = volume, but no pad of the keyboard sends it) |
| Bank ◄ / ► | CC 110 / 111, ch 1 (127 press, 0 release) |
| Transport | CC 114 loop, 115 <<, 116 >>, 117 stop, 118 play, 119 record, ch 1 |
| Metronome | CC 106, ch 1 |
| Back | CC 104, ch 1 (127 press, 0 release) |
| Shift | CC 105, ch 13 |
| Encoder turn / press | CC 103 (>64 right, <64 left) / CC 102, ch 1 |
| Buttons right of pads | CC 107 / 108, ch 1 (127 press, 0 release) |
| 4th Shift/DAW pad (bottom) and the whole top row | CC 0, ch 1, 127 on press (toggles the Sampler macros) |
| Pads | notes 40–43, 48–51 (top row), 36–39, 44–47 (bottom row), ch 1 |
| Pad LEDs | note-on, ch 1, velocity = colour (see palette below); +64 = blink |
| Pad LEDs, locked DAW layer | note-on, **ch 3**, same notes and palette |

**Pad colour palette.** These are the only values that light, all tested. Values
in between show as off, and there is no brightness control.

| Colour | Value | Colour | Value | Colour | Value |
|---|---|---|---|---|---|
| red | 3 | aqua | 60 | magenta | 51 |
| orange | 11 | cyan | 56 | rose | 35 |
| yellow | 15 | azure | 44 | white | 63 |
| chartreuse | 14 | blue | 48 | off | 0 |
| green | 12 | violet | 50 | | |

Add 64 to any value to make it blink. "Off" (velocity 0) has to go through
Renoise's MIDI output: `aseqsend` turns note-on velocity 0 into a note-off, which
the keyboard ignores.

### Sources

- Bitwig's open-source Oxygen Pro extension:
  [bitwig/bitwig-extensions](https://github.com/bitwig/bitwig-extensions),
  `controllers/maudio/oxygenpro`
- Ableton's Oxygen Pro MIDI remote script, decompiled:
  [gluon/AbletonLive12_MIDIRemoteScripts](https://github.com/gluon/AbletonLive12_MIDIRemoteScripts),
  `Oxygen_Pro`
- Inspiration for the encoder:
  [Arturia KeyLab Essential mk3 tool](https://www.renoise.com/tools/arturia-keylab-essential-mk3)

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

