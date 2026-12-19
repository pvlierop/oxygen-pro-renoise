# Oxygen Pro for Renoise: manual

> **Tested hardware:** only the **M-Audio Oxygen Pro 49**. The other Oxygen Pro
> models (25, 61, Mini) are **not supported and untested**. This is an unofficial
> project and not affiliated with M-Audio or inMusic.

A Renoise tool that turns the **M-Audio Oxygen Pro 49** into a control surface for
Renoise 3.5 (Lua API 6): faders, knobs, mixer buttons with LED feedback, transport,
pads with track colours, an edit mode, a pattern mode (launch patterns) and device control.

It uses the same protocol as Bitwig's and Ableton's own Oxygen Pro integration.
When the tool connects, it switches the keyboard into DAW mode with
software-controlled LEDs. You don't need to pick a DAW on the keyboard.

---

## Contents

- [Installation](#installation)
- [One-time setup](#one-time-setup)
- [Takeover mode](#takeover-mode)
- [Settings window](#settings-window)
- [Controls](#controls)
  - [Faders](#faders)
  - [Mixer buttons](#mixer-buttons-row-below-the-faders)
  - [Knobs](#knobs)
  - [Bank buttons](#bank-buttons)
  - [Encoder](#encoder-under-the-display)
  - [Transport](#transport)
  - [Pads](#pads)
    - [Instrument mode: playing notes](#instrument-mode-playing-notes)
    - [Edit mode: pattern editing](#edit-mode-pattern-editing) (pads and knobs)
    - [Pattern mode: launching patterns](#pattern-mode-launching-patterns)
    - [With Back held: device control](#with-back-held-device-control)
  - [Back button](#back-button)
  - [Shift pads (DAW pads)](#shift-pads-daw-pads)
- [LED colours](#led-colours)
- [Combinations that do not work](#combinations-that-do-not-work)
- [Troubleshooting](#troubleshooting)
- [Technical reference](#technical-reference)
- [Code layout](#code-layout)
- [Tests](#tests)

---

## Installation

The tool lives in a folder named after its ID, in Renoise's `Scripts/Tools` folder:

```
~/.config/Renoise/V3.5.4/Scripts/Tools/com.pvlierop.OxygenPro.xrnx/
├── main.lua        (starts the tool: loads the parts in oxygen_pro/, menu entries)
├── oxygen_pro/     (the parts of the tool, one file each; see Code layout below)
├── manifest.xml
├── README.md
├── LICENSE
├── docs/manual.md  (this manual)
├── oxygen.log      (created by the tool: errors and connection messages)
├── preferences.xml (created by Renoise: your settings)
└── tests/          (automatic tests, run outside Renoise; see Tests below)
    ├── run.sh      all checks: syntax, globals, tests
    ├── run.lua     test runner
    ├── mock.lua    imitation of the Renoise API and the keyboard
    └── test_*.lua  the tests
```

You can also install the packaged file `com.pvlierop.OxygenPro_V<version>.xrnx`
(made with `./build.sh`, or from the releases) by dragging it onto the Renoise window.

Restart Renoise after installing or updating. The tool shows up under
**Tools → Oxygen Pro**. Renoise loads `main.lua`, which loads the files in `oxygen_pro/`; the `tests`
folder doesn't affect the tool.

Make sure no **Duplex** configuration is running on the same port. Otherwise both
tools react to the keyboard.

---

## One-time setup

### Ports on Linux (ALSA)

The keyboard shows up as four MIDI ports:

| Port | Used for |
|---|---|
| `Oxygen Pro 49 USB MIDI` | keys, pitch bend, mod wheel → **Renoise** |
| `Oxygen Pro 49 MIDI DIN` | 5-pin DIN socket (not used) |
| `Oxygen Pro 49 Mackie/HUI` | faders, knobs, buttons, pads, LEDs → **this tool** |
| `Oxygen Pro 49 Editor` | M-Audio preset editor (not used) |

### Renoise MIDI preferences

**Edit → Preferences → MIDI**, add these as MIDI input devices:

- `Oxygen Pro 49 USB MIDI`, for the keys
- the **virtual MIDI port for the pads** (see below). The tool forwards pad notes to it.

Do **not** add `Oxygen Pro 49 Mackie/HUI` there. The tool handles that port itself.

### The virtual MIDI port for the pads

The pads are read by the tool, not by Renoise (the tool decides what a pad does). In
instrument mode the tool sends the pad notes **back into Renoise** through a virtual
MIDI port, so the pads play and record like the keys. Which port that is depends on the
system:

| System | Port | What to do |
|---|---|---|
| **Linux** | `Midi Through Port-0` | nothing, it's always there |
| **macOS** | `IAC Driver Bus 1` | switch it on once: open **Audio MIDI Setup**, menu **Window → Show MIDI Studio**, double-click **IAC Driver** and tick **Device is online** |
| **Windows** | a **loopMIDI** port | install [loopMIDI](https://www.tobias-erichsen.de/software/loopmidi.html) and create a port (untested) |

The tool finds the port by itself: *Pad notes output* in the settings window says
*Automatic (…)* with the port it found. If it says *virtual MIDI port not found*, switch
the port on and press **Reconnect** (or pick the port in the list). Then add the **input
side** of the same port in Renoise's MIDI preferences, next to the keys.

Don't use this port as a MIDI *output* anywhere else in Renoise either, for example on an
instrument. That creates a feedback loop.

### Linux: Renoise's ALSA MIDI scheduler

On Linux, Renoise's **ALSA MIDI scheduler** breaks when a script sends MIDI to the
keyboard. `Log.txt` then shows `Failed to flush the ALSA sequencer event queue (Bad
address)` and `No space left on device`, and Renoise **crashes when quitting**. Pick
one of these two setups:

| Setup | ALSA MIDI scheduler | Tool: *Keyboard output* | Use when |
|---|---|---|---|
| **A (default)** | **off** | Renoise MIDI output | no external MIDI hardware driven from Renoise, or its timing isn't critical |
| **B** | on | aseqsend | you need the scheduler for tight timing of **external MIDI hardware** (notes or MIDI clock out of Renoise) |

In Renoise the setting is the checkbox **"Use ALSA Sequencer for MIDI event scheduling"** under **Edit > Preferences > MIDI**:
switch it **off** for setup A, **on** for setup B. The settings window of the tool shows
this instruction for your choice.

Alternatively you can edit the file: close Renoise **first** (it rewrites the file on
exit), then edit `~/.config/Renoise/V3.5.4/Config.xml`:

```xml
<EnableAlsaMidiScheduler>false</EnableAlsaMidiScheduler>
```

Setup B needs `aseqsend` (package `alsa-utils`). Then the tool sends everything to
the keyboard outside Renoise. It still keeps a Renoise output open on the port,
unused, because ALSA only keeps the keyboard's output alive while some client uses
it.

On macOS and Windows Renoise doesn't use ALSA, so this doesn't apply: the *Keyboard
output* row is hidden there, and the tool always sends through Renoise's MIDI output.
The settings window shows the scheduler instruction for your choice (Linux only).
The setting itself is `EnableAlsaMidiScheduler` (in the `MidiIO` section of `Config.xml`).

### Keyboard: computer type (PC / Mac)

The DAW shortcut pads (Save, Undo and so on, see [Shift pads](#shift-pads-daw-pads))
send **computer keystrokes**. With the keyboard set to **Mac**, they use Cmd, which
arrives on Linux as the **Super** key. Super + S is a desktop shortcut in
Omarchy/Hyprland, for example. Set the keyboard to **PC / Windows** so the
shortcuts use **Ctrl**:

1. Hold **Shift** and press **MODE/GLOBAL**.
2. Turn the encoder to **PC**, press the encoder, choose **Windows**, and confirm.

On a **Mac** leave the keyboard on **Mac**: Cmd is the right key there.

---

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

## Settings window

**Tools → Oxygen Pro → Settings...** You can also assign a shortcut in
Preferences → Keys: *Oxygen Pro Settings...*

| Section | Setting | Default |
|---|---|---|
| Keyboard connection | **Control input** / **Control output** | Automatic (`Oxygen Pro … Mackie/HUI`) |
| | **Keyboard output** (**Linux only**, hidden on macOS and Windows): how SysEx and LEDs are sent. `Renoise MIDI output`, or `aseqsend` (outside Renoise, Linux only). See [Linux: Renoise's ALSA MIDI scheduler](#linux-renoises-alsa-midi-scheduler). | Renoise MIDI output |
| Pads | **Pad notes output**: where pad notes are sent | Automatic (`Midi Through` on Linux, `IAC Driver` on macOS, `loopMIDI` on Windows), or Off |
| | **Pad range**: notes of the 16 pads | C-3 … D#4 |
| Options | **Encoder speed**: multiplies the cursor steps of the encoder in edit mode, like a mouse pointer speed (Normal, ×2, ×3, ×4). Back + turn is not affected | Normal |
| | **Takeover mode** for faders and knobs: Immediate, Catch or Scale (see [Takeover mode](#takeover-mode)) | Catch |

- Next to the title **Keyboard connection** a coloured indicator shows the state:
  green **Connected**, red **Not connected** with the reason, grey **Disabled**.
- The instruction in each group is one heading, *Renoise MIDI setup (Edit > Preferences >
  MIDI)*, with the steps as lines below it. In the keyboard group the first line is the
  keys port. On **Linux** a second line follows, for Renoise's **ALSA MIDI scheduler**, and
  it follows your choice at *Keyboard output*: *Switch OFF "Use ALSA Sequencer for MIDI
  event scheduling"* with *Renoise MIDI output*, *Switch ON …* with *aseqsend (outside
  Renoise)*. On macOS and Windows there is no such row or line, and the output always goes
  through Renoise's MIDI output. The reason (the crash when quitting, and the program
  `aseqsend` that is needed) is in the tooltip of the *Keyboard output* row.
- Both the keyboard group and the pads group end with the same instruction: *Renoise
  MIDI setup (Edit > Preferences > MIDI): Add '…' as MIDI input device.* The port name is
  the real one for your system: the keys port (`Oxygen Pro 49 USB MIDI`), and for the pads
  `Midi Through Port-0` (Linux), `IAC Driver Bus 1` (macOS) or your loopMIDI port
  (Windows). **Without that step in Renoise's preferences the keys or the pads stay
  silent**: the tool can't check it for you.
- On a **Mac** the pads group starts with a block *Audio MIDI Setup app (Window > Show
  MIDI Studio > IAC Driver)*: check "Device is online", and use the default bus or add your
  own. This is a separate program, not part of Renoise. On Windows the block is *loopMIDI
  app*: make a port. After that comes the Renoise block with the preferences step.
- A red line appears under the pad settings only when there is a problem with the pad
  port (none found). A port you picked is visible in the list.
- At the top of the window is the **Enabled** checkbox: the switch for the **whole tool**.
  Off, the tool disconnects from the keyboard, the LEDs go out, and the keyboard is just a
  MIDI keyboard. The same switch is in the menu: **Tools > Oxygen Pro > Enabled**.
- Changes apply straight away: the tool reconnects and resends the startup SysEx.
- All settings are saved.
- A chosen port that isn't connected stays selected, marked *(not connected)*. The
  tool reconnects on its own once the port is back.
- **Reconnect** forces a fresh connection.

The Tools menu also has **Enabled** and **Reconnect**.

---

## Controls

### Faders

| Control | Action |
|---|---|
| Faders 1–8 | Volume (post-FX, the mixer faders) of the 8 tracks in the current bank |
| Fader 9 | Master volume |

What a fader does when it isn't where the value is, after a bank change or a mouse
edit, depends on the **takeover mode** (see [Takeover mode](#takeover-mode)). The default,
Catch, waits until the fader passes the current volume.

### Mixer buttons (row below the faders)

You choose the button mode on the keyboard. The status bar shows it, for example
*buttons: mute*. Each LED shows **only** the state of that mode, for the 8 tracks in
the bank, including changes made with the mouse or undo.

| Mode | Press | LED lit when |
|---|---|---|
| **Rec** | select the track and toggle edit mode. Renoise has no per-track record arm. | the track is selected and edit mode is on |
| **Select** | select the track | the track is selected |
| **Mute** | mute / unmute | the track is muted |
| **Solo** | solo / unsolo | the track is soloed |
| **Off** | nothing | never |

### Knobs

You choose the knob mode on the keyboard with **Shift + pad**. The status bar shows
it, for example *Pads: Instrument | Knobs: Pan* (see [Status line](#status-line)). The tool starts in **device** mode. All knobs follow the
[takeover mode](#takeover-mode).

Choosing a knob mode never changes the view. Pan, Device and Sends are general
functions; the view (the Mixer, the DSP lane) is only something you look at. Turn the
encoder to switch views.

The knobs are not in a knob mode in two cases: in **edit mode** they edit the pattern,
and while the **Sampler macros** are on they are the instrument macros. Choosing a
knob mode (Pan, Device or Sends) switches the macros off.

| Mode | Knobs 1–8 control |
|---|---|
| **Sampler macros** (automatic or toggle, see below) | the selected instrument's **8 macros**: the row of knobs at the top of the instrument editor, knob 1 = macro 1 … knob 8 = macro 8. With pick-up; the status bar shows the macro's name and value, e.g. *click from: 25.0*. They win over edit mode. |
| **Edit mode** (encoder press) | the note column at the cursor, whatever the knob mode. See [Edit mode](#edit-mode-pattern-editing). |
| **Device** | parameters of the selected device in the track's DSP chain, 8 per page. Change the page with **Back + bottom pads**. When no device is selected (a track you haven't looked at), the tool selects the **first effect** when you press Device, twist a knob, pick a page or use Back + turn. A track's first device is its Mixer device, so the first effect is the second one; with no effect the Mixer device is used. |
| **Volume** | volume of the 8 tracks in the bank |
| **Pan** | panning of the 8 tracks in the bank |
| **Sends** | *Amount* of the first send device on each of the 8 tracks |

### Bank buttons

| Control | Action |
|---|---|
| **Bank ◄** / **►** | previous / next bank of 8 tracks. Acts on press. The first track of the new bank gets selected, so Renoise visibly jumps there. Nothing happens at the first / last bank. |

The status bar shows the bank, for example *tracks 9-16 of 20*. Send tracks come
after the normal tracks. The master isn't in the banks; it has fader 9.

Within a bank, select a track with the mixer buttons in **Select** mode or with
the mouse. Selecting a track outside the current bank moves the bank along.

### Encoder (under the display)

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

The status bar shows both modes, for example *Pads: Pattern (tap = queue, double tap = now) | Knobs: Pan*. See [Pads](#pads)
for what the pads do in each mode. Each press is one step; from pattern mode the next press goes back to instrument mode.

**The tool starts in instrument mode.** Reconnecting the keyboard or loading another
song keeps the current mode.

> The keyboard swallows **Back + encoder press** and **Shift + encoder press**:
> they never reach the tool.

### Transport

| Button | Action | LED |
|---|---|---|
| **Play** | start / stop | on while playing |
| **Stop** | stop. Pressed again while stopped: stop all notes. | – |
| **Record** | edit mode on / off | on in edit mode |
| **Loop** | pattern loop on / off | on when looping |
| **Metronome** | metronome on / off | on when on |
| **<<** / **>>** | previous / next pattern in the sequence. While playing it jumps to line 1 of that pattern. Does nothing at the first / last pattern. In **pattern mode** they flip the pad pages instead (see [Pattern mode](#pattern-mode-launching-patterns)). | – |

### Pads

#### Instrument mode: playing notes

The pads play notes on the selected instrument and record into the selected
track, just like the keys. Renoise doesn't tie instruments to tracks: whatever
instrument is selected is the one that plays.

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

#### Edit mode: pattern editing

**Press the encoder** to switch to edit mode. The tool opens the Pattern Editor.
Renoise's own edit mode (record) is left as it is: switch it with the **Record**
button or the **Record** pad.
The pads edit at the cursor, and the **encoder moves the cursor** up / down.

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

**Knobs in edit mode** edit the note column at the cursor. The knob mode on the
keyboard (pan / device / sends) doesn't matter here. The knobs are absolute, so
knob halfway = `40` for volume. The status bar shows the value written.

**Takeover**, the same as for the faders and the other knob modes (see [Takeover
mode](#takeover-mode)). With the default, **Catch**, a knob only writes once it **reaches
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

#### Pattern mode: launching patterns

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

#### Status line

Whenever the pad mode, the knob mode or the Sampler macros change, the status bar (bottom
left of the Renoise window) shows **both modes** on one line:

| Example | Meaning |
|---|---|
| *Pads: Instrument \| Knobs: Pan* | pads play notes, the knobs are in Pan mode |
| *Pads: Edit (pads edit, encoder = cursor) \| Knobs: Edit (then Pan)* | edit mode: the knobs edit the pattern; Pan is the mode they return to |
| *Pads: Pattern (tap = queue, double tap = now) \| Knobs: Device* | pattern mode |
| *Pads: Instrument \| Knobs: Sampler macros (automatic)* | the macros switched on by themselves |

The short explanation after the pad mode only appears when the pad mode changes.

#### Sampler macros (automatic or toggle)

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

#### With Back held: device control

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

### Back button

| Control | Action |
|---|---|
| **Hold** + pads | device control (see above) |
| **Hold** + encoder turn | follows the knob mode (see the bottom row): **Device** = previous / next preset of the selected device; **Pan** = pans the selected track; **Sends** = the send amount of the selected track |

Back has no tap function: pressing it alone does nothing, and it never changes the
view. To get to the Sampler, turn the encoder through the views.

### Shift pads (DAW pads)

With **Shift**, the bottom row of pads has fixed DAW functions. **Shift + bank ►**
locks this layout ("lock DAW pads"), so you don't have to hold Shift.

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
  [Keyboard: computer type](#keyboard-computer-type-pc--mac).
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

---

## LED colours

| Where | Colour | Meaning |
|---|---|---|
| Pads, normal | track colour | colour of the selected track. The hue is used, so soft colours still look different. Grey becomes white. |
| Pads, normal | white | pad held |
| Pads, edit mode | see [Edit mode](#edit-mode-pattern-editing) | one colour per function pair; white while held |
| Pads, pattern mode | see [Pattern mode](#pattern-mode-launching-patterns) | orange (theme) = playing, blinking = queued, white = other positions |
| Pads, Back held | see [Pads](#with-back-held-device-control) | devices / parameter pages |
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

---

## Troubleshooting

| Symptom | Check |
|---|---|
| Nothing reacts | Settings window → status line. Is the tool *Enabled*? Is a Duplex configuration running on the same port? Try **Reconnect**. |
| Faders or knobs do nothing at first | Takeover mode *Catch*: move the control past the current value, or choose *Immediate* or *Scale* in the settings window. |
| Pads don't play | Renoise MIDI preferences: add the input side of the virtual MIDI port (`Midi Through Port-0`, `IAC Driver Bus 1` or a loopMIDI port) as an input. Settings window: *Pad notes output* shouldn't be *Off*, and on macOS the IAC Driver must be switched on (see *The virtual MIDI port for the pads*). |
| Keys don't play | Renoise MIDI preferences: add `Oxygen Pro 49 USB MIDI` as an input. |
| Pads don't play notes, but edit or launch patterns | The pads are in **edit** or **pattern mode**. Press the encoder until the status bar says *Pads: Instrument*. |
| Errors | The tool writes errors and connection messages to `oxygen.log` in its folder (`~/.config/Renoise/V3.5.4/Scripts/Tools/com.pvlierop.OxygenPro.xrnx/`). They also appear in **Tools → Scripting Terminal & Editor**, starting with `Oxygen Pro:`. |
| << / >> do nothing | The song needs more than one pattern in the **sequence**. At the first or last position they do nothing, by design. |
| Renoise crashes when quitting | Linux: Renoise's ALSA MIDI scheduler is on while *Keyboard output* is set to `Renoise MIDI output`. Use setup A or B from [Linux: Renoise's ALSA MIDI scheduler](#linux-renoises-alsa-midi-scheduler). If Renoise hangs after the crash (its crash handler can get stuck), end the process. Renoise saves a backup to `CrashBackups/`. |

---

## Technical reference

All control data goes through the `Mackie/HUI` port, which is the keyboard's third
MIDI port. The tool reads it through Renoise. How it writes to it (SysEx and LEDs)
depends on *Keyboard output*:

- **Renoise MIDI output** (default): through Renoise, at most 8 messages per idle
  tick. The startup burst goes out in one piece.
- **aseqsend**: one synchronous `aseqsend` call per idle tick or MIDI callback,
  holding all pending messages, so their order is kept. A Renoise output device on
  the port stays open, unused, so ALSA keeps the keyboard's output alive.

See [Linux: Renoise's ALSA MIDI scheduler](#linux-renoises-alsa-midi-scheduler) for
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
| Knob mode | CC 83 volume, 85 pan, 86 device, 87 sends, ch 16 |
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

## Code layout

`main.lua` only loads the parts and adds the menu entries. Each part is a file in
`oxygen_pro/` that returns the names the later parts need. They load in this order, and a
part only uses earlier ones:

| File | Contents |
|---|---|
| `constants` | port names, MIDI numbers, pad colours, startup SysEx |
| `prefs`, `state` | saved settings, the tool's runtime state |
| `util` | log, status line, song helpers |
| `output` | output queue to the keyboard (`aseqsend` or Renoise MIDI) |
| `scaling` | parameter scaling and the takeover modes |
| `bank` | track bank and device helpers |
| `led_basics` | button LEDs, pad colours |
| `edit` | edit mode (pads and knobs) |
| `pattern` | pattern mode |
| `back_row` | the Back layer (devices) |
| `led_update` | pad and Shift-layer LEDs |
| `pads` | device pads, pad on/off, octave |
| `handlers` | MIDI input: faders, knobs, buttons, encoder, transport |
| `connection` | ports, connect, disconnect |
| `main_loop` | idle work, timers, notifiers |
| `settings_window` | the settings window |

## Tests

The `tests/` folder checks the tool **outside Renoise**, without the keyboard. A
mock (`tests/mock.lua`) imitates the parts of the Renoise API the tool uses (song,
patterns, transport, window, theme, MIDI ports) and the keyboard's messages. Every
test loads `main.lua` (and so the files in `oxygen_pro/`) fresh, sends MIDI as the keyboard would, and checks what the
tool did to the song and which LEDs it sent.

Run everything from a terminal:

```
tests/run.sh
```

It runs three checks:

1. **syntax** of `main.lua` and `oxygen_pro/*.lua` (`luac5.1 -p`)
2. **globals**: these files use no global variables except Lua's and Renoise's (a
   forgotten `local` shows up here)
3. **tests**: all `tests/test_*.lua`, with a summary such as *57 passed, 0 failed*.
   The exit code is 1 when something fails.

Only some tests: `tests/run.sh pattern` runs the files with "pattern" in the name.

Needs `luajit` or `lua5.1`, plus `luac5.1` for the first two checks. On Arch:
`sudo pacman -S luajit lua51`.

| File | Covers |
|---|---|
| `test_encoder_and_modes.lua` | mode cycle, views, instruments, cursor and acceleration, Back alone changes nothing |
| `test_edit_pads.lua` | all 16 edit pads, record blink, copy / paste |
| `test_edit_knobs.lua` | the 8 edit knobs, pick-up, effect columns |
| `test_pattern_mode.lua` | queue, double tap, play from line, queue several, theme colour |
| `test_macros.lua` | instrument macros: automatic in an attached Sampler tab, toggle, detached editor |
| `test_edit_columns.lua` | edit mode, Back + bottom row: column setup of the track |
| `test_back_row.lua` | Back layer bottom row: mode colours, Pan bar, Sends level bar |
| `test_device_layer.lua` | Back layer: select, double tap bypass, swap two devices, presets, Sampler tabs |
| `test_knob_modes.lua` | Pan / Device / Sends press (no view change), first effect selected in Device mode |
| `test_instrument_mode_and_leds.lua` | startup SysEx, pad notes and octave, pad LEDs, locked DAW layer, Back + pads, mixer buttons, faders, transport |

What the tests **can't** check: the real keyboard and real Renoise. The mock
follows the API documentation (`/usr/share/renoise-3.5.4/Scripts/Types`), so
hardware behaviour (which messages the keyboard sends, how the LEDs look) still
needs a test on the Oxygen.

Writing a test: add a `{ "name", function(env, mock) ... end }` entry to a
`tests/test_*.lua` file. `env` has helpers such as `env.press_encoder()`,
`env.pad(note)`, `env.knob(n, value)`, `env.tick()` (Renoise's idle loop),
`env.led(note)` and `env.expect(condition, "message")`; see `tests/mock.lua`.
