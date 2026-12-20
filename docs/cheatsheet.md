# Cheat sheet

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

A short list of what every control does, to keep next to the keyboard or to print. The
details are in [Controls](controls.md), [Pads](pads.md) and [How it fits together](concepts.md).

## What decides what a control does

| What | How you change it | How you see it |
|---|---|---|
| **Button mode** (mixer buttons) | **MODE** button under fader 9 | button LEDs, status bar |
| **Knob mode** | **Shift + pad**: Pan, Device or Sends | the blinking Shift pad, status bar |
| **Pad mode** | **encoder short press**: Instrument → Edit → Pattern → Instrument | pad colours, status bar |
| **Sampler macros** | **automatic** in an attached Sampler tab; the Shift layer pad toggles them (any top pad or bottom pad 4). A detached editor: pad only. | bottom pad 4 blinks green |
| **Back layer** | hold **Back** | device colours on the pads |
| **Shift layer** | hold **Shift**, or lock it with **Shift + bank ►** | Shift pad lights |

## Faders, mixer buttons, bank, transport

| Control | Does |
|---|---|
| **Faders 1–8** | volume of the 8 tracks in the bank |
| **Fader 9** | master volume |
| **Bank ◄ ►** | previous / next 8 tracks |
| **Mixer buttons**, mode **Rec** | select the track and toggle edit mode |
| mode **Select** / **Mute** / **Solo** | select / mute / solo the track (the LED shows the state) |
| mode **Off** | nothing |
| **Play** / **Stop** | start / stop. Stop again while stopped: stop all notes. |
| **Record** / **Loop** / **Metro** | edit mode / pattern loop / metronome, on or off |
| **<<** / **>>** | previous / next pattern. In pattern mode: previous / next page of pads. |

## Knobs 1–8: the first rule that applies

| Rule | Knobs 1–8 control |
|---|---|
| **Sampler macros** on | macro 1 … 8 of the selected instrument |
| **Edit mode** | note · instrument · volume · panning · delay · effect command · effect amount · column |
| knob mode **Volume** / **Pan** / **Sends** | that value of the 8 tracks in the bank |
| knob mode **Device** | 8 parameters of the selected device (page: **Back + bottom pads**) |

Pan, Device and Sends switch the macros off. Takeover (Catch by default): a knob acts once it
passes the current value.

## Encoder (under the display)

| | Instrument | Edit | Pattern |
|---|---|---|---|
| **Turn** | next / previous view | cursor up / down (faster when you turn faster) | next / previous view |
| **Hold + turn** | previous / next instrument | same | same |
| **Short press** | next pad mode | same | same |

**Back + turn**: Device mode = previous / next preset of the selected device. Pan / Sends
mode = pan / send amount of the selected track.

## Pads

| Mode | Pads | Buttons right of the pads |
|---|---|---|
| **Instrument** | play notes (bottom left = C-3), in the track's colour | octave up / down |
| **Edit** | top: Note-off · Delete · Insert line · Delete line · Transpose −1 · +1 · Clone pattern · Redo.<br>Bottom: Record · Play line · Edit step − · + · Copy line · Paste line · New pattern · Undo | previous / next track |
| **Pattern** | positions 00–15 (page 1): tap = queue, double tap = jump now, tap while stopped = start there | hold upper + pads: queue several. Hold lower + pad: play from the current line. |

**Back held:**

| Pads | Does |
|---|---|
| **Top row** 1–8 | tap = select device · double tap = bypass · hold one + tap another = swap |
| **Bottom row** | follows the knob mode: Device = parameter pages 1–8 · Pan = pan bar · Sends = level bar · Edit mode = column setup |

**Shift layer, bottom row:** Pan · Device · Sends · Sampler macros · Save (Ctrl+S) ·
Quantize (Ctrl+U) · View (Tab) · Undo (Ctrl+Z). Top pad 4 is a light for edit mode.

## Lights

| Light | Means |
|---|---|
| a **Shift pad blinks** (Pan, Device or Sends) | the active knob mode |
| **top pad 4** blinks red | edit mode: the knobs edit the pattern |
| **bottom pad 4** blinks green | Sampler macros on |
| **Record** pad blinks red | recording (edit mode on) |
| pattern pad **orange** / **blinking orange** | playing / queued |
| Back: **orange** / white / red device pad | selected / other / bypassed |

The status bar (bottom left of Renoise) shows both modes, for example
*Pads: Instrument | Knobs: Pan*.

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)
