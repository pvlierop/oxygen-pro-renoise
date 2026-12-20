#!/usr/bin/env python3
"""Draws docs/img/knobs-edit.svg: the 8 knobs in edit mode and the field of the line each one edits.
Run:  python3 docs/img/make_knobs.py"""
import os

W, H = 1000, 330
BG, PANEL, EDGE, TEXT, MUTED = "#14161a", "#22262c", "#444c56", "#cdd9e5", "#8b949e"
KNOB, ACCENT = "#6e7681", "#e8590c"

# (name, range, example value in the pattern line)
KNOBS = [
    ("Note", "C-0 … B-9", "C-4"),
    ("Instrument", "00 … last", "01"),
    ("Volume", "00 … 80", "40"),
    ("Panning", "00 … 80\n40 = centre", "40"),
    ("Delay", "00 … FF", "00"),
    ("Effect\ncommand", "0A 0U 0D 0G …", "0A"),
    ("Effect\namount", "00 … FF", "20"),
    ("Column", "note columns,\nthen effect columns", "note 1"),
]

def esc(s): return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" '
     f'aria-labelledby="t" font-family="DejaVu Sans, Verdana, sans-serif">',
     '<title id="t">Edit mode: the 8 knobs edit the note column at the cursor</title>',
     f'<rect width="{W}" height="{H}" rx="10" fill="{BG}"/>',
     f'<text x="20" y="34" font-size="18" font-weight="bold" fill="{TEXT}">Edit mode: the knobs edit the line at the cursor</text>']

x0, step = 70, 124
for i, (name, rng, example) in enumerate(KNOBS):
    cx = x0 + i * step
    # knob
    o.append(f'<circle cx="{cx}" cy="86" r="24" fill="{KNOB}"/>'
             f'<line x1="{cx}" y1="86" x2="{cx+9}" y2="72" stroke="{BG}" stroke-width="4" stroke-linecap="round"/>')
    o.append(f'<circle cx="{cx-26}" cy="62" r="10" fill="{ACCENT}"/>'
             f'<text x="{cx-26}" y="66" text-anchor="middle" font-size="12" font-weight="bold" fill="#fff">{i+1}</text>')
    # name and range
    for k, line in enumerate(name.split("\n")):
        o.append(f'<text x="{cx}" y="{132 + k*15}" text-anchor="middle" font-size="13" font-weight="bold" fill="{TEXT}">{esc(line)}</text>')
    ry = 132 + (name.count("\n") + 1) * 15 + 4
    for k, line in enumerate(rng.split("\n")):
        o.append(f'<text x="{cx}" y="{ry + k*13}" text-anchor="middle" font-size="10.5" fill="{MUTED}">{esc(line)}</text>')
    # the field in the line, below
    o.append(f'<line x1="{cx}" y1="176" x2="{cx}" y2="226" stroke="{EDGE}" stroke-dasharray="3 3"/>')
    bw = 100
    o.append(f'<rect x="{cx-bw/2}" y="226" width="{bw}" height="34" rx="5" fill="{PANEL}" stroke="{EDGE}"/>')
    o.append(f'<text x="{cx}" y="248" text-anchor="middle" font-size="15" font-family="DejaVu Sans Mono, monospace" '
             f'font-weight="bold" fill="{TEXT}">{esc(example)}</text>')

o.append(f'<text x="20" y="284" font-size="11" fill="{MUTED}">The boxes show a line in the Pattern Editor: note, instrument, volume, panning, delay, '
         f'local effect command and amount. Knob 8 picks the column.</text>')
o.append(f'<text x="20" y="303" font-size="11" fill="{MUTED}">The knobs are absolute: halfway = 40 for volume. With Catch takeover a knob writes once it reaches '
         f'the value at the cursor.</text>')
o.append("</svg>")
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "knobs-edit.svg")
open(path, "w").write("\n".join(o) + "\n")
print("wrote", path)
