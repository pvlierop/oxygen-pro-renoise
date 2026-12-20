# Getting started

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

**On this page:** [Installation](#installation) · [One-time setup](#one-time-setup) · [Settings window](#settings-window) · [Troubleshooting](#troubleshooting)

## Installation

The tool lives in a folder named after its ID, in Renoise's `Scripts/Tools` folder:

```
~/.config/Renoise/V3.5.4/Scripts/Tools/com.pvlierop.OxygenPro.xrnx/
├── main.lua        (starts the tool: loads the parts in oxygen_pro/, menu entries)
├── oxygen_pro/     (the parts of the tool, one file each; see Code layout in development.md)
├── manifest.xml
├── README.md
├── LICENSE
├── docs/           (this manual: README.md is the index)
├── oxygen.log      (created by the tool: errors and connection messages)
├── preferences.xml (created by Renoise: your settings)
└── tests/          (automatic tests, run outside Renoise; see Tests in development.md)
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

The DAW shortcut pads (Save, Undo and so on, see [Shift pads](controls.md#shift-pads-daw-pads))
send **computer keystrokes**. With the keyboard set to **Mac**, they use Cmd, which
arrives on Linux as the **Super** key. Super + S is a desktop shortcut in
Omarchy/Hyprland, for example. Set the keyboard to **PC / Windows** so the
shortcuts use **Ctrl**:

1. Hold **Shift** and press **MODE/GLOBAL**.
2. Turn the encoder to **PC**, press the encoder, choose **Windows**, and confirm.

On a **Mac** leave the keyboard on **Mac**: Cmd is the right key there.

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
| | **Takeover mode** for faders and knobs: Immediate, Catch or Scale (see [Takeover mode](controls.md#takeover-mode)) | Catch |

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

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

