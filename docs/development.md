# Development

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

## Code layout

*Working with an AI assistant, or new to the project? [AGENTS.md](../AGENTS.md) in the repo root has the rules, the technical gotchas and the decisions behind the behaviour. `.agents/skills/` has the steps for a release and for regenerating the pictures.*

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

It runs five checks:

1. **syntax** of `main.lua` and `oxygen_pro/*.lua` (`luac5.1 -p`)
2. **globals**: these files use no global variables except Lua's and Renoise's (a
   forgotten `local` shows up here)
3. **manifest**: `manifest.xml` has the required tags, valid categories, existing files, and
   a cover and thumbnail of the right size (`tests/check_manifest.lua`)
4. **docs links and notes**: every link in `README.md` and `docs/*.md` points to a file and a
   heading that exist, and no review note is left (`tests/check_docs.lua`)
5. **tests**: all `tests/test_*.lua`, with a summary such as *57 passed, 0 failed*.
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

---

[Index](README.md) · [Getting started](getting-started.md) · [How it fits together](concepts.md) · [Cheat sheet](cheatsheet.md) · [Controls](controls.md) · [Pads](pads.md) · [Reference](reference.md) · [Development](development.md)

## Checks on GitHub and releases

Two workflows in `.github/workflows/`:

| Workflow | Runs | Does |
|---|---|---|
| `ci.yml` | on every push to `main` and every pull request | the same checks as `tests/run.sh` (syntax, globals, manifest, docs links, tests), then `./build.sh`. The package is kept as a download on the run page. |
| `release.yml` | when you push a tag that starts with `v` | builds the `.xrnx` and puts it on a GitHub release, with the matching section of `CHANGELOG.md` as the notes |

To make a release:

1. Set `<Version>` in `manifest.xml` and add the section to `CHANGELOG.md` (`## 0.81`), in a pull
   request. Merge it.
2. On `main`: `git tag v0.81 && git push origin v0.81`.

The tag must match `<Version>`: `v0.81` needs `<Version>0.81</Version>`, or the workflow stops.

## Review notes

When you read the docs and want something changed, write a note in the page, on the line above
the text it is about:

```
<!-- REVIEW: your note, in your own words -->
```

The note is invisible on GitHub. Tell the assistant, or search for `REVIEW:`. The change is made, and the
note removed. `tests/run.sh` (and CI) fails while a note is left, so a note can't reach `main`.

