#!/usr/bin/env python3
"""Packs engravings of organs for the organ workshop into one sheet.

  python3 -I tools/cathedral/pipes_prints.py ATLAS.zip

They are plates of the atlas to Hamel's Nouveau manuel complet du facteur d'orgues (Paris, Roret, 1849), which
copies many of them from Dom Bédos de Celles (1766). In the public domain. The scans are
https://archive.org/download/bub_gb_61sDXGrAtpEC/bub_gb_61sDXGrAtpEC_jp2.zip
Writes art/textures/cathedral_pipes_prints/color.jpg, whose cells game/props/cathedral/pipes_print.gd names.
"""
import io
import sys
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image

CELL = (640, 960)
# Page of the scan, crop as parts of the page, how much to darken faint lines, quarter turns to stand it up
PLATES = [("bellows", 22, (0.0, 0.05, 0.89, 0.875), 2.2, 3), ("inside", 20, (0.05, 0.04, 0.94, 0.9), 2.4, 0), ("case", 18, (0.14, 0.02, 0.96, 0.87), 3.6, 0),
          ("tools", 38, (0.225, 0.05, 0.75, 0.845), 1.5, 0), ("gothic", 58, (0.12, 0.05, 0.75, 0.82), 2.4, 0), ("small", 49, (0.06, 0.04, 0.95, 0.88), 1.5, 0)]


def main():
    pages = zipfile.ZipFile(sys.argv[1])
    names = sorted(q for q in pages.namelist() if q.endswith(".jp2"))
    sheet = Image.new("RGB", (CELL[0] * 3, CELL[1] * 2))
    dice = np.random.default_rng(3)
    for i, (_name, page, crop, dark, turns) in enumerate(PLATES):
        scan = Image.open(io.BytesIO(pages.read(names[page]))).convert("L")
        w, h = scan.size
        scan = scan.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h))).rotate(90 * turns, expand=True)
        inner = (CELL[0] - 70, CELL[1] - 90)
        scan.thumbnail(inner, Image.LANCZOS)
        ink = np.clip((255 - np.asarray(scan, float)) * dark / 255, 0, 1)
        whole = np.zeros((CELL[1], CELL[0]))
        y, x = (CELL[1] - ink.shape[0]) // 2, (CELL[0] - ink.shape[1]) // 2
        whole[y:y + ink.shape[0], x:x + ink.shape[1]] = ink
        # Old rag paper, browner toward its edges
        yy, xx = np.mgrid[-1:1:CELL[1] * 1j, -1:1:CELL[0] * 1j]
        blotch = np.asarray(Image.fromarray((dice.random((12, 8)) * 255).astype("uint8")).resize(CELL, Image.BICUBIC), float) / 255
        paper = np.array([226, 212, 178]) * (1 - 0.16 * np.clip(np.maximum(abs(xx), abs(yy)) - 0.55, 0, 1) ** 1.5 - 0.07 * blotch)[..., None]
        page = paper * (1 - whole[..., None]) + np.array([52, 42, 34]) * whole[..., None]
        sheet.paste(Image.fromarray(page.clip(0, 255).astype("uint8")), (i % 3 * CELL[0], i // 3 * CELL[1]))
    out = Path(__file__).resolve().parents[2] / "art/textures/cathedral_pipes_prints"
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / "color.jpg", quality=84)


main()
