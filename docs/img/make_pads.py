#!/usr/bin/env python3
"""Draws the pad images in docs/img/: pads-instrument.svg, pads-edit.svg, pads-pattern.svg,
pads-back.svg, pads-shift.svg. The colours are the tool's pad colours. A dashed outline = the pad blinks.
Run:  python3 docs/img/make_pads.py"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
COL = {   # the tool's pad palette, as screen colours
    "red": "#e03131", "orange": "#f08c00", "green": "#2f9e44", "chartreuse": "#94d82d",
    "yellow": "#fcc419", "rose": "#faa2c1", "azure": "#339af0", "blue": "#1c4fd7",
    "violet": "#9c36b5", "magenta": "#d6336c", "cyan": "#15aabf", "white": "#f1f3f5",
}
LIGHT = {"chartreuse", "yellow", "rose", "white", "orange", "azure", "cyan"}   # dark text on these
BG, PANEL, EDGE, TEXT, MUTED, DARKPAD = "#14161a", "#22262c", "#444c56", "#cdd9e5", "#8b949e", "#0d0f12"

CW, CH, GAP = 98, 62, 8          # pad size and gap
LEFT = 130                       # room for the row labels


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def cell(label, colour=None, blink=False, small=None):
    return dict(label=label, colour=colour, blink=blink, small=small)


def render(name, title, blocks, side=None, notes=(), legend_blink=False):
    """blocks: list of (row label or None, [8 cells]). side: (upper, lower) texts for the two buttons
    right of the pads, drawn beside the first two blocks."""
    LEFT = 130 if any(b[0] for b in blocks) else 20
    width = LEFT + 8 * (CW + GAP) + (150 if side else 20)
    top = 58
    height = top + len(blocks) * (CH + GAP + 14) + 20 + 18 * len(notes) + (18 if legend_blink else 0)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}" '
         f'role="img" aria-labelledby="t" font-family="DejaVu Sans, Verdana, sans-serif">',
         f'<title id="t">{esc(title)}</title>',
         f'<rect width="{width}" height="{height}" rx="10" fill="{BG}"/>',
         f'<text x="20" y="34" font-size="18" font-weight="bold" fill="{TEXT}">{esc(title)}</text>']
    for r, (rowlabel, cells) in enumerate(blocks):
        y = top + r * (CH + GAP + 14)
        if rowlabel:
            for i, line in enumerate(rowlabel.split("\n")):
                o.append(f'<text x="{LEFT-12}" y="{y + CH/2 + 4 + (i - (rowlabel.count(chr(10)))/2) * 14}" text-anchor="end" '
                         f'font-size="11" fill="{MUTED}">{esc(line)}</text>')
        for c, cl in enumerate(cells):
            x = LEFT + c * (CW + GAP)
            colour = COL.get(cl["colour"]) if cl["colour"] else None
            fill = colour or DARKPAD
            stroke = "#ffffff" if cl["blink"] else (EDGE if not colour else "none")
            dash = ' stroke-dasharray="5 3" stroke-width="2.5"' if cl["blink"] else ' stroke-width="1.5"'
            o.append(f'<rect x="{x}" y="{y}" width="{CW}" height="{CH}" rx="7" fill="{fill}" stroke="{stroke}"{dash}/>')
            tcol = "#14161a" if cl["colour"] in LIGHT else (TEXT if not colour else "#ffffff")
            lines = cl["label"].split("\n") if cl["label"] else []
            base = y + CH / 2 + 4 - (len(lines) - 1) * 7 - (6 if cl["small"] else 0)
            for i, line in enumerate(lines):
                o.append(f'<text x="{x + CW/2}" y="{base + i*14}" text-anchor="middle" font-size="12" '
                         f'font-weight="bold" fill="{tcol}">{esc(line)}</text>')
            if cl["small"]:
                o.append(f'<text x="{x + CW/2}" y="{y + CH - 8}" text-anchor="middle" font-size="10" '
                         f'fill="{tcol}" opacity="0.85">{esc(cl["small"])}</text>')
    if side:
        sx = LEFT + 8 * (CW + GAP) + 28
        for k, text in enumerate(side):
            cy = top + k * (CH + GAP + 14) + CH / 2
            o.append(f'<circle cx="{sx}" cy="{cy}" r="11" fill="#4a505a"/>'
                     f'<text x="{sx}" y="{cy+4}" text-anchor="middle" font-size="13" fill="#fff">›</text>')
            for i, line in enumerate(text.split("\n")):
                o.append(f'<text x="{sx + 22}" y="{cy + 4 + (i - text.count(chr(10))/2) * 12}" font-size="10" fill="{MUTED}">{esc(line)}</text>')
    y = top + len(blocks) * (CH + GAP + 14) + 6
    if legend_blink:
        o.append(f'<rect x="20" y="{y-10}" width="26" height="14" rx="4" fill="none" stroke="#fff" stroke-width="2" stroke-dasharray="5 3"/>'
                 f'<text x="56" y="{y+1}" font-size="11" fill="{MUTED}">dashed outline: the pad blinks</text>')
        y += 18
    for n in notes:
        o.append(f'<text x="20" y="{y+8}" font-size="11" fill="{MUTED}">{esc(n)}</text>')
        y += 18
    o.append("</svg>")
    open(os.path.join(HERE, name), "w").write("\n".join(o) + "\n")
    print("wrote", name)


C = cell
# --- instrument mode ---------------------------------------------------------------------
top = ["G#3", "A-3", "A#3", "B-3", "C-4", "C#4", "D-4", "D#4"]
bot = ["C-3", "C#3", "D-3", "D#3", "E-3", "F-3", "F#3", "G-3"]
render("pads-instrument.svg", "Instrument mode: the pads play notes",
       [(None, [C(n, "azure") for n in top]), (None, [C(n, "azure") for n in bot])],
       side=("pads one\noctave up", "pads one\noctave down"),
       notes=("The pads have the colour of the selected track (azure here). A pad lights white while you hold it.",
              "The note names are for the default range (bottom left = C-3)."))

# --- edit mode ---------------------------------------------------------------------------
render("pads-edit.svg", "Edit mode: the pads edit the pattern at the cursor",
       [(None, [C("Note-off", "orange"), C("Delete", "red"), C("Insert\nline", "green"), C("Delete\nline", "rose"),
                C("Transpose\n−1", "azure"), C("Transpose\n+1", "azure"), C("Clone\npattern", "yellow"), C("Redo", "violet")]),
        (None, [C("Record", "white", small="red blink: on"), C("Play\nline", "chartreuse"), C("Edit\nstep −", "blue"), C("Edit\nstep +", "blue"),
                C("Copy\nline", "magenta"), C("Paste\nline", "magenta"), C("New\npattern", "yellow"), C("Undo", "violet")])],
       side=("previous\ntrack", "next\ntrack"),
       notes=("A pad lights white while you hold it. The encoder moves the cursor.",))

# --- pattern mode ------------------------------------------------------------------------
def pos(n, colour, blink=False, small=None):
    return C(f"{n:02d}", colour, blink, small)
pattern_top = [pos(0, "white"), pos(1, "white"), pos(2, "orange", small="playing"), pos(3, "white"),
               pos(4, "white"), pos(5, "orange", True, "queued"), pos(6, "white"), pos(7, "white")]
pattern_bot = [pos(8, "white"), pos(9, "white"), pos(10, "white"), pos(11, "white"),
               pos(12, "white"), C("", None), C("", None), C("", None)]
pattern_bot[5] = pos(13, "white"); pattern_bot[6] = C("", None); pattern_bot[7] = C("", None)
render("pads-pattern.svg", "Pattern mode: each pad is a position in the pattern sequence (page 1)",
       [(None, pattern_top), (None, pattern_bot)],
       side=("hold:\nqueue several", "hold: play\nfrom this line"), legend_blink=True,
       notes=("Orange = the playing position (the theme's selection colour). White = other positions. Dark = no position (song shorter than 16).",
              "Tap = queue, double tap = jump now. << and >> flip pages of 16."))

# --- Back layer --------------------------------------------------------------------------
devices = [C("Mixer", "white", small="device 1"), C("Filter", "orange", small="selected"), C("Delay", "white"),
           C("Reverb", "red", small="bypassed"), C("EQ", "white"), C("", None), C("", None), C("", None)]
dev_mode = [C("page 1", "white"), C("page 2", "blue", small="selected"), C("page 3", "white"), C("page 4", "white"),
            C("", None), C("", None), C("", None), C("", None)]
pan_mode = [C("L 100%", "white"), C("L 67%", "white"), C("L 33%", "white"), C("centre", "cyan"),
            C("R 33%", "cyan"), C("R 67%", "cyan"), C("R 100%", "white"), C("", None)]
send_mode = [C("0%", "magenta"), C("14%", "magenta"), C("29%", "magenta"), C("43%", "magenta"),
             C("57%", "magenta"), C("71%", "white"), C("86%", "white"), C("100%", "white")]
edit_mode = [C("volume\ncolumn", "green"), C("panning\ncolumn", "white"), C("delay\ncolumn", "white"), C("local FX\ncolumn", "green"),
             C("note col.\nfewer", "orange"), C("note col.\nmore", "orange"), C("effect col.\nfewer", "rose"), C("effect col.\nmore", "rose")]
render("pads-back.svg", "Back held: device control",
       [("top row:\ndevices", devices), ("bottom row,\nDevice mode", dev_mode), ("bottom row,\nPan mode", pan_mode),
        ("bottom row,\nSends mode", send_mode), ("bottom row,\nedit mode", edit_mode)],
       notes=("Top row: orange = selected device (blinks orange and red when it is also bypassed), white = other devices, red = bypassed, dark = no device.",
              "Bottom row: it follows the knob mode. Pan: 67% right here. Sends: 57% here. Lit pads are in the colour of the mode."))

# --- Shift layer (locked DAW pads) -------------------------------------------------------
shift_top = [C("", None)] * 8
shift_top = [C("macros\ntoggle", None)] + [C("", None)] * 2 + [C("edit mode\nlight", "red")] + [C("macros\ntoggle", None)] + [C("", None)] * 3
shift_top = [C("", None), C("", None), C("", None), C("edit mode\nlight", "red"), C("", None), C("", None), C("", None), C("", None)]
shift_bot = [C("Pan", "cyan"), C("Device", "blue", True, "active mode"), C("Sends", "magenta"), C("Sampler\nmacros", "green"),
             C("Save", "white", small="Ctrl+S"), C("Quantize", "chartreuse", small="Ctrl+U"), C("View", "white", small="Tab"), C("Undo", "red", small="Ctrl+Z")]
render("pads-shift.svg", "Shift layer (locked DAW pads)",
       [("top row", shift_top), ("bottom row", shift_bot)], legend_blink=True,
       notes=("Pan, Device, Sends: the knob mode. The active one blinks, in this example Device.",
              "All 8 top pads and bottom pad 4 switch the Sampler macros on or off. Bottom pad 4 blinks green while they are on.",
              "Top pad 4 blinks red in edit mode. Save, Quantize, View and Undo are computer keystrokes."))
