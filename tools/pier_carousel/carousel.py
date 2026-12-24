#!/usr/bin/env python3
"""Builds the Grand Carousel's frame, its band organ and the Captive Airships into art/models/pier_carousel/.

  tools/pier_carousel/carousel.py [--sketch DIR]

The carousel is ten equal sections. A section's middle looks along +X, and it goes toward -Z.
Pieces whose name ends in "-pictures" show parts of pictures.png (see art.py).
"""
import sys
from sculpt import *
from art import PLACES, SIZE
from animals import GOLD, BRASS, P

CREAM, CORAL, TEAL, BUTTER, NAVY = rgb("cfc0a0"), rgb("a8503f"), rgb("4b7f79"), rgb("c9a05a"), rgb("2a3752")
WOOD, DARK, IRON, RUST = rgb("8d7f6b"), rgb("2a231d"), rgb("3f3d3b"), rgb("7a4027")
DECK, SWEEP, BOARD = 0.30, 3.30, 4.10 # Heights of the deck and the cranks, and how far out the boards are.
OUTER, INNER = 3.42, 2.45 # The two rows of animals.
HALF = math.radians(18)
dice = np.random.default_rng(4)


def picture(mesh, id, corners, crop=(0, 0, 1, 1), normal=None):
    """Part of the sheet on a flat piece: bottom left, bottom right, top right, top left as seen from its front."""
    x, y, w, h = PLACES[id]
    a, b, c, d = crop
    pad = 3
    left, right, top, bottom = [(x + pad + (w - 2 * pad) * v) / SIZE for v in (a, c)] + [(y + pad + (h - 2 * pad) * v) / SIZE for v in (b, d)]
    mesh.quad(corners, CREAM, uv=[(left, bottom), (right, bottom), (right, top), (left, top)], normal=normal)


def around(mesh, section, count=10, offset=0.0):
    for k in range(count):
        mesh.place(section, yaw=360 / count * k + offset)


def facing_x(x, y0, y1, half):
    """The corners of an upright piece that looks along +X."""
    return np.array([(x, y0, half), (x, y0, -half), (x, y1, -half), (x, y1, half)])


def rotor():
    whole, pictures = Mesh(), Mesh()
    t = math.tan(HALF)
    for k in range(10):
        m, art = Mesh(), Mesh()
        # Deck
        r = 1.0
        while r < BOARD - 0.06:
            wide = min(0.19, BOARD - 0.05 - r)
            tone = WOOD * dice.uniform(0.72, 1.08) * (0.86 if r > 3.2 or 2.2 < r < 2.7 else 1.0)
            if dice.random() < 0.05:
                tone = rgb("a08a5e") # A board somebody replaced
            y = DECK + dice.uniform(-0.002, 0.002)
            m.quad([(r, y, r * t), (r + wide - 0.007, y, (r + wide - 0.007) * t), (r + wide - 0.007, y, -(r + wide - 0.007) * t), (r, y, -r * t)], tone, LEATHER, rub=0.75)
            r += wide
        m.quad([(0.9, DECK - 0.012, 0.9 * t), (BOARD, DECK - 0.012, BOARD * t), (BOARD, DECK - 0.012, -BOARD * t), (0.9, DECK - 0.012, -0.9 * t)], DARK)
        m.box((0.07, 0.05, 2 * BOARD * t + 0.02), (BOARD - 0.02, DECK - 0.022, 0), BRASS * 0.8, GILT, 0.01, rub=0.9)
        m.quad(facing_x(BOARD - 0.03, 0.02, DECK - 0.04, BOARD * t), CORAL if k % 2 else TEAL)
        for z in np.linspace(-1.05, 1.05, 4):
            m.ball((BOARD - 0.03, 0.15, z), 0.09, GOLD, GILT, 8, (0.18, 0.7, 1.6))
        # Rounding boards
        y0, y1, half = 3.26, 4.12, BOARD * t
        m.box((0.04, y1 - y0, 2 * half), (BOARD, (y0 + y1) / 2, 0), CREAM * 0.8)
        if k % 2 == 0:
            picture(art, f"scene_{k // 2}", facing_x(BOARD + 0.024, y0 + 0.07, y1 - 0.13, half - 0.11))
        else:
            picture(art, "mirror_1" if k % 4 == 1 else "mirror_0", facing_x(BOARD + 0.024, y0 + 0.07, y1 - 0.13, 0.52), (0.03, 0.2, 0.97, 0.72))
            for s in (-1, 1):
                picture(art, "organ_0", facing_x(BOARD + 0.024, y0 + 0.07, y1 - 0.13, 0.33) - np.array([0, 0, s * 0.9]), (0.03 if s > 0 else 0.62, 0.04, 0.38 if s > 0 else 0.97, 0.98))
                m.box((0.05, y1 - y0 - 0.12, 0.05), (BOARD + 0.03, (y0 + y1) / 2 - 0.03, s * 0.545), GOLD, GILT, 0.015)
        for y in (y0 + 0.035, y1 - 0.1):
            m.box((0.07, 0.07, 2 * half - 0.04), (BOARD + 0.03, y, 0), GOLD, GILT, 0.022)
            m.box((0.09, 0.022, 2 * half), (BOARD + 0.03, y + (0.045 if y > 3.6 else -0.045), 0), CORAL if k % 2 else TEAL, bevel=0.006)
        # The back of the board, seen by riders
        m.quad(facing_x(-BOARD + 0.025, y0, y1, half) * np.array([-1, 1, -1]), rgb("6e5b45"))
        for s in (-1, 1):
            m.box((0.05, y1 - y0 - 0.08, 0.06), (BOARD + 0.02, (y0 + y1) / 2 - 0.04, s * (half - 0.05)), GOLD, GILT, 0.015)
        # A carved shell where two boards meet
        corner = Mesh()
        R = BOARD / math.cos(HALF)
        corner.ball((R + 0.03, 3.72, 0), 0.13, CREAM, PAINT, 10, (0.42, 1.55, 1.0))
        corner.ball((R + 0.075, 3.74, 0), 0.075, rgb("a02c2c") if k % 3 == 0 else rgb("2c6f74"), GLASS, 10, (0.4, 1.3, 1.0))
        for a in np.linspace(-0.6, math.pi + 0.6, 9):
            corner.lock([(R + 0.03, 3.72 + 0.1 * math.sin(a), 0.07 * math.cos(a)), (R + 0.07, 3.72 + 0.2 * math.sin(a), 0.13 * math.cos(a)), (R + 0.035, 3.72 + 0.27 * math.sin(a), 0.17 * math.cos(a))], 0.055, 0.03, GOLD, [1, 0, 0], GILT, 5, 2)
        for s in (-1, 1):
            corner.tube([(R + 0.05, 3.5 - 0.16 * q + 0.05 * math.cos(q * 5), s * (0.05 + 0.07 * math.sin(q * 5))) for q in np.linspace(0, 1, 8)], [0.026, 0.01], GOLD, GILT, 5)
        m.place(corner, yaw=18)
        # Canopy: four stripes to a section
        rim = [(1.0, 4.14), (0.72, 4.63), (0.46, 5.02), (0.2, 5.4), (0.075, 5.66)]
        edge = BOARD + 0.1
        cuts = np.linspace(edge * t, -edge * t, 5)
        for j in range(4):
            tone = (rgb("9d4437") if j % 2 else rgb("d3c4a2")) * dice.uniform(0.86, 1.06)
            if (k, j) == (3, 2):
                tone = rgb("5d7f78") # Mended with what there was
            for a, b in zip(rim, rim[1:]):
                for u0, u1, sag0, sag1 in ((0, 0.5, 0, 1), (0.5, 1, 1, 0)):
                    z0, z1 = cuts[j] + (cuts[j + 1] - cuts[j]) * u0, cuts[j] + (cuts[j + 1] - cuts[j]) * u1
                    drop = lambda s, on: 0.05 * on * math.sin(math.pi * min((1 - s) * 1.1, 1))
                    q = np.array([(edge * a[0], a[1] - drop(a[0], sag0), z0 * a[0]), (edge * a[0], a[1] - drop(a[0], sag1), z1 * a[0]), (edge * b[0], b[1] - drop(b[0], sag1), z1 * b[0]), (edge * b[0], b[1] - drop(b[0], sag0), z0 * b[0])])
                    m.quad(q, tone * (1.0 if u0 else 0.96), LEATHER, open_=1.0, rub=0.1)
                    if (k, j, a[0]) in ((0, 1, 0.72), (7, 2, 1.0), (5, 0, 0.46)) and not u0: # Patches
                        mid = q.mean(0)
                        m.quad(mid + (q - mid) * (0.62, 1, 0.8) * 1.1 + np.array([0, 0.012, 0]) , rgb("8d8468") if j % 2 else rgb("7a5a48"), LEATHER, rub=0.4)
                    m.quad(q[::-1] - np.array([0, 0.012, 0]), tone * 0.55, LEATHER, open_=0.75, rub=0.1)
            for h in range(2): # Scallops
                z0, z1 = cuts[j] + (cuts[j + 1] - cuts[j]) * h / 2, cuts[j] + (cuts[j + 1] - cuts[j]) * (h + 1) / 2
                if (k, j, h) in ((1, 1, 0), (6, 3, 1), (6, 3, 0)):
                    continue # Torn off
                mid, wide = (z0 + z1) / 2, abs(z1 - z0) / 2 * 0.97
                flap = [(edge + 0.012, 4.145, mid + wide), (edge + 0.03, 4.04, mid + wide)] + [(edge + 0.035 + 0.01 * math.sin(a), 4.04 - 0.1 * math.sin(a), mid + wide * math.cos(a)) for a in np.linspace(0.4, math.pi - 0.4, 6)] + [(edge + 0.03, 4.04, mid - wide), (edge + 0.012, 4.145, mid - wide)]
                m.quad(flap, tone, LEATHER, normal=(0.98, 0.17, 0), rub=0.1)
                m.quad((np.array(flap) - np.array([0.006, 0, 0]))[::-1], tone * 0.6, LEATHER, normal=(-1, 0, 0), rub=0.1)
        m.tube([(edge + 0.01, 4.15, edge * t), (edge + 0.01, 4.15, -edge * t)], 0.022, GOLD, GILT, 6)
        # Frame under the canopy
        beam = Mesh()
        beam.box((3.3, 0.11, 0.07), (2.45, SWEEP + 0.15, 0), TEAL * 0.85, bevel=0.01, open_=0.8)
        beam.tube([(0.35, 5.3, 0), (4.15, SWEEP + 0.24, 0)], 0.02, IRON, GILT, 6, open_=0.8)
        beam.box((0.09, 0.05, 0.12), (4.05, SWEEP + 0.07, 0), IRON, GILT)
        beam.tube([(4.02, DECK - 0.02, 0), (4.02, SWEEP + 0.1, 0)], 0.015, BRASS, GILT, 8)
        for y in (DECK, 1.35, SWEEP - 0.1):
            beam.turned([[0.016, -0.025], [0.03, 0], [0.016, 0.025]], GOLD, GILT, 8, (4.02, y + 0.02, 0))
        m.place(beam, yaw=18)
        for x in (1.35, 2.93, 3.92):
            m.box((0.05, 0.09, 2 * x * t), (x, SWEEP + 0.16, 0), WOOD * 0.62, LEATHER, open_=0.8)
        for x in (INNER, OUTER) if k % 5 != 2 else (): # Bearings and brass sleeves
            for z in (-0.0,):
                m.turned([[0.062, 0.0], [0.062, 0.012], [0.036, 0.022], [0.034, 0.05]], BRASS, GILT, 12, (x, DECK, z), rub=0.8)
            m.box((0.05, 0.16, 0.07), (x - 0.16, SWEEP + 0.07, 0), IRON, GILT, open_=0.85)
            m.box((0.05, 0.16, 0.07), (x + 0.16, SWEEP + 0.07, 0), IRON, GILT, open_=0.85)
        whole.place(m, yaw=36 * k)
        pictures.place(art, yaw=36 * k)
    # The hub
    whole.turned([[0.55, SWEEP - 0.02], [0.62, SWEEP], [0.62, SWEEP + 0.09], [0.5, SWEEP + 0.14], [0.16, SWEEP + 0.2], [0.13, 5.5], [0.0, 5.5]], IRON, GILT, 24, open_=0.75)
    for k in range(40): # Teeth
        a = k * math.tau / 40
        whole.box((0.05, 0.05, 0.05), (0.64 * math.cos(a), SWEEP + 0.045, 0.64 * math.sin(a)), IRON * 1.2, GILT, turn=[[math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]], open_=0.8)
    whole.turned([[0.36, 5.6], [0.38, 5.66], [0.3, 5.7], [0.14, 5.74], [0.1, 5.8], [0.17, 5.86], [0.19, 5.93], [0.12, 6.02], [0.03, 6.08], [0.012, 6.2], [0.0, 6.24]], GOLD, GILT, 16, sharp=False)
    return whole, pictures


def drum():
    m, art = Mesh(), Mesh()
    A = 1.08
    t = math.tan(HALF)
    for k in range(10):
        q, p = Mesh(), Mesh()
        half = A * t
        q.quad(facing_x(A, DECK, 3.2, half), TEAL * 0.9 if k % 2 else CREAM * 0.92)
        q.box((0.08, 0.34, 2 * half + 0.02), (A + 0.02, DECK + 0.17, 0), CORAL, bevel=0.015)
        q.box((0.12, 0.05, 2 * half + 0.05), (A + 0.03, DECK + 0.36, 0), GOLD, GILT, 0.015)
        if k % 2:
            picture(p, f"panel_{(k // 2) % 3}", facing_x(A + 0.012, 0.82, 2.18, half - 0.045), (0.02, 0.01, 0.98, 0.99))
        else:
            picture(p, f"mirror_{k // 2 % 2}", facing_x(A + 0.012, 0.82, 2.18, half - 0.045), (0.12, 0.0, 0.62, 1.0) if k % 4 else (0.35, 0.0, 0.88, 1.0))
        picture(p, "mirror_1" if k % 2 else "mirror_0", facing_x(A + 0.012, 2.36, 2.8, half - 0.045), (0.05, 0.3, 0.95, 0.85))
        for y0, y1 in ((0.8, 2.2), (2.34, 2.82)):
            for y in (y0, y1):
                q.box((0.045, 0.04, 2 * half - 0.05), (A + 0.018, y, 0), GOLD, GILT, 0.014)
            for s in (-1, 1):
                q.box((0.045, y1 - y0, 0.04), (A + 0.018, (y0 + y1) / 2, s * (half - 0.03)), GOLD, GILT, 0.014)
        q.box((0.16, 0.07, 2 * half + 0.07), (A + 0.06, 2.97, 0), CORAL, bevel=0.02)
        q.box((0.24, 0.06, 2 * half + 0.1), (A + 0.09, 3.04, 0), GOLD, GILT, 0.02)
        for j in range(4): # Dentils
            q.box((0.05, 0.05, 0.05), (A + 0.09, 2.905, (j - 1.5) * 0.17), GOLD, GILT, 0.008)
        q.quad([(0, 3.07, 0), (A + 0.2, 3.07, (A + 0.2) * t), (A + 0.2, 3.07, -(A + 0.2) * t)], DARK)
        m.place(q, yaw=36 * k)
        art.place(p, yaw=36 * k)
    return m, art


AMP = 0.17


def crank():
    """One section's crankshaft along +X. The outer throw is up and the inner one down."""
    m = Mesh()
    steel = rgb("77726a")
    at = 0.62
    for x, s in ((INNER, -1), (OUTER, 1)):
        m.tube([(at, 0, 0), (x - 0.05, 0, 0)], 0.017, steel, GILT, 7, open_=0.85, caps=True)
        for q in (-0.05, 0.05):
            m.box((0.018, AMP + 0.06, 0.05), (x + q, s * AMP / 2, 0), steel, GILT, open_=0.85)
        m.tube([(x - 0.05, s * AMP, 0), (x + 0.05, s * AMP, 0)], 0.018, BRASS, GILT, 7)
        m.turned([[0.034, -0.03], [0.034, 0.02], [0.02, 0.035]], BRASS, GILT, 8, (x, s * AMP - 0.0, 0))
        at = x + 0.05
    m.tube([(at, 0, 0), (3.95, 0, 0)], 0.017, steel, GILT, 7, open_=0.85, caps=True)
    m.turned([[0.03, -0.09], [0.1, -0.07], [0.1, -0.03], [0.05, 0.0]], IRON, GILT, 12)
    p, n, c, u, f = m.all()
    cog = len(p) - 3 * 24 # The bevel wheel lies on the shaft.
    p[cog:], n[cog:] = p[cog:][:, [1, 0, 2]] * (1, -1, 1) + (0.72, 0, 0), n[cog:][:, [1, 0, 2]] * (1, -1, 1)
    out = Mesh()
    out.add(p, n, c, u, f)
    return out


def organ():
    """The band organ, 2.3 m wide, looking toward +Z with its back at z -0.45."""
    m, art = Mesh(), Mesh()
    front = 0.34
    def flat(id, x, y, w, h, z, crop=(0, 0, 1, 1)):
        picture(art, id, [(x - w / 2, y, z), (x + w / 2, y, z), (x + w / 2, y + h, z), (x - w / 2, y + h, z)], crop)
    m.box((2.36, 0.12, 0.86), (0, 0.06, 0), CORAL * 0.9, bevel=0.02)
    m.box((2.24, 0.86, 0.72), (0, 0.55, -0.02), CREAM, bevel=0.02)
    m.box((2.36, 0.06, 0.84), (0, 1.0, 0), GOLD, GILT, 0.02)
    for x, id in ((-0.755, "organ_0"), (0, "organ_1"), (0.755, "organ_2")):
        flat(id, x, 0.32, 0.68, 0.44, front + 0.012)
        for y in (0.3, 0.78):
            m.box((0.74, 0.035, 0.035), (x, y, front + 0.012), GOLD, GILT, 0.012)
        for s in (-1, 1):
            m.box((0.035, 0.5, 0.035), (x + s * 0.36, 0.54, front + 0.012), GOLD, GILT, 0.012)
    m.box((2.2, 1.6, 0.08), (0, 1.86, -0.4), TEAL * 0.8, open_=0.7) # Back of the stage
    m.box((2.2, 0.05, 0.6), (0, 1.055, -0.1), WOOD * 0.7, LEATHER, open_=0.8)
    # Side towers with twisted columns
    for s in (-1, 1):
        m.box((0.36, 1.62, 0.52), (s * 0.95, 1.84, -0.12), CREAM, bevel=0.02)
        flat("panel_1" if s < 0 else "panel_0", s * 0.95, 1.25, 0.28, 0.62 * 0.9, 0.145, (0.02, 0.1, 0.98, 1.0))
        picture(art, f"mirror_{(s + 1) // 2}", [(s * 0.95 - 0.13, 1.9, 0.145), (s * 0.95 + 0.13, 1.9, 0.145), (s * 0.95 + 0.13, 2.45, 0.145), (s * 0.95 - 0.13, 2.45, 0.145)], (0.1, 0.1, 0.5, 0.95))
        for y, h in ((1.23, 0.6), (1.88, 0.59)):
            for q in (-1, 1):
                m.box((0.03, h, 0.03), (s * 0.95 + q * 0.145, y + h / 2, 0.145), GOLD, GILT, 0.01)
                m.box((0.31, 0.03, 0.03), (s * 0.95, y + h / 2 + q * h / 2, 0.145), GOLD, GILT, 0.01)
        for x in (s * 0.735,):
            rows = [[(x + (0.036 + 0.012 * math.cos(2 * (a - h * 14))) * math.cos(a), h, 0.2 + (0.036 + 0.012 * math.cos(2 * (a - h * 14))) * math.sin(a)) for a in np.arange(10) / 10 * math.tau] for h in np.linspace(1.2, 2.5, 30)]
            m.grid(rows, CORAL, ring=True, flip=True)
            for y in (1.12, 2.55):
                m.turned([[0.07, -0.05], [0.075, -0.02], [0.05, 0.0], [0.075, 0.02], [0.07, 0.05]], GOLD, GILT, 12, (x, y, 0.2))
        m.box((0.46, 0.08, 0.66), (s * 0.95, 2.69, -0.07), GOLD, GILT, 0.025)
        m.ball((s * 0.95, 2.86, 0.0), 0.12, GOLD, GILT, 12, (1, 1.15, 1))
        m.turned([[0.06, 0], [0.03, 0.05], [0.045, 0.08], [0.012, 0.15], [0, 0.2]], GOLD, GILT, 10, (s * 0.95, 2.97, 0))
    # An arched top with a crest of plumes
    for k in range(14):
        a0, a1 = math.pi * k / 14, math.pi * (k + 1) / 14
        ring = lambda a, r: (r * 0.8 / 0.8 * math.cos(a) * 1.0, 2.6 + r * 0.78 * math.sin(a))
        o0, o1, i0, i1 = ring(a0, 0.86), ring(a1, 0.86), ring(a0, 0.72), ring(a1, 0.72)
        m.quad([(*i0, 0.2), (*o0, 0.2), (*o1, 0.2), (*i1, 0.2)], CORAL if k % 2 else CREAM)
        m.quad([(*i1, 0.2), (*i1, -0.38), (*i0, -0.38), (*i0, 0.2)][::-1], TEAL * 0.8, open_=0.8, normal=(-math.cos(a0), -math.sin(a0), 0))
        m.quad([(*o0, 0.2), (*o0, -0.38), (*o1, -0.38), (*o1, 0.2)], CREAM * 0.8, normal=(math.cos(a0), math.sin(a0), 0))
        m.quad([(*ring(a1, 0.73), -0.36), (0, 2.6, -0.36), (*ring(a0, 0.73), -0.36)][::-1], NAVY, normal=(0, 0, 1), open_=0.75)
    m.tube([(0.86 * math.cos(a), 2.6 + 0.67 * math.sin(a), 0.2) for a in np.linspace(0, math.pi, 25)], 0.026, GOLD, GILT, 6)
    m.tube([(0.72 * math.cos(a), 2.6 + 0.56 * math.sin(a), 0.2) for a in np.linspace(0, math.pi, 25)], 0.018, GOLD, GILT, 6)
    for a in np.linspace(0.5, math.pi - 0.5, 9):
        m.lock([(0.84 * math.cos(a), 2.6 + 0.65 * math.sin(a), 0.2), (0.93 * math.cos(a), 2.6 + 0.76 * math.sin(a), 0.24), (1.0 * math.cos(a) , 2.6 + 0.83 * math.sin(a), 0.2)], 0.12, 0.04, GOLD, [0, 0, 1], GILT, 6, 2)
    m.ball((0, 3.3, 0.21), 0.1, rgb("a02c2c"), GLASS, 10, (1, 1, 0.5))
    # Pipes: brass trumpets behind, wooden and metal ranks before them
    for i in range(11):
        x = (i - 5) * 0.115
        top = 2.92 - 0.028 * (i - 5) ** 2
        m.turned([[0.03, 1.08], [0.036, 1.5], [0.04, top - 0.12], [0.052, top - 0.04], [0.075, top]], BRASS, GILT, 10, (x, 0, -0.24), rub=0.4)
        m.turned([[0.07, top - 0.002], [0.04, top - 0.12], [0, top - 0.12]], DARK, PAINT, 10, (x, 0, -0.24), open_=0.4)
    for i in range(14):
        x = (i - 6.5) * 0.087
        top = 1.72 + 0.045 * abs(i - 6.5)
        tone = rgb("b58f5a") * dice.uniform(0.85, 1.05)
        m.box((0.062, top - 1.08, 0.062), (x, (top + 1.08) / 2, -0.06), tone, bevel=0.006)
        m.box((0.045, 0.028, 0.01), (x, 1.24, -0.027), DARK, open_=0.4)
        m.box((0.066, 0.02, 0.02), (x, 1.215, -0.026), GOLD, GILT)
    for i in range(13): # Bells on a bar
        x = (i - 6) * 0.082
        m.box((0.05, 0.26 - 0.009 * i, 0.014), (x, 1.98, 0.02), rgb("aeb0ae"), GILT, 0.004, rub=0.6)
    for y in (1.9, 2.06):
        m.tube([(-0.56, y, 0.005), (0.56, y, 0.005)], 0.011, WOOD * 0.5, LEATHER, 6)
    # Drums at the ends of the stage
    for x, y, r, deep, tone in ((-0.5, 1.33, 0.235, 0.2, CORAL), (0.5, 1.24, 0.15, 0.13, TEAL)):
        shell, skin = Mesh(), Mesh()
        shell.turned([[r, -deep / 2], [r, deep / 2]], tone, PAINT, 20)
        for h in (-deep / 2, deep / 2):
            shell.turned([[r + 0.004, h - 0.018], [r + 0.018, h - 0.018], [r + 0.018, h + 0.018], [r - 0.01, h + 0.018]], GOLD, GILT, 20)
        shell.turned([[r, deep / 2 + 0.004], [0.0, deep / 2 + 0.004]], rgb("dacdae"), LEATHER, 20)
        for k in range(8):
            a, b = k * math.tau / 8, (k + 0.5) * math.tau / 8
            shell.tube([(r * 1.03 * math.sin(a), deep / 2, r * 1.03 * math.cos(a)), (r * 1.03 * math.sin(b), -deep / 2, r * 1.03 * math.cos(b)), (r * 1.03 * math.sin(a + math.tau / 8), deep / 2, r * 1.03 * math.cos(a + math.tau / 8))], 0.005, rgb("cdbd9c"), LEATHER, 4)
        p, n, c, u, f = shell.all() # Lay it on its side, skin to the front
        m.add(np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1) + (x, y, 0.13), np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1), c, u, f)
        m.box((0.24, 0.05, 0.16), (x, y - r - 0.03, 0.13), WOOD * 0.7, LEATHER)
    # Bell on a scroll, for the lady
    m.tube([(0.66, 2.5, -0.05), (0.6, 2.42, 0.12), (0.52, 2.36, 0.2), (0.44, 2.3, 0.22)], 0.012, GOLD, GILT, 6, 3)
    m.turned([[0.105, -0.13], [0.09, -0.1], [0.07, -0.03], [0.05, 0.02], [0.02, 0.035], [0, 0.04]], BRASS, GILT, 14, (0.44, 2.26, 0.22), sharp=False, rub=0.7)
    # Stands for the two figures
    for x in (-0.24, 0.2):
        m.turned([[0.13, 1.03], [0.13, 1.06], [0.1, 1.08], [0.1, 1.2], [0.125, 1.22], [0.125, 1.25], [0, 1.25]], CREAM, PAINT, 14, (x, 0, 0.2), colors=[GOLD, CREAM, TEAL, CREAM, GOLD, CREAM])
    return m, art


def figure(lady):
    """A carved musician 0.5 m tall who looks toward +Z, and the arm that moves, whose shoulder is its origin."""
    body, arm = Mesh(), Mesh()
    skin, coat, white = rgb("d9b592"), rgb("7b2f3a") if lady else rgb("2f4a5e"), rgb("ded2b8")
    hair = rgb("6a4428") if lady else rgb("33271f")
    clay = Clay((-0.2, -0.02, -0.18), (0.2, 0.58, 0.18), 0.006)
    if lady:
        for a, b in (((0, 0.012, 0), 0.115), ((0, 0.12, 0), 0.09), ((0, 0.23, 0), 0.055)):
            pass
        clay.chain([[0, 0.0, 0, 0.112], [0, 0.1, 0, 0.098], [0, 0.2, 0, 0.062], [0, 0.26, 0, 0.04]], 0.02)
        for k in range(12): # Folds
            a = k * math.tau / 12
            clay.bone((0.11 * math.cos(a), 0.0, 0.11 * math.sin(a)), (0.055 * math.cos(a), 0.22, 0.055 * math.sin(a)), 0.016, 0.006, 0.02)
    else:
        for s in (-1, 1):
            clay.bone((s * 0.035, 0.03, 0.0), (s * 0.03, 0.24, 0), 0.026, 0.034, 0.012)
            clay.bone((s * 0.037, 0.016, -0.01), (s * 0.042, 0.014, 0.05), 0.02, 0.018, 0.01)
        clay.chain([[0, 0.2, 0, 0.055], [0, 0.26, 0, 0.05]], 0.02, 0.9)
    clay.chain([[0, 0.27, 0, 0.044 if lady else 0.055], [0, 0.34, 0.004, 0.06], [0, 0.375, 0, 0.045]], 0.02)
    for s in (-1, 1):
        clay.ball((s * 0.056, 0.372, 0), 0.026, 0.02)
        if lady:
            clay.ball((s * 0.024, 0.338, 0.048), 0.026, 0.015)
    s = -1 if lady else 1 # The arm that keeps still, on the hip
    clay.chain([[s * 0.062, 0.37, 0, 0.022], [s * 0.115, 0.31, 0.01, 0.019], [s * 0.062, 0.262, 0.045, 0.016]], 0.01)
    def paint(p, n):
        c = np.tile(coat, (len(p), 1))
        low = p[:, 1] < (0.0 if lady else 0.215)
        c[low] = white
        if not lady:
            c[p[:, 1] < 0.036] = rgb("1d1a18")
            c[(np.abs(p[:, 0]) < 0.018) & (p[:, 2] > 0.03) & (p[:, 1] > 0.24)] = white
        else:
            c[(p[:, 1] < 0.035)] = GOLD
            c[(np.abs(p[:, 0]) < 0.022) & (p[:, 2] > 0.02) & (p[:, 1] < 0.23)] = white
        c[(np.abs(p[:, 1] - 0.255) < 0.009) & (np.abs(p[:, 0]) < 0.062)] = GOLD
        c[np.linalg.norm(p - np.array([s * 0.06, 0.262, 0.05]), axis=1) < 0.022] = skin
        return np.hstack([c, np.zeros((len(p), 1))])
    body.surface(clay, coat, faces=1500, shade=paint)
    head = Clay((-0.1, 0.36, -0.12), (0.1, 0.62, 0.12), 0.005)
    head.bone((0, 0.375, 0), (0, 0.42, 0), 0.02, 0.022, 0.01)
    head.egg((0, 0.455, 0.004), (0.04, 0.05, 0.045), 0.01)
    head.ball((0, 0.42, 0.022), 0.02, 0.02)
    head.bone((0, 0.462, 0.046), (0, 0.446, 0.054), 0.006, 0.009, 0.006)
    for q in (-1, 1):
        head.ball((q * 0.041, 0.452, 0.002), 0.011, 0.005, 0.5)
        head.ball((q * 0.018, 0.466, 0.05), 0.0095, 0.008, carve=True)
        body.ball((q * 0.018, 0.466, 0.0415), 0.0095, rgb("ece2cc"), GLASS, 6)
        body.ball((q * 0.018, 0.466, 0.0455), 0.0062, rgb("1d1712"), GLASS, 6)
        body.ball((q * 0.028, 0.438, 0.034), 0.0105, rgb("c56a58"), PAINT, 6)
        body.tube([(q * 0.009, 0.483, 0.045), (q * 0.027, 0.482, 0.037)], 0.0026, hair, PAINT, 4)
    body.ball((0, 0.4285, 0.043), 0.0085, rgb("9c3530"), PAINT, 6, (1.5, 0.6, 0.6))
    body.surface(head, skin, faces=700)
    if lady:
        cap = Clay((-0.1, 0.38, -0.12), (0.1, 0.62, 0.1), 0.006)
        cap.egg((0, 0.468, -0.012), (0.048, 0.052, 0.046), 0.01)
        cap.ball((0, 0.52, -0.03), 0.03, 0.01)
        for q in (-1, 1):
            cap.chain([[q * 0.043, 0.46, -0.005, 0.014], [q * 0.05, 0.43, -0.004, 0.013], [q * 0.046, 0.4, 0.002, 0.01]], 0.006)
        cap.egg((0, 0.452, 0.036), (0.035, 0.045, 0.03), 0.006, carve=True)
        body.surface(cap, hair, faces=500)
        body.tube([(0.046 * math.cos(a), 0.494 + 0.006 * math.sin(a), -0.004 + 0.044 * math.sin(a)) for a in np.linspace(0, math.pi, 12)], 0.005, GOLD, GILT, 5)
    else:
        body.turned([[0.047, 0.484], [0.05, 0.49], [0.05, 0.505], [0.044, 0.51], [0.058, 0.545], [0, 0.55]], coat * 0.8, PAINT, 14, colors=[GOLD, GOLD, GOLD, coat * 0.8, coat * 0.7])
        body.box((0.07, 0.006, 0.04), (0, 0.486, 0.052), rgb("1a1816"), GLASS, 0.002)
        body.ball((0, 0.527, 0.055), 0.01, GOLD, GILT, 6)
        for q in (-1, 1):
            body.lock([(q * 0.003, 0.4375, 0.052), (q * 0.016, 0.436, 0.05), (q * 0.034, 0.443, 0.04)], 0.012, 0.008, hair, [0, 0, 1], PAINT, 5, 2)
            body.ball((q * 0.066, 0.392, 0), 0.026, GOLD, GILT, 8, (1.2, 0.35, 1))
        for y in (0.27, 0.3, 0.33):
            body.ball((0.026, y, 0.058), 0.006, GOLD, GILT, 6); body.ball((-0.026, y, 0.058), 0.006, GOLD, GILT, 6)
    # The arm hangs forward from the shoulder. It holds a baton, or a hammer.
    limb = Clay((-0.06, -0.12, -0.05), (0.06, 0.06, 0.22), 0.005)
    limb.chain([[0, 0, 0, 0.022], [0, -0.055, 0.035, 0.018], [0, -0.045, 0.1, 0.014]], 0.01)
    limb.ball((0, -0.04, 0.112), 0.015, 0.006)
    arm.surface(limb, coat, faces=360, shade=lambda p, n: np.where((p[:, 2] > 0.094)[:, None], np.append(skin, 0), np.append(coat, 0)))
    arm.tube([(0, -0.055, 0.112), (0, 0.075, 0.15)], 0.0045, white, PAINT, 5, caps=True)
    if lady:
        arm.ball((0, 0.08, 0.152), 0.019, GOLD, GILT, 8)
    return body, arm


def stick():
    m = Mesh()
    m.tube([(0, 0, 0), (0, 0.24, 0)], 0.008, WOOD, LEATHER, 6)
    m.ball((0, 0.25, 0), 0.035, rgb("cbbd9f"), LEATHER, 8)
    return m


# --- The Captive Airships

def airship():
    """Its gondola's floor is at 0 and the hook at 2.36. It flies toward -Z."""
    m = Mesh()
    H, L, R = 1.78, 1.2, 0.47
    canvas, other, brass = rgb("c8b894"), rgb("ffffff"), BRASS * 0.85
    span = np.linspace(-1, 1, 19)
    radius = lambda t: R * max(1 - abs(t) ** 2.6, 0.0) ** 0.62 * (1.0 if t < 0 else 1 - 0.08 * t)
    def skin(t, a, lift=0.0):
        dent = 1 - 0.018 * math.cos(16 * a) * (1 - abs(t)) - 0.02 * max(math.sin(3 * a + 5 * t), 0) ** 4
        r = radius(t) * dent + lift
        return (r * math.cos(a), H + r * math.sin(a), t * L)
    n = 32
    for g in range(16): # Gores. White ones take the ship's own color in the game.
        tone = other if g % 4 == 0 else canvas * (1 + 0.05 * math.sin(g * 5.1))
        rows = [[skin(t, math.tau * (g + q / 2) / 16) for q in range(3)] for t in span]
        m.grid(rows, tone, LEATHER, flip=True, rub=0.25)
    for t in (-0.72, -0.36, 0.0, 0.36, 0.72): # Hoops with rivets
        m.tube([skin(t, a, 0.004) for a in np.linspace(0, math.tau, 25)], 0.009, brass, GILT, 5)
        for k in range(16):
            m.ball(skin(t, (k + 0.5) * math.tau / 16, 0.012), 0.012, brass, GILT, 4)
    for t, a, w, h, tone in ((-0.5, 0.5, 0.16, 0.5, "8a7a5e"), (0.2, 2.4, 0.2, 0.42, "a5604c"), (0.5, -0.4, 0.14, 0.6, "7f8f88"), (-0.15, -1.0, 0.17, 0.4, "97876a"), (0.15, 0.15, 0.12, 0.34, "6f6552")): # Patches
        rows = [[skin(t + w * (i / 3 - 0.5), a + h * (j / 3 - 0.5), 0.008) for j in range(4)] for i in range(4)]
        m.grid(rows, rgb(tone), LEATHER, flip=True, rub=0.5)
        for i in range(4):
            for j in (0, 3):
                p = np.array(rows[i][j])
                m.box((0.024, 0.004, 0.008), p + unit(p - (0, H, p[2])) * 0.003, rgb("5a4c3a"), LEATHER)
    m.ball((0, H, -L - 0.0), 0.07, brass, GILT, 10, (1, 1, 1.5))
    m.ball((0, H, L), 0.05, brass, GILT, 8)
    for a in (0, 1, 2, 3): # Tail fins
        way = np.array([math.cos(a * math.pi / 2), math.sin(a * math.pi / 2), 0])
        m.fan([(0, H, L * 0.55) + way * radius(0.55) * 0.9, (0, H, L * 0.75) + way * radius(0.75) * 0.9, (0, H, L * 0.98) + way * 0.05], [(0, H, L * 0.86) + way * (R + 0.05), (0, H, L * 0.98) + way * (R + 0.12), (0, H, L * 1.13) + way * (R + 0.09)], other, rgb("d9cdb0"), 0.004, 0.02, kind=LEATHER, notch=0.0, across=2)
    m.tube([(0, H + R + 0.01, -0.45), (0, H + 0.58, 0), (0, H + R + 0.01, 0.45)], 0.014, IRON, GILT, 6)
    m.tube([(0.03 * math.sin(a), H + 0.555 + 0.03 * math.cos(a), 0) for a in np.linspace(0, math.tau, 9)], 0.009, IRON, GILT, 5)
    # Gondola: a clinker-built boat
    line = 0.86 * np.sin(np.linspace(-1, 1, 15) * math.pi / 2)
    wide = lambda z: 0.33 * max(1 - (abs(z) / 0.861) ** 2.6, 0.0) ** 0.62 + 0.013
    rim = lambda z: 0.44 + 0.12 * (z / 0.8) ** 2
    rows_out, tones = [], []
    for s in (-1, 1):
        for k in range(5):
            f0, f1 = k / 5, (k + 1) / 5
            at = lambda f, z, out: (s * (wide(z) * (0.55 + 0.45 * math.sin(f * math.pi / 2)) + out), rim(z) * f, z)
            tone = (rgb("8a4a34") if k == 4 else rgb("8b6c48")) * dice.uniform(0.85, 1.05)
            m.grid([[at(f0, z, 0.012), at(f1, z, 0.0)] for z in line], tone, PAINT, flip=s < 0, rub=0.4)
            m.grid([[at(f0, z, -0.012), at(f1, z, -0.012)] for z in line], tone * 0.7, PAINT, flip=s > 0, open_=0.75)
        m.tube([(s * (wide(z)), rim(z) + 0.008, z) for z in line], 0.017, BRASS, GILT, 6)
    for e in (-1, 1): # Stem and stern posts
        m.tube([(0, -0.02, e * 0.84), (0, 0.3, e * 0.875), (0, rim(0.86) + 0.05, e * 0.87)], 0.02, rgb("5d4632"), PAINT, 6, 2, caps=True)
    m.quad([(-0.2, 0.004, 0.7), (0.2, 0.004, 0.7), (0.2, 0.004, -0.7), (-0.2, 0.004, -0.7)], WOOD * 0.7, LEATHER, open_=0.6)
    m.quad([(-0.2, 0.0, -0.7), (0.2, 0.0, -0.7), (0.2, 0.0, 0.7), (-0.2, 0.0, 0.7)], WOOD * 0.5, LEATHER)
    m.box((0.6, 0.05, 0.3), (0, 0.27, 0.25), rgb("7b2a2c"), LEATHER, 0.02, open_=0.8)
    m.box((0.56, 0.3, 0.05), (0, 0.44, 0.42), rgb("7b2a2c") * 0.9, LEATHER, 0.02, turn=[[1, 0, 0], [0, 0.98, -0.2], [0, 0.2, 0.98]], open_=0.85)
    for s in (-1, 1):
        for z in (-0.5, 0.5): # Rigging
            m.tube([(s * wide(z), rim(z), z), (s * 0.3, H - 0.31, z * 0.9)], 0.007, rgb("b0a184"), LEATHER, 5)
            m.tube([(s * wide(z), rim(z), z), (s * 0.34, H - 0.27, z * 0.25)], 0.005, rgb("b0a184"), LEATHER, 5)
        m.tube([(s * 0.3, 0.3, 0.12), (s * 0.56, 0.42, 0.12)], 0.014, IRON, GILT, 6) # Engines
        m.tube([(s * 0.3, 0.16, 0.2), (s * 0.56, 0.4, 0.14)], 0.009, IRON, GILT, 5)
        pod = Mesh()
        pod.turned([[0.0, -0.17], [0.05, -0.15], [0.07, -0.05], [0.07, 0.08], [0.045, 0.16], [0.012, 0.19], [0, 0.19]], TEAL if s > 0 else TEAL * 0.9, PAINT, 10, sharp=False)
        p, nrm, c, u, f = pod.all()
        m.add(np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1) + (s * 0.58, 0.43, 0.1), np.stack([nrm[:, 0], -nrm[:, 2], nrm[:, 1]], 1), c, u, f)
    # Wheel, elevator lever and a squeeze horn
    m.tube([(0, 0.05, -0.36), (0, 0.55, -0.3)], 0.014, IRON, GILT, 6)
    m.tube([(0.13 * math.cos(a), 0.56 + 0.13 * math.sin(a), -0.28) for a in np.linspace(0, math.tau, 17)], 0.012, WOOD * 0.8, LEATHER, 6)
    for a in range(4):
        m.tube([(0, 0.56, -0.28), (0.13 * math.cos(a * 1.571 + 0.4), 0.56 + 0.13 * math.sin(a * 1.571 + 0.4), -0.28)], 0.007, BRASS, GILT, 5)
    m.tube([(0.21, 0.1, -0.12), (0.22, 0.44, -0.15)], 0.009, IRON, GILT, 5); m.ball((0.22, 0.46, -0.152), 0.024, CORAL, PAINT, 8)
    m.tube([(-0.26, 0.48, -0.3), (-0.26, 0.5, -0.42), (-0.26, 0.5, -0.5)], [0.012, 0.014, 0.05], BRASS, GILT, 8); m.ball((-0.26, 0.48, -0.26), 0.034, rgb("2a2422"), LEATHER, 8)
    m.ball((0, 0.62, -0.86), 0.05, rgb("ffd9a0"), GLASS, 8); m.turned([[0.055, -0.01], [0.06, 0.02], [0.02, 0.06], [0, 0.065]], BRASS, GILT, 8, (0, 0.65, -0.86))
    return m


def propeller():
    """Turns around Z."""
    m = Mesh()
    for k in range(3):
        a = k * math.tau / 3
        way, side = np.array([math.cos(a), math.sin(a), 0]), np.array([-math.sin(a), math.cos(a), 0])
        rows = []
        for r, w, twist in ((0.02, 0.022, 0.9), (0.08, 0.045, 0.7), (0.17, 0.05, 0.45), (0.215, 0.03, 0.35)):
            edge = side * math.cos(twist) + np.array([0, 0, 1]) * math.sin(twist)
            rows.append([way * r - edge * w, way * r + np.array([0, 0, -0.004]), way * r + edge * w])
        m.grid(rows, WOOD * 0.9, PAINT)
        m.grid(np.array(rows) + np.array([0, 0, 0.003]), WOOD * 0.7, PAINT, flip=True)
    m.ball((0, 0, 0), 0.03, BRASS, GILT, 8, (1, 1, 1.6))
    return m


ARM = 2.25


def crown():
    """Turns with the ships. Its arms' tips are at height 0, ARM out."""
    m = Mesh()
    m.turned([[0.0, -0.5], [0.05, -0.46], [0.16, -0.36], [0.2, -0.24], [0.42, -0.14], [0.5, -0.05], [0.5, 0.09], [0.36, 0.16], [0.26, 0.3], [0.2, 0.75], [0.2, 0.95], [0, 0.95]], RUST * 1.1, PAINT, 18, colors=[GOLD, GOLD, CORAL, CREAM, TEAL, IRON, IRON, TEAL, CREAM, CORAL, IRON], open_=0.9)
    for k in range(6):
        q = Mesh()
        for s in (-1, 1):
            q.tube([(0.42, 0.05, s * 0.07), (ARM, 0.02, s * 0.05)], 0.022, RUST, PAINT, 6)
        q.tube([(0.42, -0.12, 0), (ARM - 0.05, -0.02, 0)], 0.018, RUST * 0.9, PAINT, 6)
        for j in range(9):
            x0, x1 = 0.45 + j * 0.2, 0.55 + j * 0.2
            q.tube([(x0, 0.045, 0.07), (x1, -0.09 + 0.045 * j * 0.2, 0), (x0 + 0.2, 0.045, -0.07)], 0.009, RUST * 0.9, PAINT, 4)
        q.tube([(0.2, 0.86, 0), (ARM - 0.1, 0.05, 0)], 0.011, IRON, GILT, 5)
        q.tube([(0.2, 0.7, 0), (1.25, 0.05, 0)], 0.009, IRON, GILT, 5)
        q.box((0.16, 0.14, 0.2), (ARM, 0.0, 0), IRON, GILT, 0.03)
        q.ball((ARM + 0.1, 0.0, 0), 0.055, GOLD, GILT, 8)
        for x in np.linspace(0.7, ARM - 0.15, 7):
            q.ball((x, -0.0, 0.085), 0.014, IRON, GILT, 4)
        m.place(q, yaw=60 * k)
    return m


def mast():
    """Hangs from the ceiling, which is 1.9 m above the arms."""
    m = Mesh()
    m.turned([[0.13, 0.9], [0.13, 1.45], [0.17, 1.5], [0.17, 1.62], [0.3, 1.74], [0.34, 1.86], [0.62, 1.87], [0.62, 1.91]], RUST, PAINT, 20, colors=[IRON, RUST, TEAL * 0.8, RUST, RUST, IRON, IRON])
    for k in range(12):
        a = k * math.tau / 12
        m.ball((0.54 * math.cos(a), 1.865, 0.54 * math.sin(a)), 0.03, IRON, GILT, 6)
    for k in range(4): # Stays
        a = k * math.tau / 4 + 0.785
        m.tube([(0.15 * math.cos(a), 1.35, 0.15 * math.sin(a)), (1.7 * math.cos(a), 1.9, 1.7 * math.sin(a))], 0.02, RUST, PAINT, 6)
        m.box((0.26, 0.03, 0.26), (1.7 * math.cos(a), 1.89, 1.7 * math.sin(a)), IRON, GILT)
    m.box((0.5, 0.34, 0.34), (0.42, 1.36, 0), TEAL * 0.8, bevel=0.04) # Motor
    m.tube([(0.65, 1.36, 0), (0.78, 1.36, 0)], 0.1, IRON, GILT, 12, caps=True)
    for x in np.linspace(0.25, 0.6, 6):
        m.box((0.02, 0.38, 0.38), (x, 1.36, 0), TEAL * 0.65)
    return m


def cables():
    """One unit long, downward from the arm's tip."""
    m = Mesh()
    for s in (-1, 1):
        m.tube([(0, 0, s * 0.05), (0, -1, s * 0.012)], 0.0085, rgb("6a655e"), GILT, 5)
    return m


if __name__ == "__main__":
    frame, scenes = rotor()
    middle, panels = drum()
    write("carousel", {"rotor": frame, "rotor_pictures-pictures": scenes, "drum": middle, "drum_pictures-pictures": panels, "crank": crank()})
    case, case_art = organ()
    master, baton = figure(False)
    lady, hammer = figure(True)
    write("organ", {"case": case, "case_pictures-pictures": case_art, "master": master, "master_arm": baton, "lady": lady, "lady_arm": hammer, "stick": stick()})
    ship, turning, still = airship(), crown(), mast()
    write("airships", {"ship": ship, "propeller": propeller(), "crown": turning, "mast": still, "cables": cables()})
    if "--sketch" in sys.argv:
        folder = sys.argv[sys.argv.index("--sketch") + 1]
        sketch([frame, middle], f"{folder}/frame.png", 20, 8, 900, 4.6, (0, 2.9, 0))
        sketch([case], f"{folder}/organ.png", 15, 6, 900, 1.9, (0, 1.7, 0))
        sketch([master], f"{folder}/master.png", 20, 5, 500, 0.33, (0, 0.28, 0)); sketch([lady], f"{folder}/lady.png", 20, 5, 500, 0.33, (0, 0.28, 0))
        sketch([ship], f"{folder}/ship.png", 65, 5, 900, 1.45, (0, 1.2, 0)); sketch([turning, still], f"{folder}/crown.png", 20, -20, 700, 2.6, (0, 0.6, 0))
