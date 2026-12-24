#!/usr/bin/env python3
"""Paints the cathedral's windows into art/pictures/cathedral_glass, one picture for each opening in the stone.

  python3 tools/cathedral/glass_windows.py              Paints all of them (about 6 minutes on 4 cores)
  python3 tools/cathedral/glass_windows.py aisle_4 rose Paints these

glass_figures.py has what they are drawn from. The holes in the tracery come from the same sizes as the stone, so
the pictures stand behind them exactly.
"""
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = __import__("pathlib").Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from glass_figures import *

OUT = ROOT / "art/pictures/cathedral_glass"
PPM = {"aisle": 540, "tri": 480, "high": 250, "east": 270, "north": 250, "rose": 300}
QUALITY = {"aisle": 80, "tri": 80, "high": 80, "east": 80, "north": 80, "rose": 82}


def widened(q, by=0.012):
    return q.buffer(by, join_style=2)


# --- The aisles and chapels: two lights with one scene behind both, under canopies

def paired(seed, scene, text, backs=("blue", "ruby"), emblem=None, edge=(("ruby", "gold", "blue", "gold"), ("blue", "gold", "ruby", "gold")), sign=small_lamp, sky=None, pattern=rinceau(0.075), top=1.5):
    w, h = size_of("aisle")
    g = Glass(w, h, PPM["aisle"], seed=seed)
    lights, foils = openings("aisle")
    fields = []
    for i, light in enumerate(lights):
        g.clip = widened(light)
        fields.append(border(g, light, 0.042, edge[i], sign=sign))
        g.clip = fields[i]
        g.shape(fields[i], sky or backs[i], 0.1, diaper=pattern)
    g.clip = unary_union(fields)
    scene(g)
    for i, light in enumerate(lights):
        g.clip = fields[i]
        x = light.centroid.x
        x0, _, x1, _ = fields[i].bounds
        canopy(g, x, top, x1 - x0, 0.62, sky or backs[i], sky or backs[1 - i])
        scroll(g, x, 0.165, x1 - x0 + 0.02, 0.105, text[i])
    q = foils[0]
    g.clip = widened(q)
    c = q.centroid
    round_foil(g, q, c.x, c.y, emblem, backs)
    return g


def round_foil(g, q, x, y, emblem, colors=("blue", "ruby"), rim=0.03):
    """A foil over the lights: a colored rim, a painted ground, a medallion and what is in it."""
    r = min(x - q.bounds[0], y - q.bounds[1])
    g.shape(widened(q), "gold", 0.1)
    g.brush(q.difference(q.buffer(-rim * 0.35)), 0.5)
    g.shape(q.buffer(-rim), colors[1], 0.09, diaper=rinceau(0.06))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        leaves(g, At(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), r * 0.36, turn=45 + 90 * i), 5, "leaf")
    g.shape(ring(x, y, r * 0.6, r * 0.06), "milk", fine=True)
    n = 26
    for i in range(n):
        g.brush(ellipse(x + r * 0.57 * math.cos(2 * math.pi * i / n), y + r * 0.57 * math.sin(2 * math.pi * i / n), r * 0.012), 0.8)
    disc = g.shape(ellipse(x, y, r * 0.54), colors[0], 0.08, diaper=stars(0.05))
    if emblem:
        whole, g.clip = g.clip, disc.buffer(0.004)
        emblem(g, At(x, y, r))
        g.clip = whole


LEFT, RIGHT = 0.54, 1.42 # The middles of the two lights.


def maren(g, at, **k):
    robed(g, at, **{"cloak": "blue", "dress": "ruby", "halo": "wine", "lining": "ice", **k})


def scene_lamp(g):
    sea(g, rect(0, 0.2, g.w, 0.78), 0.25, 0.72, 5, ("deep", "blue", "sea"), 0.17)
    rocks(g, [(1.08, 0.2), (1.1, 0.5), (1.24, 0.62), (1.42, 0.66), (1.62, 0.6), (1.8, 0.45), (1.8, 0.2)], "stone")
    tower(g, At(1.42, 0.6, 0.98), rays=20)
    sea(g, rect(1.0, 0.2, g.w, 0.47), 0.25, 0.44, 2, ("blue", "sea"), 0.2)
    boat(g, At(1.4, 0.36, 0.52), sail=("milk", "ruby"), crew=((-0.24, "green"),))
    ground(g, LEFT)
    maren(g, At(LEFT - 0.06, 0.29, 1.12), arms=[([(0.06, 0.75), (0.16, 0.66), (0.225, 0.79)], [0.1, 0.09, 0.06])])
    lamp(g, At(LEFT + 0.2, 1.13, 0.24), rays=14)
    hand(g, At(LEFT - 0.06, 0.29, 1.12), 0.232, 0.955, 60, 0.03)


def ground(g, x, color="moss", y=0.33):
    tiles(g, rect(x - 0.42, 0.24, x + 0.42, y), 0.25, y)


def scene_frost(g):
    ground(g, LEFT)
    ground(g, RIGHT)
    # A window with frost on it, and the lamp out.
    g.shape(blob([(1.17, 0.7, 1), (1.17, 1.2), (1.42, 1.46, 1), (1.67, 1.2), (1.67, 0.7, 1)]), "white", 0.12)
    pane = g.shape(blob([(1.21, 0.74, 1), (1.21, 1.19), (1.42, 1.41, 1), (1.63, 1.19), (1.63, 0.74, 1)]), "ice", 0.11, diaper=frost(0.1), mix=("pale", "sky"))
    g.shape(rect(1.405, 0.7, 1.435, 1.44), "white", fine=True)
    g.shape(rect(1.17, 0.98, 1.67, 1.005), "white", fine=True)
    g.shape(rect(1.12, 0.66, 1.72, 0.71), "white")
    q = g.shape(rect(1.22, 0.33, 1.62, 0.4), "brown")
    for x in (1.25, 1.55):
        g.shape(rect(x, 0.33, x + 0.04, 0.62), "brown")
    g.shape(rect(1.18, 0.6, 1.66, 0.65), "amber")
    lamp(g, At(1.34, 0.65, 0.28), flame=False)
    jar = g.shape(blob([(1.5, 0.65, 1), (1.47, 0.72), (1.5, 0.8), (1.53, 0.84), (1.53, 0.87, 1), (1.59, 0.87, 1), (1.59, 0.84), (1.62, 0.8), (1.65, 0.72), (1.62, 0.65, 1)]), "smoke")
    g.brush(blob([(1.49, 0.7), (1.52, 0.78), (1.6, 0.78), (1.63, 0.7), (1.56, 0.68)]), 0.5, jar)
    for x in (1.2, 1.3, 1.44, 1.52, 1.6):
        g.shape(Polygon([(x, 0.6), (x + 0.03, 0.6), (x + 0.014, 0.5 - 0.05 * math.sin(x * 40))]), "ice", fine=True)
    maren(g, At(LEFT - 0.05, 0.31, 1.13), arms=[([(0.05, 0.74), (0.13, 0.6), (0.2, 0.66)], [0.1, 0.09, 0.06])], wimple="milk")
    hand(g, At(LEFT - 0.05, 0.31, 1.13), 0.21, 0.67, 30, 0.03)
    # Her breath, and frost in the air.
    for x, y, r in ((0.8, 1.32, 0.03), (0.85, 1.16, 0.022), (0.78, 1.02, 0.026), (0.28, 0.98, 0.026), (0.26, 1.28, 0.03), (0.83, 0.78, 0.024), (0.27, 0.6, 0.026)):
        g.shape(star(x, y, r, 6, 0.4), "milk", fine=True)


def scene_dark(g):
    sea(g, rect(0, 0.2, g.w, 1.02), 0.25, 0.98, 8, ("night", "deep", "night", "blue"), 0.2, crest="pale")
    for x, y, s, f in ((1.2, 0.92, 0.2, False), (1.6, 0.95, 0.18, True), (1.44, 0.8, 0.26, False), (0.8, 0.95, 0.17, False), (1.22, 0.62, 0.32, True), (1.62, 0.6, 0.3, False)):
        boat(g, At(x, y, s, f), hull=("umber", "brown", "umber"), sail=("smoke",))
    moon(g, At(1.6, 1.32, 0.2, turn=-20))
    for x, y in ((0.3, 1.4), (0.5, 1.3), (0.72, 1.42), (1.24, 1.36), (1.42, 1.18), (0.86, 1.2), (1.22, 1.12), (0.28, 1.15)):
        g.shape(star(x, y, 0.028, 6), "straw", fine=True)
    rocks(g, [(0.1, 0.2), (0.1, 0.42), (0.4, 0.46), (0.75, 0.42), (0.95, 0.36), (1.0, 0.2)], "stone")
    rocks(g, [(1.05, 0.2), (1.1, 0.33), (1.35, 0.4), (1.6, 0.34), (1.8, 0.36), (1.8, 0.2)], "stone")
    watcher(g, At(0.76, 0.36, 0.8), "plum")
    watcher(g, At(0.3, 0.37, 0.84), "green")
    watcher(g, At(0.53, 0.33, 0.94), "ruby")


def scene_rope(g):
    ground(g, LEFT)
    ground(g, RIGHT)
    # The bell in its frame, and the rope that runs across to her.
    for x in (1.16, 1.63):
        g.shape(limb([(x, 0.33), (x + (0.03 if x < 1.4 else -0.03), 1.48)], [0.06, 0.05]), "brown", 0.2)
    g.shape(rect(1.12, 0.5, 1.72, 0.555), "brown", 0.2)
    g.shape(limb([(1.17, 0.55), (1.38, 0.9)], [0.04, 0.04]), "amber")
    g.shape(limb([(1.62, 0.55), (1.42, 0.9)], [0.04, 0.04]), "amber")
    g.shape(ring(1.4, 1.22, 0.3, 0.035), "straw", 0.16)
    g.shape(rect(1.1, 1.3, 1.72, 1.36), "brown", 0.2)
    bell(g, At(1.46, 0.8, 0.52, turn=14), yoke=False)
    rope(g, [(0.72, 0.42), (0.735, 0.9), (0.74, 1.42), (0.75, 1.6)], 0.021)
    at = At(LEFT - 0.05, 0.31, 1.09)
    maren(g, at, arms=[([(0.03, 0.74), (0.13, 0.66), (0.195, 0.74)], [0.1, 0.09, 0.055]), ([(0.06, 0.77), (0.14, 0.84), (0.2, 0.95)], [0.1, 0.085, 0.055])])
    hand(g, at, 0.215, 0.755, 35, 0.032)
    hand(g, at, 0.213, 0.985, 70, 0.032)
    for i, y in enumerate((0.62, 0.72, 0.8)):
        g.line([(1.15 + 0.02 * i, y + 0.3), (1.12 + 0.01 * i, y + 0.38), (1.15 + 0.01 * i, y + 0.46)], 0.006, 0.0)


def scene_eleven(g):
    # Dawn behind them, and the light on the hill.
    g.shape(rect(0, 1.12, g.w, 1.7), "rose", 0.1, mix=("gold", "plum"))
    sun(g, At(0.98, 1.16, 0.95), 24)
    sea(g, rect(0, 0.2, g.w, 1.2), 0.25, 1.16, 9, ("sky", "sea", "blue", "deep"), 0.17)
    crews = ("green", "ruby", "plum", "gold", "blue")
    sails = (("milk", "ruby"), ("gold",), ("milk", "blue"), ("milk",), ("rose", "milk"), ("straw", "green"))
    spots = [(0.32, 1.1, 0.24), (0.62, 1.12, 0.22), (1.3, 1.12, 0.22), (1.6, 1.09, 0.24), (0.4, 0.88, 0.32), (0.76, 0.9, 0.29), (1.24, 0.9, 0.3), (1.6, 0.86, 0.32), (0.5, 0.6, 0.46), (1.48, 0.61, 0.44), (1.3, 0.34, 0.42)]
    assert len(spots) == 11
    for i, (x, y, s) in enumerate(spots):
        boat(g, At(x, y, s), hull=(("brown", "amber", "ruby"), ("umber", "gold", "green"), ("brown", "milk", "blue"))[i % 3], sail=sails[i % len(sails)], crew=((-0.24, crews[i % 5]),) if s > 0.3 else ((-0.24, crews[i % 5]),))
    gull(g, At(0.6, 0.34, 0.3))


def scene_morning(g):
    g.shape(rect(0, 1.0, g.w, 1.7), "gold", 0.1, mix=("rose", "straw"))
    sun(g, At(1.42, 1.1, 0.6), 18, ("milk", "straw"))
    sea(g, rect(0, 0.2, g.w, 1.08), 0.25, 1.04, 8, ("pale", "sky", "sea", "sky"), 0.24, wild=0.5)
    # The twelfth. Nobody is in it, and its sail is tied up.
    boat(g, At(1.42, 0.66, 0.62), hull=("milk", "ice", "milk"), furled=True)
    for i, y in enumerate((0.5, 0.44, 0.38)):
        g.line([(1.2 + 0.03 * i, y), (1.42, y - 0.012), (1.64 - 0.03 * i, y)], 0.006, 0.6)
    rocks(g, [(0.1, 0.2), (0.1, 0.5), (0.34, 0.54), (0.7, 0.46), (0.98, 0.32), (1.0, 0.2)], "stone")
    at = At(LEFT - 0.04, 0.4, 1.0)
    nimbus(g, at, 0, 0.9, 0.125, "wine")
    watcher(g, at, "blue")
    rope(g, [(0.62, 0.5), (0.74, 0.44), (0.84, 0.39), (0.75, 0.34), (0.66, 0.38), (0.76, 0.43)], 0.018)


def sound(g, x, y, rings=9, step=0.12, start=0.2, thick=0.022, colors=("sky", "ice", "gold")):
    for i in range(rings):
        r = start + i * step
        g.shape(ring(x, y, r + thick, thick, 40), colors[i % len(colors)], 0.16, fine=True)


def scene_ringing(g):
    sound(g, 1.42, 1.18, 10, 0.105, 0.3)
    bell(g, At(1.42, 0.98, 0.46))
    sea(g, rect(1.0, 0.2, g.w, 0.7), 0.25, 0.62, 5, ("deep", "blue", "sea"), 0.18)
    boat(g, At(1.42, 0.42, 0.46), sail=("milk", "blue"), crew=((-0.24, "ruby"),))
    ground(g, LEFT)
    rope(g, [(0.71, 0.4), (0.715, 0.9), (0.71, 1.6)], 0.021)
    at = At(LEFT - 0.06, 0.31, 1.13)
    maren(g, at, cloak="blue", dress="milk", halo="ruby", arms=[([(0.03, 0.74), (0.13, 0.62), (0.185, 0.68)], [0.1, 0.09, 0.055]), ([(0.06, 0.76), (0.14, 0.72), (0.19, 0.8)], [0.1, 0.085, 0.055])])
    hand(g, at, 0.2, 0.695, 25, 0.032)
    hand(g, at, 0.205, 0.825, 45, 0.032)


def scene_herring(g):
    sea(g, rect(0, 0.2, g.w, 0.95), 0.25, 0.9, 6, ("sea", "blue", "sky", "deep"), 0.2)
    for x, y, f in ((0.4, 1.34, False), (1.6, 1.36, True), (1.25, 1.2, True)):
        gull(g, At(x, y, 0.3, f))
    # The net hangs from the boat across both lights, full of fish.
    area = blob([(0.3, 0.78), (0.6, 0.72), (1.0, 0.76), (1.4, 0.7), (1.66, 0.72), (1.72, 0.45), (1.4, 0.28), (0.9, 0.24), (0.4, 0.3), (0.24, 0.5)])
    g.shape(area, "deep", 0.12)
    dice = np.random.default_rng(4)
    for i in range(20):
        x, y = 0.34 + 0.23 * (i % 6) + 0.1 * (i // 6 % 2), 0.36 + 0.1 * (i // 6)
        fish(g, At(x, y, 0.17, bool(dice.random() > 0.5), dice.uniform(-25, 25)), ("pale", "ice", "sky")[i % 3], "milk")
    for k in np.arange(-1.4, 2.6, 0.075):
        g.line([(k, 0.2), (k + 0.62, 0.82)], 0.0032, 0.75, area, False, False)
        g.line([(k + 0.62, 0.2), (k, 0.82)], 0.0032, 0.75, area, False, False)
    for i, (x, tunic, cap, f) in enumerate(((0.44, "green", "gold", False), (1.46, "ruby", "green", True))):
        worker(g, At(x, 0.77, 0.68, f), tunic, "umber", cap, hat=True, arms=[([(0.05, 0.74), (0.13, 0.58), (0.2, 0.44)], [0.09, 0.08, 0.05]), ([(-0.02, 0.74), (0.08, 0.56), (0.13, 0.42)], [0.09, 0.08, 0.05])])
    hull = blob([(0.12, 0.98, 1), (0.3, 0.84), (0.7, 0.78), (1.3, 0.78), (1.65, 0.84), (1.86, 1.0, 1), (1.8, 0.8), (1.6, 0.69), (0.95, 0.64), (0.35, 0.68), (0.18, 0.8)])
    g.shape(hull, "amber", 0.24, stretch=0.4)
    for t in (0.0, 0.05):
        g.line([(0.14, 0.94 - t), (0.32, 0.8 - t), (0.7, 0.745 - t), (1.3, 0.745 - t), (1.65, 0.81 - t), (1.84, 0.95 - t)], 0.005, 0.8, hull)
    for x in (0.34, 0.54, 0.74, 1.24, 1.44, 1.64):
        g.shape(ellipse(x, 0.735, 0.022), "milk", fine=True)


def scene_farm(g):
    hill = [(0, 0.2, 1), (0, 0.8, 1), (0.3, 0.9), (0.7, 0.86), (1.1, 0.72), (1.5, 0.8), (2.0, 0.98, 1), (2.0, 0.2, 1)]
    g.shape(blob([(0, 0.6, 1), (0.4, 1.02), (0.9, 0.94), (1.4, 1.1), (2.0, 0.95, 1), (2.0, 0.2, 1), (0, 0.2, 1)]), "sea", 0.12, mix=("green",))
    g.shape(blob(hill), "green", 0.12, mix=("leaf", "moss"))
    cottage(g, At(1.6, 0.93, 0.26))
    cottage(g, At(1.24, 0.9, 0.2), roof="ruby")
    for x, y, s, f in ((0.32, 0.72, 0.3, False), (0.68, 0.76, 0.26, True), (0.74, 0.5, 0.34, True), (0.36, 0.34, 0.36, False)):
        sheep(g, At(x, y, s, f))
    for i in range(16):
        barley(g, 1.12 + 0.042 * i, 0.27 + 0.02 * (i % 3), 0.5 + 0.05 * math.sin(i * 1.7), 0.12, "gold" if i % 3 else "straw")
    at = At(1.38, 0.3, 0.92)
    worker(g, at, "ruby", "umber", "blue", apron="milk", hat=True, flip_head=True, arms=[([(-0.05, 0.74), (-0.15, 0.6), (-0.2, 0.5)], [0.09, 0.08, 0.05])])
    q = at.inner(-0.2, 0.47)
    g.shape(q(ring(-0.1, -0.02, 0.14, 0.025).difference(rect(0.0, -0.3, 0.3, 0.05))), "ice", fine=True)
    for i in range(6):
        barley(g, 1.12 + 0.05 * i, 0.27, 0.32, -0.1, "gold")
    robed(g, At(0.52, 0.86, 0.62), "plum", "straw", arms=[([(0.05, 0.75), (0.14, 0.62), (0.22, 0.68)], [0.1, 0.08, 0.05])], hem=None)
    g.shape(limb([(0.655, 0.86), (0.66, 1.2), (0.66, 1.43), (0.7, 1.47), (0.73, 1.42)], [0.014, 0.014]), "brown", fine=True)


def scene_crates(g):
    """1911: the stones go to sea. It is the newest window, and the only one with a steamer in it."""
    # Towers of the city on the right, the island on the left.
    for i, (x, w, top) in enumerate(((1.12, 0.13, 1.12), (1.25, 0.1, 1.3), (1.35, 0.15, 1.6), (1.5, 0.11, 1.38), (1.61, 0.14, 1.2), (1.75, 0.1, 1.05))):
        q = g.shape(rect(x, 0.7, x + w, top), ("smoke", "plum", "stone")[i % 3], 0.16)
        for a in np.arange(x + 0.02, x + w - 0.012, 0.028):
            for b in np.arange(0.82, top - 0.03, 0.045):
                g.brush(rect(a, b, a + 0.012, b + 0.024), 0.8, q) if (int(a * 500) + int(b * 300)) % 4 else g.brush(rect(a, b, a + 0.012, b + 0.024), 0, q, stain=1)
    sea(g, rect(0, 0.2, g.w, 0.9), 0.25, 0.86, 5, ("deep", "sea", "blue"), 0.2)
    hull = blob([(0.86, 0.98, 1), (1.1, 0.9, 1), (1.7, 0.9, 1), (1.76, 0.96, 1), (1.72, 0.72), (1.62, 0.66), (0.98, 0.66), (0.9, 0.78)])
    for x in (1.3, 1.46):
        g.shape(rect(x, 0.98, x + 0.075, 1.2), "ruby")
        g.shape(rect(x, 1.14, x + 0.075, 1.2), "black", fine=True)
    for i, (x, y, r) in enumerate(((1.36, 1.27, 0.05), (1.29, 1.34, 0.062), (1.2, 1.41, 0.075), (1.5, 1.26, 0.045))):
        g.shape(unary_union([ellipse(x, y, r), ellipse(x - r * 0.7, y + r * 0.3, r * 0.75), ellipse(x + r * 0.5, y + r * 0.4, r * 0.7)]), "smoke")
    g.shape(rect(1.2, 0.89, 1.62, 0.99), "milk", 0.12)
    g.shape(hull, "ruby", 0.2)
    g.shape(hull.intersection(rect(0, 0.79, 2, 0.83)), "milk", 0.2, fine=True)
    for x in np.arange(1.02, 1.7, 0.08):
        g.brush(ellipse(x, 0.865, 0.012), 0.9)
    quay = g.shape(blob([(0, 0.2, 1), (0, 0.46, 1), (0.98, 0.42, 1), (1.02, 0.2, 1)]), "stone", 0.14)
    sea(g, rect(1.0, 0.2, g.w, 0.56), 0.25, 0.52, 3, ("sea", "blue", "deep"), 0.2)
    crate(g, At(0.36, 0.42, 0.24), "11213")
    crate(g, At(0.66, 0.42, 0.26), "11214")
    crate(g, At(0.42, 0.59, 0.24), "7", "gold")
    # One stone in the air on the crane's rope.
    g.shape(limb([(0.26, 0.4), (0.3, 1.35)], [0.035, 0.03]), "brown")
    g.shape(limb([(0.29, 1.3), (0.8, 1.44)], [0.032, 0.026]), "brown")
    g.shape(limb([(0.29, 1.0), (0.6, 1.37)], [0.02, 0.02]), "brown", fine=True)
    g.line([(0.76, 1.43), (0.76, 1.36)], 0.006, 0.9, None, False)
    s = g.shape(rect(0.65, 1.19, 0.87, 1.32), "white")
    g.words("40", 0.76, 1.23, 0.06, "hand")
    g.line([(0.65, 1.32), (0.76, 1.37), (0.87, 1.32)], 0.005, 0.9, None, False, False)
    worker(g, At(0.74, 0.6, 0.46), "blue", "umber", "ruby", hat=True, arms=[([(0.0, 0.75), (-0.02, 0.88), (0.02, 1.02)], [0.1, 0.08, 0.06])])


def scene_cliff(g):
    sea(g, rect(0, 0.2, g.w, 0.55), 0.25, 0.5, 4, ("sea", "blue", "sky"), 0.17)
    rocks(g, [(0.0, 0.2), (0.0, 1.5), (0.3, 1.46), (0.5, 1.3), (0.62, 1.05), (0.72, 0.9), (0.86, 0.6), (0.98, 0.36), (1.0, 0.2)], "stone", 0.11)
    rocks(g, [(1.05, 0.2), (1.12, 0.6), (1.3, 0.72), (1.42, 0.9), (1.56, 0.86), (1.72, 1.05), (2.0, 1.1), (2.0, 0.2)], "stone", 0.11)
    for x, y, kind, s, f in ((0.34, 1.12, "razorbill", 0.22, False), (0.56, 1.0, "razorbill", 0.2, True), (0.36, 0.84, "puffin", 0.24, False), (0.62, 0.7, "puffin", 0.24, True), (0.4, 0.5, "gull", 0.27, False), (0.72, 0.44, "tern", 0.22, False),
            (1.38, 0.88, "gannet", 0.36, True), (1.66, 1.02, "gannet", 0.32, False), (1.3, 0.6, "eider", 0.24, False), (1.62, 0.68, "cormorant", 0.32, True), (1.44, 0.4, "oystercatcher", 0.25, False)):
        g.shape(limb([(x - s * 0.55, y - 0.008), (x + s * 0.6, y - 0.006)], [0.026, 0.02]), "leaf", fine=True)
        seabird(g, At(x, y, s, f), kind)
    for x, y, s, f in ((0.72, 1.34, 0.3, False), (1.24, 1.3, 0.34, False), (1.55, 1.42, 0.26, True)):
        gull(g, At(x, y, s, f))


# The chapels

def scene_lamps(g):
    ground(g, LEFT)
    ground(g, RIGHT)
    for x, y, s, n in ((1.42, 1.06, 0.3, 16), (1.22, 0.78, 0.24, 12), (1.62, 0.78, 0.24, 12), (1.3, 0.46, 0.21, 12), (1.55, 0.46, 0.21, 12)):
        g.line([(x, y + s), (x, 1.6)], 0.004, 0.85, None, False)
        lamp(g, At(x, y, s), rays=n)
    kneeling(g, At(LEFT - 0.05, 0.31, 1.2), "plum", "straw")
    lamp(g, At(LEFT + 0.21, 0.78, 0.26), rays=16)
    hand(g, At(LEFT + 0.21, 0.78, 0.26), 0.0, 0.02, 90, 0.11)


def scene_mariners(g):
    for x, y, r in ((0.27, 1.42, 0.03), (0.36, 1.3, 0.025), (0.45, 1.4, 0.03), (0.55, 1.28, 0.05), (0.28, 1.12, 0.03), (0.42, 1.05, 0.024), (1.5, 1.4, 0.03), (1.62, 1.24, 0.04), (1.7, 1.42, 0.025), (1.52, 1.12, 0.028)):
        g.shape(star(x, y, r, 8), "straw", fine=True)
    sea(g, rect(0, 0.2, g.w, 1.0), 0.25, 0.92, 7, ("deep", "blue", "sea", "blue"), 0.3, wild=1.5)
    at = At(0.99, 0.66, 1.3, turn=7)
    boat(g, at, hull=("brown", "gold", "ruby"), sail=("milk", "blue"), crew=((-0.32, "green"), (-0.16, "ruby"), (0.18, "plum"), (0.32, "gold")), oars=0)
    sea(g, rect(0, 0.2, g.w, 0.58), 0.25, 0.54, 4, ("sea", "deep", "blue"), 0.28, wild=1.3)
    fish(g, At(0.5, 0.38, 0.24), "ice")
    fish(g, At(1.5, 0.36, 0.24, True), "ice")


def scene_quiet(g):
    # Snow on the water, one lit window and one bird. Nothing else.
    g.shape(rect(0, 0.2, g.w, 0.66), "pale", 0.14, stretch=0.5, mix=("ice", "sky"))
    for i in range(6):
        y = 0.6 - 0.06 * i
        for x in (LEFT, RIGHT):
            g.line([(x - 0.2 + 0.03 * i, y), (x, y - 0.006), (x + 0.2 - 0.02 * i, y)], 0.005, 0.45)
    hill = blob([(1.0, 0.62, 1), (1.2, 0.76), (1.45, 0.88), (1.7, 0.82), (2.0, 0.74), (2.0, 0.6, 1)])
    g.shape(hill, "milk", 0.16, mix=("ice",))
    cottage(g, At(1.46, 0.85, 0.28), wall="smoke", roof="milk")
    watcher(g, At(LEFT, 0.3, 1.1), "smoke")
    seabird(g, At(1.42, 0.34, 0.3, True), "tern")
    dice = np.random.default_rng(8)
    for i in range(46):
        x, y = dice.uniform(0.2, 1.76), dice.uniform(0.72, 1.62)
        if abs(x - LEFT) > 0.2:
            g.shape(star(x, y, dice.uniform(0.018, 0.034), 6, 0.45), "milk", fine=True)


def scene_masons(g):
    ground(g, LEFT)
    ground(g, RIGHT)
    # An arch going up on its wooden center, one stone short.
    for i in range(9):
        a = 180 * i / 9
        if i != 5:
            g.shape(wedge(1.42, 0.98, 0.2, 0.31, a + 1, a + 19), ("white", "stone", "milk")[i % 3])
    for s in (-1, 1):
        for j in range(5):
            y = 0.33 + 0.13 * j
            g.shape(rect(1.42 + s * 0.255 - 0.055, y, 1.42 + s * 0.255 + 0.055, y + 0.13), ("stone", "white", "milk")[(j + s) % 3])
    g.shape(wedge(1.42, 0.98, 0.16, 0.2, 0, 180, 12), "brown")
    g.shape(limb([(1.24, 0.98), (1.6, 0.98)], [0.03, 0.03]), "brown")
    for s in (-1, 1):
        g.shape(limb([(1.42 + s * 0.17, 0.33), (1.42 + s * 0.17, 0.98)], [0.026, 0.026]), "amber", fine=True)
    at = At(LEFT - 0.08, 0.32, 1.02)
    # A block on a banker, a chisel and a mallet.
    g.shape(rect(0.6, 0.32, 0.86, 0.6), "brown", 0.14)
    b = g.shape(rect(0.62, 0.6, 0.85, 0.82), "milk", 0.2)
    g.line([(0.65, 0.63), (0.7, 0.74), (0.78, 0.7), (0.76, 0.64), (0.72, 0.68)], 0.007, 0.8, b)
    worker(g, at, "ruby", "moss", "blue", apron="milk", arms=[([(-0.03, 0.75), (0.08, 0.64), (0.2, 0.62)], [0.09, 0.08, 0.055]), ([(0.05, 0.76), (0.14, 0.82), (0.15, 0.95)], [0.09, 0.08, 0.055])])
    g.shape(at(limb([(0.215, 0.7), (0.27, 0.5)], [0.02, 0.014])), "ice", fine=True)
    g.shape(at(limb([(0.14, 0.97), (0.26, 1.02)], [0.022, 0.022])), "brown", fine=True)
    g.shape(at(blob([(0.23, 0.95, 1), (0.22, 1.08, 1), (0.32, 1.12, 1), (0.33, 0.97, 1)])), "amber")
    # The stone that is wanted, on its rope.
    g.line([(1.45, 1.6), (1.45, 1.42)], 0.005, 0.9, None, False)
    g.shape(affinity.rotate(wedge(1.42, 0.98, 0.3, 0.42, 82, 100), 0), "gold")


def scene_garden(g):
    for x in (LEFT, RIGHT):
        g.shape(blob([(x - 0.4, 0.2, 1), (x - 0.4, 0.42), (x, 0.46), (x + 0.4, 0.42), (x + 0.4, 0.2, 1)]), "green", 0.09, mix=("leaf",))
    for x, lean in ((LEFT, 1), (RIGHT, -1)):
        stem = [(x, 0.42), (x + 0.05 * lean, 0.75), (x - 0.04 * lean, 1.05), (x, 1.42)]
        g.shape(limb(stem, [0.03, 0.02]), "brown")
        for i, y in enumerate((0.6, 0.74, 0.88, 1.02, 1.16, 1.3)):
            s = 1 if i % 2 else -1
            tip = (x + s * 0.2, y + 0.1)
            g.shape(limb([(x, y - 0.04), (x + s * 0.09, y + 0.01), tip], [0.016, 0.01]), "brown", fine=True)
            for q, r in (((x + s * 0.09, y + 0.05), 40), ((x + s * 0.12, y - 0.04), -20)):
                g.shape(ellipse(q[0], q[1], 0.055, 0.026, s * r), "leaf")
            f = At(*tip, 0.13)
            for k in range(5):
                g.shape(f(ellipse(0.27 * math.cos(math.radians(90 + 72 * k)), 0.27 * math.sin(math.radians(90 + 72 * k)), 0.24, 0.2, 72 * k)), "milk" if lean > 0 else "rose", fine=True)
            g.shape(f(ellipse(0, 0, 0.16)), "gold", fine=True)
    seabird(g, At(LEFT + 0.2, 0.42, 0.24, True), "tern")
    for x, y in ((0.3, 0.66), (0.78, 1.25), (1.2, 0.72), (1.66, 0.62), (1.24, 1.32)):
        b = At(x, y, 0.07) # Bees
        g.shape(b(ellipse(-0.1, 0.3, 0.3, 0.16, 40)), "ice", fine=True)
        q = g.shape(b(ellipse(0, 0, 0.5, 0.28)), "gold", fine=True)
        for t in (-0.2, 0.05, 0.3):
            g.brush(b(rect(t, -0.4, t + 0.12, 0.4)), 0.9, q)


EMBLEM = {
    "lamp": lambda g, m: lamp(g, m.inner(0, -0.34, 0.68), rays=16), "bell": lambda g, m: bell(g, m.inner(0, -0.3, 0.62)), "boat": lambda g, m: boat(g, m.inner(0, -0.24, 0.8), sail=("milk", "ruby")),
    "empty": lambda g, m: boat(g, m.inner(0, -0.2, 0.8), hull=("milk", "ice", "milk"), mast=False), "anchor": lambda g, m: anchor(g, m.inner(0, -0.42, 0.86), "ice"), "sun": lambda g, m: sun(g, m.inner(0, 0, 0.9), 16),
    "moon": lambda g, m: moon(g, m.inner(0, 0, 0.7)), "gull": lambda g, m: gull(g, m.inner(0.05, -0.12, 0.85)), "fish": lambda g, m: [fish(g, m.inner(0, y, 0.6, y == 0), "sky", "milk") for y in (-0.22, 0, 0.22)],
    "sheep": lambda g, m: sheep(g, m.inner(0, -0.28, 0.85)), "crate": lambda g, m: crate(g, m.inner(0, -0.28, 0.72), "1911"), "snow": lambda g, m: g.shape(m(star(0, 0, 0.42, 6, 0.4)), "milk"),
    "tools": lambda g, m: [g.shape(m(limb([(-0.3, -0.32), (0.24, 0.22)], [0.07, 0.07])), "amber"), g.shape(m(affinity.rotate(rect(0.08, 0.14, 0.42, 0.34), -45)), "ice"), g.shape(m(limb([(0.3, -0.32), (-0.1, 0.1), (-0.3, 0.3)], [0.05, 0.07])), "ice")],
    "flower": lambda g, m: leaves(g, m, 8, "milk"), "star": lambda g, m: g.shape(m(star(0, 0, 0.42, 8, 0.45)), "gold"),
}

BLUE_RED = ("blue", "ruby")
AISLES = {
    "aisle_1": dict(scene=scene_lamp, text=("MAREN KEPT", "THE LAMP"), backs=("ruby", "deep"), emblem="lamp"),
    "aisle_2": dict(scene=scene_frost, text=("THE OIL", "FROZE"), backs=("deep", "night"), emblem="snow", edge=(("sky", "ice", "blue", "ice"),) * 2, pattern=frost(0.11)),
    "aisle_3": dict(scene=scene_dark, text=("TWELVE BOATS", "WERE OUT"), sky="night", emblem="moon", edge=(("blue", "straw", "plum", "straw"),) * 2, sign=small_boat, pattern=stars(0.08)),
    "aisle_4": dict(scene=scene_rope, text=("SHE TOOK", "THE ROPE"), backs=("green", "ruby"), emblem="bell", sign=small_bell),
    "aisle_5": dict(scene=scene_eleven, text=("ELEVEN", "CAME HOME"), sky="sky", emblem="sun", sign=small_boat, pattern=ripples(0.07)),
    "aisle_6": dict(scene=scene_morning, text=("THE TWELFTH", "WAS EMPTY"), sky="rose", emblem="empty", edge=(("rose", "gold", "sky", "gold"),) * 2, sign=small_boat, pattern=ripples(0.09)),
    "aisle_7": dict(scene=scene_ringing, text=("SHE RINGS", "STILL"), backs=("wine", "deep"), emblem="bell", sign=small_bell),
    "aisle_8": dict(scene=scene_herring, text=("HERRING", "MONTH"), sky="pale", emblem="fish", sign=small_fish, pattern=ripples(0.08), edge=(("green", "gold", "blue", "gold"),) * 2),
    "aisle_9": dict(scene=scene_farm, text=("WOOL", "AND BARLEY"), sky="blue", emblem="sheep", sign=None, edge=(("green", "gold", "ruby", "gold"),) * 2),
    "aisle_10": dict(scene=scene_crates, text=("THE STONES", "GO TO SEA"), sky="sky", emblem="crate", sign=small_boat, pattern=stars(0.1), edge=(("plum", "straw", "green", "straw"),) * 2),
    "east_aisle": dict(scene=scene_cliff, text=("THE CLIFFS", "OF SUND"), sky="blue", emblem="gull", sign=small_fish, edge=(("ruby", "gold", "green", "gold"),) * 2),
    "chapel_1": dict(scene=scene_garden, text=("THE GREEN", "MONTHS"), backs=("ruby", "blue"), emblem="flower", sign=None, edge=(("green", "gold", "ruby", "gold"), ("green", "gold", "blue", "gold"))),
    "chapel_2": dict(scene=scene_lamps, text=("KEEP", "A LIGHT"), backs=("ruby", "blue"), emblem="lamp"),
    "chapel_3": dict(scene=scene_mariners, text=("ALL WHO", "ARE OUT"), sky="deep", emblem="anchor", sign=small_boat, pattern=stars(0.09)),
    "chapel_4": dict(scene=scene_quiet, text=("BE", "STILL"), sky="deep", emblem="snow", edge=(("sky", "milk", "deep", "milk"),) * 2, sign=None, pattern=None),
    "chapel_5": dict(scene=scene_masons, text=("THEY RAISED", "THE STONE"), backs=("blue", "green"), emblem="tools", sign=None),
}


def aisle(name):
    k = dict(AISLES[name])
    return paired(sum(map(ord, name)) * 7, k.pop("scene"), k.pop("text"), emblem=EMBLEM[k.pop("emblem")], **k)


# --- The galleries: quarries of thin white glass, each with something small painted on it, and three roundels in color

def quarries(g, field, size=0.125, seed=1, plain=False, tint=("white", "milk", "ice", "white")):
    dice = np.random.default_rng(seed)
    x0, y0, x1, y1 = field.bounds
    a, b = size / 2, size * 0.66
    motifs = [small_fish, small_boat, small_bell, small_lamp, wren, sprig, knot, shell]
    for j in range(int((y1 - y0) / b) + 3):
        for i in range(int((x1 - x0) / size) + 3):
            x, y = x0 + (i - 0.5 + (j % 2) * 0.5) * size, y0 + (j - 0.5) * b
            q = Polygon([(x, y - b), (x + a, y), (x, y + b), (x - a, y)])
            if not q.intersects(field):
                continue
            p = g.shape(q, tint[dice.integers(len(tint))])
            if plain:
                continue
            # The bands along the upper edges make a lattice when the quarries stand together.
            band = q.difference(q.buffer(-0.009)).difference(rect(x - 1, y - 1, x + 1, y - 0.004))
            g.brush(band, 0.0, p, stain=1)
            g.line([(x - a + 0.012, y), (x, y + b - 0.016), (x + a - 0.012, y)], 0.0022, 0.8, p, False, False)
            m = At(x, y - 0.004, size * 0.42, bool(dice.random() > 0.5))
            k = (i * 3 + j * 5 + seed) % len(motifs)
            motifs[k](g, m, p)
            g.brush(m(ellipse(0.05, 0.02, 0.2)), 0.0, p, 0.004, stain=0.9)


def wren(g, at, on=None):
    g.brush(at(blob([(-0.45, 0.32, 1), (-0.3, 0.05), (-0.05, -0.18), (0.2, -0.1), (0.3, 0.12), (0.46, 0.14, 1), (0.32, 0.24), (0.18, 0.32), (0.05, 0.2), (-0.15, 0.1), (-0.3, 0.2)])), 0.72, on)
    g.scratch(at(limb([(0.05, 0.1), (-0.12, 0.0), (-0.28, 0.1)], [0.03, 0.05, 0.02])), on)
    g.scratch(at(ellipse(0.24, 0.22, 0.03)), on)
    for x in (-0.02, 0.1):
        g.line(at([(x, -0.15), (x - 0.02, -0.38)]), 0.03 * at.k, 0.8, on, False)
    g.line(at([(-0.35, -0.38), (0.35, -0.36)]), 0.03 * at.k, 0.8, on, False)


def sprig(g, at, on=None):
    g.line(at([(-0.05, -0.45), (0.03, -0.1), (0.0, 0.4)]), 0.035 * at.k, 0.8, on)
    for i in range(5):
        s = 1 if i % 2 else -1
        g.brush(at(ellipse(s * 0.17, -0.22 + 0.13 * i, 0.15, 0.065, s * 35)), 0.65, on)
    g.brush(at(ellipse(0, 0.42, 0.09)), 0.75, on)


def knot(g, at, on=None):
    for t in (0, 90):
        g.brush(at(affinity.rotate(ellipse(0, 0, 0.42, 0.17), 45 + t, (0, 0)).difference(affinity.rotate(ellipse(0, 0, 0.33, 0.09), 45 + t, (0, 0)))), 0.8, on)


def shell(g, at, on=None):
    s = at(blob([(0, -0.38, 1), (-0.36, 0.0), (-0.26, 0.3), (0, 0.38), (0.26, 0.3), (0.36, 0.0)]))
    g.brush(s, 0.6, on)
    for x in (-0.24, -0.12, 0, 0.12, 0.24):
        g.scratch(at(limb([(x * 0.2, -0.3), (x, 0.28)], [0.025, 0.045])), on)


ROUNDELS = ("lamp", "gull", "bell", "fish", "boat", "sheep", "anchor", "sun", "moon", "star", "empty", "flower")


def gallery(name, plain=False):
    n = 11 if name == "east_gallery" else int(name.split("_")[1]) if name[-1].isdigit() else 0
    w, h = size_of("tri")
    g = Glass(w, h, PPM["tri"], lead=0.0065, seed=n + 50)
    lights, foils = openings("tri")
    color = (("ruby", "gold"), ("blue", "gold"), ("green", "gold"))[n % 3]
    for i, light in enumerate(lights):
        g.clip = widened(light, 0.008)
        if plain:
            quarries(g, g.clip, 0.14, n + i, True, ("ice", "white", "pale", "ice"))
            continue
        field = border(g, light, 0.03, (*color, "milk"), 0.05, sign=(small_lamp, small_bell, small_boat)[(n + i) % 3], pearl=0.0)
        g.clip = field
        quarries(g, field, 0.125, n * 2 + i)
        x = light.centroid.x
        for j, y in enumerate((0.5, 1.12)):
            roundel(g, x, y, 0.185, ROUNDELS[(n * 5 + i * 2 + j) % len(ROUNDELS)], ("deep", "ruby", "green", "plum")[(n + i + j) % 4])
    q = foils[0]
    g.clip = widened(q, 0.008)
    if plain:
        quarries(g, g.clip, 0.14, 3, True, ("ice", "white", "pale", "ice"))
    else:
        round_foil(g, q, q.centroid.x, q.centroid.y, EMBLEM[ROUNDELS[(n * 5 + 7) % len(ROUNDELS)]], (("blue", "ruby"), ("ruby", "blue"), ("deep", "green"))[n % 3], 0.02)
    return g


def roundel(g, x, y, r, what, color):
    g.shape(ellipse(x, y, r), "gold", cuts=[((x - 1, y - 0.6), (x + 1, y + 0.6)), ((x - 1, y + 0.6), (x + 1, y - 0.6))])
    for i in range(24):
        a = 2 * math.pi * i / 24
        g.brush(ellipse(x + r * 0.9 * math.cos(a), y + r * 0.9 * math.sin(a), 0.006), 0.8)
    disc = g.shape(ellipse(x, y, r * 0.8), color, 0.08, diaper=rinceau(0.045))
    old, g.clip = g.clip, disc.buffer(0.002)
    EMBLEM[what](g, At(x, y, r * 1.45))
    g.clip = old


# --- The high windows, seen from the floor of the nave: one bold figure and two birds

def carries(kind):
    """What the person in a high window holds."""
    def f(g, at):
        if kind == "lamp":
            lamp(g, at.inner(0.3, 0.6, 0.27), rays=12)
        elif kind == "oar":
            oar(g, at, (0.24, 0.02), (0.24, 0.92), 0.022)
        elif kind == "net":
            q = g.shape(at(blob([(0.1, 0.62), (0.3, 0.6), (0.36, 0.4), (0.3, 0.12), (0.18, 0.06), (0.1, 0.3)])), "straw")
            for k in np.arange(-0.6, 1.0, 0.05):
                g.line(at([(k, 0), (k + 0.6, 0.7)]), 0.008 * at.k, 0.8, q, False, False)
                g.line(at([(k + 0.6, 0), (k, 0.7)]), 0.008 * at.k, 0.8, q, False, False)
        elif kind == "bell":
            bell(g, at.inner(0.27, 0.42, 0.2))
        elif kind == "stone":
            g.shape(at(rect(0.12, 0.42, 0.34, 0.6)), "milk", cuts=[at([(0.2, 0), (0.24, 1)])])
        elif kind == "sheaf":
            for i in range(7):
                p = at([(0.2 + 0.012 * i, 0.3)])[0]
                barley(g, p[0], p[1], 0.62 * at.k, (-0.18 + 0.06 * i) * (-1 if at.flip else 1))
            g.shape(at(rect(0.16, 0.5, 0.3, 0.535)), "ruby", fine=True)
        elif kind == "fish":
            fish(g, at.inner(0.27, 0.52, 0.34, turn=80), "sky", "milk")
        elif kind == "loaf":
            for i in range(3):
                g.shape(at(ellipse(0.2 + 0.07 * i, 0.56 + 0.04 * (i % 2), 0.075, 0.045, 10)), "amber")
        elif kind == "window":
            q = g.shape(at(blob([(0.14, 0.4, 1), (0.14, 0.64), (0.25, 0.76, 1), (0.36, 0.64), (0.36, 0.4, 1)])), "ruby", 0.07 * at.k, mix=("gold", "sky", "green"))
        elif kind == "book":
            g.shape(at(blob([(0.12, 0.52, 1), (0.22, 0.49), (0.33, 0.53, 1), (0.33, 0.68, 1), (0.22, 0.64), (0.12, 0.67, 1)])), "milk", cuts=[at([(0.225, 0), (0.225, 1)])])
    return f


HIGH = [("oar", "gannet", "green", "straw"), ("bell", "cormorant", "plum", "gold"), ("fish", "puffin", "blue", "ruby"), ("sheaf", "gull", "ruby", "leaf"), ("stone", "razorbill", "smoke", "plum"),
    ("lamp", "tern", "blue", "ruby"), ("net", "eider", "green", "ruby"), ("loaf", "fulmar", "amber", "blue"), ("window", "oystercatcher", "ruby", "sky"), ("book", "heron", "plum", "milk")]


def high(name):
    n = int(name.split("_")[1]) - 1
    holds, bird, cloak, dress = HIGH[n]
    w, h = size_of("high")
    g = Glass(w, h, PPM["high"], lead=0.014, seed=n + 90)
    lights, foils = openings("high")
    back = ("ruby", "blue")[n % 2]
    other = ("deep", "wine")[n % 2]
    for i, light in enumerate(lights):
        g.clip = widened(light)
        field = border(g, light, 0.055, (other, "gold", back, "gold"), 0.11, pearl=0.018)
        g.clip = field
        x = light.centroid.x
        x0, y0, x1, y1 = field.bounds
        g.shape(field, back if i == 1 else other, 0.15, diaper=lozenge(0.1))
        if i == 1:
            robed(g, At(x - 0.05, 0.24, 1.36), cloak if cloak != back else "green", dress if dress != back else "milk", arms=[([(0.06, 0.74), (0.16, 0.6), (0.2, 0.64)], [0.11, 0.1, 0.07])], halo=None)
            carries(holds)(g, At(x - 0.05, 0.24, 1.36))
            hand(g, At(x - 0.05, 0.24, 1.36), 0.215, 0.655, 40, 0.036)
            canopy(g, x, 1.72, x1 - x0, y1 - 1.72, back, simple=True)
            g.shape(rect(x0, y0, x1, 0.24), "white", 0.16, stretch=0.6)
            g.brush(rect(x0, 0.15, x1, 0.2), 0.0, None, stain=1)
        else:
            sea(g, rect(x0, y0, x1, 0.5), y0, 0.44, 3, ("sea", "blue", "sky"), 0.24)
            rocks(g, [(x - 0.32, 0.1), (x - 0.3, 0.42), (x, 0.52), (x + 0.3, 0.42), (x + 0.32, 0.1)], "stone", 0.16)
            seabird(g, At(x - (0.03 if i == 0 else -0.03), 0.5, 0.82 if bird != "heron" else 0.72, i == 2), bird)
            canopy(g, x, 1.32, x1 - x0, y1 - 1.32, other, simple=True)
    for i, q in enumerate(foils):
        g.clip = widened(q)
        c = q.centroid
        g.shape(g.clip, "gold", 0.14)
        g.shape(q.buffer(-0.03), other if i < 2 else back, 0.12)
        r = min(c.x - q.bounds[0], c.y - q.bounds[1])
        if i < 2:
            g.shape(star(c.x, c.y, r * 0.62, 8, 0.5), "straw")
        else:
            lamp(g, At(c.x, c.y - r * 0.5, r), rays=0)
    return g


# --- The east window: five lights, the whole story in fifteen scenes, and the bell over them

def panel(g, field, y0, y1, back, scene, top, x, pattern=None):
    """One scene in a light of the east window, with its canopy."""
    x0, _, x1, _ = field.bounds
    old, g.clip = g.clip, field.intersection(rect(x0, y0, x1, y1 + 0.02))
    g.shape(g.clip, back, 0.12, diaper=pattern or rinceau(0.09))
    scene(g, At(x, y0, 1.0))
    if top:
        canopy(g, x, y1 - top, x1 - x0, top, back, "ruby" if back != "ruby" else "deep")
    g.shape(rect(x0, y0 - 0.005, x1, y0 + 0.045), "milk", 0.2)
    g.brush(rect(x0, y0 + 0.012, x1, y0 + 0.02), 0.0, None, stain=1)
    g.line([(x0, y0 + 0.03), (x1, y0 + 0.03)], 0.004, 0.7, None, False, False)
    g.clip = old


def p_keeps(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13)
    maren(g, m.inner(-0.07, 0.12, 1.18), arms=[([(0.06, 0.75), (0.15, 0.66), (0.21, 0.79)], [0.1, 0.09, 0.06])])
    lamp(g, m.inner(0.2, 1.05, 0.25), rays=14)


def p_frost(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13, "white", "sky")
    kneeling(g, m.inner(-0.12, 0.12, 1.2), halo="wine")
    g.shape(m(rect(0.1, 0.12, 0.36, 0.42)), "white", 0.16)
    lamp(g, m.inner(0.23, 0.42, 0.34), flame=False)
    for x, y in ((-0.28, 0.98), (0.1, 1.1), (0.3, 0.92), (-0.3, 0.72), (0.02, 1.22), (0.28, 1.2)):
        g.shape(m(star(x, y, 0.045, 6, 0.4)), "ice", fine=True)


def p_dark(g, m):
    sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.95), m.y + 0.04, m.y + 0.92, 6, ("night", "deep", "blue"), 0.22, crest="pale")
    for x, y, s, f in ((-0.2, 0.86, 0.22, 0), (0.2, 0.84, 0.24, 1), (0.24, 0.62, 0.28, 0)):
        boat(g, m.inner(x, y, s, bool(f)), ("umber", "brown", "umber"), sail=("smoke",))
    moon(g, m.inner(0.2, 1.16, 0.24, turn=-20))
    rocks(g, [(m.x - 0.5, m.y), (m.x - 0.5, m.y + 0.2), (m.x, m.y + 0.24), (m.x + 0.5, m.y + 0.16), (m.x + 0.5, m.y)], "stone", 0.12)
    watcher(g, m.inner(0.14, 0.16, 0.86), "plum")
    watcher(g, m.inner(-0.16, 0.18, 0.96), "green")


def p_boats_out(g, m):
    sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 1.0), m.y + 0.04, m.y + 0.95, 7, ("deep", "blue", "night", "blue"), 0.3, crest="ice", wild=1.5)
    boat(g, m.inner(-0.08, 0.8, 0.46, turn=10), sail=("milk", "ruby"), crew=((-0.24, "green"),))
    boat(g, m.inner(0.06, 0.34, 0.66, True, turn=-6), ("umber", "gold", "green"), sail=("gold", "milk"), crew=((-0.26, "ruby"), (0.2, "plum")))


def p_oil(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13)
    for x in (-0.3, 0.3):
        g.shape(m(limb([(x, 0.1), (x * 0.9, 1.25)], [0.08, 0.07])), "brown", 0.3)
    g.shape(m(rect(-0.4, 1.18, 0.4, 1.25)), "brown", 0.3)
    bell(g, m.inner(0, 0.62, 0.56))
    rope(g, m([(0.0, 0.6), (0.04, 0.4), (0.0, 0.14)]), 0.026)
    rope(g, m([(-0.16, 0.16), (0.0, 0.2), (0.14, 0.16), (0.0, 0.1), (-0.13, 0.14)]), 0.024)


def p_boat(sail, hull, crew, flip=False, second=None):
    def f(g, m):
        sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.72), m.y + 0.04, m.y + 0.68, 5, ("blue", "sea", "deep"), 0.26)
        if second:
            boat(g, m.inner(0.05, 0.72, 0.36, not flip), second[0], sail=second[1], crew=((-0.24, "plum"),))
        boat(g, m.inner(0, 0.42, 0.76, flip), hull, sail=sail, crew=crew)
        sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.36), m.y + 0.04, m.y + 0.32, 2, ("sea", "blue"), 0.3)
    return f


def p_empty(g, m):
    sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.78), m.y + 0.04, m.y + 0.74, 5, ("pale", "sky", "sea"), 0.3, wild=0.5)
    sun(g, m.inner(0, 0.92, 0.5), 16, ("straw", "gold"))
    sea(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.78), m.y + 0.04, m.y + 0.74, 5, ("pale", "sky", "sea"), 0.3, wild=0.5)
    boat(g, m.inner(0, 0.42, 0.7), ("milk", "ice", "milk"), furled=True)


def p_home(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13, "white", "green")
    cottage(g, m.inner(0.1, 0.7, 0.42))
    robed(g, m.inner(-0.18, 0.12, 0.98), "amber", "green", arms=[([(0.05, 0.75), (0.12, 0.62), (0.2, 0.7)], [0.1, 0.09, 0.05])], hem=None)
    worker(g, m.inner(0.17, 0.12, 0.96, True), "blue", "umber", "ruby", hat=True, arms=[([(0.05, 0.75), (0.12, 0.62), (0.2, 0.7)], [0.1, 0.09, 0.05])])


def p_listen(g, m):
    rocks(g, [(m.x - 0.5, m.y), (m.x - 0.5, m.y + 0.26), (m.x, m.y + 0.3), (m.x + 0.5, m.y + 0.2), (m.x + 0.5, m.y)], "stone", 0.12)
    watcher(g, m.inner(0.0, 0.24, 1.02), "smoke")
    gull(g, m.inner(0.24, 1.16, 0.36, True))


def p_crowd(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13)
    for x, y, s, c in ((-0.26, 0.24, 0.92, "wine"), (0.26, 0.24, 0.92, "moss"), (0.0, 0.26, 0.96, "amber"), (-0.15, 0.1, 0.9, "plum"), (0.15, 0.1, 0.9, "green")):
        watcher(g, m.inner(x, y, s), c)


def p_candles(g, m):
    tiles(g, rect(m.x - 0.5, m.y, m.x + 0.5, m.y + 0.13), m.y + 0.04, m.y + 0.13)
    for i, x in enumerate((-0.3, -0.15, 0, 0.15, 0.3)):
        tall = 0.62 + 0.16 * (2 - abs(i - 2))
        g.shape(m(rect(x - 0.02, 0.13, x + 0.02, tall)), "brown", fine=True)
        g.shape(m(rect(x - 0.028, tall, x + 0.028, tall + 0.2)), "milk", fine=True)
        g.shape(m(blob([(x, tall + 0.36), (x + 0.035, tall + 0.26), (x, tall + 0.2), (x - 0.035, tall + 0.26)])), "gold", fine=True)
    kneeling(g, m.inner(-0.1, 0.12, 0.95), "ruby", "straw")


def east(name):
    w, h = size_of("east")
    g = Glass(w, h, PPM["east"], lead=0.0125, seed=77)
    lights, foils = openings("east")
    low = [(p_keeps, "ruby"), (p_frost, "deep"), None, (p_dark, "night"), (p_oil, "ruby")]
    middle = [(p_boat(("milk", "ruby"), ("brown", "amber", "ruby"), ((-0.24, "green"), (0.22, "gold")), False, (("umber", "gold", "blue"), ("gold",))), "blue"), (p_boats_out, "night"), None, (p_boat(("gold", "milk"), ("umber", "gold", "green"), ((-0.24, "ruby"),), True, (("brown", "milk", "ruby"), ("milk", "blue"))), "night"), (p_boat(("milk", "blue"), ("brown", "milk", "blue"), ((-0.24, "plum"), (0.22, "ruby")), True, (("brown", "amber", "green"), ("rose", "milk"))), "blue")]
    high_ = [(p_home, "ruby"), (p_empty, "rose"), None, (p_listen, "sky"), (p_crowd, "deep")]
    for i, light in enumerate(lights):
        g.clip = widened(light)
        colors = (("ruby", "gold", "blue", "gold"), ("blue", "gold", "green", "gold"), ("ruby", "milk", "blue", "milk"))[min(i, 4 - i)]
        field = border(g, light, 0.05, colors, 0.095, sign=(small_lamp, small_boat, small_bell)[min(i, 4 - i)], pearl=0.016)
        g.clip = field
        x = light.centroid.x
        x0, y0, x1, y1 = field.bounds
        step = 1.72
        if i != 2:
            for j, (scene, back) in enumerate((low[i], middle[i], high_[i])):
                last = j == 2
                panel(g, field, y0 + step * j, y1 if last else y0 + step * (j + 1), back, scene, y1 - (y0 + step * j) - 1.28 if last else 0.44, x)
        else: # Maren herself, three scenes high, with the rope that comes down from the bell.
            g.shape(field, "ruby", 0.12, diaper=rinceau(0.1))
            panel(g, field, y0, y0 + 1.42, "deep", p_candles, 0.0, x)
            tiles(g, rect(x0, y0 + 1.42, x1, y0 + 1.62), y0 + 1.44, y0 + 1.6)
            scroll(g, x, y0 + 1.34, x1 - x0 + 0.02, 0.13, "MAREN")
            for k, a in enumerate(np.linspace(0, 360, 30, endpoint=False)):
                g.shape(affinity.translate(affinity.scale(wedge(0, 0, 0.36, 0.62, a - 4.5, a + 4.5, 3), 0.75, 1.75), x - 0.03, y0 + 2.75), "gold" if k % 2 else "straw", fine=True)
            rope(g, [(x + 0.235, y0 + 1.7), (x + 0.24, y0 + 3.0), (x + 0.21, y1)], 0.032)
            at = At(x - 0.06, y0 + 1.58, 2.1 * 0.86)
            maren(g, at, halo="wine", arms=[([(0.03, 0.74), (0.11, 0.62), (0.145, 0.69)], [0.1, 0.09, 0.055]), ([(0.06, 0.77), (0.12, 0.8), (0.155, 0.9)], [0.1, 0.085, 0.055])])
            hand(g, at, 0.16, 0.705, 35, 0.03)
            hand(g, at, 0.163, 0.93, 65, 0.03)
            canopy(g, x, y0 + 3.75, x1 - x0, y1 - y0 - 3.75, "deep", "ruby")
            rope(g, [(x + 0.235, y0 + 3.55), (x + 0.24, y0 + 3.8), (x + 0.235, y0 + 3.88)], 0.032)
    # The bell in the round over the lights, its sound going out in rings.
    q = foils[0]
    c = q.centroid
    g.clip = widened(q)
    g.shape(g.clip, "blue", 0.16, diaper=stars(0.13))
    for i in range(6):
        a = math.radians(30 + 60 * i)
        g.shape(ellipse(c.x + 0.72 * math.cos(a), c.y + 0.72 * math.sin(a), 0.27), "wine", 0.13, diaper=rinceau(0.09))
        gull(g, At(c.x + 0.72 * math.cos(a), c.y + 0.7 * math.sin(a), 0.42, math.cos(a) > 0.1))
    for r, color in ((0.56, "gold"), (0.5, "ruby"), (0.44, "straw"), (0.39, "deep")):
        g.shape(ellipse(c.x, c.y, r), color, 0.14)
    bell(g, At(c.x, c.y - 0.25, 0.52))
    rim = q.difference(q.buffer(-0.035))
    g.shape(rim, "gold", 0.14)
    for i, q in enumerate(foils[1:]):
        c = q.centroid
        g.clip = widened(q)
        g.shape(g.clip, "gold", 0.12)
        g.shape(q.buffer(-0.03), "ruby", 0.12, diaper=lozenge(0.06))
        r = min(c.x - q.bounds[0], c.y - q.bounds[1])
        if i == 0:
            moon(g, At(c.x, c.y, r * 1.2, turn=-20))
        elif i == 1:
            sun(g, At(c.x, c.y, r * 1.5), 14)
        else:
            g.shape(star(c.x, c.y, r * 0.8, 8, 0.45), "milk")
    return g


# --- The north window: one picture across four lights. The bell's sound goes out over the sea, and the boats turn to it

def north(name):
    w, h = size_of("north")
    g = Glass(w, h, PPM["north"], lead=0.0125, seed=31)
    lights, foils = openings("north")
    top = foils[0].centroid
    fields = []
    for i, light in enumerate(lights):
        g.clip = widened(light)
        fields.append(border(g, light, 0.05, ("deep", "gold", "blue", "ice"), 0.1, sign=small_bell, pearl=0.016))
    g.clip = unary_union(fields)
    whole = rect(0, 0, w, h)
    g.shape(whole, "night", 0.16, diaper=stars(0.13))
    colors = ("gold", "deep", "straw", "blue", "gold", "deep", "ice", "blue", "straw", "night", "ice", "deep", "sky", "night", "pale", "deep", "sky", "night", "blue", "night", "sky", "night")
    for i, color in reversed(list(enumerate(colors))):
        r = 1.05 + i * 0.165
        ring_ = ring(top.x, top.y, r + (0.165 if i % 2 else 0.12), 0.165 if i % 2 else 0.12, 60)
        g.shape(ring_, color, 0.2, diaper=None if i % 2 == 0 else stars(0.13))
    sea(g, rect(0, 0, w, 1.75), 0.1, 1.62, 9, ("deep", "blue", "sea", "night"), 0.32, crest="ice", wild=1.3)
    for i, (x, y, s, f, sail, hull) in enumerate(((0.62, 1.42, 0.42, 0, ("milk", "ruby"), ("brown", "amber", "ruby")), (3.62, 1.42, 0.42, 1, ("gold",), ("umber", "gold", "green")), (0.66, 0.92, 0.6, 0, ("gold", "milk"), ("umber", "gold", "blue")),
            (3.6, 0.94, 0.6, 1, ("milk", "blue"), ("brown", "milk", "ruby")), (0.62, 0.38, 0.62, 0, ("milk", "green"), ("brown", "amber", "green")), (3.62, 0.38, 0.62, 1, ("rose", "milk"), ("brown", "gold", "ruby")))):
        boat(g, At(x, y, s, bool(f)), hull, sail=sail, crew=((-0.24, ("green", "plum", "ruby")[i % 3]), (0.22, ("gold", "ruby", "blue")[i % 3])))
    # The ringers' floor, in the two middle lights: Maren on one rope, and nobody on the other.
    g.shape(blob([(1.05, 0, 1), (1.05, 0.5), (1.6, 0.62), (2.13, 0.66), (2.7, 0.62), (3.2, 0.5), (3.2, 0, 1)]), "stone", 0.18, rough=True, mix=("smoke", "brown"))
    tiles(g, rect(1.1, 0.5, 3.16, 0.62), 0.5, 0.62)
    for x in (1.87, 2.63):
        rope(g, [(x, 0.7), (x + 0.01, 1.8), (x + (0.03 if x < 2 else -0.03), 3.7)], 0.034)
        g.shape(limb([(x, 1.75), (x + 0.005, 1.98), (x + 0.005, 2.2)], [0.07, 0.085, 0.07]), "blue", 0.1, fine=True)
    at = At(1.55, 0.6, 1.78)
    maren(g, at, arms=[([(0.03, 0.74), (0.12, 0.62), (0.165, 0.67)], [0.1, 0.09, 0.055]), ([(0.06, 0.77), (0.13, 0.78), (0.175, 0.87)], [0.1, 0.085, 0.055])])
    hand(g, at, 0.18, 0.69, 35, 0.032)
    hand(g, at, 0.182, 0.9, 65, 0.032)
    lamp(g, At(2.98, 0.62, 0.42), flame=False)
    # Above: the bell itself.
    q = foils[0]
    g.clip = widened(q)
    g.shape(g.clip, "ruby", 0.15, diaper=rinceau(0.1))
    for i in range(24):
        a = 15 * i
        g.shape(wedge(top.x, top.y, 0.3, 0.86 if i % 2 else 0.66, a - 5, a + 5, 3), "gold" if i % 2 else "straw", fine=True)
    g.shape(ellipse(top.x, top.y, 0.5), "deep", 0.14, diaper=stars(0.1))
    bell(g, At(top.x, top.y - 0.32, 0.66))
    g.shape(q.difference(q.buffer(-0.035)), "gold", 0.14)
    for i, q in enumerate(foils[1:]):
        c = q.centroid
        g.clip = widened(q)
        r = min(c.x - q.bounds[0], c.y - q.bounds[1])
        g.shape(g.clip, "gold", 0.12)
        g.shape(q.buffer(-0.03), "deep", 0.12)
        if i < 2:
            gull(g, At(c.x, c.y - r * 0.1, r * 1.4, i == 1))
        else:
            g.shape(star(c.x, c.y, r * 0.8, 8, 0.45), "milk")
    return g


# --- The rose: twelve boats round a lamp, their bows toward it. One of them is empty

def rose(name):
    w, h = size_of("rose")
    g = Glass(w, h, PPM["rose"], lead=0.012, seed=12)
    petals, foils = openings("rose")
    x = y = w / 2
    crews = ("green", "ruby", "gold", "plum", "blue", "amber")
    sails = (("milk", "ruby"), ("gold", "milk"), ("milk", "blue"), ("straw", "green"), ("rose", "milk"))
    for i, petal in enumerate(petals):
        g.clip = widened(petal, 0.02)
        a = 30 * i
        empty = i == 4 # Up and to one side, where the light is late.
        field = border(g, petal, 0.032, ("ruby", "gold", "blue", "gold") if not empty else ("sky", "milk", "pale", "milk"), 0.07, pearl=0.0)
        g.clip = field
        g.shape(field, ("deep", "blue")[i % 2] if not empty else "sky", 0.14, diaper=ripples(0.09))
        for k, r in enumerate((0.72, 0.9, 1.12)): # Water, seen as rings round the lamp.
            g.shape(ring(x, y, r + 0.03, 0.03, 60), "sea" if not empty else "ice", 0.2, fine=True)
        rb = 1.42
        c = At(x + rb * math.cos(math.radians(a)), y + rb * math.sin(math.radians(a)), 0.5, turn=a + 90)
        # A boat from above, with its bow to the lamp.
        hull = c(blob([(0, 0.62, 1), (0.2, 0.3), (0.24, 0.0), (0.18, -0.3), (0.08, -0.46), (-0.08, -0.46), (-0.18, -0.3), (-0.24, 0.0), (-0.2, 0.3)]))
        g.shape(hull, "milk" if empty else ("amber", "gold", "straw")[i % 3])
        inside = hull.buffer(-0.032)
        g.shape(inside, "ice" if empty else ("gold", "straw", "gold", "amber")[i % 4], 0.12, stretch=0.6)
        for t in (-0.22, 0.0, 0.2):
            g.shape(c(rect(-0.3, t - 0.03, 0.3, t + 0.03)).intersection(inside), "milk" if empty else "brown", fine=True)
        g.shape(hull.difference(inside), "milk" if empty else ("ruby", "ruby", "wine")[i % 3], cuts=[c([(-1, 0.05), (1, 0.05)])], fine=True)
        if not empty:
            for s in (-1, 1): # Oars, out over the water.
                g.shape(c(limb([(s * 0.1, -0.06), (s * 0.42, 0.06)], [0.03, 0.03])), "straw", fine=True)
                g.shape(c(limb([(s * 0.36, 0.03), (s * 0.5, 0.09)], [0.075, 0.07])), "straw", fine=True)
            g.shape(c(ellipse(0, -0.09, 0.17, 0.11)), crews[i % 6])
            g.shape(c(ellipse(0, -0.07, 0.075, 0.085)), crews[(i + 2) % 6], fine=True)
            g.shape(c(ellipse(0, 0.27, 0.07, 0.07)), crews[(i + 3) % 6], fine=True)
        # Toward the middle, light from the lamp on the water.
        for k in range(3):
            g.shape(wedge(x, y, 0.55 + 0.0, 1.02 - 0.12 * abs(k - 1), a - 2.6 + 3.2 * (k - 1), a + 2.6 + 3.2 * (k - 1), 3), "gold" if k == 1 else "straw", 0.16, fine=True)
    q = foils[0]
    g.clip = widened(q, 0.02)
    g.shape(g.clip, "gold", 0.1)
    g.shape(q.buffer(-0.02), "ruby", 0.1, diaper=lozenge(0.05))
    lamp(g, At(x, y - 0.21, 0.5), rays=18)
    marks = (small_fish, small_bell, small_lamp, small_boat)
    for i, q in enumerate(foils[1:]):
        c = q.centroid
        g.clip = widened(q, 0.02)
        r = min(c.x - q.bounds[0], c.y - q.bounds[1])
        g.shape(g.clip, "gold", 0.1)
        g.shape(q.buffer(-0.022), ("ruby", "blue")[i % 2], 0.1, diaper=lozenge(0.05))
        g.shape(ellipse(c.x, c.y, r * 0.58), "milk")
        marks[i % 4](g, At(c.x, c.y, r * 0.95))
    return g


def paint(name):
    kind = "tri" if "gallery" in name else name.split("_")[0]
    make = {"aisle": aisle, "chapel": aisle, "tri": gallery, "high": high, "east": aisle if name == "east_aisle" else east, "north": north, "rose": rose}[kind]
    make = {"east_aisle": aisle, "east": east}.get(name, make)
    kind = "aisle" if name in AISLES else kind
    g = gallery("gallery_6", True) if name == "gallery_6" else make(name)
    picture = g.finish()
    path = OUT / f"{name}.jpg"
    picture.save(path, quality=QUALITY[kind], optimize=True, subsampling=0 if kind == "aisle" else 2)
    return f"{name}: {picture.width} x {picture.height}, {path.stat().st_size // 1024} KB, {len(g.pieces)} pieces"


NAMES = [*AISLES, *[f"gallery_{i}" for i in range(1, 11)], "east_gallery", *[f"high_{i}" for i in range(1, 11)], "east", "north", "rose"]

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = [q for q in sys.argv[1:]] or NAMES
    with ProcessPoolExecutor(3) as pool:
        for line in pool.map(paint, wanted):
            print(line, flush=True)
