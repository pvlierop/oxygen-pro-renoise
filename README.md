# Oxygen Pro for Renoise

[![checks](https://github.com/pvlierop/oxygen-pro-renoise/actions/workflows/ci.yml/badge.svg)](https://github.com/pvlierop/oxygen-pro-renoise/actions/workflows/ci.yml)

A control surface for [Renoise](https://www.renoise.com) and the **M-Audio Oxygen Pro**
keyboard: faders, knobs, mixer buttons with LED feedback, transport, and pads that
play notes, edit the pattern or launch patterns, plus device control.

![Simplified drawing of the Oxygen Pro 49 with numbered control groups](docs/img/keyboard.png)

*The numbers are explained in [How it fits together](docs/concepts.md#the-panel).*

> **Tested hardware: only the M-Audio Oxygen Pro 49.**
> The other Oxygen Pro models (25, 61, Mini) are **not supported and untested**.
> Support for them may come later.
>
> **Needs:** Renoise 3.5 or newer (Lua API 6.2).
>
> **Tested systems:** Linux (Renoise 3.5.4) and macOS. Windows is untested.
>
> This is an unofficial project, not affiliated with M-Audio, inMusic or Renoise.
> *M-Audio* and *Oxygen* are trademarks of their respective owners.

## What it does

- **Mixer**: 8 faders and a master fader, with the buttons in Rec, Select, Mute and
  Solo mode, and LEDs that follow the song.
- **Knobs**: Pan, Device and Sends modes, with a choice of takeover mode (no jumps). In a Sampler tab
  the knobs become the 8 instrument macros by themselves; for a detached instrument editor a
  pad in the Shift layer toggles them.
- **Pads, three modes** (encoder press cycles them):
  - **Instrument**: play the selected instrument, pads in the colour of the track.
  - **Edit**: pattern editing at the cursor (note-off, delete, insert and delete line,
    transpose, copy and paste, undo, clone and new pattern), the knobs edit note,
    instrument, volume, panning, delay and effects.
  - **Pattern**: launch positions of the pattern sequence, queue several, play from
    the current line.
- **Back button**: hold it for device control: select, bypass (double tap), swap two
  devices, presets, and a bottom row that follows the knob mode (pages, a pan bar,
  a send level bar, or the column setup in edit mode).
- **Shift layer** (the locked DAW pads): coloured knob mode pads, lights that show what
  the knobs do, and the toggle for the instrument macros.
- The whole thing switches the keyboard into DAW mode by itself: no DAW selection on
  the keyboard is needed.

## Install

1. Get `com.pvlierop.OxygenPro_V*.xrnx` from the releases, or build it yourself with
   `./build.sh`. Drag the file onto the Renoise window, or unzip it into a folder named
   `com.pvlierop.OxygenPro.xrnx` in Renoise's `Scripts/Tools` folder (on Linux:
   `~/.config/Renoise/V3.5.4/Scripts/Tools/`).
2. In **Edit → Preferences → MIDI** add `Oxygen Pro 49 USB MIDI` (the keys) and the
   virtual MIDI port for the pads as MIDI inputs: `Midi Through Port-0` on Linux, the
   `IAC Driver Bus 1` on macOS (switch it on first in *Audio MIDI Setup → MIDI Studio →
   IAC Driver → Device is online*), a loopMIDI port on Windows. Do **not** add the
   `Mackie/HUI` port: the tool handles it.
3. Restart Renoise. The tool is in **Tools → Oxygen Pro**.

On Linux, **"Use ALSA Sequencer for MIDI event scheduling"** (Edit > Preferences > MIDI) must be switched
off, or Renoise crashes when quitting. See [the manual](docs/getting-started.md#linux-renoises-alsa-midi-scheduler) for the details. On a Mac, keep the keyboard's computer type on
*Mac* (the shortcut pads then use Cmd).

## Documentation

The full manual is in **[docs/](docs/README.md)**:
[getting started](docs/getting-started.md) (installation, setup, settings, troubleshooting),
[how it fits together](docs/concepts.md) (the modes and layers; read this first),
[cheat sheet](docs/cheatsheet.md),
[controls](docs/controls.md), [pads](docs/pads.md),
[reference](docs/reference.md) (colours, MIDI messages) and
[development](docs/development.md) (code layout, tests). What changed in each version is in
the **[changelog](CHANGELOG.md)**.

## Tests

The tool has tests that run outside Renoise, with a mock of the Renoise API:

```
tests/run.sh
```

It needs `luajit` or `lua5.1` (and `luac5.1` for the syntax check).

## AI assistance

This tool was made with the help of an AI coding assistant ([Kiro](https://kiro.dev)).
The AI wrote most of the code, the tests and the documentation. The author set the goals and the
design, tried every change on a real Oxygen Pro 49 (Linux and macOS), and decides what is released.
The automatic tests check the logic without the keyboard; how the keyboard itself behaves was
checked by hand. If you find a bug, please [open an issue](https://github.com/pvlierop/oxygen-pro-renoise/issues).
Notes for AI assistants and new contributors (layout, rules, decisions) are in [AGENTS.md](AGENTS.md).

## Credits

- The keyboard's DAW protocol follows the open-source Oxygen Pro extension of
  [Bitwig](https://github.com/bitwig/bitwig-extensions) (MIT license) and Ableton's own
  Oxygen Pro control surface script. Only protocol facts were used, no code.
- [Renoise](https://www.renoise.com) and its Lua scripting API.

## License

[MIT](LICENSE)
