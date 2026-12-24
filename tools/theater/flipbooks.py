#!/usr/bin/env python3
"""Cuts the mutoscopes' picture cards out of the films in art/films.

Each sheet in art/theater/flipbooks holds 192 cards in rows of sixteen, in gray.
Run with `uv run --with pillow`; it also needs ffmpeg. See films.py for where the films come from.
"""
import subprocess
from pathlib import Path

from PIL import Image

ART = Path(__file__).resolve().parent.parent.parent / "art"
CARD = (192, 144)
SHEET = (16, 12)
# id: film, first second, cards for each second.
REELS = {
    "supper": ("haunted_house", 141.7, 5),
    "voyage": ("moon", 318.0, 3.4),
}

for name, (film, start, rate) in REELS.items():
    seconds = SHEET[0] * SHEET[1] / rate
    sheet = ART / "theater" / "flipbooks" / f"{name}.jpg"
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-ss", str(start), "-t", str(seconds + 1), "-i", str(ART / "films" / f"{film}.ogv"),
        "-vf", f"fps={rate},scale={CARD[0]}:{CARD[1]}:flags=lanczos,tile={SHEET[0]}x{SHEET[1]}",
        "-frames:v", "1", "-q:v", "1", str(sheet),
    ], check=True)
    Image.open(sheet).convert("L").save(sheet, quality=80, optimize=True)
