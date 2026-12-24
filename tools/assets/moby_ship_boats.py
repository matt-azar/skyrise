"""The Pequod's whaleboats, 7.2 m long. moby_ship_meshes.py runs this (`moby_ship_meshes.py boat`).

The bow is toward -z and y = 0 is the water. boat.glb has every part by name for a boat in use, and
boat_still.glb is the same boat with everything stowed, as one mesh, for hanging from davits.
"""
import math

import numpy as np

from moby_mesh import Mesh, smooth, tint_of, turn, write

LONG, WIDE = 3.6, 0.67
THWARTS = [-2.0, -1.2, -0.4, 0.4, 1.2] # Harpooneer, bow, midship, tub and after oarsman
SIDES = [1, -1, 1, -1, 1] # Which side each one's oar goes over
OUTSIDE, STRAKE, INSIDE, WOOD, OAR = "87908a", "5a2a24", "a08d70", "8a7558", "b09a74"
HEMP, IRON, BONE = "a08c66", "33353a", "cfc3a4"


def wide(t):
    return WIDE * np.sqrt(np.clip(1 - np.abs(t) ** 2.5, 0, 1))


def gunwale(t):
    return 0.40 + 0.30 * np.abs(t) ** 2.2 + 0.05 * np.clip(-t, 0, 1) ** 3


def keel(t):
    return -0.20 + 0.10 * np.abs(t) ** 3


def shell(out=0.0, n=29, k=11):
    """Rows from the bow aft, each from the port gunwale round the keel to starboard."""
    u = np.linspace(-1, 1, n)
    t = np.sign(u) * (1 - (1 - np.abs(u)) ** 1.7)
    v = np.linspace(-1, 1, 2 * k - 1)
    p = np.zeros((n, len(v), 3))
    for i, a in enumerate(t):
        up = np.abs(v) ** 1.7
        low, high = keel(a) - out, gunwale(a)
        across = np.sign(v) * (1 - (1 - np.abs(v)) ** 2.0) ** 0.75
        flare = 0.93 + 0.07 * np.abs(v)
        p[i, :, 0] = across * (wide(a) + out) * flare
        p[i, :, 1] = low + (high - low) * up
        p[i, :, 2] = a * (LONG + out) - np.sign(a) * 0.42 * abs(a) ** 6 * (1 - up)
    return t, p


def inner(z, y):
    """Half her width inside the planking at a height, so that nothing in her pokes through."""
    _, p = shell(-0.012)
    rows = np.array([[np.interp(y, r[:, 1], r[:, 2]), np.interp(y, r[:, 1], r[:, 0])] for r in p[:, 10:]])
    return float(np.interp(z, rows[:, 0], rows[:, 1]))


def hull():
    m = Mesh()
    t, p = shell(0.012)
    girth = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[14], axis=0), axis=1))])
    uv = np.dstack([p[..., 2], np.tile(girth, (len(t), 1))])
    c = np.tile(tint_of(OUTSIDE), (*p.shape[:2], 1)) * (0.92 + 0.12 * np.sin(p[..., 2] * 5)[..., None] * 0.5)
    c[:, [0, 1, -2, -1]] = tint_of(STRAKE)
    wet = np.clip((0.04 - p[..., 1]) / 0.1, 0, 1)[..., None]
    c = c * (1 - 0.35 * wet)
    m.grid(p, c, "planks", uv, flip=True)
    _, q = shell(-0.012)
    m.grid(q, INSIDE, "planks", uv + 0.6, flip=False)
    # Gunwales, risings and ribs
    for s in (0, -1):
        side = 1 if s else -1
        rail = np.array([a[s] for a in p])
        m.tube(rail + (0, 0.004, 0), 0.026, "6d5c48", sides=6, flat=1.3)
        rise = np.array([[side * (inner(a * LONG, 0.17) - 0.018), 0.17, a * LONG] for a in np.linspace(-0.72, 0.62, 13)])
        m.tube(rise, 0.017, WOOD, sides=5)
    for z in np.arange(-2.9, 2.95, 0.34):
        a = z / LONG
        j = np.argmin(np.abs(t - a))
        i0, i1 = (j, j + 1) if t[j] <= a else (j - 1, j)
        f = (a - t[i0]) / (t[i1] - t[i0])
        rib = q[i0] * (1 - f) + q[i1] * f
        m.tube(rib[1:-1:2] * (0.985, 1, 1) + (0, 0.006, 0), 0.012, WOOD, sides=4, caps=False)
    m.tube(np.stack([0 * t, keel(t) - 0.03, t * (LONG - 0.3)], 1), 0.026, "6d5c48", sides=6)
    for e in (-1, 1): # Stem and sternpost
        i = 0 if e < 0 else -1
        m.tube(p[i, 10:], 0.024, "6d5c48", sides=6)
        m.tube([p[i, -1] + (0, -0.03, 0), p[i, -1] + (0, 0.07, e * 0.01)], 0.026, "6d5c48", sides=6)
    # Floor boards
    for x in (-0.21, -0.07, 0.07, 0.21):
        m.box((0.135, 0.018, 4.3), (x, -0.07, -0.2), "8d7c62")
    # Bow box, the clumsy cleat with its thigh notch, stern sheets, the cuddy and loggerhead
    m.box((0.62, 0.02, 0.62), (0, 0.42, -2.92), WOOD)
    a = -2.42 / LONG
    for x in (-0.36, 0.36):
        m.box((0.40, 0.035, 0.26), (x * 0.80, float(gunwale(a)) - 0.03, -2.42), "7a664b")
    m.box((0.90, 0.03, 0.10), (0, float(gunwale(a)) - 0.035, -2.52), "7a664b")
    for i in range(4):
        m.box((0.22, 0.02, 0.72), (-0.345 + i * 0.23, 0.17, 2.02), WOOD)
    m.box((0.72, 0.02, 0.72), (0, 0.44, 2.86), WOOD)
    m.lathe([(0.0, 0), (0.05, 0), (0.042, 0.16), (0.042, 0.20), (0.062, 0.24), (0.062, 0.27), (0, 0.285)], (0.2, 0.45, 2.78), "4a3b2a", sides=10)
    # Chocks at the stem, with a bone pin to hold the line
    y = float(gunwale(-0.97))
    for x in (-0.055, 0.055):
        m.box((0.05, 0.11, 0.12), (x, y + 0.03, -3.52), "5b4c3a")
    m.tube([(-0.11, y + 0.09, -3.52), (0.12, y + 0.09, -3.52)], 0.009, BONE, "plain", 5)
    # Thole pins
    for z, s in zip(THWARTS, SIDES):
        x, y = lock(z, s)[:2]
        m.box((0.05, 0.03, 0.34), (x - s * 0.03, y - 0.02, z + 0.30), "5b4c3a")
        for d in (0.25, 0.35):
            m.tube([(x, y - 0.03, z + d), (x, y + 0.10, z + d)], 0.013, BONE, "plain", 6)
    # Steering brace on the sternpost
    m.tube([(-0.06, 0.74, 3.42), (-0.16, 0.78, 3.42), (-0.17, 0.70, 3.42), (-0.06, 0.66, 3.42)], 0.012, HEMP, "rope", 5)
    return m


def lock(z, s):
    """Where an oar rests: at the gunwale, a little aft of its oarsman's thwart (they face aft)."""
    a = (z + 0.30) / LONG
    return (s * float(wide(a)) * 1.0, float(gunwale(a)) + 0.035, z + 0.30)


def thwarts():
    m = Mesh()
    for z in THWARTS:
        w = 2 * min(inner(z - 0.1, 0.19), inner(z + 0.1, 0.19)) - 0.01
        m.box((w, 0.032, 0.21), (0, 0.205, z), "9b8a6d")
        for x in (-1, 1):
            m.box((0.05, 0.13, 0.17), (x * (w / 2 - 0.03), 0.275, z), "6d5c48")
    return m


def oar(long, inboard=0.95, blade=1.05):
    """Along +x outward, with its origin where it rests in the thole pins."""
    m = Mesh()
    m.tube([(-inboard, 0, 0), (-inboard + 0.16, 0, 0), (-inboard + 0.2, 0, 0), (0, 0, 0), (long - inboard - blade, 0, 0)], [0.017, 0.018, 0.028, 0.029, 0.023], OAR, sides=8)
    x0, x1 = long - inboard - blade - 0.05, long - inboard
    n = 7
    rows = []
    for i in range(n):
        f = i / (n - 1)
        w = 0.024 + 0.062 * min(1, f * 2.2)
        h = 0.021 - 0.014 * f
        rows.append([(x0 + (x1 - x0) * f, w * math.cos(q), h * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 9)[:-1]])
    m.grid(rows, "a4a094", closed=True, flip=True)
    m.tube([(-0.07, 0, 0), (0.09, 0, 0)], 0.034, "4a3524", "rope", 7) # Leather
    return m


def tub(radius, tall, rings):
    """A line tub, with its line laid down in it like a cheese."""
    m = Mesh()
    m.lathe([(radius * 0.93, 0), (radius, tall)], (0, 0, 0), "8b7a5e", sides=18)
    m.lathe([(radius, tall), (radius - 0.022, tall)], (0, 0, 0), "9b8a6d", sides=18)
    m.lathe([(radius - 0.022, tall), (radius - 0.03, tall - 0.12)], (0, 0, 0), "6d5c48", sides=18)
    for y in (0.05, tall - 0.07):
        m.lathe([(radius * 0.94 + 0.006 + y * 0.05, y), (radius * 0.94 + 0.008 + y * 0.05, y + 0.03)], (0, 0, 0), IRON, "plain", 18)
    m.lathe([(0, 0), (radius * 0.9, 0)], (0, tall - 0.075, 0), HEMP, "rope", 18, scale=(1, 1, 1))
    for i in range(rings):
        r = 0.05 + (radius - 0.075) * i / max(1, rings - 1)
        q = np.linspace(0, 2 * math.pi, 17)
        m.tube(np.stack([r * np.cos(q), np.full(17, tall - 0.066), r * np.sin(q)], 1), 0.013, HEMP, "rope", 5, caps=False)
    return m


def harpoon(lance=False):
    """Lying along z with the point at -z, 2.6 m over all, held at its middle."""
    m = Mesh()
    m.tube([(0, 0, 1.3), (0, 0, 0.3), (0, 0, -0.35)], [0.017, 0.02, 0.017], "7c6a4e", sides=7)
    m.tube([(0, 0, -0.30), (0, 0, -0.48), (0, 0, -0.52), (0, 0, -1.22)], [0.021, 0.016, 0.009, 0.007], IRON, "plain", 6)
    if lance:
        m.ball((0.028, 0.005, 0.075), (0, 0, -1.26), "8b8f93", sides=8)
    else: # One flue, hinged across the shank: Temple's toggle iron came later than her
        for s in (-1, 1):
            m.add("plain", [(0, 0.004, -1.34), (s * 0.062, 0, -1.17), (0, 0, -1.215), (0, -0.004, -1.34)], [[0, 1, 2], [3, 2, 1]], np.zeros((4, 2)), "8b8f93", [(0, 1, 0)] * 4)
            m.add("plain", [(0, 0.004, -1.34), (s * 0.062, 0, -1.17), (0, 0, -1.215)], [[0, 2, 1]], np.zeros((3, 2)), "6b6f73", [(0, -1, 0)] * 3)
    m.tube([(0.022, 0, -0.46), (0.024, 0.006, 0.1), (0.022, 0, 0.75)], 0.007, HEMP, "rope", 4, caps=False)
    return m


def keg(r, h, color="7d6a50"):
    m = Mesh()
    m.lathe([(0, 0), (r * 0.85, 0), (r, h * 0.35), (r, h * 0.65), (r * 0.85, h), (0, h)], (0, 0, 0), color, sides=12, sharp=60)
    for y in (0.1, 0.28, 0.72, 0.9):
        a = r * (0.85 + 0.15 * min(1, min(y, 1 - y) / 0.35)) + 0.004
        m.lathe([(a, h * y - 0.012), (a, h * y + 0.012)], (0, 0, 0), IRON, "plain", 12)
    return m


def piggin():
    m = Mesh()
    m.lathe([(0, 0), (0.09, 0), (0.105, 0.15), (0.095, 0.15), (0.085, 0.02), (0, 0.02)], (0, 0, 0), "8b7a5e", sides=12)
    m.box((0.05, 0.16, 0.014), (0, 0.2, 0.098), "8b7a5e")
    m.lathe([(0.099, 0.06), (0.1, 0.08)], (0, 0, 0), IRON, "plain", 12)
    return m


def line():
    """The whale line: from the tub aft round the loggerhead, and forward over the oars' looms to the bow."""
    m = Mesh()
    m.tube(smooth([(-0.05, 0.38, 0.86), (0.02, 0.52, 1.3), (0.12, 0.6, 2.5), (0.2, 0.66, 2.86), (0.27, 0.64, 2.77), (0.2, 0.63, 2.71), (0.13, 0.62, 2.79)], 5), 0.011, HEMP, "rope", 5)
    m.tube(smooth([(0.13, 0.62, 2.79), (0.03, 0.48, 1.8), (0.0, 0.42, 0.4), (0.03, 0.44, -1.2), (0.0, 0.52, -2.5), (0, 0.80, -3.5)], 5), 0.011, HEMP, "rope", 5)
    for k in range(4): # The box warp, coiled in the bow
        q = np.linspace(0, 2 * math.pi, 15)
        m.tube(np.stack([0.17 * np.cos(q), np.full(15, 0.445 + k * 0.018), -2.9 + 0.13 * np.sin(q)], 1), 0.010, HEMP, "rope", 4, caps=False)
    return m


def mast():
    """Mast, sprit and rolled sail as they lie in the boat, along z."""
    m = Mesh()
    m.tube([(0, 0, -2.1), (0, 0, 2.1)], [0.036, 0.026], "93805f", sides=8)
    n = 26
    z = np.linspace(-1.5, 1.7, n)
    tie = np.arange(n) % 5 == 0
    m.tube([(0.045, 0.03, q) for q in z], np.where(tie, 0.05, 0.066), "d5c7a8", "sail", 8)
    for q in z[tie]:
        m.tube([(0.03 + 0.066 * math.cos(a), 0.02 + 0.066 * math.sin(a), q) for a in np.linspace(0, 2 * math.pi, 9)], 0.007, HEMP, "rope", 4, caps=False)
    return m


def compass():
    m = Mesh()
    m.box((0.2, 0.13, 0.2), (0, 0.065, 0), "5b4c3a")
    m.lathe([(0.075, 0.0), (0.08, 0.012), (0.066, 0.012), (0.066, 0.004)], (0, 0.13, 0), "8c7038", "plain", 14)
    m.lathe([(0, 0), (0.066, 0)], (0, 0.134, 0), BONE, "plain", 14)
    return m


def rest():
    """The crotch that holds the live irons, beside the bow."""
    m = Mesh()
    y = float(gunwale(-0.42))
    m.tube([(0.50, y - 0.1, -1.5), (0.50, y + 0.32, -1.5)], 0.017, "5b4c3a", sides=6)
    for h in (0.14, 0.30):
        m.tube(smooth([(0.42, y + h + 0.06, -1.5), (0.50, y + h, -1.5), (0.58, y + h + 0.06, -1.5)], 3), 0.012, "5b4c3a", sides=5)
    return m


def main():
    fixed = hull()
    fixed.placed(thwarts())
    fixed.placed(rest())
    y = float(gunwale(-0.42))
    parts = {"Hull": (fixed, (0, 0, 0)), "Line": (line(), (0, 0, 0)),
             "TubLarge": (tub(0.29, 0.40, 8), (0, -0.05, 0.80)), "TubSmall": (tub(0.21, 0.32, 6), (0.0, -0.05, 1.58)),
             "Harpoon1": (harpoon(), (0.50, y + 0.165, -1.35)), "Harpoon2": (harpoon(), (0.50, y + 0.325, -1.35)),
             "Lance1": (harpoon(True), (-0.31, 0.27, -0.6)), "Lance2": (harpoon(True), (-0.25, 0.30, -0.5)),
             "Mast": (mast(), (0.33, 0.30, 0.0)), "Keg": (keg(0.13, 0.32), (0.3, 0.18, 2.12)), "Piggin": (piggin(), (-0.28, 0.18, 1.98)),
             "Compass": (compass(), (0.0, 0.18, 2.2))}
    long = [4.3, 4.9, 5.3, 4.9, 4.3]
    for i in range(5):
        parts[f"Oar{i + 1}"] = (oar(long[i]), lock(THWARTS[i], SIDES[i]))
    parts["SteeringOar"] = (oar(6.4, 1.7, 1.3), (-0.13, 0.76, 3.42))
    nodes = {}
    for id, (mesh, at) in parts.items():
        one = Mesh().placed(mesh, at if id not in ("Hull", "Line") else (0, 0, 0))
        nodes[id] = (one, at)
    write("moby_ship", "boat", nodes, bake=3)
    still = Mesh()
    for id, (mesh, at) in parts.items():
        if id.startswith("Oar") or id == "SteeringOar":
            continue
        still.placed(mesh, at)
    for i in range(5): # Oars stowed fore and aft on the thwarts
        still.placed(oar(long[i]), (-0.20 + 0.075 * i, 0.255 + 0.03 * (i % 2), -1.6 + 0.06 * i), turn(0, -90))
    still.placed(oar(6.4, 1.7, 1.3), (0.04, 0.36, -1.5), turn(0, -90))
    write("moby_ship", "boat_still", {"Boat": still}, bake=3)
