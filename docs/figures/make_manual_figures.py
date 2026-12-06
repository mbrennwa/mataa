#!/usr/bin/env python3
# This file is part of MATAA.
# Copyright (C) 2026 Matthias S. Brennwald.
# SPDX-License-Identifier: GPL-3.0-or-later

"""Make the figures of the manual (docs/manual/figures/) in a light and a dark version.

The line drawings are rendered from their vector sources in
docs/figures/sources/ (needs pdftocairo, from poppler-utils). The dark
version maps white to the background and black to the text colour of the dark
theme of the manual. Screenshots get their brightness inverted, but keep their
hues. Needs Pillow. All text in the sources must be set in Arial; the script
stops if a source embeds another font (check with: pdffonts <source>.pdf).

    python3 docs/figures/make_manual_figures.py
"""

import colorsys
import os
import subprocess
import tempfile

from PIL import Image, ImageChops

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "docs", "figures", "sources")
OUT = os.path.join(ROOT, "docs", "manual", "figures")

BG = (0x13, 0x14, 0x16)  # Furo dark theme: --color-background-primary
FG = (0xCF, 0xD0, 0xD0)  # Furo dark theme: --color-foreground-primary

# name: (source, width in pixels); source None = existing screenshot in OUT
FIGURES = {
    "measurement_setup": ("measurement_setup.pdf", 1400),
    "ref_signal_paths": ("ref_signal_paths.pdf", 1000),
    "Jack": ("Jack.pdf", 800),
    "mac_os_x_audio_settings": (None, None),
}


def check_fonts(pdf):
    out = subprocess.run(["pdffonts", pdf], check=True, capture_output=True, text=True).stdout
    names = [line.split()[0].split("+")[-1] for line in out.splitlines()[2:] if line.strip()]
    bad = [n for n in names if not n.startswith("Arial")]
    if bad:
        raise SystemExit("%s: text is not set in Arial (fonts: %s)" % (os.path.basename(pdf), ", ".join(bad)))


def render_pdf(pdf, width):
    check_fonts(pdf)
    with tempfile.TemporaryDirectory() as tmp:
        base = os.path.join(tmp, "page")
        subprocess.run(["pdftocairo", "-png", "-singlefile", "-scale-to-x", str(width),
                        "-scale-to-y", "-1", pdf, base], check=True)
        im = Image.open(base + ".png").convert("RGBA")
    white = Image.new("RGBA", im.size, (255, 255, 255, 255))
    white.alpha_composite(im)
    im = white.convert("L")
    # trim the empty margin, keep a small border
    box = ImageChops.invert(im).getbbox()
    pad = round(0.02 * width)
    box = (max(box[0] - pad, 0), max(box[1] - pad, 0),
           min(box[2] + pad, im.width), min(box[3] + pad, im.height))
    return im.crop(box)


def dark_lineart(grey):
    lut = [tuple(round(FG[c] + (BG[c] - FG[c]) * v / 255) for c in range(3)) for v in range(256)]
    out = Image.new("RGB", grey.size)
    out.putdata([lut[v] for v in grey.get_flattened_data()])
    return out


def dark_screenshot(rgb):
    out = []
    for r, g, b in rgb.get_flattened_data():
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        r2, g2, b2 = colorsys.hls_to_rgb(h, 1 - l, s)
        # map the inverted brightness onto the background ... text colour range
        out.append(tuple(round(BG[c] + (FG[c] - BG[c]) * v) for c, v in enumerate((r2, g2, b2))))
    im = Image.new("RGB", rgb.size)
    im.putdata(out)
    return im


for name, (pdf, width) in FIGURES.items():
    light = os.path.join(OUT, name + ".png")
    dark = os.path.join(OUT, name + "_dark.png")
    if pdf:
        grey = render_pdf(os.path.join(SRC, pdf), width)
        grey.convert("RGB").save(light, optimize=True)
        dark_lineart(grey).save(dark, optimize=True)
    else:
        dark_screenshot(Image.open(light).convert("RGB")).save(dark, optimize=True)
    print("wrote", os.path.relpath(light, ROOT), "and", os.path.relpath(dark, ROOT))
