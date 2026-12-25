#!/usr/bin/env python3
"""Draws the picture of chance that the ending's shaders read on Medium and Low, in place of working it out.

Red is chance. Green is red moved by (37, 17), so that one reading gives two layers for noise in space:
game/finale/finale_grain.gdshaderinc.
"""
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 256
red = np.random.default_rng(1321).integers(0, 256, (SIZE, SIZE), dtype=np.uint8)
green = np.roll(red, (-17, -37), (0, 1))
out = Path(__file__).resolve().parents[2] / "art/textures/finale_grain/grain.png"
out.parent.mkdir(exist_ok=True)
Image.fromarray(np.dstack([red, green, red * 0])).save(out)
