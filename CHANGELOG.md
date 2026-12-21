# Changelog

All notable changes to **Oxygen Pro for Renoise**, newest first. The version numbers
are the `<Version>` in `manifest.xml`. Dates were not recorded.

Versions 0.1 to 0.26 are summarised from notes and are less detailed.

## 0.81

- The docs check also fails when a review note (`<!-- REVIEW: ... -->`) is left in the docs, so a note
  can't reach `main`. How to write notes: *Development*.
- Docs: *Getting started* is shorter: a short installation (no file tree, no Duplex line), a shorter note
  about macOS and Windows and ALSA, and fewer details under the settings window.
- `AGENTS.md` (notes for AI assistants and contributors: layout, commands, rules, gotchas, decisions) and two project skills in `.agents/skills/` (release, regenerate the pictures).
- Docs: the **Volume** knob mode is gone from the knob picture and the pages. The keyboard has no pad
  for it (only Pan, Device and Sends), and the faders are the volume controls. The unused volume knob
  mode (CC 83) is removed from the code too.

## 0.80

- **GitHub Actions.** `ci.yml` runs all the checks on every push to `main` and every pull request.
  `release.yml` builds the `.xrnx` and makes a GitHub release when a `v...` tag is pushed. A
  checks badge is at the top of the README. How to release: see *Development*.
- The README says that the tool was made with the help of an AI coding assistant (Kiro).
- **Manifest completed** for the Renoise tools page: a valid category (*Control, Hardware, MIDI*; the old
  one was not on Renoise's list), a short description first, the author with a contact link, the platforms
  (Windows, Mac, Linux; Windows is untested), the license, the repository, homepage and documentation
  links, and the **cover** (600x350) and **thumbnail** (120x45) pictures made by `docs/img/make_cover.py`.
  The README says the tool needs Renoise 3.5 or newer (API 6.2).
- `tests/run.sh` checks the manifest (required tags, valid categories, existing files, PNG sizes).
- New manual page **Cheat sheet** (`docs/cheatsheet.md`): what every control does, in short tables.
- **Better status line.** A change of the pad mode, the knob mode or the Sampler macros now
  shows both modes on one line, for example *Pads: Edit (pads edit, encoder = cursor) |
  Knobs: Edit (then Pan)*. Before, each change showed only its own part (*knobs: pan*,
  *pads: EDIT mode ...*). Pressing the same knob mode again shows the line too.
- A picture of the faders, the mixer buttons and the button modes (`docs/img/faders.svg`, made by
  `docs/img/make_faders.py`) on the Controls page.
- A picture of what knobs 1–8 control in every mode (`docs/img/knobs-modes.svg`, made by
  `docs/img/make_knob_modes.py`).
- A picture of the 8 knobs in edit mode (`docs/img/knobs-edit.svg`, made by `docs/img/make_knobs.py`).
- Pad images (`docs/img/pads-*.svg`, made by `docs/img/make_pads.py`) for the instrument, edit and
  pattern modes, the Back layer and the Shift layer, in the tool's pad colours.
- The keyboard drawing is also at the top of the README (as `docs/img/keyboard.png`, made by the same
  script, for places that don't show SVG; a JPEG, `docs/img/keyboard.jpg`, is made too).
- A drawing of the keyboard (`docs/img/keyboard.svg`, made by `docs/img/make_keyboard.py`, following the
  real panel layout) with numbered control groups, on the *How it fits together* page.
- New manual page **How it fits together** (`docs/concepts.md`): the modes and layers, what the
  knobs, pads and encoder do right now (with a diagram), and a typical session.
- **The manual is split into pages** in `docs/`: *getting started*, *controls*, *pads*,
  *reference* and *development*, with `docs/README.md` as the index (`docs/manual.md` is
  gone). The checks now also test that every link in the docs works.

## 0.79

- **Sampler macros: automatic or toggle.** With the instrument editor **attached**, the
  knobs become the 8 instrument macros by themselves when a Sampler tab appears, and go
  back when you leave the tabs. With the editor **detached** (its own window) a press on a
  Shift layer pad that sends CC 0 (the top row or bottom pad 4) switches them on and off,
  from any view. The pad also works inside an attached tab (it switches the automatic
  macros off and on). Pan, Device and Sends switch the macros off. The mixer being attached
  or detached makes no difference.
- `oxygen.log` shows when the mixer or the instrument editor is detached or attached.
- The **fold frames** function and its yellow light on top pad 7 are removed (the same CC 0
  now toggles the macros).
- Lights swapped: **top pad 4** is red and blinks in edit mode, **bottom pad 4** is green
  and blinks while the macros are on.
- **Pan, Sends and Device never change the view any more.** The checkbox *Pan / Sends:
  stay in the Pattern Editor* from 0.78 is removed. Entering edit mode or pattern mode
  still shows the Pattern Editor.
- **Device mode selects the first effect** when no device is selected, so the knobs, the page
  pads and Back + turn work the first time. (The track's Mixer device is first in the chain,
  so the first effect is device 2; without effects the Mixer device is used.) Before, nothing
  happened and there was no message.
- Known: in a Sampler tab the Device knobs still change the selected device, also when its
  parameters aren't on screen (mixer attached). The manual warns about it; the macro
  toggle avoids it. The Back layer works in the Sampler tabs as before.
- Tests rewritten and added.

## 0.78

- New setting **Pan / Sends: stay in the Pattern Editor**. On: pressing Pan or Sends in the
  Pattern Editor no longer jumps to the Mixer (pan and sends show in the track's device
  lane). From other views it still goes to the Mixer. Off by default. Tests added.

## 0.77

- Internal: `main.lua` (3300 lines) is split into 17 files in `oxygen_pro/`, with
  `main.lua` left to load them and add the menu entries. No change in behaviour. The checks
  and the build cover all files. See *Code layout* in the manual.

## 0.76

- Settings window: the Mac and Windows steps are now a short block of their own above the
  *Renoise MIDI setup* block, so they don't look like a Renoise setting. Mac: *Audio MIDI
  Setup app (Window > Show MIDI Studio > IAC Driver)*, check "Device is online", use the
  default bus or add your own. Windows: *loopMIDI app*, make a port.

## 0.75

- Settings window: the **Enabled** checkbox (the switch for the whole tool) moved to the top,
  above the groups. It is no longer part of the Options group.

## 0.74

- The setting **Soft takeover** (a checkbox) became **Takeover mode** (a list): **Immediate**
  (the value jumps to the control), **Catch** (wait until the control meets the value, as
  before and the default) and the new **Scale** (the value moves toward the control, and
  both reach the end of the range together).
- It works for the faders, all knob modes, the macros and the edit mode knobs. A saved
  "soft takeover off" becomes Immediate.
- A section *Takeover mode* in the manual, and tests for all three modes.

## 0.73

- Settings window: each instruction is **one heading** (*Renoise MIDI setup (Edit >
  Preferences > MIDI)*) with the steps as lines below it. In the keyboard group: the keys
  port and, on Linux only, one line that says to switch **OFF** or **ON** "Use ALSA
  Sequencer for MIDI event scheduling", depending on the Keyboard output choice. The
  longer explanation moved to the tooltip.

## 0.72

- The Linux instruction in the settings window uses the exact name of the Renoise
  setting: "Use ALSA Sequencer for MIDI event scheduling" (Edit > Preferences > MIDI). The manual and the README too.

## 0.71

- The **Keyboard output** setting (Renoise MIDI output or `aseqsend`) is shown on
  **Linux only**. On macOS and Windows it's hidden, and the output always goes through
  Renoise, even if the saved setting says otherwise.
- On Linux the settings window shows an instruction for Renoise's **ALSA MIDI scheduler**
  that follows the choice: switch it **off** for Renoise MIDI output, **on** for
  `aseqsend`.
- Tests for the Linux-only row, the instruction, and the forced Renoise output elsewhere.

## 0.70

- **Settings window**: a coloured **Connected / Not connected / Disabled** indicator
  replaces the long status line with ports and the output method.
- Each group (keyboard and pads) ends with the instruction *Renoise MIDI setup (Edit >
  Preferences > MIDI): Add '...' as MIDI input device*, with the real port name for your
  system. A Mac gets the extra instruction for switching on the IAC Driver, Windows the
  one for loopMIDI.
- Removed the "Pad notes go to" line and the box at the bottom. A red line under the pad
  settings shows up only when the pad port has a problem.
- Tests for the settings window (the texts per system).

## 0.69

- The pad notes now find their virtual MIDI port on **macOS** (the IAC Driver) and
  **Windows** (loopMIDI) as well as on Linux (Midi Through). Before, only Midi Through
  was recognised, so the pads stayed silent on a Mac.
- When no virtual MIDI port is found, the settings window and the log say what to do.
- The manual describes the virtual MIDI port for the three systems. Tested on macOS.

## 0.68

- Renamed the project and the tool to **Oxygen Pro** (menu: Tools → Oxygen Pro). The
  tool ID is now `com.pvlierop.OxygenPro`, without the 49. Settings saved by earlier
  versions still load.
- The README is now short. The full documentation moved to `docs/manual.md`.
- Added the MIT license, `.gitignore`, a build script (`build.sh`) that makes the
  `.xrnx` package, and this changelog.
- The README states that only the Oxygen Pro 49 has been tested.
- "Big encoder" is now just "encoder" (under the display) in the manual.

## 0.67

- Shift layer: **top pad 4** is a Sampler light: solid green normally, blinking green
  when the knobs are the instrument macros (the Sampler tab is showing).
- Only one light blinks at a time (the knob mode, edit mode, or the Sampler), so you see
  what the knobs do.

## 0.66

- Edit mode, Back + bottom row: **column setup** of the selected track: volume,
  panning, delay and local FX columns on or off, fewer or more note columns, fewer or
  more effect columns.

## 0.65

- The encoder acceleration now follows the **speed of each click** (measured on the
  keyboard): slow ×1, normal ×2, fast ×4, and ×8 from the 6th fast click. It applies
  to the edit mode cursor and to Back + turn in Pan and Sends mode.

## 0.64

- **Back + encoder turn** follows the knob mode: presets in Device mode, the pan of the
  selected track in Pan mode, the send amount of the selected track in Sends mode. In
  Pan mode, turning stops at the centre.

## 0.63

- Shift layer: bottom pad 4 is solid red, and blinks red in edit mode.

## 0.62

- Shift layer, edit mode: the Pan, Device and Sends pads are solid and pad 4 blinks, as a
  reminder that the knobs edit the pattern.

## 0.61

- Back layer, Sends row: the scale now runs from **0 % (pad 1) to 100 % (pad 8)** in
  7 equal steps.

## 0.60

- Back layer, Pan row: a **bar from the centre** to the left or to the right.

## 0.59

- Back layer, Sends row: a **level bar** (every pad up to the level is lit). A tap sets
  the level. The nudging by repeated taps was removed.

## 0.58

- Back layer, **bottom row follows the knob mode**, in the colour of the mode (Pan
  cyan, Device blue, Sends magenta): parameter pages, 7 pan positions, send levels.
- Removed the **Back tap** (it jumped to the Sampler and hid the effect chain).

## 0.57

- Back layer: the top row (devices) works in every mode. The bottom row only works when
  the knobs control the device.

## 0.56

- Back layer: holding one device pad and tapping another **swaps** the two devices
  (it was a move that shifted the others).

## 0.55

- Back layer: bypass happens when you let go of the second tap, so a move never
  bypasses by accident.
- A selected, bypassed device blinks orange and red (made by the tool).

## 0.54

- Back layer: **double tap** a device pad to bypass it, **hold one pad and tap another**
  to move a device, and **Back + encoder turn** for the presets of the selected
  device.

## 0.53

- Back layer colours: the selected device is orange (others white, bypassed red), and the
  current parameter page is green.

## 0.52

- Shift layer: any pad of the top row, and pad 4, **folds** the upper and right frame
  of Renoise. Top pad 7 shows the state. This replaced the Pattern Editor ⇄ Mixer
  toggle.

## 0.51

- The tool starts in instrument mode again.

## 0.50

- Tried starting in edit mode (reverted in 0.51).

## 0.49

- Renamed note mode to **instrument mode**.

## 0.48

- Renamed scene mode to **pattern mode**.

## 0.47

- Pattern mode: **pages of 16** positions. `<<` and `>>` flip between pages, and the
  pads follow playback onto the next page.

## 0.46

- Choosing Pan or Sends shows the **Mixer**. Choosing Device from the instrument editor
  shows the Pattern Editor. Not in edit mode.

## 0.45

- In the instrument editor (the Sampler tab) the knobs are the **8 instrument macros**.

## 0.44

- Pattern mode: `<<` and `>>` moved a "next up" marker (replaced in 0.47).

## 0.43

- Edit mode: the buttons right of the pads select the previous or next track. The
  yellow pads became **Clone pattern** and **New pattern**.

## 0.42

- Added the **automated tests** (`tests/`) with a mock of the Renoise API.
- Fixed: the effect amount knob needed a pick-up right after choosing a command.

## 0.41

- The **encoder press cycles the pad modes** (instrument, edit, pattern). Back + turn no
  longer changes the mode.

## 0.40

- Pattern mode: the lower button right of the pads plus a pad plays from the current
  line. The upper button plus several pads queues them in order.

## 0.39

- Pattern mode: the playing colour follows the Renoise theme without a restart.

## 0.38

- Pattern mode: the playing pad uses the colour of the theme's selection (orange in the
  default theme). The scrolling buttons were removed.

## 0.37

- Pattern mode opens the Pattern Editor with the Pattern Matrix. The encoder keeps
  changing views.
- The buttons right of the pads scrolled the pads 8 positions at a time (removed in
  0.38: it was confusing).

## 0.36

- Added **scene mode** (renamed pattern mode in 0.48): the pads are positions of the
  pattern sequence. Tap queues, double tap jumps now. Back + encoder turn picked the
  mode (replaced in 0.41).

## 0.35

- Removed the key lights (pads lighting up for the keys you play).

## 0.34

- Edit mode: the yellow pads select the previous or next **track**, like Shift+Tab and
  Tab.

## 0.33

- Edit mode: the Record pad blinks red while recording.

## 0.32

- Edit mode: **Copy line** and **Paste line** pads replaced the octave pads.

## 0.31

- Edit mode: the cursor accelerates when you turn the encoder faster.

## 0.30

- Edit mode: the knobs **pick up** the value at the cursor (soft takeover).

## 0.29

- Edit mode: the 8 knobs edit the note column at the cursor: note, instrument, volume,
  panning, delay, effect command, effect amount, and the column.

## 0.28

- Added **edit mode** (encoder press): 16 pads for pattern editing, the encoder moves the
  cursor. Back tap opens the Sampler. Removed the sample browser.

## 0.27

- The tool detects when the DAW pads are locked, and paints only the layer that is
  showing.

## 0.26

- Colours on the locked DAW pads (the active knob mode blinks). Pad colours use the
  keyboard's fixed palette.

## 0.25

- Shift layer pad 4 toggles the Pattern Editor and the Mixer.

## 0.24

- Added `oxygen.log` for errors and connection messages.

## 0.23

- Encoder: turn = views, hold and turn = instruments, press = Sampler.

## 0.22

- Encoder press previews the sample in the sample browser.

## 0.21

- Output through Renoise is the default. Setups A and B documented.

## 0.20

- Stricter Back tap. The startup SysEx is sent in one piece.

## 0.19

- Setting for the keyboard output (Renoise or `aseqsend`). Renoise's ALSA MIDI scheduler
  switched off, which fixes the crash when quitting Renoise.

## 0.18

- Keeps Renoise's output device open, so LEDs work again.

## 0.15 – 0.17

- Attempts to fix the crash when quitting Renoise: rate limiting, SysEx through
  `aseqsend`, all output through `aseqsend`. None worked on its own.

## 0.14

- Bank buttons select the previous and next bank of 8 tracks.

## 0.12 – 0.13

- Encoder: views and Sampler. A sample browser with the Back tap. The encoder press
  toggles modes. First README.

## 0.9 – 0.11

- Settings window. Key lights and lit song notes (the song notes were removed in
  0.11).

## 0.7 – 0.8

- Pad colours from the track colour. Bank buttons tap and hold.

## 0.4 – 0.6

- Pads play notes (through Midi Through). Back + pads select devices and pages. Linear
  pad layout with octave buttons. `<<` and `>>` for patterns.

## 0.3

- Transport buttons and knob modes.

## 0.2

- Switched to the keyboard's own DAW protocol (the one Bitwig and Ableton use), started
  with a SysEx message at connect. Mixer button LEDs work.

## 0.1

- First version of the tool, with the Mackie protocol. The LEDs did not work.
