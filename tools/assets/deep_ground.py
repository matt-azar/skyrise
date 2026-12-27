#!/usr/bin/env python3
"""The ground of the footings (B9): its textures, and a map of what lies where.

  tools/assets/deep_ground.py          Both
  tools/assets/deep_ground.py --map    Only the map, after walls or rooms on B9 have moved

All of B9 that isn't paved is one surface, art/materials/deep_ground.tres, so that nothing shows where one room's
floor meets the next. The map, seen from above, says how stony it is (red), how muddy (green), how much bare rock
shows (blue) and how deep water stands in it (alpha). It is painted from the walls in data/floors/basement_deep.json.
Where it lies is in deep_ground.gdshader: change WEST, NORTH and SIZE in both.
Needs numpy, scipy and Pillow.
"""
import csv
import io
import json
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/deep_ground"
WEST, NORTH, SIZE = -42.0, -20.0, (64.0, 56.0)
DOTS = 10  # A meter
# Texture: how much color stays, tint, and where the middle of its brightness goes.
LAYERS = {
    "earth": ("dry_ground_rocks", .52, (1.0, .96, .92), .30),
    "stony": ("rocky_trail", .55, (1.0, .98, .95), .33),
    "mud": ("brown_mud_03", .8, (1.0, .97, .92), .22),
}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=300).read()


def textures():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (source, keep, tint, middle) in LAYERS.items():
        files = json.loads(get(f"https://api.polyhaven.com/files/{source}"))
        picture = lambda kind, mode: Image.open(io.BytesIO(get(files[kind]["1k"]["jpg"]["url"]))).convert(mode)
        color = np.asarray(picture("Diffuse", "RGB"), np.float32) / 255
        gray = color.mean(2, keepdims=True)
        color = (gray + (color - gray) * keep) * np.array(tint)
        broad = np.stack([gaussian_filter(color[..., i], 90, mode="wrap") for i in range(3)], 2)
        color = color / broad * (broad * .35 + broad.mean((0, 1)) * .65)  # Broad patches would show how often it repeats.
        color *= middle / color.mean()
        high = np.asarray(picture("Displacement", "L"), np.float32) / 255
        high -= gaussian_filter(high, 60, mode="wrap") * .7
        low, top = np.percentile(high, (1, 99))
        high = np.clip((high - low) / (top - low), 0, 1)
        both = np.concatenate([color.clip(0, 1), high[..., None]], 2)
        Image.fromarray((both * 255 + .5).astype(np.uint8), "RGBA").save(OUT / f"{name}.webp", quality=84, method=6, exact=True)
        picture("nor_gl", "RGB").save(OUT / f"{name}_normal.webp", quality=86, method=6)
        about = json.loads(get(f"https://api.polyhaven.com/info/{source}"))
        table = ROOT / "docs/assets.csv"
        for path in (f"art/textures/deep_ground/{name}*.webp",):
            if not any(line.startswith(path + ",") for line in table.read_text().splitlines()):
                with table.open("a", newline="") as file:
                    csv.writer(file, lineterminator="\n").writerow([path, f"{source}, toned by tools/assets/deep_ground.py", f"https://polyhaven.com/a/{source}", " and ".join(about["authors"]), "CC0"])
        print(name, [round(float(v), 3) for v in color.mean((0, 1))])


def noise(shape, meters, seed):
    """Soft noise from 0 to 1, with patches of about this size."""
    made = gaussian_filter(np.random.default_rng(seed).standard_normal(shape), meters * DOTS * .5)
    return np.clip(made / made.std() * .25 + .5, 0, 1)


def ground_map():
    floor = json.loads((ROOT / "data/floors/basement_deep.json").read_text())
    rooms = {r["id"]: r["rect"] for r in floor["rooms"] if not r.get("storey")}
    wide, tall = int(SIZE[0] * DOTS), int(SIZE[1] * DOTS)
    x, z = np.meshgrid(WEST + (np.arange(wide) + .5) / DOTS, NORTH + (np.arange(tall) + .5) / DOTS)
    shape = x.shape
    step = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    inside = lambda name, grow=0: (x > rooms[name][0] - grow) & (x < rooms[name][2] + grow) & (z > rooms[name][1] - grow) & (z < rooms[name][3] + grow)

    near = np.full(shape, 9.0)  # Meters to the face of a wall
    for wall in floor["walls"]:
        if wall.get("storey"):
            continue
        (x0, z0), (x1, z1) = wall["from"], wall["to"]
        half = wall.get("thickness", .1) / 2
        near = np.minimum(near, np.hypot(np.maximum(0, np.maximum(min(x0, x1) - x, x - max(x0, x1))), np.maximum(0, np.maximum(min(z0, z1) - z, z - max(z0, z1)))) - half)
    near = np.maximum(near, 0)
    fine, mid, broad = noise(shape, .5, 1), noise(shape, 1.6, 2), noise(shape, 5, 3)

    # Feet keep the middle bare, and stones gather along the walls.
    stony = (1 - step(.15, 1.0 + broad, near)) * .75 + mid * .35 - .18
    # Rock shows through the floors of the ways cut in it, most at their sides.
    rock = np.zeros(shape)
    for name in ("squeeze", "long_low", "lost_foot"):
        x0, z0, x1, z1 = rooms[name]
        within = np.minimum(np.minimum(x - x0, x1 - x) if name != "squeeze" else np.minimum(x - x0, x1 - x) + 9, np.minimum(z - z0, z1 - z) if name != "long_low" else np.minimum(z - z0, z1 - z) + 9)
        if name == "squeeze": within = np.minimum(within, np.minimum(x - x0, x1 - x))
        if name == "long_low": within = np.minimum(within, np.minimum(z - z0, z1 - z))
        rock = np.maximum(rock, step(-.5, 1.0, within))
    rock *= .30 + .5 * mid + .5 * (1 - step(.0, .8, near))
    # Mud lies in the piles' room and is carried out through its doorways.
    x0, z0, x1, z1 = rooms["piles"]
    out = np.hypot(np.maximum(0, np.maximum(x0 - x, x - x1)), np.maximum(0, np.maximum(z0 - z, z - z1)))
    mud = 1 - step(.0, 2.4, out + (fine - .5) * 1.2)
    walk = np.zeros(shape)
    for doorway in ((-35.4, 13), (-35.4, 19), (-20, 12)):
        away = np.hypot(x - doorway[0], z - doorway[1])
        mud *= 1 - .8 * (1 - step(.2, 2.6, away + (mid - .5) * 1.4)) * (.55 + .9 * fine).clip(0, 1)
        stony = np.maximum(stony, (1 - step(.3, 2.2, away + (fine - .5))) * .85)
        walk = np.maximum(walk, 1 - step(.6, 2.2, away))
    # The dig's floor is trodden and clean.
    stony = np.where(inside("dig"), stony * .75, stony)
    water = np.clip((broad - .36) * 1.5 + (mid - .5) * 1.1 + .26, 0, 1) * mud * (1 - walk) * step(-.1, 1.2, near + .3)
    # A few damp hollows in the rings.
    damp = step(.60, .82, broad * .65 + mid * .35) * step(.3, 1.2, near) * .42 * (1 - mud)
    water = np.maximum(water, damp)
    layers = np.stack([stony, mud, rock, water], 2)
    layers = np.stack([gaussian_filter(layers[..., i], .8) for i in range(4)], 2)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((layers.clip(0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(OUT / "map.png", optimize=True)
    print("map", wide, tall, (OUT / "map.png").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    if "--map" not in sys.argv:
        textures()
    ground_map()
