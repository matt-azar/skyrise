#!/usr/bin/env python3
"""Draws the ten hydrophone loops as pictures of pitch over time, so the
waterfall on the listening set shows what is really being heard.

  tools/audio/aquarium_spectra.py

Writes game/props/aquarium/pool_spectra.png: a strip of 96 columns for each
sound, from 20 to 16,000 hertz, with ten rows for each second. Run it again
after changing one of the loops in sounds.py. The order is PoolHydrophone.SIGNALS.
"""
from pathlib import Path

import numpy as np
import soundfile
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent.parent
NAMES = ["whale", "shrimp", "ferry", "rain", "dolphins", "ice", "lift", "piano", "counting", "heart"]
COLUMNS, SECOND, ROWS = 96, 10, 128

sheet = np.zeros((ROWS, COLUMNS * len(NAMES)))
edges = 20 * 800 ** (np.arange(COLUMNS + 1) / COLUMNS)
for k, name in enumerate(NAMES):
    x, rate = soundfile.read(ROOT / f"art/sounds/loop_aquarium_{name}.ogg")
    rows = round(len(x) / rate * SECOND)
    size = 8192
    looped = np.concatenate([x[-size // 2:], x, x[:size]])
    hertz = np.fft.rfftfreq(size * 2, 1 / rate)
    for r in range(rows):
        at = int(r * len(x) / rows)
        power = np.abs(np.fft.rfft(looped[at:at + size] * np.hanning(size), size * 2)) ** 2
        for c in range(COLUMNS):
            low, high = np.searchsorted(hertz, edges[c:c + 2])
            sheet[r, k * COLUMNS + c] = power[low:max(high, low + 1)].max()
    part = sheet[:rows, k * COLUMNS:(k + 1) * COLUMNS]
    loud = 10 * np.log10(part + 1e-9)
    sheet[:rows, k * COLUMNS:(k + 1) * COLUMNS] = np.clip((loud - loud.max() + 45) / 45, 0, 1) ** 1.4
    print(name, rows)
Image.fromarray((sheet * 255).astype(np.uint8)).save(ROOT / "game/props/aquarium/pool_spectra.png", optimize=True)
