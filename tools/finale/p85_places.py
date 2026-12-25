#!/usr/bin/env python3
"""Where everything on 85 stands, in `s` (along the way) and `out` (from the cliff). See land/p85.py.

  tools/finale/p85_places.py      writes data/finale/p85.json and out/p85/*.bin (grass, flowers, herbs on the rock)

After it, run p85_sun.py and pack with p85_pack.gd.
"""
import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]


def _t(kind, s, out, turn, size=1.0):
    r, high = {"apple": (2.7, 3.4), "orange": (2.0, 2.9), "pomegranate": (2.2, 2.9), "fig": (3.0, 3.0), "old": (2.6, 3.9)}[kind]
    return {"kind": kind, "s": s, "out": out, "turn": turn, "size": size, "r": r * size, "high": high * size}


# kind, place, turn and size.
TREES = [
    _t("apple", -23.5, 17.5, 20, 1.05), _t("fig", -18.0, 20.8, 140, 0.95), _t("orange", -13.0, 18.2, 60, 1.05), _t("pomegranate", -9.0, 21.3, 200, 1.0),
    _t("orange", -23.5, 4.2, 250, 1.0), _t("pomegranate", -15.5, 4.4, 90, 0.95), _t("fig", 4.6, 4.2, 310, 0.85),
    _t("apple", 8.8, 20.4, 170, 1.0), _t("pomegranate", 14.8, 18.0, 30, 1.0), _t("orange", 19.2, 21.6, 110, 1.05),
    _t("old", 25.6, 13.6, 145, 1.0), _t("orange", 27.4, 7.6, 10, 0.9), _t("apple", 28.6, 19.4, 280, 1.0),
]
# Round Dante's tree: who, the angle from the way on toward the sea, how far, a turn away from the tree, size.
BEGGING = [
    ("p85_stretch", 121, 4.05, 0, 1.0), ("p85_child", 96, 4.45, 8, 1.0), ("p85_kneels", 143, 4.35, -6, 1.0), ("p85_one_knee", 219, 4.25, 5, 1.0), ("p85_points", 240, 4.75, -10, 1.0),
    ("p85_leans", 262, 3.98, 0, 1.0), ("p85_stretch", 246, 4.05, 14, 0.96), ("p85_kneels", 66, 4.15, 10, 0.97), ("p85_child", 284, 4.5, -10, 1.03), ("p85_one_knee", 80, 5.1, -12, 1.02), ("p85_leans", 40, 3.98, 0, 1.0), ("p85_points", 52, 5.0, 12, 1.02),
]
FORESE = (-9.9, 9.0) # He stands before the tree and faces whoever comes.
CANTOS = [(22, -25.8, 6.6, 150), (23, -12.4, 7.0, 172), (24, 7.4, 13.8, 190)] # Turned from the way on.
BASINS = [(-19.0, 11.8), (3.4, 15.4)]
DIAL = (19.6, 13.6)
BENCH = (3.2, 20.4)
BOUGHS = [(180, 0.0), (-58, 2.1)] # The boughs that bend down: their angle round the tree.
FALLEN = (-15.9, 15.2) # The windfall that a bird takes.


def height(x, z):
    import p85 as land
    s, out = land.back(np.atleast_1d(x), np.atleast_1d(z))
    return land.ground(s, out)


def stand(s, out, turn=0.0, low=0.0):
    """x, y, z and degrees, `turn` counted from the way on toward the cliff."""
    import p85 as land
    x, z = land.on(s, out)
    return [round(float(x), 3), round(float(height(x, z)[0]) - low, 3), round(float(z), 3), round(float(land.yaw_at(s, turn)) % 360, 1)]


def main():
    import p85 as land
    from p85_trees import RAW, frame, rows, save, unit
    dice = np.random.default_rng(850)
    tx, tz = land.on(*land.TREE)
    made = {"sun": [round(float(v), 5) for v in land.SUN], "tree": [round(float(tx), 3), 0, round(float(tz), 3)], "pool_r": land.POOL_R}
    rx, rz = land.on(*land.RING)
    made["ring"] = [round(float(rx), 3), 0, round(float(rz), 3)]
    (lx, lz), yaw = land.ledge()
    gx, gz = land.on(*land.GATE_ON)
    made["ledge"], made["gate_on"] = [round(float(lx), 3), land.LEDGE_Y, round(float(lz), 3)], [round(float(gx), 3), land.LEDGE_Y, round(float(gz), 3), round(yaw, 2)]
    bx, bz = land.on(*land.GATE_BACK)
    made["gate_back"] = [round(float(bx), 3), 0, round(float(bz), 3), round(float(land.yaw_at(land.GATE_BACK[0])) % 360, 2)]
    mx, mz = land.on(land.TREE[0], land.LIP[0])
    made["mouth"] = [round(float(mx), 3), land.LIP[1], round(float(mz), 3)]
    from p85_things import ring_gap
    made["ring_gap"] = round(float(ring_gap()), 4)
    made["trees"] = [[t["kind"], *stand(t["s"], t["out"], t["turn"], 0.03), t["size"]] for t in TREES]
    figures = []
    for who, a, far, turn, size in BEGGING:
        b = np.radians(a)
        x, z = land.on(land.TREE[0] + np.cos(b) * far, land.TREE[1] + np.sin(b) * far)
        figures.append([who, round(float(x), 3), round(float(height(x, z)[0]) - 0.01, 3), round(float(z), 3), round(float(np.degrees(np.arctan2(tx - x, tz - z)) + turn) % 360, 1), size])
    made["begging"] = figures
    made["forese"] = stand(*FORESE, 188)
    # The crowd that goes round under the cliff, in twos and threes.
    crowd, s = [], -27.5
    while s < 12.0:
        for _ in range(dice.integers(1, 4)):
            a, o = s + dice.uniform(-0.6, 0.6), dice.uniform(1.75, 3.0)
            if all(np.hypot(a - t["s"], o - t["out"]) > 0.75 for t in TREES) and all(np.hypot(a - c[1], o - c[2]) > 0.62 for c in crowd) and np.hypot(a - land.RING[0], o - land.RING[1]) > 4.2:
                crowd.append((["p85_walk_a", "p85_walk_b", "p85_walk_c"][dice.integers(0, 3)], a, o))
            s += 0.45
        s += dice.uniform(0.5, 1.9)
    made["crowd"] = [[who, *stand(a, o, dice.uniform(-14, 8), 0.02), round(float(dice.uniform(0.94, 1.05)), 3)] for who, a, o in crowd]
    made["crowd"] += [["p85_sits", *stand(a, o, t, 0.02), 1.0] for a, o, t in ((-19.4, 1.9, -80), (-6.2, 3.2, -62), (1.0, 3.0, -100), (28.2, 5.9, 200))]
    made["cantos"] = [[n, *stand(a, o, t, 0.03)] for n, a, o, t in CANTOS]
    made["basins"] = [stand(a, o, 0, 0.03) for a, o in BASINS]
    made["dial"], made["bench"] = stand(*DIAL, 0, 0.02), stand(*BENCH, -90, 0.02)
    x, _, z, _ = made["dial"]
    made["dial"][3] = 0.0 # Its hand points south.
    made["boughs"] = [[a, y] for a, y in BOUGHS]
    made["fallen"] = stand(*FALLEN)
    solid = [(t["s"], t["out"], 0.45) for t in TREES] + [(a, o, 0.55) for a, o in BASINS] + [(*DIAL, 0.4), (*BENCH, 0.9), (*land.TREE, land.POOL_R + 0.85), (*land.RING, land.RING_R + 0.38)] + [(a, o, 0.55) for _, a, o, _ in CANTOS]

    def sample(count, near=0.5, seed=1):
        d = np.random.default_rng(seed)
        a, o = d.uniform(-28.5, 29.5, count), d.uniform(1.4, 23.2, count)
        x, z = land.on(a, o)
        y = land.ground(a, o)
        v = np.stack([x, y, z], 1)
        keep = d.random(count) < 1 - land.paint(v, np.broadcast_to([0.0, 1, 0], v.shape)) - near + 0.5
        for bs, bo, r in solid:
            keep &= np.hypot(a - bs, o - bo) > r
        bx_, bz_ = land.on(*land.GATE_BACK)
        keep &= np.hypot(x - bx_, z - bz_) > 1.7
        return v[keep], a[keep], o[keep], d

    def tufts(name, count, low, high, seed, clump, tone=lambda a, o, d: d.random(len(a)), near=0.5):
        v, a, o, d = sample(count, near, seed)
        some = land.flat_noise(a, o, clump, seed + 40, 2)
        keep = d.random(len(v)) < np.clip(0.55 + some * 1.4, 0.05, 1)
        v, a, o = v[keep], a[keep], o[keep]
        t = d.uniform(0, 6.3, len(v))
        lean = d.normal(0, 0.12, (len(v), 2))
        y = unit(np.stack([lean[:, 0], np.ones(len(v)), lean[:, 1]], 1))
        turned = frame(y, np.stack([np.sin(t), np.zeros(len(v)), np.cos(t)], 1))
        size = d.uniform(low, high, len(v)) * (0.75 + 0.5 * np.clip(land.from_way(a, o) / 3, 0, 1))
        save(name, places=rows(v - [0, 0.02, 0], turned, size, np.stack([d.random(len(v)), tone(a, o, d), d.random(len(v)), d.random(len(v))], 1)))
        print(name, len(v))

    tufts("grass", 26000, 0.75, 1.5, 11, 5.0)
    tufts("flower", 9000, 0.7, 1.25, 12, 2.2, lambda a, o, d: np.clip(np.round(land.flat_noise(a, o, 4.5, 77, 1) * 2.2 + 1.5 + d.normal(0, 0.45, len(a))), 0, 3), near=0.75)
    # Herbs on the ledges of the cliff, and ivy that hangs from them.
    import trimesh
    scene = trimesh.load(land.ROOT / "art/models/finale_rock/p85_cliff.glb")
    faces = np.concatenate([g.triangles for n, g in scene.geometry.items() if "solid" not in n])
    middle = faces.mean(1)
    cross = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
    area = np.linalg.norm(cross, axis=1) / 2
    n = cross / np.maximum(area[:, None] * 2, 1e-9)
    s, out = land.back(middle[:, 0], middle[:, 2])
    level = (n[:, 1] > 0.55) & (middle[:, 1] > 1.6) & (middle[:, 1] < 24) & (np.abs(s) < 36) & (np.hypot(middle[:, 0] - lx, middle[:, 2] - lz) > land.LEDGE_R - 0.5) & (out < 24)
    chance = area * level * np.clip(0.4 + 1.5 * noise_(middle, 5.0), 0, 1)
    pick = dice.choice(len(middle), 950, p=chance / chance.sum())
    at, way, face, cell, size = [], [], [], [], []
    for i in pick:
        outward = unit(np.array([n[i, 0], 0, n[i, 2]]) + unit(np.array([-(land.MIDDLE_X - middle[i, 0]) * 1.0, 0, middle[i, 2]])) * 0.7)
        ivy = dice.random() < 0.5
        for k in range(dice.integers(3, 8)):
            q = middle[i] + dice.normal(0, 0.22, 3) * [1, 0.15, 1] - [0, 0.05, 0]
            w = unit(outward * 0.7 + dice.normal(0, 0.45, 3) + [0, -0.9 if ivy else 0.8, 0])
            for m in range(dice.integers(3, 8) if ivy else 1):
                at.append(q)
                way.append(w)
                face.append(unit(outward + dice.normal(0, 0.3, 3) + [0, 0.4, 0]))
                cell.append(dice.choice([4, 5, 6]) if ivy else dice.choice([8, 9, 10, 0]))
                size.append(dice.uniform(0.34, 0.62))
                q = q + w * 0.27 + outward * 0.02
                w = unit(w + [0, -0.35, 0])
    herbs = rows(np.array(at), frame(np.array(way), np.array(face)), np.array(size), np.stack([np.array(cell, float), dice.uniform(0.6, 1, len(at)), dice.random(len(at)), np.zeros(len(at))], 1))
    save("herbs", leaves=herbs[dice.permutation(len(herbs))])
    print("herbs", len(herbs), "crowd", len(made["crowd"]))
    forest(land, rows, save, frame, dice)
    (land.ROOT / "data/finale/p85.json").write_text(json.dumps(made) + "\n")


def forest(land, rows, save, frame, dice):
    """Pines and cypresses on the terraces of the mountain, seen only from afar."""
    import trimesh
    scene = trimesh.load(land.ROOT / "art/models/finale_rock/p85_far.glb")
    faces = np.concatenate([g.triangles for n, g in scene.geometry.items() if "solid" not in n])
    middle = faces.mean(1)
    cross = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
    area = np.linalg.norm(cross, axis=1) / 2
    n = cross / np.maximum(area[:, None] * 2, 1e-9)
    s, _ = land.back(middle[:, 0], middle[:, 2])
    fits = (n[:, 1] > 0.62) & (middle[:, 1] > -50) & ~((np.abs(s) < 39) & (np.abs(middle[:, 1]) < 24)) & (middle[:, 0] < 75)
    chance = area * fits * np.clip(0.35 + 2.0 * noise_(middle, 22.0), 0.02, 1)
    for kind, count, low, high in (("pine", 1150, 3.6, 7.5), ("cypress", 700, 5.0, 10.0)):
        some = chance * ((np.abs(s) > 60) | (np.abs(middle[:, 1]) > 24) | (kind == "cypress")) # Pines are too plain to be seen near.
        pick = dice.choice(len(middle), count, p=some / some.sum())
        w = dice.dirichlet([1, 1, 1], count)
        at = (faces[pick] * w[..., None]).sum(1)
        t = dice.uniform(0, 6.3, count)
        turned = frame(np.broadcast_to([0.0, 1, 0], (count, 3)), np.stack([np.sin(t), np.zeros(count), np.cos(t)], 1))
        save(kind, places=rows(at - [0, 0.3, 0], turned, dice.uniform(low, high, count), np.stack([dice.random(count), np.ones(count), dice.random(count), np.zeros(count)], 1)))
        print(kind, count)


def noise_(p, wide):
    from rock import noise
    return noise(p, wide, 5, 2)


if __name__ == "__main__":
    main()
