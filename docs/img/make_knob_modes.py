#!/usr/bin/env python3
"""Draws docs/img/knobs-modes.svg: what knobs 1-8 control in every mode.
Run:  python3 docs/img/make_knob_modes.py"""
import os

W = 1000
BG, PANEL, EDGE, TEXT, MUTED = "#14161a", "#22262c", "#444c56", "#cdd9e5", "#8b949e"
COL = {"cyan": "#15aabf", "blue": "#1c4fd7", "magenta": "#d6336c", "green": "#2f9e44", "red": "#e03131", "white": "#f1f3f5"}
ROWS = [   # (mode label, sub label, colour, 8 cells)
    ("Sampler macros", "toggle pad, or automatic\nin a Sampler tab", "green",
     [f"macro {i}" for i in range(1, 9)]),
    ("Edit mode", "encoder press", "red",
     ["note", "instrument", "volume", "panning", "delay", "effect", "effect\namount", "column"]),
    ("Volume", "", "white", [f"track {i}" for i in range(1, 9)]),
    ("Pan", "Shift + Pan pad", "cyan", [f"track {i}" for i in range(1, 9)]),
    ("Sends", "Shift + Sends pad", "magenta", [f"send of\ntrack {i}" for i in range(1, 9)]),
    ("Device", "Shift + Device pad", "blue", [f"parameter {i}" for i in range(1, 9)]),
]
LEFT, CW, RH, TOP = 190, 100, 50, 84
H = TOP + len(ROWS) * RH + 70

def esc(s): return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" '
     f'aria-labelledby="t" font-family="DejaVu Sans, Verdana, sans-serif">',
     '<title id="t">What the 8 knobs control in each mode</title>',
     f'<rect width="{W}" height="{H}" rx="10" fill="{BG}"/>',
     f'<text x="20" y="34" font-size="18" font-weight="bold" fill="{TEXT}">What knobs 1 to 8 control</text>']
for c in range(8):
    cx = LEFT + c * CW + CW / 2
    o.append(f'<circle cx="{cx}" cy="62" r="11" fill="#6e7681"/><line x1="{cx}" y1="62" x2="{cx+4}" y2="55" stroke="{BG}" stroke-width="3" stroke-linecap="round"/>')
    o.append(f'<text x="{cx+20}" y="66" font-size="12" font-weight="bold" fill="{MUTED}">{c+1}</text>')
for r, (label, sub, colour, cells) in enumerate(ROWS):
    y = TOP + r * RH
    o.append(f'<rect x="12" y="{y}" width="{W-24}" height="{RH-6}" rx="6" fill="{PANEL}"/>')
    o.append(f'<rect x="12" y="{y}" width="8" height="{RH-6}" rx="3" fill="{COL[colour]}"/>')
    sub_lines = sub.split("\n") if sub else []
    title_y = y + (27 if not sub_lines else (15 if len(sub_lines) > 1 else 19))
    o.append(f'<text x="34" y="{title_y}" font-size="13" font-weight="bold" fill="{TEXT}">{esc(label)}</text>')
    for k, line in enumerate(sub_lines):
        o.append(f'<text x="34" y="{title_y + 13 + k*12}" font-size="10" fill="{MUTED}">{esc(line)}</text>')
    for c, text in enumerate(cells):
        cx = LEFT + c * CW + CW / 2
        lines = text.split("\n")
        for k, line in enumerate(lines):
            o.append(f'<text x="{cx}" y="{y + 25 - (len(lines)-1)*6 + k*13}" text-anchor="middle" font-size="12" fill="{TEXT}">{esc(line)}</text>')
y = TOP + len(ROWS) * RH + 6
for k, line in enumerate((
        "The first row that applies wins: Sampler macros, then edit mode, then the knob mode you chose with Shift + pad.",
        "Volume, Pan and Sends control the 8 tracks of the current bank. Device controls the selected device (8 parameters per page; pages with Back + bottom pads).")):
    o.append(f'<text x="20" y="{y + 12 + k*18}" font-size="11" fill="{MUTED}">{esc(line)}</text>')
o.append("</svg>")
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "knobs-modes.svg")
open(path, "w").write("\n".join(o) + "\n")
print("wrote", path)
