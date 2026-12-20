#!/usr/bin/env python3
"""Makes cover.png (600x350) and thumbnail.png (120x45) for the Renoise tools page, from keyboard.png.
They are listed in manifest.xml (CoverPath, ThumbnailPath). PNG only, as the tools page asks.
Run:  python3 docs/img/make_cover.py   (needs rsvg-convert, and keyboard.png from make_keyboard.py)"""
import os, subprocess, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
KB = os.path.join(HERE, "keyboard.png")
BG, ACCENT, TEXT, MUTED = "#14161a", "#e8590c", "#e6edf3", "#8b949e"
FONT = "DejaVu Sans, Verdana, sans-serif"

def render(name, w, h, body):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False, dir=HERE) as f:
        f.write(svg); tmp = f.name
    try:
        subprocess.run(["rsvg-convert", tmp, "-o", os.path.join(HERE, name)], check=True)
    finally:
        os.unlink(tmp)
    print("wrote", name)

kb = f'xlink:href="{KB}"'
render("cover.png", 600, 350, f'''
<rect width="600" height="350" fill="{BG}"/>
<rect x="0" y="0" width="600" height="6" fill="{ACCENT}"/>
<text x="300" y="68" text-anchor="middle" font-family="{FONT}" font-size="36" font-weight="bold" fill="{TEXT}">Oxygen Pro for Renoise</text>
<text x="300" y="98" text-anchor="middle" font-family="{FONT}" font-size="16" fill="{MUTED}">Control surface for the M-Audio Oxygen Pro 49</text>
<image {kb} x="20" y="128" width="560" height="191" preserveAspectRatio="xMidYMid meet"/>
<text x="300" y="340" text-anchor="middle" font-family="{FONT}" font-size="11" fill="{MUTED}">Unofficial. Not affiliated with M-Audio, inMusic or Renoise.</text>
''')
render("thumbnail.png", 120, 45, f'''
<rect width="120" height="45" fill="{BG}"/>
<rect width="120" height="3" fill="{ACCENT}"/>
<image {kb} x="6" y="9" width="108" height="37" preserveAspectRatio="xMidYMid meet"/>
''')
