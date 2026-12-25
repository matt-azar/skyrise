#!/usr/bin/env python3
"""Shapes coats that hang by their collar from a hook, and a rubber boot. The hook is at 0 and they face +Z.

  tools/assets/hung_coats.py [NAME ...] [--sketch DIR]

Works as soft_toys.py does, with the same scale: 1.0 is 10 cm.
"""
from soft_toys import *


def coat(cloth, lining, button, long=10.4, wide=2.15, lapel=2.6, big_collar=False, belt=False, flaps=True, chest=False, double=False, tag=None, shine=1.0, folds=1.0, trim=None, faces=2000):
    """`lapel` is how far down the coat stands open. `trim` colors the collar."""
    trim = trim or cloth
    t = Toy((-3.6, -long - 0.4, -1.5), (3.6, 0.7, 2.1), 0.075)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    drop = np.clip(-y / long, 0, 1)
    w = np.interp(-y, [-0.2, 0.05, 0.4, 1.0, 1.9, 3.4, 5.0, long], [0.25, 0.42, 0.75, 1.35, wide * 0.8, wide * 0.8, wide * 0.84, wide])
    d = np.interp(-y, [-0.2, 0.05, 0.6, 1.8, 4.0, long], [0.22, 0.35, 0.55, 0.66, 0.68, 0.88])
    a = np.arctan2(x / w, z / d)
    wave = np.sin(a * 5 + 0.7 + drop * 1.3) * 0.6 + np.sin(a * 9 + 2.1) * 0.4
    back = np.where(z < 0, 0.45, 1.0)
    rr = np.hypot(x / w, z / d) / (1 + 0.17 * folds * drop ** 0.8 * wave * back)
    body = (rr - 1) * np.minimum(w, d) * 0.85
    body = np.maximum(body, np.maximum(-long - y + 0.05 * np.sin(a * 4), y - 0.12))
    t.clay.field = body.astype(np.float32)
    for s in (-1, 1): # Sleeves, a little bent, creased at the elbow
        path = [[1.0 * s, -0.95, 0.05, 0.42], [1.55 * s, -1.6, 0.08, 0.56], [1.95 * s, -3.2, 0.14, 0.52], [2.1 * s, -4.6, 0.26, 0.5], [2.12 * s, -5.9, 0.46, 0.5], [2.08 * s, -6.7, 0.58, 0.53]]
        t.clay.chain(path, 0.16)
    creases = 0.035 * folds * np.sin(y * 5.2 + x * 2.5 + z * 2) * np.exp(-((y + 4.1) / 1.3) ** 2) * (np.abs(x) > 1.45)
    t.clay.field += creases.astype(np.float32)
    for s in (-1, 1): # The hollow of each cuff
        t.clay.bone((2.07 * s, -6.62, 0.6), (2.05 * s, -7.3, 0.72), 0.4, 0.42, 0.03, carve=True)
        t.seam(lambda x, y, z: np.hypot(x - (1.12 + 0.12 * y) * s, 0) - 0.0, 0.07, 0.035, only=lambda x, y, z: np.minimum(-0.8 - y, y + 2.3))
    edge = 0.28 if double else 0.12
    open_ = -lapel
    t.clay.field += (np.clip(1 - np.abs(x - edge) / 0.09, 0, 1) * 0.09 * (z > 0.2) * (y < open_ + 0.2)).astype(np.float32) # Where it closes
    t.seam(lambda x, y, z: y + long - 0.35, 0.05, 0.02)
    front = lambda z: 0.12 - z
    if lapel > 1:
        gap = lambda x, y, z: np.maximum(np.maximum(np.abs(x) - 0.62 * np.clip((y - open_) / lapel, 0, 1), front(z)), open_ - y)
        t.mark(lambda x, y, z: -gap(x, y, z), lining, 0.05)
    t.mark(lambda x, y, z: (-long + 0.06) - y, lining, 0.05)
    for s in (-1, 1):
        t.mark(lambda x, y, z: 0.42 - np.sqrt((x - 2.06 * s) ** 2 + (y + 6.95) ** 2 + (z - 0.66) ** 2), lining, 0.05)
    if belt:
        t.seam(lambda x, y, z: y + 4.6, 0.5, 0.1)
    t.skin(cloth, faces, shine)
    thick = 0.075
    for s in (-1, 1):
        if lapel > 1: # Lapels, folded back
            def region(x, y, z):
                k = np.clip((y - open_) / lapel, 0, 1)
                inner, outer = 0.6 * k, 0.6 * k + 0.9 * np.sin(np.clip(k * 1.15, 0, 1) * math.pi * 0.62)
                return np.maximum(np.maximum(np.maximum(inner - x * s, x * s - outer), front(z)), np.maximum(open_ - y, y + 0.72)) * 0.8
            t.patch(region, trim, thick, 130, shine)
        high = 0.95 if big_collar else 0.62
        t.patch(lambda x, y, z: np.maximum(np.maximum(np.maximum(-0.35 + 0.35 * np.clip((y + 0.9) / 0.9, 0, 1) - x * s + 0.35 * (y < -0.1), y - 0.1), -high - 0.3 - y - 0.25 * x * s), np.maximum(-z - 0.1, np.abs(x) - 1.35)), trim, thick * 1.35, 130, shine)
        if flaps:
            t.patch(lambda x, y, z: np.maximum(np.maximum(np.abs(x * s - 1.05) - 0.52, np.abs(y + 6.15 + 0.12 * (x * s - 1.05)) - 0.2), front(z)), cloth, 0.12, 80, shine)
        t.patch(lambda x, y, z: np.maximum(np.maximum(np.abs(y + 6.45) - 0.24, 1.45 - x * s), np.where(z > -0.2, -1.0, 1.0)), trim, 0.05, 90, shine)
    if belt:
        t.patch(lambda x, y, z: np.maximum(np.abs(y + 4.6 + 0.05 * np.sin(x * 2)) - 0.17, np.abs(x) - 1.55), cloth, thick, 200, shine)
        t.out.box((0.52, 0.5, 0.08), (0.3, -4.6, 1.0), tone(button), 0.4, 0.03)
    if chest:
        t.patch(lambda x, y, z: np.maximum(np.maximum(np.abs(x - 0.95) - 0.42, np.abs(y + 3.0) - 0.48), front(z)), cloth, 0.1, 80, shine)
    n = 4
    for i in range(n): # Buttons
        by = open_ - 0.35 - i * (long * 0.56 - lapel * 0.4) / (n - 1)
        for bx in ((-0.42, 0.42) if double else (edge + 0.05,)):
            t.eye((bx + 0.0, by, 1.3), 0.13, button, out=-0.1, rough=0.35, sides=8)
    if tag:
        t.out.box((0.62, 0.2, 0.05), (0.95, -2.42, 0.78), tone(tag), 0.4, 0.015)
    t.out.tube(curve([(-0.2, -0.05, -0.1), (-0.12, 0.2, -0.05), (0.12, 0.2, -0.05), (0.2, -0.05, -0.1)], 3), [0.045], tone(lining), 0.9, 5) # The loop it hangs by
    return t.out


def raincoat(): return coat("8c7a50", "4e4434", "4a3626", belt=True, big_collar=True, lapel=2.3, shine=0.85)
def overcoat(): return coat("2f343c", "1c1d22", "15120f", double=True, big_collar=True, lapel=3.0, folds=0.8)
def child_coat(): return coat("7a2f2a", "3f2220", "d8c9a6", lapel=0.8, big_collar=True, wide=2.3)
def lab_coat(): return coat("e6e3d9", "b9b6ab", "f4f2ea", long=10.2, chest=True, lapel=2.7, tag="3a6a8a", folds=1.15, shine=0.95)
def oilskin(): return coat("c08f24", "5d4316", "c49a4a", long=11.0, wide=2.6, lapel=0.8, big_collar=True, shine=0.28, folds=1.1, trim="a5781c")


def folded():
    """A coat over an arm: folded twice, collar on top."""
    t = Toy((-2.3, -0.1, -1.7), (2.3, 1.7, 1.7), 0.06)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    for k, (h, w, d) in enumerate(((0.24, 1.75, 1.25), (0.62, 1.7, 1.2), (0.97, 1.55, 1.12))):
        cx = 0.05 * math.sin(k * 2.2)
        q = [np.abs(x - cx) - w, np.abs(y - h - 0.05 * np.sin(x * 1.7 + k) - 0.03 * np.sin(z * 3 + k)) - 0.06, np.abs(z) - d]
        out = np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - 0.14
        t.clay.field = np.minimum(t.clay.field, out).astype(np.float32) if k else out.astype(np.float32)
    t.clay.chain([[-1.1, 1.1, -0.7, 0.17], [-0.4, 1.17, 0.1, 0.19], [0.5, 1.15, 0.65, 0.2]], 0.1, 0.6, (0, 1, 0)) # A sleeve across the top
    t.clay.chain([[-0.75, 1.13, -0.95, 0.16], [0, 1.24, -1.05, 0.2], [0.75, 1.13, -0.95, 0.16]], 0.1, 0.6, (0, 1, 0))
    t.skin("b4b4b4", 900, 1.0)
    for i in range(2):
        t.eye((0.95, 1.4, 0.1 - i * 0.6), 0.12, "2a241e", out=-0.1, rough=0.4, sides=8)
    return t.out


def boot():
    """A rubber boot, 28 cm tall, its toe toward +Z. Gray, to be dyed."""
    t = Toy((-0.7, -0.05, -0.75), (0.7, 3.0, 2.1), 0.035)
    c = t.clay
    c.chain([[0, 0.5, 0, 0.42], [0, 1.2, -0.03, 0.42], [0, 2.0, 0.0, 0.47], [0, 2.78, 0.02, 0.52]], 0.08)
    c.chain([[0, 0.3, -0.1, 0.4], [0, 0.42, 0.45, 0.42], [0, 0.33, 0.95, 0.43], [0, 0.26, 1.35, 0.36]], 0.22)
    c.field = np.maximum(c.field, 0.12 - t.p[..., 1]).astype(np.float32)
    c.field = np.maximum(c.field, t.p[..., 1] - 2.8 - 0.04 * t.p[..., 2]).astype(np.float32)
    c.bone((0, 1.3, 0), (0, 3.1, 0.02), 0.34, 0.45, 0.02, carve=True)
    t.seam(lambda x, y, z: y - 0.95 + 0.35 * z, 0.09, 0.035, only=lambda x, y, z: z + 0.1)
    t.seam(lambda x, y, z: y - 1.2 + 0.25 * z, 0.08, 0.03, only=lambda x, y, z: z + 0.1)
    t.seam(lambda x, y, z: y - 2.62, 0.05, 0.02)
    t.mark(lambda x, y, z: np.minimum(0.4 - np.hypot(x, z - 0.02), y - 1.2), "3a3a38", 0.04)
    t.skin("b4b4b4", 720, 0.3)
    outline = [(0.4, -0.45), (0.0, -0.52), (-0.4, -0.45), (-0.44, 0.1), (-0.38, 0.5), (-0.47, 1.0), (-0.38, 1.45), (0, 1.75), (0.38, 1.45), (0.47, 1.0), (0.38, 0.5), (0.44, 0.1)]
    ring = curve([(x, 0, z) for x, z in outline] + [(0.4, 0, -0.45)], 2)[:-1]
    rows = [[p * k + (0, y, 0.6 * (1 - k)) for p in ring] for k, y in ((0.0, 0.0), (1.0, 0.0), (1.03, 0.03), (1.03, 0.17), (0.97, 0.2))]
    t.out.grid(rows, tone("3a3b3b"), 0.85, ring=True)
    return t.out


SETS = {"coats": ("hung_coats", "Coats hanging from hooks and one folded, and a rubber boot", {f.__name__: f for f in (raincoat, overcoat, child_coat, lab_coat, oilskin, folded, boot)})}

if __name__ == "__main__":
    main(SETS, "tools/assets/hung_coats.py")
