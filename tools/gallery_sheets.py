#!/usr/bin/env python3
"""Puts the pictures from scripts/gallery on sheets of 24, with each prop's name and numbers.

A name in yellow has a downloaded or modeled shape already. White is made of plain shapes only.
"""
import collections
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ACROSS, DOWN, SIZE, LINE = 6, 4, 300, 34

if sys.argv[1] == "--models":
    taken = sorted(Path(sys.argv[2]).glob("*.png"))
    across = min(6, max(2, len(taken)))
    sheet = Image.new("RGB", (across * 480, -(-len(taken) // across) * 480), "#181818")
    for i, path in enumerate(taken):
        at = (i % across * 480, i // across * 480)
        sheet.paste(Image.open(path), at)
        ImageDraw.Draw(sheet).text((at[0] + 5, at[1] + 4), path.stem, "white", ImageFont.load_default(16))
    out = Path(sys.argv[3])
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / "models.png")
    print(out / "models.png")
    sys.exit()

floor, folder = sys.argv[1], Path(sys.argv[2])
known = {}
for file in [ROOT / "data/props.json", *(ROOT / "data/props").glob("*.json")]:
    known.update(json.loads(file.read_text())["props"])
count = collections.Counter(p["kind"] for p in json.loads((ROOT / f"data/floors/{floor}.json").read_text())["props"])
taken = [line.split()[1:] for line in (folder / "log.txt").read_text(errors="replace").splitlines() if line.startswith("prop ")]
if not taken:
    sys.exit(f"No pictures. See {folder}/log.txt")
taken.sort()
font = ImageFont.load_default(13)
for old in folder.glob("sheet_*.jpg"):
    old.unlink()
for start in range(0, len(taken), ACROSS * DOWN):
    part = taken[start:start + ACROSS * DOWN]
    sheet = Image.new("RGB", (ACROSS * SIZE, -(-len(part) // ACROSS) * (SIZE + LINE)), "#181818")
    draw = ImageDraw.Draw(sheet)
    for i, (kind, x, y, z, triangles) in enumerate(part):
        at = (i % ACROSS * SIZE, i // ACROSS * (SIZE + LINE))
        sheet.paste(Image.open(folder / f"{kind}.jpg").resize((SIZE - 4, SIZE - 4)), at)
        shaped = known.get(kind, {}).get("models") or known.get(kind, {}).get("scene")
        draw.text((at[0] + 4, at[1] + SIZE - 3), kind, "#ffd860" if shaped else "white", font)
        draw.text((at[0] + 4, at[1] + SIZE + 13), f"x{count[kind]}  {x}x{y}x{z} m  {int(triangles) / 1000:.1f}k tri", "#a0a0a0", font)
    path = folder / f"sheet_{start // (ACROSS * DOWN) + 1:02}.jpg"
    sheet.save(path, quality=85)
    print(path)
