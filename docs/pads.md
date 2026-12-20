# Pads

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

**On this page:** [Instrument mode: playing notes](#instrument-mode-playing-notes) · [Edit mode: pattern editing](#edit-mode-pattern-editing) · [Pattern mode: launching patterns](#pattern-mode-launching-patterns) · [With Back held: device control](#with-back-held-device-control)

## Instrument mode: playing notes

The pads play notes on the selected instrument and record into the selected
track, just like the keys. Renoise doesn't tie instruments to tracks: whatever
instrument is selected is the one that plays.

![Instrument mode: the 16 pads play notes, with the note names of the default range](img/pads-instrument.svg)

Linear layout, bottom row first:

```
top row:     G#3 A-3 A#3 B-3 C-4 C#4 D-4 D#4
bottom row:  C-3 C#3 D-3 D#3 E-3 F-3 F#3 G-3
```

The default range above is for bottom-left = C-3, Renoise notation.

| Control | Action |
|---|---|
| Button **right of the pads, top** | pads one octave up (instrument mode; edit mode = previous track, pattern mode = hold button) |
| Button **right of the pads, bottom** | pads one octave down (instrument mode; edit mode = next track, pattern mode = hold button) |

The range runs from C-0 to C-8. It's saved and shown in the status bar, for example
*pads: C-4 - D#5*.

## Edit mode: pattern editing

**Press the encoder** to switch to edit mode. The tool opens the Pattern Editor.
Renoise's own edit mode (record) is left as it is: switch it with the **Record**
button or the **Record** pad.
The pads edit at the cursor, and the **encoder moves the cursor** up / down.

![Edit mode: the 16 pads with their functions and colours](img/pads-edit.svg)

```
top row:     Note-off | Delete | Insert line | Delete line | Transpose -1 | Transpose +1 | Clone pattern | Redo
bottom row:  Record   | Play line | Edit step - | Edit step + | Copy line | Paste line | New pattern | Undo

buttons right of the pads:  upper = previous track,  lower = next track
```

With your thumb and index finger on the encoder, ring and pinky finger rest on
the two buttons: cursor up / down, column (knob 8) and track are all within one
hand.

| Pad | Action | Colour |
|---|---|---|
| **Note-off** | writes a note-off in the selected note column, then moves down by the edit step | orange |
| **Delete** | clears the selected note or effect column, then moves down by the edit step | red |
| **Insert line** | inserts an empty line at the cursor in the selected track; the lines below move down (the last line drops off) | green |
| **Delete line** | deletes the line at the cursor in the selected track; the lines below move up | rose |
| **Transpose -1 / +1** | the note at the cursor one semitone down / up | azure |
| **Clone pattern** | copies the current pattern to the **next position** in the sequence (a real copy, not an alias: editing it leaves the original alone) and goes there. The cursor line stays. | yellow |
| **New pattern** | inserts a new **empty** pattern after the current one, with the same number of lines, and goes there | yellow |
| Buttons **right of the pads** | **previous / next track** (upper / lower), like **Shift+Tab / Tab**. All tracks, also send tracks and the master; stops at the first / last one. The bank follows the selected track. In edit mode they don't shift the pad octave. | – |
| **Redo / Undo** | Renoise redo / undo | violet |
| **Record** | edit mode (record) on / off, same as the Record button | **blinks red** while recording (edit mode on), white when off |
| **Play line** | plays the line at the cursor and moves one line down, like Renoise's *Play Current Line*. Only while playback is stopped. | chartreuse |
| **Edit step - / +** | edit step 0–64 | blue |
| **Copy line** | copies the line at the cursor: all note and effect columns of the selected track (note, instrument, volume, panning, delay, effects). The copy is a snapshot: changing the line afterwards doesn't change it. | magenta |
| **Paste line** | pastes the copied line at the cursor (also into another track or pattern), then moves down by the edit step. Paste a few times to fill every 2nd / 4th line. With edit step 0 the cursor stays. | magenta |

- A pad lights **white** while you hold it.
- The edit pads write whether or not Renoise's edit mode (record) is on.
- Note-off and transpose need a note column. With an effect column selected, the
  status bar says *select a note column first*.
- Pads in edit mode don't play notes. The keys still do.
- **Back + pads** (device control) works in both modes.

![Edit mode: knobs 1 to 8 and the field of the line that each one edits](img/knobs-edit.svg)

**Knobs in edit mode** edit the note column at the cursor. The knob mode on the
keyboard (pan / device / sends) doesn't matter here. The knobs are absolute, so
knob halfway = `40` for volume. The status bar shows the value written.

**Takeover**, the same as for the faders and the other knob modes (see [Takeover
mode](controls.md#takeover-mode)). With the default, **Catch**, a knob only writes once it **reaches
or passes the value** at the cursor. Until then the status bar shows the current value
and which way to turn, for example *volume 20 - turn left to pick up*. After you move to
another line or column, or change the value some other way (typing, undo), the knob has
to catch it again. An **empty** value has nothing to catch, so the knob writes straight
away in every mode. The column knob (8) never needs to catch.

| Knob | Edits | Range |
|---|---|---|
| 1 | **note** (an empty note gets the selected instrument, like typing) | C-0 … B-9, knob halfway = C-5 |
| 2 | **instrument** | 00 … last instrument |
| 3 | **volume** | 00 … 80 |
| 4 | **panning** | 00 … 80, halfway = 40 = center |
| 5 | **delay** (micro-timing within the line) | 00 … FF |
| 6 | **effect command** in the local FX column: 0A 0U 0D 0G 0V 0I 0O 0T 0C 0S 0B 0E 0N 0M 0Z 0Q 0Y 0R | far left = no command |
| 7 | **effect amount** | 00 … FF |
| 8 | **column** inside the track: note columns, then effect columns | far left = note column 1 |

- Turning a knob shows the volume, panning, delay or local FX column when it was
  hidden.
- With the cursor in an **effect column** (master FX), knobs 6 / 7 edit that column,
  with all commands, including 0L 0P 0W 0X 0J and ZT ZL ZK ZG ZB ZD. Knobs 1–5
  then say *select a note column first*.
- With the cursor on an empty value, the knob writes its own position straight
  away. To clear a value, use the **Delete** pad.
- Back in instrument mode, the knobs follow the knob mode again.

## Pattern mode: launching patterns

![Pattern mode: the pads are sequence positions; orange plays, blinking orange is queued](img/pads-pattern.svg)

Each pad is a **position in the pattern sequence**, which
plays all tracks together. Switch to it with the **encoder press**. The tool opens the
Pattern Editor tab with the **Pattern Matrix** showing: that's Renoise's view of
the sequence positions × tracks.

```
page 1   top row:     position 00 01 02 03 04 05 06 07
         bottom row:  position 08 09 10 11 12 13 14 15
page 2   top row:     position 16 17 18 19 20 21 22 23
         bottom row:  position 24 25 26 27 28 29 30 31
...
```

(Renoise numbers sequence positions from 00.) Songs with more than 16 positions
have several pages; **<< / >>** flip between them (see below).

| Control | Action |
|---|---|
| **Tap** a pad while playing | **queued**: the pattern starts when the current one ends, like clicking a position in the Pattern Matrix |
| **Double tap** (same pad again within 0.3 s) | **jump now**. If the queued pattern already started in between, nothing happens. |
| **Tap** while stopped | start playback at that position |
| **Lower button** right of the pads **+ pad** | **play now from the current line**, like a right-click in Renoise's sequencer. The line stays the same (shorter pattern: its last line). Stopped: from the edit cursor line. |
| **Upper button** right of the pads **+ several pads** | **schedule several patterns** in that order, like Shift + click in Renoise. They all blink; each stops blinking when it starts. Stopped: the first pad starts playback, the next ones queue up after it. |
| **<< / >>** | **previous / next page** of 16 positions, while playing or stopped. The status bar shows it, e.g. *pattern mode: page 2 (16-31)*. Then tap a pad on that page to queue it (or, stopped, to start there). At the first / last page nothing happens. |
| **Encoder turn** | views, the same as in instrument mode, so you can check the mixer etc. while performing |

| Colour | Meaning |
|---|---|
| **orange** (the theme's selection colour) | playing position (stopped: the selected position, where playback starts) |
| **blinking** orange | queued |
| white | other positions in the song |
| off | no position (the song is shorter than 16) |

- The playing colour is the theme's *Selection Back* colour, the same as the
  selected slot in Renoise's sequencer: orange in the default theme. With another
  theme the pad takes the nearest pad colour. If the theme colour is grey, the pad
  uses orange, so it stays different from the white positions. After you load
  another theme, the pads follow within about a second (no restart needed).
- The status bar shows the position, the pattern and its name, for example
  *queued: position 03 (pattern 02) drop*.
- A tap reacts right away. The tool doesn't wait to see whether a second tap is
  coming; the second tap only turns the queue into "now".
- Knobs, faders, mixer buttons and transport work as normal. In pattern mode the
  buttons right of the pads are hold buttons (above), so they don't shift the pad
  octave there.
- **Scheduled in Renoise itself** (mouse, keyboard): the pads can't show that. The
  scripting API can set the schedule but not read it, so only patterns queued with
  the pads blink. If something else starts playing than the next queued pattern,
  the tool forgets its queue.
- **Back + pads** stays device control in this mode too.
- **Pages follow playback.** While the pads show the playing pattern's page, they
  flip along when playback moves to the next page (15 → 16 flips to page 2). After
  you flip to another page yourself, the pads stay there so they don't jump away
  while you choose; once a pattern on that page plays, they follow again.
  Entering pattern mode shows the playing pattern's page.

## With Back held: device control

![With Back held: the top row selects devices, the bottom row follows the knob mode](img/pads-back.svg)

| Pads | Action | LED |
|---|---|---|
| **Top row** 1–8 | select device 1–8 in the selected track's DSP chain | **orange = selected** (blinking orange ↔ red when it is bypassed), white = the other devices, red = a bypassed device that isn't selected, off = no device |
| **Bottom row** 1–8 | **follows the knob mode**, see below. In **edit mode** (the knobs edit the pattern) it is the **column setup** of the selected track instead. Dark while the knobs are the macros. | lit pads in the colour of the mode (the selected page, or the bar), the others white |

While Back is held, the pads don't play notes. A note that was already sounding
still gets its note-off.

The **top row** works in every knob mode and every pad mode, so you can switch a
preset or bypass an effect while you mix in Pan or Sends mode.

The **bottom row** shows the knob mode the moment you press Back: the lit pads
have the colour of the mode, the same as the Shift layer (**Pan cyan, Device blue,
Sends magenta**). The other pads are white. Pan and Sends are **bars**: the lit pads
show the level. It works on the **selected track**,
while the knobs control the 8 tracks of the bank (as the faders do).

| Knob mode | Bottom row | Tapping |
|---|---|---|
| **Device** (blue) | parameter pages 1–8 of the selected device (dark where the device has no more parameters) | selects the page |
| **Pan** (cyan) | the pan of the selected track as a **bar from the centre**: pad 4 is the centre and always lit, and the pads towards the left or the right are lit up to the current pan. The 7 positions are left 100 %, 67 %, 33 %, **centre**, right 33 %, 67 %, 100 %; pad 8 is dark. | sets the pan to that position |
| **Sends** (magenta) | the send amount of the selected track as a **level bar** over the 8 pads, from **pad 1 = 0 %** to **pad 8 = 100 %** in 7 equal steps: 0, 14.3, 28.6, 42.9, 57.1, 71.4, 85.7, 100 %. **All pads up to the current level are lit**: 80 % lights pads 1–6, 50 % lights pads 1–4, 100 % all 8. Pad 1 lights for any send above 0 %, so a send that is off shows no lit pad. A track without a send device has a dark row. | sets the level of that pad. Pad 1 switches the send off, pad 8 sends 100 %. The status bar shows the value. |

- Fine adjustment is for the **knobs**: the pads set 8 coarse levels.

**Edit mode: column setup.** In edit mode the knobs edit the pattern, so the bottom
row is not a knob mode row. It sets up the columns of the **selected track**, so you
don't need the mouse for it:

| Pad | Action | Light |
|---|---|---|
| 1 | show / hide the **volume column** | green = visible, white = hidden |
| 2 | show / hide the **panning column** | green / white |
| 3 | show / hide the **delay column** | green / white |
| 4 | show / hide the **local FX column** (the sample effect column in each note column) | green / white |
| 5 / 6 | **fewer / more note columns** | orange; white when the limit is reached |
| 7 / 8 | **fewer / more effect columns** | rose; white when the limit is reached |

- The limits come from Renoise: a sequencer track has 1–12 note columns and 0–8
  effect columns. The master and send tracks have no note columns, and the master
  keeps at least one effect column. The status bar says when there is nothing to
  change, for example *note columns: already the most (12)*.
- A knob turn in edit mode also shows a hidden column by itself; these pads are for
  doing it on purpose, and for hiding them again.
- The top row (devices) and Back + turn (presets) work in edit mode as everywhere.
- The knobs pick the new value up again afterwards, as after any change made
  elsewhere.
- Only the **first** send device of a track is controlled in Sends mode. A second
  send is a normal parameter of its device: use Device mode for that.

**Device gestures** (top row, while Back is held):

| Gesture | Action |
|---|---|
| **Tap** a device pad | select the device |
| **Double tap** (same pad again within 0.3 s) | **bypass on / off**. The first tap selects at once; nothing waits. The bypass happens when you **let go** of the second press, and only if it was a short press: if you hold that pad and tap another one, it's a swap, not a bypass. A bypassed device is red (orange ↔ red blinking while it is selected). |
| **Hold one pad and tap another** | the two devices **swap places**: the held one and the one you tap. All other devices stay where they are, and the held device keeps the selection (so it follows to its new pad). The first device (the track's Mixer device) always stays first, and nothing swaps with a pad that has no device. |
| **Back + encoder turn** | depends on the knob mode, like the bottom row. **Device mode: previous / next preset** of the selected device. The status bar shows the name, e.g. *Filter: preset 2/3  Bright*. From "no preset" the first turn selects preset 1; at the first / last preset nothing happens. Devices without presets say *no presets*. **Pan mode: pans the selected track** (it stops at the centre when you cross it). **Sends mode: the send amount** of the selected track. Both take 2 % per click, more when you turn faster (see *Turning speed* below). The bar on the bottom row follows. In edit mode and with the macros on, Back + turn is for the presets. |

The buttons right of the pads don't work with Back: the keyboard keeps Back + those
buttons for itself.

The blinking of a selected bypassed device is made by the tool (orange ↔ red, twice a
second), because the keyboard's own blink always goes to white.

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

