#!/usr/bin/env python3
"""The arithmetic and drawing of scripts/survey.

  survey.py planes FOLDER   Finds surfaces of different things in one plane, facing the same way. Writes planes.json
  survey.py plan FOLDER ID  Writes the names of rooms and props on the plans of floor ID
  survey.py report FOLDER   Prints what was found
"""
import json
import sys
from pathlib import Path

import numpy as np

SAME = 0.0003  # Meters between two planes that flicker.
CELL = 0.02
LEAST = 0.004  # Square meters.


def planes(folder):
    parts = json.loads((folder / "geometry.json").read_text())
    corners = np.fromfile(folder / "geometry.bin", dtype=np.float32).reshape(-1, 3, 3)
    which = np.repeat(np.arange(len(parts)), [p[2] for p in parts])
    flipped = np.array([p[3] for p in parts])[which]
    normal = np.cross(corners[:, 2] - corners[:, 0], corners[:, 1] - corners[:, 0]).astype(np.float64)
    size = np.linalg.norm(normal, axis=1)
    keep = size > 0.0004
    corners, which, normal, flipped = corners[keep].astype(np.float64), which[keep], normal[keep] / size[keep, None], flipped[keep]
    normal[flipped] *= -1
    away = np.einsum("ij,ij->i", normal, corners[:, 0])
    # Every plane is put in two bins, so that neighbors just across a border still meet.
    found = {}
    for shift in (0, 0.5):
        key = np.column_stack([np.round(normal * 500).astype(np.int64), np.floor(away / (SAME * 2) + shift).astype(np.int64)])
        _, group = np.unique(key, axis=0, return_inverse=True)
        group = group.ravel()
        order = np.argsort(group, kind="stable")
        for run in np.split(order, np.flatnonzero(np.diff(group[order])) + 1):
            if len(run) < 2 or (which[run] == which[run[0]]).all():
                continue
            look(run, corners, which, normal[run[0]], parts, found)
    out = [{"one": parts[a][0], "two": parts[b][0], "materials": [parts[a][1], parts[b][1]], "area": round(f["area"], 4),
            "normal": [round(float(q), 4) for q in f["normal"]], "points": f["points"]} for (a, b, _), f in found.items() if f["area"] >= LEAST]
    out.sort(key=lambda f: -f["area"])
    (folder / "planes.json").write_text(json.dumps(out))


def look(run, corners, which, normal, parts, found):
    """Paints each triangle on a grid in the plane, and notes who was there before."""
    side = np.cross(normal, [0, 1, 0] if abs(normal[1]) < 0.9 else [1, 0, 0])
    side /= np.linalg.norm(side)
    up = np.cross(side, normal)
    flat = np.stack([corners[run] @ side, corners[run] @ up], axis=-1)
    low, high = flat.min(axis=1), flat.max(axis=1)
    # Only triangles whose box meets that of another thing's.
    by = np.argsort(low[:, 0])
    near = np.zeros(len(run), bool)
    active = []
    for i in by:
        active = [j for j in active if high[j, 0] > low[i, 0]]
        for j in active:
            if which[run[i]] != which[run[j]] and low[i, 1] < high[j, 1] and low[j, 1] < high[i, 1]:
                near[i] = near[j] = True
        active.append(i)
        if len(active) > 3000:
            active = active[-3000:]
    owners = {}
    plane = (*np.round(normal * 100).astype(int), round(float(corners[run[0]][0] @ normal), 2))
    for i in np.flatnonzero(near):
        a, b, c = flat[i]
        first, last = np.floor(low[i] / CELL).astype(int), np.ceil(high[i] / CELL).astype(int)
        u, v = np.meshgrid(np.arange(first[0], last[0]), np.arange(first[1], last[1]), indexing="ij")
        at = np.stack([(u.ravel() + 0.5) * CELL, (v.ravel() + 0.5) * CELL], axis=-1)
        sides = [(q[0] - p[0]) * (at[:, 1] - p[1]) - (q[1] - p[1]) * (at[:, 0] - p[0]) for p, q in ((a, b), (b, c), (c, a))]
        inside = np.logical_and.reduce([s > 1e-9 for s in sides]) | np.logical_and.reduce([s < -1e-9 for s in sides])
        me = which[run[i]]
        for cell in map(tuple, np.column_stack([u.ravel(), v.ravel()])[inside]):
            other = owners.setdefault(cell, me)
            if other != me:
                f = found.setdefault((min(me, other), max(me, other), plane), {"cells": set(), "area": 0.0, "points": [], "normal": normal})
                if cell in f["cells"]:
                    continue
                f["cells"].add(cell)
                f["area"] = len(f["cells"]) * CELL * CELL
                if len(f["points"]) < 12 and len(f["cells"]) % 7 == 1 or len(f["cells"]) % 400 == 0 and len(f["points"]) < 40:
                    spot = normal * (corners[run[i]][0] @ normal) + side * (cell[0] + 0.5) * CELL + up * (cell[1] + 0.5) * CELL
                    f["points"].append([round(float(q), 3) for q in spot])


def plan(folder, floor):
    from PIL import Image, ImageDraw, ImageFont
    root = Path(__file__).resolve().parents[1]
    data = json.loads((root / f"data/floors/{floor}.json").read_text())
    font = ImageFont.load_default(13)
    large = ImageFont.load_default(20)
    for path in sorted(folder.glob("bare_?.jpg")):
        storey = int(path.stem[-1])
        x, z, tall = json.loads((folder / f"plan_{storey}.json").read_text())
        image = Image.open(path).convert("RGB")
        draw = ImageDraw.Draw(image)
        scale = image.height / tall
        put = lambda q: (image.width / 2 + (q[0] - x) * scale, image.height / 2 + (q[1] - z) * scale)

        def words(at, text, color, font):
            box = draw.textbbox(at, text, font=font, anchor="mm")
            draw.rectangle(box, fill=(0, 0, 0))
            draw.text(at, text, fill=color, font=font, anchor="mm")

        for wall in data["walls"]:
            if wall.get("storey", 0) != storey:
                continue
            (ax, az), (bx, bz) = wall["from"], wall["to"]
            draw.line([put((ax, az)), put((bx, bz))], fill=(255, 60, 60), width=2)
            length = ((bx - ax) ** 2 + (bz - az) ** 2) ** 0.5 or 1
            for o in wall.get("openings", []):
                ends = [put((ax + (bx - ax) * (o["at"] + s * o["width"] / 2) / length, az + (bz - az) * (o["at"] + s * o["width"] / 2) / length)) for s in (-1, 1)]
                draw.line(ends, fill={"door": (60, 255, 60), "gap": (255, 255, 60)}.get(o["kind"], (80, 160, 255)), width=5)
        for prop in data.get("props", []):
            if prop.get("storey", 0) == storey and isinstance(prop.get("at"), list) and len(prop["at"]) == 2 and not isinstance(prop["at"][0], list):
                words(put(prop["at"]), prop["id"], (255, 255, 255), font)
        for room in data["rooms"]:
            if room.get("storey", 0) == storey:
                a, b, c, d = room["rect"]
                words(put(((a + c) / 2, (b + d) / 2)), room["id"].upper(), (255, 210, 60), large)
        image.save(folder / f"plan_{storey}.jpg", quality=85)


def report(folder):
    order = ["doorway", "door", "through_wall", "inside", "hangs"]
    for f in sorted(json.loads((folder / "faults.json").read_text())["faults"], key=lambda f: order.index(f["what"])):
        print(json.dumps(f))
    seen = [f for f in json.loads((folder / "planes.json").read_text()) if f.get("seen") and f["materials"][0] != f["materials"][1]]
    print(f"{len(seen)} pairs of surfaces of different materials in one plane, where the player can see them:")
    for f in seen:
        print(f"{f['area']:8.3f} m2, {f['seen']} of {len(f['points'])} points seen  {f['one']}  +  {f['two']}  {f['materials'][0]} + {f['materials'][1]}  at {f['points'][0]}")


if __name__ == "__main__":
    folder = Path(sys.argv[2])
    if sys.argv[1] == "planes":
        planes(folder)
    elif sys.argv[1] == "plan":
        plan(folder, sys.argv[3])
    else:
        report(folder)
