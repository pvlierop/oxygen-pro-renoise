# How it fits together

Most controls on the keyboard do something different depending on a few **modes**. This
page explains the modes and how they depend on each other. The other pages then describe
the details.

## The panel

![Simplified drawing of the Oxygen Pro 49 with numbered control groups](img/keyboard.svg)

*Simplified drawing, not to scale. The three red buttons above Shift, the Note Repeat button,
the wheels, the octave buttons and the keys are not used by the tool.*

| # | Group | Described in |
|---|---|---|
| 1 | **Faders**: 8 tracks and the master | [Faders](controls.md#faders) |
| 2 | **Mixer buttons**: the 8 red buttons under the faders | [Mixer buttons](controls.md#mixer-buttons-row-below-the-faders) |
| 3 | **Knobs** 1–8 | [Knobs](controls.md#knobs) |
| 4 | **Bank buttons** ◄ ► | [Bank buttons](controls.md#bank-buttons) |
| 5 | **Display and encoder** | [Encoder](controls.md#encoder-under-the-display) |
| 6 | **Back** and **Shift** | [Back button](controls.md#back-button), [Shift pads](controls.md#shift-pads-daw-pads) |
| 7 | **Pads**: 16, two rows of 8 | [Pads](pads.md) |
| 8 | **The two buttons right of the pads** | [Pads](pads.md) |
| 9 | **Transport** (rewind, forward, loop, stop, play, record) | [Transport](controls.md#transport) |
| 10 | **MODE button** under fader 9: the mixer button mode | [Mixer buttons](controls.md#mixer-buttons-row-below-the-faders) |

## The state of the keyboard

Five things decide what a control does right now:

| What | Controls it changes | How you change it | Where you see it |
|---|---|---|---|
| **Button mode**: Rec, Select, Mute, Solo or Off | the 8 mixer buttons under the faders | the **MODE** button under fader 9 (the LEDs next to it show the mode) | the button LEDs, and the status bar |
| **Knob mode**: Volume, Pan, Device or Sends | the 8 knobs | **Shift + pad** (Pan, Device, Sends pads) | the blinking Shift pad, and the status bar |
| **Pad mode**: Instrument, Edit or Pattern | the 16 pads, the encoder, and in Edit mode the knobs | **press the encoder** (a short press, without turning) | the pad colours, and the status bar |
| **Sampler macros**: on or off | the 8 knobs, while the instrument editor shows | automatic in a Sampler tab, or a Shift pad toggle | bottom pad 4 (green) of the Shift layer, and the status bar |
| **Layer**: normal, **Back** held, or **Shift** | the 16 pads | hold the **Back** button, or **Shift** (or lock it with Shift + bank ►) | the pad colours |

The faders, the bank buttons and the transport buttons don't depend on a mode.

**The status bar** (bottom left of the Renoise window) shows the pad mode and the knob mode
on one line whenever one of them changes, for example
*Pads: Instrument | Knobs: Pan*. See [Status line](controls.md#status-line).

## What the knobs control right now

The knobs follow the first rule that applies:

```mermaid
flowchart TD
    A[A knob is turned] --> B{Sampler macros on?}
    B -- yes --> M[Instrument macro 1-8]
    B -- no --> C{Pad mode is Edit?}
    C -- yes --> E[Edits the note at the cursor:<br/>note, instrument, volume, pan, delay, effects]
    C -- no --> D{Knob mode}
    D --> V[Volume of the 8 tracks]
    D --> P[Pan of the 8 tracks]
    D --> S[Send amount of the 8 tracks]
    D --> DV[8 parameters of the selected device]
```

![What knobs 1 to 8 control in each mode](img/knobs-modes.svg)

1. **Sampler macros** win. They are on while a Sampler tab shows (automatic), or when you
   switch them on with the toggle pad. See [Sampler macros](controls.md#sampler-macros-automatic-or-toggle).
2. Otherwise **Edit mode** wins: the knobs edit the pattern at the cursor.
3. Otherwise the **knob mode** decides: Volume, Pan, Sends or Device.

Pressing **Pan, Device or Sends** switches the Sampler macros off. In Edit mode the knob
mode you pick is remembered and returns when you leave Edit mode (*Knobs: Edit (then Pan)*).

## What the pads do right now

The pads follow the layer first, then the pad mode:

| Layer | Pads |
|---|---|
| **Back held** | **device control**: the top row selects, bypasses and swaps the devices of the selected track; the bottom row follows the knob mode (parameter pages, a pan bar, a send level bar, or the column setup in Edit mode). The pads play no notes. |
| **Shift** (held, or locked with Shift + bank ►) | fixed **DAW pads**: Pan, Device and Sends (knob modes), the Sampler macros toggle, Save, Quantize, View, Undo. The tool paints the colours. |
| **Normal** | depends on the **pad mode** (below) |

| Pad mode | The pads | The encoder turn |
|---|---|---|
| **Instrument** (the start mode) | play notes on the selected instrument, in the track's colour | switches the main **view**: Pattern Editor, Mixer, Sampler tabs, and so on |
| **Edit** | pattern editing at the cursor: note-off, delete, insert line, transpose, copy and paste, undo, clone and new pattern | moves the **cursor** up and down, faster when you turn faster |
| **Pattern** | launch positions of the pattern sequence: tap = queue, double tap = jump now | switches the main view, like Instrument mode |

A short **press of the encoder** goes to the next pad mode: Instrument → Edit → Pattern →
Instrument. Edit and Pattern mode show the Pattern Editor. Turning the encoder while you
hold it selects the **previous or next instrument** in every pad mode.

## Where the Back button fits

**Back** is a layer, not a mode. While you hold it, the pads and the encoder turn are for
devices: the pads select devices and pages, and **Back + turn** steps the presets of the
selected device (in Device mode) or changes pan or send amount of the selected track (in
Pan and Sends mode). Release Back and everything is as it was.

## What you can see on the keyboard

- **The pad colours** tell the pad mode: track colour (Instrument), editing colours (Edit),
  playing and queued positions (Pattern), device colours (Back held).
- **The Shift pad lights** (with Shift held or locked) show what the knobs do: the active
  knob mode blinks, **top pad 4** (red) blinks in Edit mode, **bottom pad 4** (green) blinks
  while the Sampler macros are on. Only one light blinks at a time.
- **The mixer button LEDs** show the button mode for the 8 tracks in the current bank.

## A typical session

1. **Mix:** the faders are the volumes of the 8 tracks in the bank, the buttons mute or solo
   them, and the bank buttons ◄ ► move to the next 8 tracks. Choose **Pan** with Shift + pad,
   and the knobs pan the same 8 tracks.
2. **Play:** you start in Instrument mode. The pads play the selected instrument, and the
   encoder turn switches views.
3. **Edit:** press the encoder once. The pads edit the pattern at the cursor, the encoder
   moves the cursor, and the knobs edit the note under it.
4. **Launch:** press the encoder again for Pattern mode, and tap pads to queue patterns.
5. **Tweak a device:** hold **Back** and tap a device on the top row. Release Back, switch
   the knobs to **Device** with Shift + pad, and the knobs control its parameters.
6. **Shape a sample:** open the Sampler. The knobs become the instrument macros by
   themselves. Press Pan, Device or Sends to get the previous mode back.

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)
