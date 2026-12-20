#!/usr/bin/env python3
"""Draws docs/img/faders.svg: the faders, the mixer buttons and the button modes.
Run:  python3 docs/img/make_faders.py"""
import os

W = 1010
BG, PANEL, EDGE, TEXT, MUTED = "#14161a", "#22262c", "#444c56", "#cdd9e5", "#8b949e"
RED, REDOFF, BTN, ACCENT = "#e03131", "#3a2124", "#4a505a", "#e8590c"
X0, STEP = 375, 70                 # centre of fader 1, distance between faders
MODES = [  # name, press, LED rule, lit buttons in the example
    ("Rec", "select the track and toggle edit mode", "the track is selected and edit mode is on", {3}),
    ("Select", "select the track", "the track is selected", {3}),
    ("Mute", "mute / unmute the track", "the track is muted", {2, 5}),
    ("Solo", "solo / unsolo the track", "the track is soloed", {4}),
    ("Off", "nothing", "never", set()),
]
ROW0, ROWH = 262, 46
H = ROW0 + len(MODES) * ROWH + 62

def esc(s): return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" '
     f'aria-labelledby="t" font-family="DejaVu Sans, Verdana, sans-serif">',
     '<title id="t">Faders and mixer buttons: the 8 tracks of the bank, the master, and the button modes</title>',
     f'<rect width="{W}" height="{H}" rx="10" fill="{BG}"/>',
     f'<text x="20" y="34" font-size="18" font-weight="bold" fill="{TEXT}">Faders and mixer buttons</text>']

# faders 1-9
for i in range(9):
    x = X0 + i * STEP
    o.append(f'<rect x="{x-11}" y="62" width="22" height="104" rx="4" fill="#0d0f12"/>')
    o.append(f'<rect x="{x-2.5}" y="68" width="5" height="92" rx="2" fill="{EDGE}"/>')
    cap = 74 + (i * 29) % 62
    o.append(f'<rect x="{x-13}" y="{cap}" width="26" height="12" rx="3" fill="#8b949e"/>')
    o.append(f'<text x="{x}" y="58" text-anchor="middle" font-size="12" font-weight="bold" fill="{MUTED}">{i+1}</text>')
# labels left of the faders
o.append(f'<text x="20" y="104" font-size="13" font-weight="bold" fill="{TEXT}">Faders 1–8</text>')
o.append(f'<text x="20" y="121" font-size="11" fill="{MUTED}">volume of the 8 tracks of</text>')
o.append(f'<text x="20" y="135" font-size="11" fill="{MUTED}">the current bank</text>')
o.append(f'<text x="{X0 + 8*STEP}" y="182" text-anchor="middle" font-size="11" fill="{TEXT}">fader 9: master</text>')

# mixer buttons 1-8 (red), MODE under fader 9
for i in range(8):
    x = X0 + i * STEP
    o.append(f'<rect x="{x-15}" y="196" width="30" height="20" rx="4" fill="{RED}"/>')
o.append(f'<rect x="{X0+8*STEP-15}" y="196" width="30" height="20" rx="4" fill="{BTN}"/>')
o.append(f'<text x="20" y="206" font-size="13" font-weight="bold" fill="{TEXT}">Mixer buttons 1–8</text>')
o.append(f'<text x="20" y="223" font-size="11" fill="{MUTED}">their job depends on the button mode</text>')
o.append(f'<text x="{X0 + 8*STEP}" y="232" text-anchor="middle" font-size="12" font-weight="bold" fill="{TEXT}">MODE</text>')
o.append(f'<text x="{X0 + 8*STEP}" y="246" text-anchor="middle" font-size="10" fill="{MUTED}">chooses the mode</text>')

# button modes with an example of the LEDs
o.append(f'<rect x="12" y="{ROW0-14}" width="{W-24}" height="1" fill="{EDGE}"/>')
for r, (name, press, rule, lit) in enumerate(MODES):
    y = ROW0 + r * ROWH
    o.append(f'<rect x="12" y="{y}" width="{W-24}" height="{ROWH-6}" rx="6" fill="{PANEL}"/>')
    o.append(f'<text x="28" y="{y+17}" font-size="13" font-weight="bold" fill="{TEXT}">{name}</text>')
    o.append(f'<text x="86" y="{y+15}" font-size="10.5" fill="{TEXT}">press: {esc(press)}</text>')
    o.append(f'<text x="86" y="{y+30}" font-size="10.5" fill="{MUTED}">LED lit when: {esc(rule)}</text>')
    for i in range(8):
        x = X0 + i * STEP
        on = (i + 1) in lit
        o.append(f'<circle cx="{x}" cy="{y+17}" r="9" fill="{"#ff6b6b" if on else REDOFF}"'
                 f'{" stroke=\"#ffa8a8\" stroke-width=\"2\"" if on else ""}/>')
o.append(f'<text x="{X0 + 8*STEP}" y="{ROW0 + 17}" text-anchor="middle" font-size="10" fill="{MUTED}">example</text>')
y = ROW0 + len(MODES) * ROWH + 6
for k, line in enumerate((
        "The buttons and LEDs belong to the 8 tracks of the current bank. The bank buttons ◄ ► move to the next 8 tracks.",
        "The master is not in a bank: it has fader 9. The status bar shows the mode, for example “buttons: mute”.")):
    o.append(f'<text x="20" y="{y + 12 + k*18}" font-size="11" fill="{MUTED}">{esc(line)}</text>')
o.append("</svg>")
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "faders.svg")
open(path, "w").write("\n".join(o) + "\n")
print("wrote", path)
