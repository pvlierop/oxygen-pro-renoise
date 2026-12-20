#!/usr/bin/env python3
"""Draws docs/img/keyboard.svg: a simplified schematic of the Oxygen Pro 49 top panel.
Positions follow the real layout; it is not to scale and not a photo.
Run:  python3 docs/img/make_keyboard.py"""
import os

X0, Y0, W, H = 55, 188, 1090, 372          # viewBox
out = []
def add(s): out.append(s)

BG, PANEL, EDGE = "#14161a", "#26292f", "#3b4048"
BTN, BTN2, TEXT, BADGE, RED = "#4a505a", "#6e7681", "#cdd9e5", "#e8590c", "#e03131"

add(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{X0} {Y0} {W} {H}" width="{W}" height="{H}" '
    f'role="img" aria-labelledby="t d" font-family="DejaVu Sans, Verdana, sans-serif">')
add('<title id="t">Oxygen Pro 49: where the controls are</title>')
add('<desc id="d">Simplified drawing of the top panel: 9 faders with 8 buttons and a mode button, '
    'display with encoder, Back and Shift, bank and transport buttons, 8 knobs above 16 pads in two rows, '
    'two buttons right of the pads, wheels, and the 49 keys. Numbers 1 to 10 mark the groups the manual describes.</desc>')
add(f'<rect x="{X0}" y="{Y0}" width="{W}" height="{H}" rx="10" fill="{BG}"/>')
add(f'<rect x="65" y="198" width="1070" height="152" rx="6" fill="{PANEL}" stroke="{EDGE}"/>')

def badge(x, y, n):
    add(f'<circle cx="{x}" cy="{y}" r="10" fill="{BADGE}"/>'
        f'<text x="{x}" y="{y+4}" text-anchor="middle" font-size="12" font-weight="bold" fill="#fff">{n}</text>')
def label(x, y, text, size=9, anchor="middle", fill=TEXT):
    add(f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-size="{size}" fill="{fill}">{text}</text>')
def button(x, y, w=22, h=15, fill=BTN):
    add(f'<rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="3" fill="{fill}"/>')

# 1 faders (9), 2 the 8 red buttons under them, 10 the mode button under fader 9
for i in range(9):
    x = 203 + i * 37.4
    add(f'<rect x="{x-9}" y="222" width="18" height="74" rx="3" fill="#0d0f12"/>')
    add(f'<rect x="{x-2}" y="226" width="4" height="66" rx="2" fill="{EDGE}"/>')
    cap = 232 + (i * 23) % 46
    add(f'<rect x="{x-10}" y="{cap}" width="20" height="9" rx="2" fill="{BTN2}"/>')
    if i < 8: button(x, 298, 24, 16, RED)
    else:     button(x, 298, 24, 16, BTN)
badge(176, 250, 1)
badge(176, 298, 2)
badge(500, 320, 10)
label(500, 318 - 16, "", 8)

# the three red buttons (not used by the tool), Shift
for x in (540, 571, 603): button(x, 216, 24, 15, RED)
button(538, 256, 24, 16)
label(538, 274, "Shift", 8)

# 5 display and encoder, 6 Back
add(f'<rect x="563" y="247" width="52" height="24" rx="3" fill="#0d1117" stroke="{BTN2}"/>')
button(570, 289, 26, 16)
label(570, 307, "Back", 8)
add(f'<circle cx="603" cy="297" r="9" fill="{BTN2}"/><circle cx="603" cy="297" r="3" fill="{PANEL}"/>')
badge(590, 325, 5)
badge(548, 306, 6)

# 4 bank buttons, note repeat (unused)
for x, sym in ((643, "◄"), (675, "►")):
    button(x, 218, 24, 16)
    label(x, 223, sym, 9, fill="#fff")
button(707, 218, 24, 15, RED)
badge(627, 203, 4)

# 9 transport: rew, fwd, loop / stop, play, record
for x, sym in ((643, "◄◄"), (675, "►►"), (707, "⟲")):
    button(x, 256, 24, 18)
    label(x, 260, sym, 8, fill="#fff")
for x, sym in ((643, "■"), (675, "▶")):
    button(x, 283, 24, 18)
    label(x, 287, sym, 9, fill="#fff")
add(f'<circle cx="707" cy="290" r="9" fill="{BTN}"/><circle cx="707" cy="290" r="4" fill="#fff"/>')
badge(658, 312, 9)

# 3 knobs
for i, x in enumerate((758, 804, 848, 889, 935, 981, 1020, 1064)):
    add(f'<circle cx="{x}" cy="217" r="9" fill="{BTN2}"/><line x1="{x}" y1="217" x2="{x+4}" y2="{211}" stroke="{BG}" stroke-width="2.5"/>')
badge(734, 212, 3)

# 7 pads, 2 rows x 8
for row in range(2):
    for col in range(8):
        x = 742 + col * 42.7
        y = 243 + row * 37
        add(f'<rect x="{x:.1f}" y="{y}" width="37" height="30" rx="4" fill="#0d0f12" stroke="{BTN2}" stroke-width="1.5"/>')
badge(726, 258, 7)
# 8 the two buttons right of the pads
for y in (257, 294):
    add(f'<circle cx="1099" cy="{y}" r="9" fill="{BTN}"/>')
    label(1099, y + 3.5, "›", 12, fill="#fff")
badge(1124, 276, 8)

# octave buttons and wheels (not used by the tool)
button(100, 340, 22, 13); button(148, 340, 22, 13)
label(124, 365, "octave − / +", 8, fill=BTN2)
for x in (88, 137):
    add(f'<rect x="{x}" y="396" width="25" height="75" rx="6" fill="#0d0f12" stroke="{BTN2}"/>')
label(113, 490, "pitch · mod", 9, fill=BTN2)

# the 49 keys, C to C = 29 white keys
kx, kw, ky, kh = 188, (1112 - 188) / 29, 347, 193
add(f'<rect x="{kx-2}" y="{ky-2}" width="{1112-188+4}" height="{kh+4}" rx="3" fill="{EDGE}"/>')
black_after = {0, 1, 3, 4, 5}
for k in range(29):
    x = kx + k * kw
    add(f'<rect x="{x:.1f}" y="{ky}" width="{kw-1.5:.1f}" height="{kh}" rx="2" fill="#e6edf3"/>')
for k in range(28):
    if (k % 7) in black_after:
        x = kx + (k + 1) * kw - 9
        add(f'<rect x="{x:.1f}" y="{ky}" width="18" height="118" rx="2" fill="#0d1117"/>')
label((kx + 1112) / 2, ky + kh - 10, "49 keys", 11, fill="#57606a")

add('</svg>')
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "keyboard.svg")
open(path, "w").write("\n".join(out) + "\n")
print("wrote", path)

# a PNG next to it (twice the size), for places that don't take SVG: forum posts, tool pages, chat.
# Needs rsvg-convert (librsvg); skipped when it is not installed.
import shutil, subprocess
if shutil.which("rsvg-convert"):
    png = path[:-4] + ".png"
    subprocess.run(["rsvg-convert", "-w", str(W * 2), path, "-o", png], check=True)
    print("wrote", png)
    # and a JPEG (the SVG has rounded corners: they get the background colour). Needs ImageMagick.
    magick = shutil.which("magick") or shutil.which("convert")
    if magick:
        jpg = path[:-4] + ".jpg"
        subprocess.run([magick, png, "-background", BG, "-flatten", "-quality", "90", jpg], check=True)
        print("wrote", jpg)
