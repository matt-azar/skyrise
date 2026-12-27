#!/usr/bin/env python3
"""Lays the fallen out over the field at Philippi, always the same way.

  tools/rome/field_fallen_places.py          Into data/julius_caesar/field_fallen.json, and the shade under them
  tools/rome/field_fallen_places.py --look   Also a plan, in out/fallen/plan.png

Run it after tools/rome/field_fallen.py, and after anything on the field moves: it reads the ways from field_ground.py
and what stands there from tools/floors/rome_field.py, and keeps both free.

A picture of the ground from above, `Field.top`, holds how high everything is. Each body and thing is let down on it.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial.transform import Rotation

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/floors"), str(ROOT / "tools/rome")]
import rome_field
from field_fallen import FIGURES, OUT, write
from field_ground import PATHS, STAIRS, WORN, away, ground

CELL = 0.04
WEST, NORTH, EAST, SOUTH = -8.0, -15.0, 20.0, 15.0
# How much room things on the field need round their middle, where it isn't 0.55.
ROOM = {"rome_field_table": 2.1, "rome_field_tent": 2.5, "rome_field_cart": 1.9, "rome_field_rock": 3.0, "rome_field_night": 1.5, "rome_field_lookout": 1.3, "rome_field_cassius": 1.1, "rome_field_perch": 1.5, "rome_field_boulders": 1.0, "rome_field_boulder": 0.85,
        "rome_field_shields": 1.15, "rome_field_wheel": 1.2, "rome_field_stone": 0.75, "rome_field_banner": 0.3, "rome_field_shield_pale": 0.62, "rome_field_shield_crimson": 0.62, "rome_field_spears": 0.65, "rome_field_horn_rest": 1.0, "rome_field_parley": 0.4,
        "rome_brazier": 0.55, "rome_lamp_stand": 0.35, "document": 0.4, "rome_field_ghost": 0.8}
LONG = ("rome_field_aqueduct", "rome_field_far", "rome_field_ground", "rome_field_stakes", "rome_field_tower", "rome_field_pier", "rome_field_gate")
# Where the fight was thickest: its middle, how wide, how thick.
FIGHTS = [(9.9, 7.6, 2.4, 1.0), (15.8, 9.0, 2.6, 0.75), (14.6, -3.6, 2.2, 0.8), (18.2, -4.0, 1.8, 0.5), (3.6, 13.0, 2.0, 0.45), (14.4, 14.2, 3.0, 0.4), (-3.6, 8.2, 1.6, 0.35), (13.4, -11.6, 2.0, 0.5), (5.2, 8.9, 1.6, 0.6)]
# Heaps: about where and which way, then who lies there from the bottom up: pose, x, z, yaw, side.
HEAPS = [
    ((10.0, 8.45, 20), [("spread", 0, 0, 0, 0), ("curled", 0.75, 0.3, 100, 1), ("draped", -0.1, -0.1, 82, 1), ("arched", 1.0, -0.55, 160, 0), ("shield", 0.2, 0.55, 40, 0)]),
    ((9.0, 7.2, 95), [("reach", 0, 0, 0, 1), ("draped", 0.05, -0.1, 75, 0), ("shield", -0.65, 0.35, 20, 1)]),
    ((16.9, 8.6, 150), [("twisted", 0, 0, 0, 1), ("arched", 0.1, 0.0, 105, 0), ("standard", 0.5, 0.2, 60, 1)]),
    ((15.1, -3.6, 240), [("knee", 0, 0, 0, 0), ("draped", 0.05, 0.05, 70, 1), ("curled", -0.8, 0.5, 30, 0), ("shield", 0.5, 0.6, 110, 0)]),
]
LONE = 46


def models(path):
    """Points and triangles of each mesh in a file of ours."""
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    about, blob = json.loads(data[20:20 + size]), data[28 + size:]
    def read(i):
        a, kind = about["accessors"][i], {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4"}
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(blob, kind[a["componentType"]], a["count"] * wide, about["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, wide)
    return {m["name"]: (read(m["primitives"][0]["attributes"]["POSITION"]).astype(float), read(m["primitives"][0]["indices"]).reshape(-1, 3)) for m in about["meshes"]}


def dots(points, faces):
    """The points of a mesh and enough between them that no cell of the plan is missed."""
    a, b, c = (points[faces[:, i]] for i in range(3))
    made = [points]
    for u, v in ((1 / 3, 1 / 3), (0.5, 0.5), (0.5, 0), (0, 0.5), (0.2, 0.2), (0.6, 0.2), (0.2, 0.6)):
        made.append(a * (1 - u - v) + b * u + c * v)
    return np.concatenate(made)


class Field:
    def __init__(self):
        self.x, self.z = np.arange(WEST, EAST, CELL) + CELL / 2, np.arange(NORTH, SOUTH, CELL) + CELL / 2
        self.land = np.array([[ground(x, z) for z in self.z[::3]] for x in self.x[::3]]).repeat(3, 0).repeat(3, 1)[:len(self.x), :len(self.z)]
        self.land = gaussian_filter(self.land, 2)
        self.top = self.land.copy()
        self.free = np.array([[clear(x, z) for z in self.z[::2]] for x in self.x[::2]]).repeat(2, 0).repeat(2, 1)[:len(self.x), :len(self.z)]
        self.taken = np.zeros(self.top.shape, bool)
        self.lie, self.heaps = [], []

    def cells(self, p):
        return np.clip(((p[:, 0] - WEST) / CELL).astype(int), 0, len(self.x) - 1), np.clip(((p[:, 2] - NORTH) / CELL).astype(int), 0, len(self.z) - 1)

    def drop(self, p, sink=0.03, soft=0.0025):
        """How high something has to be to lie on what is there."""
        i, j = self.cells(p)
        gap = self.top[i, j] - p[:, 1]
        return np.sort(gap)[-max(int(len(gap) * soft), 1)] - sink

    def lay(self, what, turn, at, side, dice, size=1.0, figure=False):
        p = turn.apply(DOTS[what] * size) + at
        i, j = self.cells(p)
        np.maximum.at(self.top, (i, j), p[:, 1])
        self.taken[i, j] = True
        q = turn.as_quat()
        self.lie.append({"what": what, "at": [round(float(v), 3) for v in at], "turn": [round(float(v), 4) for v in q], "size": round(size, 3), "side": side, "dice": round(dice, 2), **({"figure": True} if figure else {})})


def clear(x, z):
    """Whether nobody walks, stands or works here."""
    if not (WEST + 0.55 < x < EAST - 0.35 and z < SOUTH - 0.55 and z > (NORTH + 0.45 if x > 8 else 1.75)):
        return False
    west, north, east, south = STAIRS
    if west - 0.7 < x < 12.45 and north - 1.6 < z < 3.0:
        return False
    if any(math.hypot(x - a, z - b) < 1.7 for a, b in ((0, 1.3), (-8, 3.0), (-8, 11.5))):
        return False
    for half, _, path in PATHS:
        if any(away(x, z, a, b) < half + 0.02 for a, b in zip(path, path[1:])):
            return False
    if any(math.hypot((x - a) / b, (z - c) / d) < 1.0 for a, c, b, d in WORN):
        return False
    return all(math.hypot(x - a, z - b) > room for a, b, room in STANDING)


STANDING = [(*p["at"], ROOM.get(p["kind"], 0.55)) for p in rome_field.place()["props"] if not p["kind"].startswith(LONG)]
STANDING += [(8.72, -10.9 + d, 0.75) for d in np.arange(-4, 4.1, 0.5)] # The aqueduct
MODELS = models(OUT) if OUT.exists() else {}
DOTS = {name: dots(*mesh) for name, mesh in MODELS.items()}


def on_slope(field, what, yaw, x, z, size, flip=1):
    """Lays something along the ground there: how it is turned, and where its origin is."""
    p = Rotation.from_euler("y", yaw, degrees=True).apply(DOTS[what] * size)
    under = p[:, 1] < 0.09
    low = p[under]
    i, j = field.cells(low + [x, 0, z])
    a, b, _ = np.linalg.lstsq(np.stack([low[:, 0], low[:, 2], np.ones(len(low))], 1), field.land[i, j], rcond=None)[0]
    normal = np.array([-a, 1, -b]) / np.linalg.norm([-a, 1, -b])
    axis = np.cross([0, 1, 0], normal)
    lean = Rotation.from_rotvec(axis / max(np.linalg.norm(axis), 1e-9) * math.acos(min(normal[1], 1)))
    turn = lean * Rotation.from_euler("y", yaw, degrees=True)
    low = turn.apply(DOTS[what] * size)[under & (p[:, 1] < 0.05)] + [x, 0, z]
    i, j = field.cells(low)
    return turn, np.array([x, float(np.median(field.land[i, j] - low[:, 1])) + {"knee": 0.024, "standard": 0.045}.get(what, 0.006), z]) # A cloak spread on the ground shows above it.


def main():
    field, dice = Field(), np.random.default_rng(1623)
    draw = lambda: float(dice.uniform())
    for home, who in HEAPS:
        best = None # A little to one side, or turned, where it lies on nothing that has to be free.
        for tries in range(400):
            cx, cz, yaw = np.array(home) + dice.normal(0, 1, 3) * [0.45, 0.45, 40] * (tries > 0)
            spin = Rotation.from_euler("y", yaw, degrees=True)
            on = np.zeros(field.top.shape, bool)
            for what, x, z, turn, _ in who:
                on[field.cells((spin * Rotation.from_euler("y", turn, degrees=True)).apply(DOTS[what]) + spin.apply([x, 0, z]) + [cx, 0, cz])] = True
            over = (on & (~field.free | field.taken)).sum() * CELL ** 2 + 0.002 * math.hypot(cx - home[0], cz - home[1])
            if best is None or over < best[0]:
                best = over, float(cx), float(cz), float(yaw)
        _, cx, cz, yaw = best
        spin, before = Rotation.from_euler("y", yaw, degrees=True), field.taken.copy()
        for n, (what, x, z, turn, side) in enumerate(who):
            at = spin.apply([x, 0, z]) + [cx, 0, cz]
            if n == 0 or (what in FIGURES and what not in ("draped", "arched")):
                turned, place = on_slope(field, what, yaw + turn, at[0], at[2], 1.0)
            else:
                best = None
                for lean in (0, 8, 16, 24) if what == "shield" else (0, 4, 8, -4) if what == "standard" else (0, 6, -6, 12):
                    for roll in (0, 10, -10, 20, -20) if what == "shield" else (0, 5, -5):
                        turned = Rotation.from_euler("yxz", (yaw + turn, lean, roll), degrees=True)
                        p = turned.apply(DOTS[what]) + [at[0], 0, at[2]]
                        y = field.drop(p, *((0.05, 0.09) if what in FIGURES else (0.01, 0.0025))) # A body sinks into those under it a little.
                        deep = field.land[field.cells(p)] - p[:, 1]
                        y = max(y, np.sort(deep)[-max(len(deep) // 100, 1)] - 0.015) # But not into the ground.
                        gap = (p[:, 1] + y - field.top[field.cells(p)]).clip(0).mean()
                        if best is None or gap < best[0]:
                            best = gap, turned, y
                turned, place = best[1], np.array([at[0], best[2], at[2]])
            field.lay(what, turned, place, side, draw(), figure=what in FIGURES)
            if "--look" in sys.argv:
                print(f"  {what} lies {place[1] - ground(place[0], place[2]):.2f} m up")
        cells = field.taken & ~field.free & ~before
        if cells.sum() * CELL ** 2 > 0.02:
            print(f"the heap at {cx:.1f}, {cz:.1f} covers {cells.sum() * CELL ** 2:.2f} square meters that should be free")
        field.heaps.append([round(cx, 2), round(float(ground(cx, cz)), 3), round(cz, 2), 0.42])
    names = [n for n in FIGURES if n not in ("draped", "arched")]
    recent, done, spots = [], 0, []
    for tries in range(150000):
        if done == LONE:
            break
        x, z = dice.uniform(WEST + 1, EAST - 0.8), dice.uniform(NORTH + 1, SOUTH - 1)
        thick = max(a * math.exp(-((x - fx) ** 2 + (z - fz) ** 2) / 2 / w ** 2) for fx, fz, w, a in FIGHTS)
        if dice.uniform() > thick + 0.14:
            continue
        what = names[int(dice.integers(len(names)))]
        if what in recent[-3:] or what == "slumped" and recent.count(what) > 3:
            continue
        yaw, size = dice.uniform(0, 360), dice.uniform(0.95, 1.05)
        p = Rotation.from_euler("y", yaw, degrees=True).apply(DOTS[what] * size) + [x, 0, z]
        i, j = field.cells(p)
        if not field.free[i, j].all() or field.taken[i, j].mean() > 0.03:
            continue
        turn, at = on_slope(field, what, yaw, x, z, size)
        side = int(dice.uniform() < 0.5)
        field.lay(what, turn, at, side, draw(), size, True)
        recent.append(what)
        spots.append((x, z, side, what))
        done += 1
    # What each had in hand
    def scatter(what, x, z, side, near, far, tries=40):
        for _ in range(tries):
            a, d = dice.uniform(0, math.tau), dice.uniform(near, far)
            px, pz, yaw = x + math.cos(a) * d, z + math.sin(a) * d, dice.uniform(0, 360)
            turn = Rotation.from_euler("y", yaw, degrees=True)
            if what in ("javelin", "bent"): # Down in the grass
                turn = turn * Rotation.from_euler("xy", (90, dice.uniform(0, 360)), degrees=True)
            p = turn.apply(DOTS[what]) + [px, 0, pz]
            cells = field.cells(p)
            if not field.free[cells].all():
                continue
            if what == "shield": # It may lean on somebody.
                if field.taken[cells].mean() > 0.35:
                    continue
                best = min(((y, t) for t in [turn * Rotation.from_euler("xz", (a_, b_), degrees=True) for a_ in (-20, -10, 0, 10, 20) for b_ in (-24, -12, 0, 12, 24)] for y in [field.drop(t.apply(DOTS[what]) + [px, 0, pz], 0.012)]), key=lambda v: v[0])
                field.lay(what, best[1], np.array([px, best[0], pz]), side, draw())
                return
            if field.taken[cells].any():
                continue
            if what in ("javelin", "bent"):
                field.lay(what, turn, np.array([px, field.drop(p, 0.006), pz]), side, draw())
            else:
                turn, at = on_slope(field, what, yaw, px, pz, 1.0)
                field.lay(what, turn, at, side, draw())
            return
    for x, z, side, what in spots:
        if draw() < 0.5:
            scatter("shield", x, z, side, 0.4, 1.1)
        if draw() < 0.45:
            scatter("sword", x, z, side, 0.5, 1.2)
        if draw() < 0.4:
            scatter("bent" if draw() < 0.5 else "javelin", x, z, side, 0.5, 1.4)
        if what in ("knee", "twisted") or draw() < 0.1:
            scatter("helmet", x, z, side, 0.7, 1.2)
    for x, z, side in ((9.0, 9.8, 1), (17.6, -3.0, 0), (4.6, 13.2, 1), (12.6, 9.6, 0)):
        scatter("standard", x, z, side, 0.0, 1.2, 300)
    # Javelins that stand where they fell, and arrows
    stood = 0
    while stood < 62:
        fx, fz, w, a = FIGHTS[int(dice.integers(len(FIGHTS)))]
        x, z = dice.normal(fx, w), dice.normal(fz, w)
        what = "javelin" if stood < 16 else "arrow"
        if not (WEST < x < EAST and NORTH < z < SOUTH):
            continue
        cell = field.cells(np.array([[x, 0, z]]))
        near = field.cells(np.array([[x + dx, 0, z + dz] for dx in (-0.12, 0, 0.12) for dz in (-0.12, 0, 0.12)]))
        if not field.free[near].all() or field.taken[cell].any():
            continue
        turn = Rotation.from_euler("yx", (dice.normal(200, 35) if what == "arrow" else dice.uniform(0, 360), dice.uniform(14, 38) if what == "arrow" else dice.uniform(8, 32)), degrees=True)
        if what == "javelin": # Its point is in the ground.
            turn = turn * Rotation.from_euler("x", 180, degrees=True)
            at = np.array([x, field.land[cell][0] - 0.08, z]) - turn.apply([0, 1.9, 0])
            if not field.free[field.cells(np.array([at]))].all(): # Nor does it lean over a way.
                continue
        else:
            at = np.array([x, field.land[cell][0], z])
        q = turn.as_quat()
        field.lie.append({"what": what, "at": [round(float(v), 3) for v in at], "turn": [round(float(v), 4) for v in q], "size": 1.0, "side": 0, "dice": round(draw(), 2)})
        stood += 1
    figures = sum(1 for one in field.lie if one.get("figure"))
    path = ROOT / "data/julius_caesar/field_fallen.json"
    path.write_text('{\n\t"lie": [\n' + ",\n".join("\t\t" + json.dumps(one) for one in field.lie) + '\n\t],\n\t"heaps": ' + json.dumps(field.heaps) + "\n}\n")
    print(f"{figures} figures and {len(field.lie) - figures} things")
    shade(field)
    if "--look" in sys.argv:
        from PIL import Image
        high = np.clip((field.top - field.land) / 0.5, 0, 1)
        image = np.stack([np.where(field.free, 0.25, 0.5) + high * 0.5, np.where(field.free, 0.4, 0.3) + high * 0.5, 0.2 + high * 0.5], 2)
        Image.fromarray((np.clip(image, 0, 1).transpose(1, 0, 2) * 255).astype("u1")).save(ROOT / "out/fallen/plan.png")


def shade(field, step=4):
    """A dark sheet a little above the ground, for where they lie and close beside that."""
    dark = np.clip(gaussian_filter(field.taken.astype(float), 1.6) * 0.62 + gaussian_filter(field.taken.astype(float), 5) * 0.4, 0, 0.82)
    n, m = len(field.x) // step, len(field.z) // step
    value = dark[:n * step, :m * step].reshape(n, step, m, step).mean((1, 3))
    value[value < 0.025] = 0
    need = value > 0
    cells = need[:-1, :-1] | need[1:, :-1] | need[:-1, 1:] | need[1:, 1:]
    ids = np.arange(n * m).reshape(n, m)
    a, b, c, d = ids[:-1, :-1][cells], ids[1:, :-1][cells], ids[1:, 1:][cells], ids[:-1, 1:][cells]
    faces = np.concatenate([np.stack([a, c, b], 1), np.stack([a, d, c], 1)])
    x, z = np.meshgrid(field.x[:n * step].reshape(n, step).mean(1), field.z[:m * step].reshape(m, step).mean(1), indexing="ij")
    y = np.array([ground(*at) for at in zip(x.ravel(), z.ravel())]) + 0.009
    used, faces = np.unique(faces, return_inverse=True)
    points = np.stack([x.ravel(), y, z.ravel()], 1)[used]
    color = np.zeros((len(used), 4))
    color[:, 3] = value.ravel()[used]
    faces = faces.reshape(-1, 3)
    write(OUT.with_name("rome_field_shade.glb"), {"shade": (points, np.tile([0.0, 1.0, 0.0], (len(used), 1)), np.zeros((len(used), 2)), color, faces)})
    print(f"shade: {len(faces)} triangles")


if __name__ == "__main__":
    main()
