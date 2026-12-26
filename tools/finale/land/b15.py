#!/usr/bin/env python3
"""B15, heresy: the cemetery inside the walls of Dis. See docs/divine_comedy.md.

  land/b15.py            The land, where every tomb stands (data/finale/b15.json) and the map of the fires' light
  land/b15.py --layout   Only the tombs and the map
  land/b15.py ground|walls|vault|below    Only that model

The light of hundreds of fires can't be two lamps. art/textures/finale_b15/glow.png is a map of it, seen from
above: red is how much of it reaches the ground, green and blue where from. game/props/finale/inferno/b15_fire.gdshaderinc
reads it, and takes its wider levels for what is higher up.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

KEYS = [Key((0, 9, -6), 75, 0.3), Key((0, -5.6, -30.5), 24, 0.25)]
# These are also in b15_burial.gd.
TOMB = (1.0, -13.0)          # The dark one. Its head is to the south.
HEAD, FOOT = 1.65, -1.65     # Inside, from its middle.
HALF = 0.62                  # Inside, across.
BED = 0.1
STAIR_DEEP, STAIR_RUN = 7.2, 9.47
GATE_ON = (1.0, -34.0)
FLOOR = BED - STAIR_DEEP
GATE_BACK = (0.0, 36.4)
LEDGE = 2.2
MIDDLE, WIDE, LONG = -6.0, 35.0, 44.0 # The city's wall is an ellipse round this.
TOWER = (-17.5, 11.5)        # Of the Furies.
TOWER_HIGH = 12.5
FARINATA = (7.4, 6.2, -62)
ANASTASIUS = (-5.0, -7.2, 18)
PUSHED = (-3.6, 16.2, 12)
PATH = [(0, 38), (0, 27), (1.6, 21), (0.6, 14), (3.4, 6.5), (2.6, 0.5), (-1.2, -4.0), (1.0, -10.2)]
SIDE = [(3.4, 6.5), (5.9, 5.0)]
POOL = 6.4
MAP, SPAN = 768, 96.0        # Dots and meters of the light's map, round (0, MIDDLE).


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def wall_far(x, z):
    """How far inside the city's wall, roughly in meters."""
    q = np.hypot(x / WIDE, (z - MIDDLE) / LONG)
    g = np.hypot(x / WIDE ** 2, (z - MIDDLE) / LONG ** 2)
    return q * (1 - q) / np.maximum(g, 1e-6)


def to_path(x, z, path=PATH):
    best = np.full(np.shape(x), 1e9)
    for (ax, az), (bx, bz) in zip(path[:-1], path[1:]):
        t = np.clip(((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * (bx - ax), z - az - t * (bz - az)))
    return best


def flat(x, z):
    return np.column_stack([np.ravel(x), np.zeros(np.size(x)), np.ravel(z)])


def ground(x, z):
    """How high the ground is: heaved up and sunken, but level along the way and round the dark tomb."""
    q = flat(x, z)
    heave = 0.75 * noise(q, 11.0, 5, 2) + 0.32 * noise(q, 3.7, 6, 3)
    near = np.minimum(to_path(x, z), to_path(x, z, SIDE))
    calm = np.minimum(smooth(near, 0.9, 4.0), smooth(np.hypot(x - TOMB[0], z - TOMB[1]), 3.6, 9.0))
    heave = heave * (0.12 + 0.88 * calm) - 0.12 * (1 - smooth(near, 0.7, 1.5)) * calm
    heave = heave + 0.9 * smooth(6 - wall_far(x, z), 0, 6) # It drifts up against the walls.
    ramp = LEDGE * np.clip((z - 26.4) / 5.4, 0, 1)
    way = smooth(4.2 - np.abs(x), 0, 1.6) * (z > 24)
    return heave * (1 - way) + np.maximum(ramp, heave * 0.3) * way


# The tombs ------------------------------------------------------------------------------------

def tombs():
    """x, z, yaw (0 has its foot to the north), leans, size, design, lid, how the lid lies, fire, heat, who."""
    dice = np.random.default_rng(15)
    made = []

    def put(x, z, yaw, size=1.0, design=0, lid=0, lies="open", fire=1.0, heat=0.5, who="", lean=(0.0, 0.0), open_=62.0, sunk=0.12):
        made.append(dict(x=x, z=z, yaw=yaw, size=size, design=design, lid=lid, lies=lies, fire=fire, heat=heat, who=who, lean=lean, open=open_, sunk=sunk))

    put(*FARINATA, size=1.3, design=0, lid=1, lies="fallen", fire=0.8, heat=0.75, sunk=0.1)
    put(*ANASTASIUS, size=1.4, design=3, lid=6, lies="against", fire=1.0, heat=0.5, sunk=0.1, lean=(0, 0))
    put(*PUSHED, size=1.05, design=1, lid=7, lies="none", fire=1.0, heat=0.7, sunk=0.1)
    # Those near the way are set by hand.
    put(-4.9, 22.6, 24, 1.15, 0, 0, "open", 1.0, 0.7, "", (3, -4), 58)
    put(5.0, 23.4, -20, 1.2, 1, 2, "open", 1.0, 0.6, "b15_reaching", (-4, 5), 66)
    put(5.4, 18.4, 8, 1.1, 2, 1, "askew", 0.9, 0.6, "", (5, 3))
    put(-6.6, 18.6, 40, 1.1, 2, 3, "open", 1.1, 0.8, "b15_hauling", (-3, 6), 70)
    put(4.7, 12.6, -28, 1.15, 0, 0, "against", 1.0, 0.7, "b15_despair", (2, -5))
    put(-3.4, 11.0, -12, 1.2, 4, 4, "fallen", 1.2, 1.0, "b15_hanging", (7, 6), 60, 0.25)
    put(-2.6, 5.2, 30, 1.1, 0, 1, "open", 1.0, 0.6, "b15_praying", (-2, -5), 64)
    put(-6.8, 6.6, 6, 1.1, 1, 0, "against", 1.0, 0.7, "", (4, 4))
    put(6.4, 0.6, 24, 1.15, 2, 3, "open", 1.0, 0.7, "b15_hanging", (3, -4), 60)
    put(-6.6, 0.6, -24, 1.15, 1, 2, "open", 1.0, 0.5, "b15_despair", (-4, 3), 68)
    # Round the pool of dark. Their lids all lean toward it.
    for i, degrees in enumerate((14, 47, 82, 118, 152, 208, 243, 279, 331)):
        a = np.radians(degrees)
        x, z = TOMB[0] + np.sin(a) * (POOL + 0.7 * (i % 2)), TOMB[1] - np.cos(a) * (POOL + 0.7 * (i % 2))
        if np.hypot(x - ANASTASIUS[0], z - ANASTASIUS[1]) < 3.9 or to_path(x, z) < 1.7:
            continue
        put(x, z, -degrees, 1.05 + 0.1 * (i % 3), [0, 2, 1, 3, 0, 1, 2, 0, 3][i], [0, 1, 3, 0, 1, 2, 0, 1, 3][i], "toward", 0.42, 0.25, "", (5 + 2 * (i % 3), dice.uniform(-3, 3)), 56 + 4 * (i % 4), 0.2)
    # The rest stand in rows that the ground has thrown out of line.
    kinds = ["b15_reaching", "b15_hauling", "b15_despair", "b15_hanging", "b15_praying", "b15_rising"]
    spots = [(x, z) for z in np.arange(-48, 36, 3.45) for x in np.arange(-34, 35, 2.55)]
    dice.shuffle(spots)
    for x, z in spots:
        x, z = x + dice.uniform(-0.75, 0.75), z + dice.uniform(-0.7, 0.7)
        size = dice.choice([0.85, 0.95, 1.0, 1.1, 1.25, 1.5], p=[.1, .2, .3, .22, .13, .05])
        if wall_far(x, z) < 3.4 or np.hypot(x - TOWER[0], z - TOWER[1]) < 6.0 or np.hypot(x - TOMB[0], z - TOMB[1]) < POOL + 2.7 or (abs(x) < 5.0 and z > 25.5):
            continue
        if min(to_path(x, z), to_path(x, z, SIDE)) < 2.5 * max(size, 1) or any(np.hypot(x - t["x"], z - t["z"]) < 1.3 * (size + t["size"]) for t in made):
            continue
        lies = dice.choice(["open", "against", "askew", "fallen", "end"], p=[.46, .2, .14, .1, .1])
        design = int(dice.choice([0, 1, 2, 3, 4], p=[.26, .24, .2, .18, .12]))
        lid = 4 if design == 4 and dice.uniform() < 0.5 else int(dice.choice([0, 1, 2, 3], p=[.34, .28, .14, .24]))
        fire = float(np.clip(dice.normal(0.95, 0.25), 0.4, 1.5))
        put(x, z, dice.normal(0, 16) + 25 * np.sin(z * 0.13) + (180 if dice.uniform() < 0.5 else 0), size, design, lid, lies, fire, float(np.clip(dice.normal(0.55, 0.25), 0.1, 1)),
            str(dice.choice(kinds)) if lies in ("open", "against", "fallen") and dice.uniform() < 0.36 else "", tuple(dice.normal(0, 5.0, 2)), dice.uniform(48, 80), dice.uniform(0.05, 0.4))
    for t in made:
        t["y"] = float(ground(np.array([t["x"]]), np.array([t["z"]]))[0]) - t["sunk"]
    return made


def cracks():
    """Where fire comes out of the ground between the tombs: x, z, yaw, size."""
    dice = np.random.default_rng(9)
    all_, stand = [], np.array([(t["x"], t["z"], t["size"]) for t in tombs()])
    for x, z in ((-2.9, 19.0), (4.0, 15.6), (-1.6, 8.4), (6.2, 9.6), (5.4, -3.6)):
        all_.append((x, z, 40 + x * 30, 0.8))
    while len(all_) < 64:
        x, z = dice.uniform(-33, 33), dice.uniform(-47, 30)
        if wall_far(x, z) < 2.5 or np.hypot(x - TOWER[0], z - TOWER[1]) < 5.2 or np.hypot(x - TOMB[0], z - TOMB[1]) < POOL + 3 or to_path(x, z) < 2.0 or to_path(x, z, SIDE) < 1.6 or (abs(x) < 5 and z > 25):
            continue
        if (np.hypot(stand[:, 0] - x, stand[:, 1] - z) < 1.1 * stand[:, 2] + 0.6).any() or any(np.hypot(x - a[0], z - a[1]) < 3 for a in all_):
            continue
        all_.append((x, z, dice.uniform(0, 180), dice.uniform(0.5, 1.15)))
    return all_


def glow_map(all_, fires):
    """The light of the fires over the plan, with the tombs in its way."""
    from PIL import Image
    n, step = MAP, SPAN / MAP
    axis = (np.arange(n) + 0.5) * step - SPAN / 2
    gx, gz = np.meshgrid(axis, axis + MIDDLE)
    high = np.zeros((n, n))
    for t in all_:
        a = np.radians(t["yaw"])
        u, v = (gx - t["x"]) * np.cos(a) - (gz - t["z"]) * np.sin(a), (gx - t["x"]) * np.sin(a) + (gz - t["z"]) * np.cos(a)
        inside = (np.abs(u) < 0.58 * t["size"]) & (np.abs(v) < 1.2 * t["size"])
        high[inside] = np.maximum(high[inside], 0.9 * t["size"] - t["sunk"])
    amount, wx, wz = np.zeros((n, n)), np.zeros((n, n)), np.zeros((n, n))
    lamps = [(t["x"], t["z"], 1.25 * t["size"], t["fire"] * t["size"] ** 1.5, 0.62 * t["size"]) for t in all_ if t["fire"] > 0] + [(x, z, 0.6 * s, 0.38 * s, 0.25) for x, z, _, s in fires]
    for x, z, up, strong, wide in lamps:
        reach = 11.0
        i0, i1 = np.searchsorted(axis + MIDDLE, [z - reach, z + reach])
        j0, j1 = np.searchsorted(axis, [x - reach, x + reach])
        dx, dz = x - gx[i0:i1, j0:j1], z - gz[i0:i1, j0:j1]
        far = np.hypot(dx, dz)
        clear = np.ones_like(far)
        for s in np.linspace(0.12, 0.92, 9): # From the ground toward the flame, past what stands between.
            i = np.clip(((z - dz * (1 - s) - MIDDLE + SPAN / 2) / step).astype(int), 0, n - 1)
            j = np.clip(((x - dx * (1 - s) + SPAN / 2) / step).astype(int), 0, n - 1)
            own = far * (1 - s) < wide + 0.75 * up
            clear = np.minimum(clear, np.where(own, 1, np.clip(1 - (high[i, j] - up * s - 0.1) * 2.2, 0.12, 1)))
        got = strong * clear * up / (far ** 2 + up ** 2 + 0.15) ** 1.15 * smooth(reach - far, 0, 5)
        amount[i0:i1, j0:j1] += got
        wx[i0:i1, j0:j1] += got * dx / np.maximum(far, 0.05)
        wz[i0:i1, j0:j1] += got * dz / np.maximum(far, 0.05)
    way = np.stack([wx, wz], -1) / np.maximum(amount, 1e-4)[..., None]
    picture = np.dstack([np.clip(amount / 2.5, 0, 1) ** 0.5, way[..., 0] * 0.5 + 0.5, way[..., 1] * 0.5 + 0.5])
    path = ROOT / "art/textures/finale_b15/glow.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(picture, 0, 1) * 255).round().astype(np.uint8)).save(path, optimize=True)
    print("glow", path.stat().st_size // 1024, "KB, median", np.median(amount[wall_far(gx, gz) > 2]).round(2), "most", amount.max().round(2))


def flame_noise():
    """Lumps that repeat in every direction, in 32 slices of 32, for fire, smoke and heat."""
    from PIL import Image
    from scipy.ndimage import zoom
    dice, n = np.random.default_rng(2), 32
    result = []
    for _ in range(3):
        total = np.zeros((n, n, n))
        for cells, strong in ((4, 1.0), (8, 0.55), (16, 0.3)):
            grid = dice.uniform(-1, 1, (cells,) * 3)
            total += zoom(np.pad(grid, 3, mode="wrap"), n / cells, order=3, grid_mode=True, mode="nearest")[(slice(3 * n // cells, 3 * n // cells + n),) * 3] * strong
        order = np.argsort(total.ravel())
        even = np.empty(n ** 3)
        even[order] = np.linspace(0, 1, n ** 3) # Every value as often as any other.
        result.append(even.reshape(n, n, n))
    sheet = np.stack(result, -1).reshape(n * n, n, 3)
    Image.fromarray((sheet * 255).astype(np.uint8)).save(ROOT / "art/textures/finale_b15/noise.png", optimize=True)


# The land -------------------------------------------------------------------------------------

def pit(p):
    return box(p, (TOMB[0] - HALF - 0.12, -30, TOMB[1] + FOOT - 0.12), (TOMB[0] + HALF + 0.12, 3, TOMB[1] + HEAD + 0.12))


def place_ground(p):
    x, y, z = p.T
    d = y - ground(x, z)
    near = np.abs(d) < 1
    if near.any():
        q = p[near]
        path = np.minimum(to_path(q[:, 0], q[:, 2]), to_path(q[:, 0], q[:, 2], SIDE))
        d[near] += (0.12 * noise(q, 0.8, 31, 3) + 0.16 * (0.35 - np.abs(noise(q, 1.9, 32, 3))) - 0.16 * smooth(0.09 - np.abs(noise(q * [1, 0, 1], 2.6, 71, 2)), 0, 0.09)) * (0.25 + 0.75 * smooth(path, 0.7, 1.6))
    # The ledge before the gate, with a broken edge.
    ledge = box(p, (-4.4, -1, 31.4), (4.4, LEDGE, 40), 0.1)
    d = np.minimum(d, np.maximum(rough(p, ledge, 0.25, 1.4, 21, 3), y - LEDGE - 0.02 * noise(p, 0.8, 22, 2)))
    d = np.maximum(d, -pit(p))
    # The way down goes on under the tomb's foot.
    d = np.maximum(d, -box(p, (TOMB[0] - HALF - 0.3, -30, TOMB[1] - 6.5), (TOMB[0] + HALF + 0.3, -0.2, TOMB[1] + FOOT + 0.3)))
    return gate_rock(p, d, GATE_BACK, 180, LEDGE, wide=3.6, tall=7.5, deep=3.4, seed=4)


def cracked(p, n):
    """0 where the ground glows between its plates."""
    x, _, z = p.T
    q = p * [1, 0, 1]
    line = np.abs(noise(q, 2.6, 71, 2)) + 0.5 * np.abs(noise(q, 1.1, 72, 2))
    hot = smooth(0.15 - line, 0, 0.1) * smooth(noise(q, 8.0, 73, 2), -0.35, 0.15)
    calm = np.minimum(smooth(to_path(x, z), 1.0, 2.2), smooth(np.hypot(x - TOMB[0], z - TOMB[1]), POOL, POOL + 3))
    return 1 - hot * calm * (z < 27) * (n[:, 1] > 0.5)


TOWERS = [(a, 4.3 if i % 2 else 3.6, 17.0 if i % 2 else 14.6) for i, a in enumerate((-158, -132, -106, -80, -52, -26, 0, 26, 52, 80, 106, 132, 158))]


def on_wall(degrees):
    a = np.radians(degrees)
    return np.sin(a) * WIDE, MIDDLE - np.cos(a) * LONG


def merlons(along, y, top, half=0.62, every=2.1, high=1.7):
    """Swallow-tailed, as the Ghibellines built them. How far inside one, along the wall."""
    u = np.abs((along / every) % 1 - 0.5) * every
    notch = np.clip(0.75 - u * 1.25, 0, 1)
    return np.maximum(half * 1.15 - u if False else u - half, y - top - high + notch)


def tower(p, x0, z0, r, high, turn=0.0):
    """Eight sides, a spreading foot, bands, and a crown that stands out on corbels."""
    x, y, z = p[:, 0] - x0, p[:, 1], p[:, 2] - z0
    a = np.arctan2(x, z) + turn
    k = (a + np.pi / 8) % (np.pi / 4) - np.pi / 8
    eight = np.hypot(x, z) * np.cos(k)
    crown = high - 2.2
    wide = r + 1.1 * smooth(3.0 - y, 0, 3) + 0.10 * (np.abs((y - 0.4) % 3.1 - 0.2) < 0.2)
    corbel = np.abs((a * 24 / (2 * np.pi)) % 1 - 0.5) < 0.27
    wide = np.where(y > crown, r + 0.75, np.where(y > crown - 1.3, r + np.where(corbel, 0.75 * smooth(y, crown - 1.3, crown - 0.3), 0), wide))
    body = np.maximum(eight - wide, y - high)
    # A rib at each corner, and slits.
    corner = np.abs(((a + np.pi / 8) / (np.pi / 4)) % 1)
    corner = np.minimum(corner, 1 - corner) * np.pi / 4 * r
    body = np.where((y < crown - 1.3), body - 0.16 * smooth(0.42 - corner, 0, 0.12), body)
    slit = np.maximum(np.maximum(np.abs(k) * r - 0.17, np.abs((y - 5.4) % 5.0 - 1.3) - 1.0), r - 0.7 - eight)
    body = np.where((y > 3) & (y < crown - 1.5), np.maximum(body, -slit), body)
    around = a * r
    teeth = np.maximum(np.maximum(eight - r - 0.75, r + 0.2 - eight), np.maximum(merlons(around, y, high + 0.5, 0.55, 2 * np.pi * r / 12, 1.4), high - 0.2 - y))
    parapet = np.maximum(np.maximum(eight - r - 0.75, r + 0.3 - eight), np.maximum(y - high - 0.6, high - 0.2 - y))
    return np.minimum(body, np.minimum(teeth, parapet))


def place_walls(p):
    x, y, z = p.T
    d = wall_far(x, z)
    turn = np.arctan2(x / WIDE, (MIDDLE - z) / LONG)
    along = turn * 39.6
    high = 10.8 + 0.5 * np.sin(turn * 5)
    # Out from the face: plates between ribs, bands, and a foot that spreads.
    rib = np.abs((along / 3.3) % 1 - 0.5) * 3.3
    out = 0.28 * smooth(0.3 - rib, 0, 0.08) + 0.22 * (np.abs((y - 1.6) % 3.4 - 0.22) < 0.22) + 1.3 * smooth(2.6 - y, 0, 2.6) ** 2
    corbel = np.abs((along / 1.1) % 1 - 0.5) < 0.28
    out = np.where(y > high - 1.1, 0.95, np.where(y > high - 2.3, np.where(corbel, 0.95 * smooth(y, high - 2.3, high - 1.2), 0), out))
    solid = np.maximum(np.maximum(d - out, -3.6 - d), y - high)
    walk = np.maximum(np.maximum(d - 0.95, 0.3 - d), np.maximum(np.minimum(merlons(along, y, high + 0.5), y - high - 0.6), high - 0.4 - y))
    solid = np.minimum(solid, walk)
    for degrees, r, top in TOWERS:
        cx, cz = on_wall(degrees)
        near = np.hypot(x - cx, z - cz) < r + 4
        if near.any():
            solid[near] = np.minimum(solid[near], tower(p[near], cx, cz, r, top, np.radians(degrees)))
    near = np.hypot(x - TOWER[0], z - TOWER[1]) < 8
    if near.any():
        solid[near] = np.minimum(solid[near], tower(p[near], *TOWER, 3.1, TOWER_HIGH, np.radians(35)))
    # The gatehouse round the way in.
    house = np.maximum(box(p, (-5.6, -1, 35.0), (5.6, 13.2, 41), 0.1), -np.maximum(np.where(y > 6.2, np.hypot(x, (y - 6.2) * 0.8), np.abs(x)) - 3.5, z - 39.6))
    house = np.minimum(house, np.maximum(box(p, (-5.9, 13.0, 34.6), (5.9, 15.4, 35.2)), merlons(x + 1.05, y, 13.9)))
    solid = np.minimum(solid, house)
    solid = np.maximum(solid, -1.0 - y)
    near = np.abs(solid) < 0.4
    if near.any(): # Beaten, buckled and eaten away.
        q = p[near]
        solid[near] += 0.05 * noise(q, 1.8, 81, 3) + 0.05 * np.clip(noise(q, 0.8, 82, 3), 0.1, 1)
    return solid


def place_vault(p):
    """Iron ribs and plates over all of it, too high to be sure of."""
    x, y, z = p.T
    q = np.column_stack([x / (WIDE + 9), (y - 7) / 27.0, (z - MIDDLE) / (LONG + 9)])
    k = np.maximum(np.linalg.norm(q, axis=1), 1e-6)
    size = np.maximum(np.linalg.norm(q / [WIDE + 9, 27.0, LONG + 9], axis=1), 1e-6)
    far = k * (1 - k) / size # Inside.
    turn = np.arctan2(x / WIDE, z - MIDDLE + 1e-9) if False else np.arctan2(x / WIDE, (z - MIDDLE) / LONG)
    rise = np.degrees(np.arctan2(np.maximum(y - 7, 0) / 27, np.hypot(q[:, 0], q[:, 2])))
    round_ = np.hypot(x, z - MIDDLE)
    rib = np.abs((turn * 24 / (2 * np.pi)) % 1 - 0.5) * 2 * np.pi / 24 * round_
    hoop = np.abs((rise / 12) % 1 - 0.5) * 12 * 0.62
    out = 1.5 * smooth(0.95 - rib, 0, 0.3) + 0.9 * smooth(0.7 - hoop, 0, 0.3) + 0.5 * smooth(0.45 - np.abs((turn * 72 / (2 * np.pi)) % 1 - 0.5) * 2 * np.pi / 72 * round_, 0, 0.2)
    out = np.where(rise > 72, np.maximum(out, 1.8 * smooth(rise, 72, 74) - 2.8 * smooth(rise, 80, 82)), out)
    return np.where(y > -1, far - out, far) + 0.3 * noise(p, 4.0, 91, 3)


def stair_at(z):
    """How deep the ramp under the stair is."""
    from_ = TOMB[1] + HEAD
    return BED - STAIR_DEEP * np.clip((from_ - z) / STAIR_RUN, 0, 1)


# Where the quiet ones lie, in the walls below: side, z, height of the shelf.
SHELVES = [(side, z, FLOOR + up) for side in (-1, 1) for z in (-22.6, -25.4, -28.2) for up in (0.55, 1.62)]


def place_below(p):
    """The stair under the tomb, and a passage with the dead at rest in its walls."""
    x, y, z = p[:, 0] - TOMB[0], p[:, 1], p[:, 2]
    ramp = stair_at(z)
    top = TOMB[1] + HEAD
    under = TOMB[1] + FOOT # Where the ground closes over it.
    end = top - STAIR_RUN
    half = 0.74 + 0.95 * smooth(end + 3.2 - z, 0, 3.0)
    spring = 1.75 + 0.55 * smooth(end + 3.2 - z, 0, 3.0)
    arch = np.where(y > ramp + spring, np.hypot(x, y - ramp - spring), np.abs(x)) - half
    way = np.maximum(np.maximum(arch, ramp - 0.45 * (z > end) - y), np.maximum(z - top - 0.02, -36.6 - z))
    way = np.maximum(way, y + 0.2 + 0.2 * smooth(under - z, -0.05, 0.12) + 0.4 * smooth(under - z, 0.4, 1.5))
    shaft = np.maximum(np.maximum(np.abs(x) - HALF - 0.02, np.abs(z - TOMB[1]) - HEAD - 0.02), np.maximum(ramp - 0.45 - y, y - 1.0))
    open_ = np.minimum(way, shaft)
    # Ribs across the vault.
    for at in (-21.1, -24.0, -26.8, -29.7):
        far = np.abs(z - at) # Its edges slope a little, as a step in the distance would come out as a saw's teeth.
        open_ = np.where(far < 0.3, np.maximum(open_, np.minimum(arch + 0.16 * smooth(0.26 - far, 0, 0.1), 0.2)), open_)
    for side, at, sill in SHELVES:
        u, v = np.abs(z - at), y - sill
        hole = np.where(v > 0.5, np.hypot(np.maximum(u - 0.75, 0), (v - 0.5) * 1.4) - 0.28, u - 1.03)
        hole = np.maximum(np.maximum(hole, -v), np.maximum(x * side - half - 0.85, 0.5 - x * side))
        open_ = np.minimum(open_, hole)
    d = -open_
    near = np.abs(d) < 0.3
    if near.any():
        q = p[near]
        level = np.abs(q[:, 1] - FLOOR) < 0.12
        d[near] += (0.035 * noise(q, 0.8, 61, 3) + 0.02 * np.clip(noise(q, 0.35, 62, 2), 0, 1)) * np.where(level, 0.35, 1)
    return gate_rock(p, d, GATE_ON, 0, FLOOR, wide=2.4, tall=4.4, deep=2.4, seed=3)


def standing(all_):
    """The tombs shade the ground."""
    boxes = [(np.array([t["x"], t["y"], t["z"]]), np.radians(t["yaw"]), t["size"]) for t in all_] + [(np.array([TOMB[0], -0.2, TOMB[1]]), 0.0, 1.5)]

    def far(p):
        d = np.full(len(p), 9.0)
        for at, a, size in boxes:
            low = np.flatnonzero((np.abs(p[:, 0] - at[0]) < 4) & (np.abs(p[:, 2] - at[2]) < 4) & (p[:, 1] < 4))
            if len(low) == 0:
                continue
            q = p[low] - at
            u, v = q[:, 0] * np.cos(a) - q[:, 2] * np.sin(a), q[:, 0] * np.sin(a) + q[:, 2] * np.cos(a)
            e = np.column_stack([np.abs(u) - 0.56 * size, np.abs(q[:, 1] - 0.4 * size) - 0.5 * size, np.abs(v) - 1.18 * size])
            d[low] = np.minimum(d[low], np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0))
        return np.maximum(d, 0.02)

    return far


if __name__ == "__main__":
    asked = [a for a in sys.argv[1:]]
    every = not asked
    all_, fires = tombs(), cracks()
    if every or "--layout" in asked:
        glow_map(all_, fires)
        flame_noise()
        path = ROOT / "data/finale/b15.json"
        rows = lambda list_: "[\n" + ",\n".join("\t\t" + json.dumps(row, separators=(",", ":")) for row in list_) + "\n\t]"
        neat = [{k: (round(float(v), 3) if isinstance(v, (float, np.floating)) else [round(float(c), 2) for c in v] if isinstance(v, tuple) else v) for k, v in t.items()} for t in all_]
        y = ground(np.array([f[0] for f in fires]), np.array([f[1] for f in fires]))
        path.write_text('{\n\t"tombs": ' + rows(neat) + ',\n\t"cracks": ' + rows([[round(float(v), 3) for v in (f[0], h, *f[1:])] for f, h in zip(fires, y)])
                        + ',\n\t"shelves": ' + rows([[round(float(v), 3) for v in s] for s in SHELVES]) + "\n}\n")
        print(len(all_), "tombs")
    if every or "ground" in asked:
        carve("b15", place_ground, ((-37, -1.9, -51), (37, 11, 41)), cell=0.23, keys=KEYS[:1], faces=118000, solid=45000, paint=cracked, stands=standing(all_))
    if every or "walls" in asked:
        carve("b15_walls", place_walls, ((-41, -1.5, -56), (41, 20.5, 43)), cell=0.24, keys=KEYS[:1], faces=105000, solid=9000, chunk=22.0)
    if every or "vault" in asked:
        carve("b15_vault", place_vault, ((-47, -2, -62), (47, 37, 50)), cell=0.7, keys=KEYS[:1], faces=36000, solid=500, chunk=30.0)
    if every or "below" in asked:
        carve("b15_below", place_below, ((-3.2, -8.4, -38), (5.2, 0.4, -10.8)), cell=0.09, keys=KEYS, faces=60000, solid=12000)
