# Oxygen Pro for Renoise: notes for AI assistants and new contributors

Read this first when you continue work on the project. The user-facing description is
`README.md`; the manual is in `docs/` (start with `docs/concepts.md` and `docs/cheatsheet.md`).

## What this is

A **Renoise 3.5 tool** (Lua, Renoise API 6.2) that turns the **M-Audio Oxygen Pro 49** into a
control surface: faders, knobs, mixer buttons with LEDs, transport, 16 pads (play, edit,
pattern launching), device control with the Back button, and a Shift layer. It is not a
Duplex configuration. Only the Oxygen Pro **49** is tested (Linux with Renoise 3.5.4, and
macOS). Windows and the other Oxygen Pro models are untested. The project is unofficial.

## Layout

| Path | What |
|---|---|
| `main.lua` | loads the parts in order, adds the menu entries |
| `oxygen_pro/*.lua` | the parts: constants, prefs, state, util, output, scaling, bank, led_basics, edit, pattern, back_row, led_update, pads, handlers, connection, main_loop, settings_window. Each returns a table. **A part only requires earlier parts** (no cycles). Add new code to the part it belongs to, or a new part in dependency order, and list it in `main.lua`. |
| `tests/` | `mock.lua` (a fake Renoise and keyboard), `test_*.lua`, `run.sh`, `check_docs.lua`, `check_manifest.lua` |
| `docs/` | the manual: `README.md` (index), `concepts`, `cheatsheet`, `getting-started`, `controls`, `pads`, `reference`, `development` |
| `docs/img/` | pictures, **generated** by `make_*.py` (SVG, and PNG/JPEG for the keyboard and the tools page cover). Edit the script, not the image. |
| `build.sh` | runs all checks, then zips `dist/<Id>_V<Version>.xrnx` |
| `.github/workflows/` | `ci.yml` (job `checks`), `release.yml` (tag `v*`) |
| `.agents/skills/` | project skills: how to release, how to regenerate the pictures |

## Commands

```
tests/run.sh            # syntax, globals, manifest, docs links, all tests (needs luajit or lua5.1, luac5.1)
tests/run.sh pattern    # only test files with "pattern" in the name
./build.sh              # the .xrnx package in dist/
python3 docs/img/make_keyboard.py   # likewise make_pads.py, make_knobs.py, make_knob_modes.py, make_faders.py, make_cover.py
```

## Rules of the project

1. **Every change:** `tests/run.sh` passes; the docs are updated (the page that describes the
   behaviour, the cheat sheet if a control changed, and a `CHANGELOG.md` entry, newest first, no
   dates); `<Version>` in `manifest.xml` is bumped (a number such as `0.82`, not semver).
2. **Branch + pull request, squash merge.** Never push to `main`. The CI job `checks` must pass.
   Releases: see `.agents/skills/oxygen-release/SKILL.md`.
3. **Do not change git config.** Commits must use the GitHub no-reply email (GitHub blocks pushes
   that expose the private one). Don't write personal data into files.
4. **No unrequested features or refactors.** For bigger changes, say what you will do and wait.
5. **No M-Audio photos or logos in the repo** (copyright, trademark). The pictures are our own drawings.
6. **Tests do not replace the keyboard.** The mock follows the API docs; real behaviour is checked
   by the owner on the hardware. Say so when something can only be verified there.

## Technical facts and gotchas

- **Protocol:** at connect the tool sends an identity request plus five M-Audio SysEx commands
  that put the keyboard in DAW mode (same as Bitwig's open source Oxygen Pro extension; only
  protocol facts were used). All control data uses the keyboard's third MIDI port, `Mackie/HUI`.
  The CC, note and LED tables are in `docs/reference.md`.
- **Output:** by default through Renoise's MIDI output. On Linux an option uses `aseqsend`
  (`output_method`). Renoise's own ALSA scheduler must be off on Linux, or Renoise crashes on quit.
  The output queue is rate limited (see `oxygen_pro/output.lua`).
- **Pads reach Renoise through a virtual MIDI port** (Linux `Midi Through`, macOS IAC Driver,
  Windows loopMIDI) that the user adds as a MIDI input in Renoise. The tool can't set Renoise
  preferences.
- **Lua limits:** a chunk has at most 200 local variables, one reason for the module split.
  Renoise runs Lua 5.1; use `require("oxygen_pro.<part>")`. The folder name is
  `oxygen_pro` so it can't clash with other tools' modules. `main.lua` clears them on reload.
- **Preferences document name** is `OxygenProPreferences` (the XML root of `preferences.xml`).
- **`os.platform()`** returns `WINDOWS`, `MACINTOSH` or `LINUX`.
- **Tests:** helpers are on `env` (`cc`, `pad`, `knob`, `turn`, `press_encoder`, `set_mode`, `tick`,
  `fire_timers`, `advance`, `led`, `status`, `open_settings`). `env.set_mode` reads the status text
  `Pads: <Mode>`. A new test file written in the same parallel step as the run is missed: run again.
- **Docs links** and **images** are checked by `tests/check_docs.lua`; the manifest by
  `tests/check_manifest.lua` (valid categories, PNG sizes of cover 600x350 and thumbnail 120x45).
- **Renoise tool site:** needs a forum account in the tool-authors group; it renders `README.md`,
  `cover.png`, `thumbnail.png` from the package (paths set in the manifest). Category names must come
  from Renoise's list.

## How the keyboard behaves (decisions, with the reason)

Details and pictures: `docs/concepts.md`. In short:

- **Knobs** follow the first rule that applies: Sampler macros, then edit mode, then the knob mode
  (Pan, Device, Sends; chosen with Shift + pad). There is **no Volume knob mode**: the faders are the volume.
- **Sampler macros:** automatic when the instrument editor is attached and a Sampler tab shows;
  with a detached editor only the toggle pad (CC 0: any top pad or bottom pad 4) switches them.
  Pan, Device and Sends switch them off. The mixer being attached or detached makes no difference.
- **No view jumps** from Pan, Sends or Device. Edit and pattern mode show the Pattern Editor
  (the encoder changes function there, so the jump has to stay).
- **Device mode** selects the first effect (device 2; device 1 is the track's Mixer device) when
  nothing is selected.
- **Pad modes** by encoder press: Instrument, Edit, Pattern. Back held = device control layer.
  Shift (or locked with Shift + bank right) = DAW pads, coloured by the tool on MIDI channel 3.
- **Encoder acceleration** is by time between clicks (the keyboard sends only two values).
- **Takeover modes** (Immediate, Catch default, Scale) apply to faders and knobs.
- **Status line** shows both modes: `Pads: Edit (...) | Knobs: Edit (then Pan)`.

## Parked ideas

- Per-tab pad functions in the Sampler (select sample, loop mode, phrases, modulation devices).
- Sends mode on the selected track's sends instead of the 8 bank tracks.
- Stop at the end of the pattern (needs a workaround).
- Moving Renoise's keyboard focus when the Device button or parameter pages are used.
- Mac and Windows: Mac is tested; Windows is not.

## Working with the owner

- Short, simple English. One step at a time. For bigger changes show the plan before doing it.
- Keep `CHANGELOG.md` and the docs up to date with every change.
- The owner tests on the real keyboard; ask them to check anything hardware-specific.
