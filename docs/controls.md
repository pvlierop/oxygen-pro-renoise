# Controls

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

**On this page:** [Faders](#faders) · [Mixer buttons (row below the faders)](#mixer-buttons-row-below-the-faders) · [Knobs](#knobs) · [Takeover mode](#takeover-mode) · [Bank buttons](#bank-buttons) · [Encoder (under the display)](#encoder-under-the-display) · [Transport](#transport) · [Back button](#back-button) · [Shift pads (DAW pads)](#shift-pads-daw-pads) · [Status line](#status-line)

## Faders

![The 9 faders, the mixer buttons and the button modes](img/faders.svg)

| Control | Action |
|---|---|
| Faders 1–8 | Volume (post-FX, the mixer faders) of the 8 tracks in the current bank |
| Fader 9 | Master volume |

What a fader does when it isn't where the value is, after a bank change or a mouse
edit, depends on the **takeover mode** (see [Takeover mode](#takeover-mode)). The default,
Catch, waits until the fader passes the current volume.

## Mixer buttons (row below the faders)

You choose the button mode with the **MODE** button under fader 9. The status bar shows it, for example
*buttons: mute*. Each LED shows **only** the state of that mode, for the 8 tracks in
the bank, including changes made with the mouse or undo.

| Mode | Press | LED lit when |
|---|---|---|
| **Rec** | select the track and toggle edit mode. Renoise has no per-track record arm. | the track is selected and edit mode is on |
| **Select** | select the track | the track is selected |
| **Mute** | mute / unmute | the track is muted |
| **Solo** | solo / unsolo | the track is soloed |
| **Off** | nothing | never |

## Knobs

You choose the knob mode on the keyboard with **Shift + pad**. The status bar shows
it, for example *Pads: Instrument | Knobs: Pan* (see [Status line](#status-line)). The tool starts in **device** mode. All knobs follow the
[takeover mode](#takeover-mode).

Choosing a knob mode never changes the view. Pan, Device and Sends are general
functions; the view (the Mixer, the DSP lane) is only something you look at. Turn the
encoder to switch views.

The knobs are not in a knob mode in two cases: in **edit mode** they edit the pattern,
and while the **Sampler macros** are on they are the instrument macros. Choosing a
knob mode (Pan, Device or Sends) switches the macros off.

![What knobs 1 to 8 control in each mode](img/knobs-modes.svg)

| Mode | Knobs 1–8 control |
|---|---|
| **Sampler macros** (automatic or toggle, see below) | the selected instrument's **8 macros**: the row of knobs at the top of the instrument editor, knob 1 = macro 1 … knob 8 = macro 8. With pick-up; the status bar shows the macro's name and value, e.g. *click from: 25.0*. They win over edit mode. |
| **Edit mode** (encoder press) | the note column at the cursor, whatever the knob mode. See [Edit mode](pads.md#edit-mode-pattern-editing). |
| **Device** | parameters of the selected device in the track's DSP chain, 8 per page. Change the page with **Back + bottom pads**. When no device is selected (a track you haven't looked at), the tool selects the **first effect** when you press Device, twist a knob, pick a page or use Back + turn. A track's first device is its Mixer device, so the first effect is the second one; with no effect the Mixer device is used. |
| **Volume** | volume of the 8 tracks in the bank |
| **Pan** | panning of the 8 tracks in the bank |
| **Sends** | *Amount* of the first send device on each of the 8 tracks |

### Sampler macros (automatic or toggle)

Whether the knobs are the 8 **instrument macros** depends on where the instrument editor
is. The mixer doesn't matter.

| Instrument editor | Macros |
|---|---|
| **attached** (a Sampler tab in the main window: Phrases, Keyzones, Sampler, Modulation, Effects) | **automatic**: they switch on when a Sampler tab appears, and off when you leave the tabs (encoder, mouse, or entering edit mode or pattern mode) |
| **detached** (its own window) | **toggle** only: the window is always open, so there is no moment of going into it |

The **toggle** is a press on one of the **Shift layer** pads that send CC 0 (all 8 pads of
the top row and bottom pad 4, see [Shift pads](#shift-pads-daw-pads)). It switches the
knobs between their normal mode and the macros.

- Inside an attached Sampler tab the toggle switches the automatic macros off, and on
  again. That choice stays until you leave the tabs.
- Pressing **Pan, Device or Sends** switches the macros off and sets that mode. They don't
  come back until you leave and re-enter a Sampler tab.
- With the editor **detached** the toggle works from any view, and the macros stay on
  until you toggle them off, press Pan, Device or Sends, or attach the editor again
  without a Sampler tab showing.
- With no instrument editor on screen, the toggle does nothing; the status bar says
  *open a Sampler tab first*.
- The **bottom pad 4** light of the Shift layer blinks green while the macros are on.

Automatic also keeps you from twisting parameters you can't see: with the mixer attached,
a Sampler tab hides the mixer and the DSP lane, so Pan, Device and Sends would change
things off screen.

The tool writes a line to `oxygen.log` when the mixer or the instrument editor is
detached or attached (and the state at start), for example
*mixer detached, instrument editor attached*.

The Back layer works in the Sampler tabs as everywhere. Note that in Device mode the knobs
change the selected device of the track even when you can't see its parameters in that
tab, so be careful there. Switch the macros on to be sure the knobs only touch the
instrument.

## Takeover mode

The faders and knobs of the keyboard are **absolute**: their position is the value. After
a bank change, a mouse edit, another track, or another knob mode, a control is not where
the value in Renoise is. The **takeover mode** in the settings window decides what
happens then. This is the same idea as the takeover or pick-up modes in Bitwig and
Ableton. Renoise has no such setting of its own that a tool could use.

| Mode | What happens | Good for |
|---|---|---|
| **Immediate** | the value jumps to the position of the control at once | quick, direct mixing; you accept jumps |
| **Catch** (default) | nothing happens until you move the control **through** the value; then it follows | no jumps, and the control always means what it shows |
| **Scale** | the value moves **toward** the control by the same share of the way that is left, so both reach the end of the range together | no jumps and no dead zone; the control can be far from the value and still work |

How *Scale* works: the first touch only learns where the control is. Move the control up,
and the value goes up, but by less than the control if the value was above it, or by
more if it was below. At the top of the control the value is at the top, and at the
bottom at the bottom. Once the control and the value are the same, they stay the same. A
value you change in Renoise is scaled from where it is now.

The mode applies to the faders, to all knob modes (Pan, Device, Sends, the macros) and to
the edit mode knobs. Values that are empty are written at once in every mode. Back + turn,
the pads and the pad bars set values directly and aren't affected. Choosing another mode
in the settings window takes effect at once.

Older versions had a checkbox *Soft takeover*. Off becomes *Immediate*, on becomes
*Catch*, and your choice carries over when you update.

## Bank buttons

| Control | Action |
|---|---|
| **Bank ◄** / **►** | previous / next bank of 8 tracks. Acts on press. The first track of the new bank gets selected, so Renoise visibly jumps there. Nothing happens at the first / last bank. |

The status bar shows the bank, for example *tracks 9-16 of 20*. Send tracks come
after the normal tracks. The master isn't in the banks; it has fader 9.

Within a bank, select a track with the mixer buttons in **Select** mode or with
the mouse. Selecting a track outside the current bank moves the bank along.

## Encoder (under the display)

| Control | Instrument mode | Edit mode | Pattern mode |
|---|---|---|---|
| **Turn** | previous / next main view: Pattern Editor ⇄ Mixer ⇄ Phrases ⇄ Keyzones ⇄ Sampler ⇄ Modulation ⇄ Effects ⇄ Plugin ⇄ MIDI. Wraps around and skips views Renoise doesn't allow right now. | cursor **up / down** in the pattern, **faster when you turn faster** (see below). Stops at the first / last line. | views, the same as instrument mode |
| **Hold + turn** | previous / next **instrument** | previous / next **instrument** | previous / next **instrument** |
| **Short press** (without turning) | **next pad mode**: instrument → edit → pattern → instrument. The pads change right away, so you see the mode on the keyboard. | same | same |

**Turning speed.** The keyboard sends the same message for every click, so the tool
measures the time between clicks (a fast spin gives a click every ~80 ms, a normal
turn 240–320 ms, a slow turn 400 ms or more). It's used for the cursor in edit mode
and for Back + turn in Pan and Sends mode:

| Time since the previous click | Step | Cursor | Send amount | Pan |
|---|---|---|---|---|
| over 300 ms (slow) | ×1 | 1 line | 2 % | 4 % |
| 120 – 300 ms (normal) | ×2 | 2 lines | 4 % | 8 % |
| under 120 ms (fast) | ×4 | 4 lines | 8 % | 16 % |
| 6th fast click in a row | ×8 | 8 lines | 16 % | 32 % |

Turning the other way starts at ×1 again. For the smallest step, turn slowly.

The status bar shows both modes, for example *Pads: Pattern (tap = queue, double tap = now) | Knobs: Pan*. See [Pads](pads.md#pads)
for what the pads do in each mode. Each press is one step; from pattern mode the next press goes back to instrument mode.

**The tool starts in instrument mode.** Reconnecting the keyboard or loading another
song keeps the current mode.

> The keyboard swallows **Back + encoder press** and **Shift + encoder press**:
> they never reach the tool.

## Transport

| Button | Action | LED |
|---|---|---|
| **Play** | start / stop | on while playing |
| **Stop** | stop. Pressed again while stopped: stop all notes. | – |
| **Record** | edit mode on / off | on in edit mode |
| **Loop** | pattern loop on / off | on when looping |
| **Metronome** | metronome on / off | on when on |
| **<<** / **>>** | previous / next pattern in the sequence. While playing it jumps to line 1 of that pattern. Does nothing at the first / last pattern. In **pattern mode** they flip the pad pages instead (see [Pattern mode](pads.md#pattern-mode-launching-patterns)). | – |

## Back button

| Control | Action |
|---|---|
| **Hold** + pads | device control (see [Pads](pads.md#with-back-held-device-control)) |
| **Hold** + encoder turn | follows the knob mode (see the bottom row): **Device** = previous / next preset of the selected device; **Pan** = pans the selected track; **Sends** = the send amount of the selected track |

Back has no tap function: pressing it alone does nothing, and it never changes the
view. To get to the Sampler, turn the encoder through the views.

## Shift pads (DAW pads)

With **Shift**, the bottom row of pads has fixed DAW functions. **Shift + bank ►**
locks this layout ("lock DAW pads"), so you don't have to hold Shift.

![Shift layer: knob mode pads, the Sampler macros toggle, and the DAW shortcuts](img/pads-shift.svg)

| Pad (bottom row, left → right) | Sends | Action in Renoise | Colour |
|---|---|---|---|
| 1 **Pan** | CC 85, ch 16 | knob mode pan | cyan |
| 2 **Device** | CC 86, ch 16 | knob mode device | blue |
| 3 **Sends** | CC 87, ch 16 | knob mode sends (the *Amount* of the first `#Send` device on each track) | magenta |
| 4 *(no label)* | CC 0, ch 1 (127 on press) | shares its message with the whole top row: **Sampler macros on / off** (see [Sampler macros](#sampler-macros-automatic-or-toggle)). With the instrument editor on screen. | green |
| 5 **Save** | keystroke **Ctrl + S** | Save Song | white |
| 6 **Quantize** | keystroke **Ctrl + U** | Renoise default: *Deselect*. Optional: in Preferences → Keys, assign **"Toggle Record Quantized"** to Ctrl + U. | chartreuse |
| 7 **View** | keystroke **Tab** | next track / column. In Ableton, Tab switches Session ⇄ Arrangement. In Renoise the encoder already covers the views, so Tab stays as it is. | white |
| 8 **Undo** | keystroke **Ctrl + Z** | Undo | red |

The **active knob mode** (Pan, Device or Sends) **blinks**.

**What the knobs do right now** is shown by exactly one blinking light. Besides the
three knob mode pads there are two lights:

| Light | Blinks when |
|---|---|
| **Bottom pad 4** (green) | the **Sampler macros** are on (see [Sampler macros](#sampler-macros-automatic-or-toggle)). Solid green otherwise. |
| **Top pad 4** (red, above it) | the knobs **edit the pattern** (edit mode). Solid red otherwise. |
| Pan, Device or Sends | the active knob mode, when neither of the above applies |

The macros win over edit mode, as for the knobs themselves.

In **edit mode** the knobs edit the pattern, so no knob mode is active: the Pan,
Device and Sends pads are lit **solid**, and **top pad 4 blinks red** as a reminder that
you are in edit mode.

**Macro toggle.** Bottom pad 4 and all 8 pads of the top row send the same message
(CC 0), so the tool can't tell them apart: any of these 9 pads switches the Sampler
macros on or off. Only bottom pad 4 and top pad 4 have a light.
(Earlier versions used this message to fold the upper and right frame. That is gone.)

- The keystrokes (pads 5–8) are with the keyboard set to **PC / Windows**. See
  [Keyboard: computer type](getting-started.md#keyboard-computer-type-pc--mac).
- They come from the keyboard's built-in USB keyboard function, so they act on
  **whichever window has focus**: Renoise must be the active window. The tool
  doesn't see them.
- In the DAW mode the tool uses, these shortcuts are **fixed**. The keyboard only
  lets you change them in a "User DAW" or a preset.
- **Colours** (table above) are set by the tool with **note-on on MIDI channel 3**
  (`0x92`), using the same pad notes (36–51) and palette as the normal layer, which
  uses channel 1. Without the tool, the keyboard shows its own colours here
  (active knob mode green, the others red).
- **Lock detection:** while the DAW pads are locked, the keyboard keeps sending
  **CC 105 on ch 13 = 127** (the Shift message); unlock sends 0. The tool uses this
  to paint only the layer that is showing: locked → DAW colours (ch 3), unlocked →
  track colours (ch 1), repainted right away. Holding Shift without locking counts
  as locked while you hold it. The log (`oxygen.log`) shows "DAW pads locked" /
  "DAW pads unlocked".

## Status line

Whenever the pad mode, the knob mode or the Sampler macros change, the status bar (bottom
left of the Renoise window) shows **both modes** on one line:

| Example | Meaning |
|---|---|
| *Pads: Instrument \| Knobs: Pan* | pads play notes, the knobs are in Pan mode |
| *Pads: Edit (pads edit, encoder = cursor) \| Knobs: Edit (then Pan)* | edit mode: the knobs edit the pattern; Pan is the mode they return to |
| *Pads: Pattern (tap = queue, double tap = now) \| Knobs: Device* | pattern mode |
| *Pads: Instrument \| Knobs: Sampler macros (automatic)* | the macros switched on by themselves |

The short explanation after the pad mode only appears when the pad mode changes.

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

