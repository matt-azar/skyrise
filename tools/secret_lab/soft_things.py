#!/usr/bin/env python3
"""Shapes the secret lab's clothes, bedding, sacks and typewriters into art/models/lab_things/.

  python3 tools/secret_lab/soft_things.py [--look FILE.jpg NAME ...]

Coats hang from their origin and face +Z. Everything else stands on y = 0, but the cardigan's origin is the
upper edge of the chair's back.
"""
import random
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / "blender"), str(Path(__file__).resolve().parents[1] / "hospital")]
import things
from clothes import *

DRAB, GRAY = "#5a5e54 r0.35", "#7c8176 r0.35"


def nest():
    """An army blanket pushed into a round nest, 0.9 across. Modeled at a third of its size."""
    t = Toy((-1.75, -.12, -1.95), (1.75, 1.0, 1.95), .055)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    a, r = np.arctan2(x, z), np.hypot(x / 1.45, z / 1.7)
    rim = np.exp(-((r - .74) / .2) ** 2) * (.3 + .09 * np.sin(a * 3 + 1) + .05 * np.sin(a * 7))
    folds = .055 * np.sin(a * 9 + r * 5) * np.clip(r * 1.5 - .3, 0, 1) + .03 * np.sin(x * 6 + z * 3) + .025 * np.sin(z * 8 - x * 4)
    high = .1 + rim + folds
    edge = (r - 1 - .05 * np.sin(a * 5 + .5) - .03 * np.sin(a * 11)) * 1.3
    t.clay.field = np.maximum(np.maximum((y - high) * .75, edge), -y).astype(np.float32)
    band = lambda x, y, z: z + .25 * np.sin(x * 1.3) + .3 * y
    for low, high_ in ((.95, 1.08), (1.2, 1.33)):
        t.mark(lambda x, y, z: np.minimum(band(x, y, z) - low, high_ - band(x, y, z)), "d9c79a", .03)
    t.skin("8a5648", 1500, .95)
    return t.out


def sack(cloth="b8a47a", tie="6a5230"):
    """A burlap sack, tied at the neck, 0.42 tall."""
    t = Toy((-2.1, -.05, -1.8), (2.1, 4.5, 1.8), .07)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    a = np.arctan2(x, z)
    w = np.interp(y, [0, .2, 1.0, 2.0, 2.8, 3.2, 3.42, 3.6, 4.0, 4.3], [1.35, 1.65, 1.85, 1.75, 1.2, .55, .3, .38, .72, .85])
    d = np.interp(y, [0, .2, 1.0, 2.0, 2.8, 3.2, 3.42, 3.6, 4.0, 4.3], [1.15, 1.45, 1.6, 1.5, 1.0, .5, .3, .34, .5, .55])
    gather = np.clip((y - 1.6) / 1.6, 0, 1)
    wave = (.03 + .13 * gather) * (np.sin(a * 7 + .5) * .6 + np.sin(a * 12 + 2) * .4) + .03 * np.sin(y * 3 + a * 2)
    q = (np.hypot(x / w, z / d) / (1 + wave) - 1) * np.minimum(w, d) * .75
    t.clay.field = np.maximum(np.maximum(q, y - 4.2 - .1 * np.sin(a * 4)), -y).astype(np.float32)
    t.clay.bone((0, 3.9, 0), (0, 4.5, 0), .3, .55, .05, .7, (0, 0, 1), carve=True)
    t.seam(lambda x, y, z: np.abs(x) - 1.6 + .1 * y, .06, .04, only=lambda x, y, z: 2.6 - y)
    t.skin(cloth, 1100, .95)
    t.out.tube([(.36 * math.sin(k), 3.42 + .03 * (k > 6.2), .36 * math.cos(k)) for k in np.linspace(0, 12.6, 25)], [.05], tone(tie), .95, 5)
    t.thread([(.1, 3.42, .38), (.25, 3.2, .6), (.3, 2.8, .85)], .045, tie, .95, False)
    return t.out


def cap():
    """An officer's peaked cap in olive, without a badge. It stands on its band."""
    t = Toy((-1.5, -.15, -1.5), (1.5, 1.4, 1.85), .042)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    r = np.hypot(x, z * .92)
    lean = y - .13 * (z + 1) * np.clip(y - .4, 0, 1)
    half = np.interp(lean, [0, .44, .5, .82, .95, 1.02], [.93, .95, .97, 1.24, 1.2, .9])
    crown = np.maximum(np.maximum((r - half) * .8, lean - 1.0 + .06 * np.exp(-(r / .5) ** 2)), -y)
    t.clay.field = crown.astype(np.float32)
    t.seam(lambda x, y, z: y - .47, .04, .045)
    t.seam(lambda x, y, z: y - .13 * (z + 1) * np.clip(y - .4, 0, 1) - .84, .035, .03)
    t.mark(lambda x, y, z: .47 - y, "46452f", .02)
    t.skin("5c5a40", 900, .95)
    # The peak and its strap
    m = toys.Mesh()
    rows = []
    for u in np.linspace(0, 1, 5):
        rows.append([(math.sin(k) * (.93 + .1 * u), .1 - .24 * u * math.cos(k * .9) ** .6 - .03 * abs(math.sin(k)) * u, math.cos(k) * (1.0 + .5 * u * math.cos(k) ** .7)) for k in np.linspace(-1.12, 1.12, 13)])
    m.grid(rows, tone("2c1d12"), .35)
    m.grid([[(px, py - .035, pz) for px, py, pz in row] for row in rows], tone("2c1d12"), .35, flip=True)
    m.grid([rows[-1], [(px, py - .035, pz) for px, py, pz in rows[-1]]], tone("2c1d12"), .35)
    t.out.place(m, (0, 0, 0), 0)
    t.out.tube([(math.sin(k) * 1.0, .17, math.cos(k) * 1.06) for k in np.linspace(-1.25, 1.25, 11)], [.045], tone("3a2616"), .35, 5)
    for s in (-1, 1):
        t.out.ball(np.array([math.sin(1.25) * 1.0 * s, .17, math.cos(1.25) * 1.08]), .07, tone("b08d4a"), .35, 7)
    return t.out


def geranium():
    """A geranium for a pot 0.2 across: round scalloped leaves on long stalks and three heads of red flowers. Stands on the soil."""
    dice = random.Random(12)
    m = toys.Mesh()
    for i in range(19):  # Leaves, the oldest lowest and furthest out
        a, u = i * 2.4, i / 18
        out, high = 1.35 - .8 * u + dice.uniform(-.1, .1), .55 + 1.45 * u + dice.uniform(-.12, .12)
        head = np.array([math.sin(a) * out, high, math.cos(a) * out])
        m.tube(things.curve([(0, .1 + .5 * u, 0), (head[0] * .55, high * .75, head[2] * .55), tuple(head)], 4), [.035, .022], tone("6f8a44"), .75, 5)
        up = np.array([math.sin(a) * .5, 1, math.cos(a) * .5])
        up /= np.linalg.norm(up)
        side = np.cross(up, [math.sin(a + 1.6), 0, math.cos(a + 1.6)])
        side /= np.linalg.norm(side)
        basis, wide = np.stack([side, up, np.cross(side, up)], 1), dice.uniform(.36, .5) * (1.15 - .3 * u)
        rings = []
        for r, lift in ((.02, .0), (.5, .05), (.75, .07), (1.0, .03)):
            row = []
            for k in range(14):
                b = .25 + (math.tau - .5) * k / 13
                edge = r * wide * (1 + (.09 * abs(math.sin(k * math.pi / 2)) if r > .9 else 0))
                row.append(head + basis @ np.array([math.sin(b) * edge, lift * wide * 2 + .035 * math.cos(b * 7) * r, math.cos(b) * edge]))
            rings.append(row)
        green = tone(("4d7338", "557d3c", "5f8842")[i % 3])
        for (one, two), color in zip(zip(rings, rings[1:]), (green, green * .72, green * 1.08)):  # The darker ring that the leaf has
            m.grid([one, two], color, .75)
            m.grid([one, two], color * .8, .75, flip=True)
    for a, out, high in ((.6, .35, 2.75), (2.8, .55, 2.5), (4.7, .5, 2.95)):
        head = np.array([math.sin(a) * out, high, math.cos(a) * out])
        m.tube(things.curve([(0, .7, 0), (head[0] * .7, high * .6, head[2] * .7), tuple(head - (0, .22, 0))], 5), [.035, .028], tone("6f8a44"), .75, 5)
        for k in range(11):
            y = 1 - 1.35 * (k + .5) / 11
            r, b = math.sqrt(1 - y * y), k * 2.4
            up = np.array([math.sin(b) * r, y, math.cos(b) * r])
            side = np.cross(up, [0, 0, 1.0] if abs(up[2]) < .9 else [1.0, 0, 0])
            side /= np.linalg.norm(side)
            at = head + up * .27
            m.tube([head - (0, .2, 0), at], [.012], tone("6f8a44"), .75, 4)
            things.petal_ring(m, at, np.stack([side, up, np.cross(side, up)], 1), 5, .01, .17, .15, .03, ("b8301e", "c43a26", "a82a1c")[k % 3], k)
    return m


def lettered(row): return [-.125 + i * .0225 + row * .006 for i in range(11)]


MAKE = {
    "coat_rain": lambda: tailored("8c8063", "4e4434", 1.0, "3a2c1c", belt=True),
    "coat_officer": lambda: tailored("5a5a48", "3a3a2c", 1.08, "b08d4a", belt=True, double=True),
    "coat_lab": lambda: tailored("e6e3d9", "a5a398", 1.0, "f4f2ea", pocket="31506b"),
    "coat_yellow": lambda: tailored("d8a81c", "8a6a14", 1.0, "4a3a14", wide=1.08, rough=.4),
    "cardigan": lambda: soft(over_chair("5d6d5c", seed=1.0, half=1.02)),
    "slippers": lambda: soft(mules("8a3a2a", "3a2a1c", "cdbb98", .1, .03, .5)),
    "blanket": lambda: striped(.4, .3, 3, .022, "7c7a70", 7, [(.8, .88, "e0dccf")]),
    "pillow": lambda: soft(pillow(.42, .3, .11, "d8d2c0")),
    "nest": lambda: soft(nest(), scale=2.9),
    "sack": lambda: soft(sack()),
    "cap": lambda: soft(cap()),
    "geranium": lambda: soft(geranium()),
    "typewriter": lambda: things.typewriter(.36, .175, -.15, .142, ((.045, .118), (.1155, .1)), DRAB, (-.063, .17), lettered, .046),
}


if __name__ == "__main__":
    start()
    words = sys.argv[1:]
    looks = words.index("--look") if "--look" in words else -1
    chosen = words[looks + 2:] if looks >= 0 else []
    nodes = {name: make() for name, make in MAKE.items() if not chosen or any(c in name for c in chosen)}
    if looks >= 0:
        sheet_of(nodes, words[looks + 1], 5, 400)
    else:
        pack("art/models/lab_things", nodes, "The secret lab's coats, bedding, sacks and typewriter", "tools/secret_lab/soft_things.py")
