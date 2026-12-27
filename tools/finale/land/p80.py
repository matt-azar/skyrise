#!/usr/bin/env python3
"""80, pride: a beach before dawn, the way up to Peter's gate, and the first terrace of the mountain. See docs/divine_comedy.md.

  land/p80.py [carved] [way] [shore] [terrace] [far]   The rock
  land/p80.py sand                               The beach, a sheet as fine as its mirror needs
  land/p80.py spots                              Where plants grow and the player can't go: data/finale/p80.json
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import p80_plan as plan
from p80_plan import GATE, GLOW, HIGH, RADIUS, SEA, SUN, WALL_X, WALL_Z
from rock import *
from rock import _march as march

KEYS = [Key(tuple(SUN), 90, 0.07, sun=True), Key(tuple(GLOW), 60, 0.55, sun=True)]
CENTER = (WALL_X - RADIUS, WALL_Z)
WAY = np.array([(2.2, 7.7, -0.22), (0.5, 9.0, 0.35), (-3.0, 11.6, 0.7), (-7.6, 14.6, 2.3), (-11.6, 16.0, 3.9), (-13.6, 14.0, 4.9), (-12.4, 10.2, 6.1), (-9.6, 7.2, 7.3), (-8.0, 5.2, 7.95), (-8.0, 1.0, 7.95)]) # x, z, y of the path.
RIFT = np.array([(-8.0, 2.0, 8.6), (-8.0, -0.4, 8.6), (-7.3, -3.0, 9.9), (-8.1, -5.6, 11.1), (-6.9, -8.2, 12.0), (-6.3, -11.0, 12.0)])


def step(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def near_path(x, z, path):
    """How far the nearest place on a path is, and how high the path is there."""
    best, high = np.full(len(x), 1e9), np.zeros(len(x))
    for (ax, az, ay), (bx, bz, by) in zip(path[:-1], path[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        far = np.hypot(x - ax - t * dx, z - az - t * dz)
        nearer = far < best
        best = np.where(nearer, far, best)
        high = np.where(nearer, ay + t * (by - ay), high)
    return best, high


def inside(x, z, corners):
    """How far a place is from the edge of a flat shape: less than 0 inside it."""
    corners = np.array(corners, float)
    best, odd = np.full(len(x), 1e9), np.zeros(len(x), bool)
    for (ax, az), (bx, bz) in zip(corners, np.roll(corners, -1, 0)):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, z - az - t * dz))
        if az != bz:
            odd ^= ((az > z) != (bz > z)) & (x < ax + (z - az) / dz * dx)
    return np.where(odd, -best, best)


def stairs(y, rise=0.16):
    """Worn steps instead of a ramp: treads that slope a little, with short fronts."""
    n = np.floor(y / rise)
    into = y / rise - n
    return (n + np.clip((into - 0.62) / 0.38, 0, 1) * 0.92 + into * 0.08) * rise


def coast(x, z):
    """How far inland a place is: the shore runs round the foot of the mountain."""
    a = np.arctan2(z - 1, x + 4)
    r = np.hypot(x + 4, z - 1)
    # A wide bay in the south-east, rocks to the north and west.
    return 17.0 + 1.3 * np.sin(a * 3 + 0.6) + 0.5 * np.sin(a * 7 + 2) - r - 3.5 * step(np.abs(a - 0.9), 1.2, 2.0)


def sand(x, z):
    inland = coast(x, z)
    high = SEA * (1 - np.clip(inland / 13.0, 0, 1) ** 0.9)
    high = np.where(inland < 0, SEA + 0.10 * inland, high)
    q = np.column_stack([x, 0 * x, z])
    ripple = 0.035 * noise(q, 3.5, 3, 2) + 0.012 * np.sin((x + 0.4 * z) * 1.7 + 1.5 * noise(q, 4.0, 4, 1))
    high = np.where((np.abs(x) < 1.2) & (z < 1.75), high - 0.004, high) # Just under the elevator's threshold.
    return high + ripple * step(np.hypot(x, z - 1), 3, 6) * step(inland, -4, 1) + 0.5 * step(np.abs(x + 9), 6, 3) * step(z, 20, 12) * 0


def crags(p, d, high, wide, seed, beds=1.7):
    """Broken cliff: beds of uneven thickness that stand out and draw back, upright breaks, and rubble."""
    near = np.abs(d) < np.max(high) * 3 + 1.5
    if near.any():
        high = high[near] if np.ndim(high) else high
        q = p[near]
        big = noise(q * [1, 0.6, 1], wide * 2.6, seed + 11, 2)
        bent = q + np.column_stack([big, 0 * big, noise(q, wide * 2.2, seed + 13, 2)]) * wide * 0.5
        rib = 0.5 - np.abs(noise(bent * [1, 0.24, 1], wide * 0.9, seed + 3, 4)) * 1.3
        layer = (q[:, 1] + q[:, 0] * 0.05 - q[:, 2] * 0.03 + noise(q, wide * 1.6, seed + 5, 2) * 0.9) / beds
        layer = layer + 0.33 * np.sin(layer * 1.9 + seed) + 0.17 * np.sin(layer * 4.3)
        which = np.floor(layer)
        into = layer - which
        # Each bed breaks off at another depth, and not everywhere at the same one.
        part = noise(bent * [1, 0, 1] + np.column_stack([which * 3.7, 0 * which, which * 5.1]), wide * 0.7, seed + 7, 2) * 3.2
        part = (np.floor(part) + step(part - np.floor(part), 0.25, 0.75)) / 3.2
        out = np.sin(which * 12.99 + seed) * 0.42 + part * 0.9
        lip = np.minimum(into, 1 - into)
        shelf = out * step(lip, 0.0, 0.09) - 0.55 * (1 - step(lip, 0.0, 0.05))
        d = d.copy()
        d[near] += ((rib - 0.15) * (0.75 + 0.5 * big) + shelf * 0.55 + big * 0.5 + 0.10 * noise(q, wide * 0.2, seed + 8, 2)) * -high
    return d


def massif(p):
    """The mountain itself, far as well as near: seven steep walls with a ledge between each two."""
    x, y, z = p.T
    r = np.hypot(x - CENTER[0], z - CENTER[1])
    a = np.arctan2(CENTER[1] - z, x - CENTER[0])
    up = np.maximum(y - HIGH, 0)
    tier = np.floor(up / 60)
    into = up - tier * 60
    wall = RADIUS - tier * 21.5 - into * 0.2 - 4.0 * step(into, 48, 60)
    wall = wall + (3.2 * np.sin(a * 9 + tier * 2) + 2.2 * np.sin(a * 17 + tier + y * 0.02) + 1.2 * np.sin(a * 41 + y * 0.05)) * step(up, 5, 22)
    # A bay south of the gate, for the way up from the beach.
    wall = wall - 15.0 * step(z, 0.5, 5.0) * (1 - step(z, 32, 60)) * (1 - 0.6 * step(y, 25, 80))
    return r - wall


def terrace_slab(p):
    """The ledge the way runs on, and the cliff under it."""
    x, y, z = p.T
    s, out = plan.along(x, z)
    edge = plan.WIDE + 0.35 * np.sin(s * 0.7) + 0.2 * np.sin(s * 1.9 + 1) + 6.0 * step(s, 49.5, 53)
    below = np.maximum(HIGH - 0.6 - y, 0)
    side = out - edge - below * 0.10 - 0.8 * step(below, 0, 1.5)
    side = np.maximum(side, z - 0.2 - 0.06 * below) # South of the gate lies the bay.
    return np.maximum(side, y - HIGH), s, out


def spur(p):
    """The foot of the cliff that the elevator stands in."""
    x, y, z = p.T
    top = 7.6 + 1.6 * np.sin(x * 0.5 + 1) + 0.9 * np.sin(z * 0.9)
    lean = 0.16 * np.maximum(y - 2.8, 0)
    side = np.maximum(x - 4.6 + lean * 1.3, z - 1.6 + lean)
    side = np.maximum(side, -16 - x)
    return np.maximum(side, (y - top) * 0.8)


def cab(p):
    """The elevator and its doorway, which nothing may stand in."""
    return np.minimum(box(p, (-2.05, -0.05, -1.55), (2.05, 3.0, 1.36)), box(p, (-0.95, 0.0, 1.0), (0.95, 2.62, 5), 0.0))


def porch(p):
    """The carved front of the elevator: a deep round arch on two short columns."""
    x, y, z = p.T
    spring, half = 1.55, 1.12
    ring = np.where(y > spring, np.hypot(x, y - spring), np.abs(x)) - half
    front = box(p, (-2.35, -0.6, 1.3), (2.35, 3.62, 2.15), 0.03)
    gable = np.maximum(np.maximum(np.abs(x) * 0.42 + y - 4.55, 3.5 - y), np.maximum(z - 2.3, 1.2 - z))
    body = np.minimum(front, gable)
    body = np.minimum(body, box(p, (-2.55, 3.42, 1.2), (2.55, 3.66, 2.42), 0.05))
    # Three orders, each a little deeper.
    for more, z0 in ((0.42, 2.0), (0.2, 1.8)):
        body = np.maximum(body, -np.maximum(ring - more, z0 - z))
    body = np.maximum(body, -np.maximum(ring, -y + 0.0))
    for side in (-1, 1):
        q = np.hypot(x - side * 1.72, z - 2.2)
        shaft = np.maximum(q - 0.17 - 0.012 * np.cos(np.arctan2(x - side * 1.72, z - 2.2) * 10), np.maximum(y - 2.9, 0.1 - y))
        body = np.minimum(body, shaft)
        body = np.minimum(body, np.maximum(q - 0.17 - 0.42 * np.clip(y - 2.72, 0, 1), np.maximum(y - 3.14, 2.7 - y)))
        body = np.minimum(body, np.maximum(q - 0.27 + 0.4 * np.clip(y - 0.14, 0, 1), np.maximum(y - 0.36, -y - 0.4)))
        body = np.minimum(body, box(p, (side * 1.72 - 0.3, 3.12, 1.6), (side * 1.72 + 0.3, 3.46, 2.52), 0.03))
    beads = np.abs(((np.degrees(np.arctan2(x, np.maximum(y - spring, 1e-3))) / 9) % 1) - 0.5) * 2
    band = np.maximum(np.abs(ring - 0.72) - 0.07, np.maximum(spring - y, z - 2.15 - 0.09 * np.sqrt(np.clip(1 - beads ** 2, 0, 1))))
    return np.minimum(body, np.maximum(band, 1.4 - z))


def portal_rock(p):
    """The rock that Peter's gate stands in. Its smooth front is cut finer, in `portal`."""
    x, y, z = p.T
    q = p - [GATE[0], GATE[2], GATE[1]]
    up = np.maximum(q[:, 1] - 3, 0)
    return np.maximum(np.maximum(np.abs(q[:, 0] - 0.3) - 5.2 + 0.24 * up, q[:, 2] + 0.62 + 0.08 * up), np.maximum(-9.2 - q[:, 2], q[:, 1] - 10.5 + 0.35 * np.abs(q[:, 0])))


def portal(p):
    """The front of the gate: steep moldings round the door, a gable, and a seat for the angel over it."""
    x, y, z = (p - [GATE[0], GATE[2], GATE[1]]).T
    half, spring = 1.12, 2.75
    ring = np.where(y > spring, np.hypot(x, y - spring), np.abs(x)) - half
    body = np.maximum(np.maximum(np.abs(x) - 2.75, y - 4.42), np.maximum(z - 0.1, -1.3 - z))
    for more, z0 in ((0.62, -0.06), (0.40, -0.24), (0.20, -0.42)):
        body = np.maximum(body, -np.maximum(ring - more, z0 - z))
    # Round bars in the corners of the orders, with rings on them.
    for more, z0 in ((0.62, -0.06), (0.40, -0.24)):
        bar_ = np.hypot(ring - more + 0.055, z - z0 + 0.055) - 0.055 - 0.02 * np.exp(-((y - 2.72) / 0.05) ** 2) - 0.03 * np.exp(-((y - 0.12) / 0.1) ** 2)
        body = np.minimum(body, np.maximum(bar_, -y))
    turn = np.degrees(np.arctan2(x, np.maximum(y - spring, 1e-3)))
    leaf = np.abs(((turn / 11.25) % 1) - 0.5) * 2
    along = np.where(y > spring, leaf, np.abs(((y / 0.27) % 1) - 0.5) * 2)
    petals = np.maximum(np.abs(ring - 0.83) - 0.12 * np.sqrt(np.clip(1 - along ** 2, 0, 1)), z - 0.1 - 0.075 * np.clip(1 - along, 0, 1) ** 0.5)
    body = np.minimum(body, np.maximum(petals, -0.2 - z))
    # Pilasters with sunk panels, their heads, and the shelf that the angel sits on.
    for side in (-1, 1):
        a = np.abs(x - side * 2.36)
        body = np.minimum(body, np.maximum(np.maximum(a - 0.32, y - 4.3), z - 0.22))
        body = np.maximum(body, -np.maximum(np.maximum(a - 0.2, np.abs(y - 2.1) - 1.55), 0.17 - z))
        lozenge = (a / 0.15 + np.abs(((y / 0.5) % 1) - 0.5) * 2) - 1
        body = np.minimum(body, np.maximum(np.maximum(lozenge * 0.1, np.abs(y - 2.1) - 1.5), z - 0.21))
        for low, high, out in ((0, 0.34, 0.10), (3.86, 4.0, 0.05), (4.0, 4.3, 0.13)):
            body = np.minimum(body, np.maximum(np.maximum(a - 0.32 - out, np.maximum(low - y, y - high)), z - 0.22 - out))
    for low, high, out in ((4.3, 4.42, 0.45), (4.42, 4.60, 0.62), (4.60, 4.70, 0.74)):
        body = np.minimum(body, np.maximum(np.maximum(np.abs(x) - 2.7 - out * 0.5, np.maximum(low - y, y - high)), np.maximum(z - out, -1.3 - z)))
    # Behind him a niche with a shell in it.
    niche = np.where(y > 6.4, np.hypot(x, y - 6.4), np.abs(x)) - 1.75
    back = np.maximum(np.maximum(np.abs(x) - 2.6, y - 8.75 + 0.9 * np.maximum(np.abs(x) - 1.3, 0)), np.maximum(z + 0.12, -2.6 - z))
    shell = np.hypot(np.maximum(niche + 1.75, 0) * 0.6, z + 0.12) - 1.12
    ribs = 0.05 * np.cos(np.arctan2(x, y - 5.2) * 16) * np.clip((y - 5.6) / 0.8, 0, 1)
    back = np.maximum(back, -np.maximum(np.maximum(niche, 4.7 - y), np.maximum(-(z + 1.05) + ribs, z - 1)))
    back = np.minimum(back, np.maximum(np.maximum(np.abs(niche - 0.17) - 0.11, 4.7 - y), np.maximum(z + 0.0, -0.6 - z)))
    body = np.minimum(body, np.maximum(back, 4.6 - y))
    return np.maximum(body, -np.maximum(ring, np.maximum(-y, z * 0 - 1)))


def rift(p):
    """The open crack behind the gate, which sways like a wave as it climbs to the terrace."""
    x, y, z = p.T
    far, high = near_path(x, z, RIFT)
    wide = 0.95 + 0.10 * np.sin(z * 2.1) + 0.06 * np.maximum(y - high, 0) + 0.22 * noise(p, 1.7, 61, 2) * step(y - high, 0.5, 2)
    sway = 0.55 * np.sin(y * 0.62 + 0.5) * step(y - high, 1.4, 4.0)
    far2, _ = near_path(x - sway, z, RIFT)
    gap = np.where(y - high < 1.6, far, far2) - wide
    gap = np.maximum(gap, high - y)
    gap = np.maximum(gap, z - GATE[1] + 0.9) # Behind the threshold only: the doorway is cut by itself.
    return gap, high


def land(p):
    x, y, z = p.T
    d_mass = crags(p, massif(p), 1.25, 5.5, 5)
    slab, s, out = terrace_slab(p)
    d_slab = crags(p, slab, 0.85, 4.2, 15)
    # The way is even, and so is the wall behind the carvings.
    on_way = (out > 0.1) & (out < 4.9) & (s > -1.5) & (s < 50)
    d_slab = np.where(on_way & (np.abs(y - HIGH) < 0.8), np.maximum(slab, y - HIGH), d_slab)
    d = np.minimum(d_mass, d_slab)
    d = np.minimum(d, crags(p, spur(p), 0.7, 3.4, 25))
    # A shoulder of rock between the gate and the terrace, and the rock behind the path.
    shoulder = np.maximum(np.maximum(x + 3.6 + 0.12 * np.maximum(y - 6, 0), z - 1.0 + 0.1 * np.maximum(y - 6, 0)), np.maximum(y - 15.5 - 1.5 * np.sin(x), -11.2 - z))
    shoulder = np.maximum(shoulder, -box(p, (-12, HIGH, -30), (5, 30, -8.6)) - 0.0)
    d = np.minimum(d, crags(p, shoulder, 0.6, 3.0, 27))
    # The mountain comes round behind the path, too.
    west = np.maximum(x + 15.2 + 0.2 * np.maximum(y - 3, 0) - 2.2 * np.sin(z * 0.22 + 0.4), z - 33 + 0.35 * np.maximum(y, 0))
    d = np.minimum(d, crags(p, west, 1.1, 5.0, 29))
    # The path, on a bank of broken rock.
    far, high = near_path(x, z, WAY)
    bank = np.full(len(p), 1e9)
    for piece in zip(WAY[:-1], WAY[1:]):
        beside, there = near_path(x, z, np.array(piece))
        bank = np.minimum(bank, np.maximum((beside - 1.55) * 0.8 - 0.27 * np.maximum(there - y, 0), y - there))
    d = np.minimum(d, crags(p, bank, np.clip((far - 1.2) * 0.7, 0.05, 0.85), 2.4, 31, beds=0.9))
    # No hollows that somebody could fall into: rubble between the path and the cliff, and inside its bend.
    behind = inside(x, z, [(-8, 0.5), (-8, 5.2), (-9.6, 7.2), (-12.4, 10.2), (-13.6, 14), (-13.6, 18), (-26, 18), (-26, 0.5)])
    d = np.minimum(d, np.maximum(behind, y - high + 0.12 - 0.22 * noise(p, 2.2, 33, 3) - 0.16 * np.minimum(far, 5)))
    bend = inside(x, z, [(-3.0, 11.6), (-7.6, 14.6), (-11.6, 16.0), (-13.6, 14.0), (-12.4, 10.2), (-9.6, 7.2), (-7.0, 8.6)])
    d = np.minimum(d, np.maximum(bend, y - 1.15 - 0.36 * np.maximum(-4 - x, 0) - 0.35 * noise(p, 1.8, 34, 3)))
    # Smooth stone round the gate, and the wall of the terrace.
    d = np.minimum(d, crags(p, portal_rock(p), 0.55, 2.8, 41))
    wall = np.maximum(np.maximum(out + 0.05, -0.3 - out - 1.5), np.maximum(np.maximum(s - 45.0, 1.8 - s), y - HIGH - 6.1))
    clear = np.maximum(np.maximum(-out - 0.75, out - 5.0), np.maximum(np.maximum(s - 44.6, 2.4 - s), np.maximum(HIGH - y, y - HIGH - 5.85)))
    d = np.maximum(np.minimum(d, wall), -clear)
    # A hood of rock over the carvings throws no shade on them, but lets them seem cut into the mountain.
    # Room over the path to walk in, and steps in it.
    air = np.maximum(far - 1.15, high + 0.0 - y)
    air = np.maximum(air, y - high - 3.2)
    d = np.where((far < 1.7) & (y > high - 0.6) & (y < high + 3.2) & (z > 1.0), np.maximum(d, -air), d)
    tread = np.maximum(far - 1.1, y - high + 0.14)
    d = np.minimum(d, np.maximum(tread, high - 1.0 - y))
    # Nothing in front of the gate or above it.
    front = p - [GATE[0], GATE[2], GATE[1]]
    d = np.maximum(d, -box(front, (-2.9, -0.65, -0.3), (2.9, 9.6, 6.0), 0.3))
    d = np.maximum(d, -box(front, (-2.5, -0.65, -1.15), (2.5, 4.35, 0.0))) # The carved front is deeper than that.
    d = np.minimum(d, box(front, (-2.9, -4.0, -1.2), (2.9, -0.65, 2.6), 0.1))
    d = np.maximum(d, -np.maximum(box(front, (-1.95, 4.6, -1.35), (1.95, 8.4, 0.5)), -9)) # Behind the niche.
    gap, floor_ = rift(p)
    d = np.maximum(d, -gap)
    climb = np.maximum(near_path(x, z, RIFT)[0] - 1.3, y - np.where(z < 0.4, floor_ - 0.14 * step(HIGH - floor_, 0.0, 0.2), floor_))
    d = np.minimum(d, np.maximum(climb, np.maximum(floor_ - 1.2 - y, z - 1.7)))
    d = np.maximum(d, -door_hole(p))
    # The far end: the mountain comes out across the way, and the next gate stands in it.
    d = end_rock(p, d)
    return np.maximum(d, -cab(p)) if len(p) else d


def door_hole(p, more=0.0):
    x, y, z = p.T
    q = p - [GATE[0], GATE[2], GATE[1]]
    half, spring = 1.12 + more, 2.75
    return np.maximum(np.where(q[:, 1] > spring, np.hypot(q[:, 0], q[:, 1] - spring), np.abs(q[:, 0])) - half, np.maximum(-q[:, 1], np.maximum(-2.6 - q[:, 2], q[:, 2] - 3)))


ON_S, ON_OUT, ON_TURN = 48.4, 2.5, -72 # The gate that leads on: along the terrace, from the wall, and turned from facing the sea.


def on_gate():
    x, z = plan.on(ON_S, ON_OUT)
    return (float(x), float(z)), float(plan.yaw(ON_S) + ON_TURN)


def end_rock(p, d):
    x, y, z = p.T
    s, out = plan.along(x, z)
    mass = np.maximum(np.maximum(48.9 - s + 0.12 * np.maximum(y - HIGH - 4, 0) + 0.25 * np.maximum(out - 3.5, 0), out - 8.5), np.maximum(y - HIGH - 9 + 0.7 * out, s - 58))
    d = np.minimum(d, crags(p, mass, 0.7, 3.0, 35))
    at, turn = on_gate()
    # An open court before the gate, broken out of the cliff, and a smooth face with a hollow for the last stone.
    a = np.radians(turn)
    qx, qy, qz = (x - at[0]) * np.cos(a) - (z - at[1]) * np.sin(a), y - HIGH, (x - at[0]) * np.sin(a) + (z - at[1]) * np.cos(a)
    grown = np.maximum(qz, 0)
    court = (np.hypot(qx / (3.5 + 0.3 * grown), np.maximum(qy - 1.5, 0) / (5.0 + 0.5 * grown)) - 1) * 3.2
    court = np.maximum(np.maximum(court, -0.15 - qz), np.maximum(qz - 7.0, -0.05 - out - 1.6 * step(s, 46.6, 48.2)))
    face = np.maximum(np.maximum(-0.02 - out - 0.12 * np.maximum(qy - 2.2, 0) ** 2, out - 5.0), np.maximum(np.maximum(s - 46.7, 44.3 - s), qy - 5.5))
    d = np.maximum(d, -np.maximum(rough(p, court, 0.55, 2.4, 36, 3), -qy))
    d = np.maximum(d, -np.maximum(np.minimum(face, box(np.column_stack([s, y, out]), (plan.SOCKET - 0.62, HIGH, -0.75), (plan.SOCKET + 0.62, HIGH + 1.2, 1))), -qy))
    return gate_rock(p, d, at, turn, HIGH, wide=3.4, tall=5.0, deep=3.2, seed=80)


def ground(p):
    x, y, z = p.T
    return (y - sand(x, z)) * 0.97


def place(p):
    d = land(p)
    # Boulders on the beach and in the water, most of them at the foot of the cliff.
    dice = np.random.default_rng(80)
    for a, b, r in [(5.6, 0.5, 1.1), (7.0, -2.2, 1.6), (6.2, -5.5, 1.3), (9.5, -7.0, 1.9), (3.4, 14.9, 0.45), (-5.6, 17.6, 0.8), (-8.4, 19.8, 1.3), (-12.5, 22.5, 1.8), (12.6, 3.4, 0.6), (11.4, -2.0, 0.8), (-2.2, 18.9, 0.5), (8.4, 11.6, 0.35), (-3.9, 4.0, 0.7), (5.3, 4.4, 0.3)]:
        base = float(sand(np.array([a]), np.array([b]))[0])
        q = p - [a, base + r * 0.15, b]
        q = q * [1, 1.35, 1.0]
        near = np.linalg.norm(q, axis=1) < r * 2 + 1
        if near.any():
            d = d.copy()
            lump = np.linalg.norm(q[near], axis=1) - r
            ways = dice.normal(size=(9, 3))
            ways /= np.linalg.norm(ways, axis=1, keepdims=True)
            for w in ways:
                lump = np.maximum(lump, q[near] @ w - r * 0.78)
            d[near] = np.minimum(d[near], rough(p[near], lump * 0.8, 0.12 * r ** 0.5, 0.9, 71, 3))
    d = np.maximum(d, -box(p, (-2.2, -0.02, 1.75), (2.2, 4.4, 5), 0.1))
    return np.maximum(d, -cab(p))


def way(p, path=WAY, half=1.22, top_at=99.0):
    """The steps of the path once more, cut finer than the land round them, which lies a little lower there."""
    x, y, z = p.T
    far, high = near_path(x, z, path)
    rise = 0.16
    n = np.floor(high / rise)
    # Each tread is a slab or two, worn hollow in the middle and broken at its ends.
    seam = 0.25 * np.sin(n * 7.3)
    over = across(x, z, path)
    side, split = np.abs(over - seam), over > seam
    tread = (n + 1) * rise - 0.012 * (1 + np.sin(n * 5.1 + split * 2.7)) - 0.022 * np.exp(-(far / 0.45) ** 2) + 0.012 * noise(p, 0.5, 51, 3)
    front = np.clip((high / rise - n) / 0.14, 0, 1) # A short sloping face.
    top = tread - rise * (1 - front) * 0.95 - 0.03 * np.clip(1 - side / 0.03, 0, 1)
    top = np.minimum(top, top_at)
    wide = half + 0.17 * np.sin(n * 2.9) + 0.07 * noise(p, 0.6, 52, 2)
    d = np.maximum(y - top, np.maximum(far - wide, high - 0.75 - y))
    return np.maximum(d, np.maximum(-0.5 - y, 1.55 - z if path is WAY else z - 0.6))


def across(x, z, path):
    """How far to the left or right of a path a place is."""
    best, side = np.full(len(x), 1e9), np.zeros(len(x))
    for (ax, az, _), (bx, bz, _) in zip(path[:-1], path[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        far = np.hypot(x - ax - t * dx, z - az - t * dz)
        side = np.where(far < best, ((x - ax) * dz - (z - az) * dx) / np.hypot(dx, dz), side)
        best = np.minimum(best, far)
    return side


def grass(p, n):
    """1 is bare marble, 0 what grows or lies there."""
    x, y, z = p.T
    s, out = plan.along(x, z)
    green = step(n[:, 1], 0.55, 0.85) * (0.55 + 0.7 * noise(p, 2.2, 91, 3))
    far, high = near_path(x, z, WAY)
    green *= 1 - 0.75 * (1 - step(far, 0.5, 1.2)) * (y > high - 0.6)
    on_way = (s > 0) & (s < 48) & (out > 0.2) & (out < 5.0) & (np.abs(y - HIGH) < 0.4)
    green = np.where(on_way, 0.55 * step(out, 4.6, 5.3), green)
    return 1 - green * step(y, 0.7, 2.0)


def make_sand():
    """A grid that is finer near the player. Its colors: open, the two lights, and how far inland (0.5 is the shore, 1 is 20 m)."""
    def lines(low, high, a, b):
        fine = np.arange(a, b, 0.3)
        west = a - np.cumsum(0.3 * 1.09 ** np.arange(60))
        east = b + np.cumsum(0.3 * 1.09 ** np.arange(60))
        return np.concatenate([west[west > low][::-1], fine, east[east < high]])
    xs, zs = lines(-40, 60, -16, 18), lines(-40, 66, -10, 24)
    gx, gz = np.meshgrid(xs, zs, indexing="ij")
    x, z = gx.ravel(), gz.ravel()
    p = np.column_stack([x, sand(x, z), z])
    e = 0.05
    n = np.column_stack([-(sand(x + e, z) - sand(x - e, z)) / (2 * e), np.ones(len(x)), -(sand(x, z + e) - sand(x, z - e)) / (2 * e)])
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    near = lambda q: np.maximum(place(q), -box(q, (-2.4, -1, -2), (2.4, 5, 2.4)))
    color = np.ones((len(p), 4))
    open_ = np.ones(len(p))
    for reach, amount in ((0.25, 0.2), (0.7, 0.24), (1.8, 0.28), (4.5, 0.24)):
        open_ -= amount * np.clip(1 - near(p + n * reach) / reach, 0, 1)
    color[:, 0] = np.clip(open_, 0.05, 1)
    for i, key in enumerate(KEYS):
        way = np.broadcast_to(np.array(key.at), p.shape)
        color[:, 1 + i] = march(near, p + n * 0.06, way, np.full(len(p), 40.0), key.size)
    color[:, 3] = np.clip(0.5 + coast(x, z) / 40, 0, 1)
    a, b = len(xs), len(zs)
    i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij")
    at = (i * b + j).ravel()
    faces = np.concatenate([np.column_stack([at, at + 1, at + b + 1]), np.column_stack([at, at + b + 1, at + b])])
    # Nothing under the mountain, nor far out where the water hides it.
    middle = p[faces].mean(1)
    faces = faces[(massif(middle) > -3) & (coast(middle[:, 0], middle[:, 2]) > -26)]
    used, back = np.unique(faces, return_inverse=True)
    parts = [("sand", p[used], n[used], color[used], back.reshape(-1, 3)), ("solid", p[used], None, None, back.reshape(-1, 3))]
    print("p80_sand:", len(faces), "triangles,", write("p80_sand", parts) // 1024, "KB")


def read(name):
    """The points, normals, colors and triangles of what was carved."""
    raw = (ROOT / f"art/models/finale_rock/{name}.glb").read_bytes()
    size = int.from_bytes(raw[12:16], "little")
    about = json.loads(raw[20:20 + size])

    def get(i):
        a = about["accessors"][i]
        view = about["bufferViews"][a["bufferView"]]
        data = np.frombuffer(raw, {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]], a["count"] * {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]], 28 + size + view["byteOffset"])
        return data.reshape(a["count"], -1) / (65535.0 if a.get("normalized") else 1)

    points, normals, colors, faces, count = [], [], [], [], 0
    for node in about["nodes"]:
        if node["name"] == "solid":
            continue
        made = about["meshes"][node["mesh"]]["primitives"][0]
        points.append(get(made["attributes"]["POSITION"]))
        normals.append(get(made["attributes"]["NORMAL"]))
        colors.append(get(made["attributes"]["COLOR_0"]))
        faces.append(get(made["indices"]).astype(int).reshape(-1, 3) + count)
        count += len(points[-1])
    return [np.concatenate(q) for q in (points, normals, colors, faces)]


def make_spots():
    dice = np.random.default_rng(1)
    result = {}
    # Reeds in the wash, in clumps that leave the view to the south-east open.
    reeds = []
    for degrees, count, wide in ((14, 34, 2.4), (30, 16, 1.4), (70, 26, 2.0), (92, 44, 2.8), (112, 60, 3.2), (131, 40, 2.6), (-12, 40, 3.0), (52, 9, 0.9)):
        a = np.radians(degrees)
        ray = np.linspace(5, 24, 400)
        inland = coast(-4 + np.cos(a) * ray, 1 + np.sin(a) * ray)
        r = ray[np.argmin(np.abs(inland + 0.2))]
        for _ in range(count):
            x, z = -4 + np.cos(a) * r + dice.normal(0, wide * 0.6), 1 + np.sin(a) * r + dice.normal(0, wide * 0.6)
            c = float(coast(np.array([x]), np.array([z]))[0])
            if -2.6 < c < 2.4:
                reeds.append([x, float(sand(np.array([x]), np.array([z]))[0]) - 0.03, z, dice.uniform(0, 6.28), dice.uniform(0.6, 1.15)])
    result["reeds"] = reeds
    for kind in ("grass", "grass_long", "flowers_a", "flowers_b"):
        result[kind] = []
    for name, count in (("p80_shore", 4600), ("p80_terrace", 3600)):
        v, n, c, f = read(name)
        corners = v[f]
        area = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1)
        up, bare = n[f].mean(1)[:, 1], c[f].mean(1)[:, 3]
        chance = area * np.clip(up - 0.5, 0, 1) * np.clip(0.95 - bare, 0, 1) ** 1.3 * (corners.mean(1)[:, 1] < 19)
        pick = dice.choice(len(f), count, p=chance / chance.sum())
        w = dice.dirichlet((1, 1, 1), count)
        at = (corners[pick] * w[:, :, None]).sum(1)
        far, high = near_path(at[:, 0], at[:, 2], WAY)
        far2, _ = near_path(at[:, 0], at[:, 2], RIFT)
        s, out = plan.along(at[:, 0], at[:, 2])
        ok = ((far > 0.95 + dice.uniform(0, 0.5, count)) | (np.abs(at[:, 1] - high) > 1)) & (far2 > 1.0)
        ok &= ~((out > 0.2) & (out < 5.0 - dice.uniform(0, 0.35, count) ** 2) & (s > 0) & (s < 48.5))
        ok &= sand(at[:, 0], at[:, 2]) < at[:, 1] - 0.4
        ok &= place(at + n[f[pick, 0]] * 0.25) > 0.1
        for i in np.flatnonzero(ok):
            q = dice.random()
            kind = "grass" if q < 0.55 else "grass_long" if q < 0.8 else "flowers_a" if q < 0.9 else "flowers_b"
            result[kind].append([*at[i], dice.uniform(0, 6.28), dice.uniform(0.7, 1.4), float(up[pick[i]])])
    # Tufts along the outer edge of the terrace and at the foot of the wall.
    for s in np.arange(1.0, 47.0, 0.19):
        for out, chance in ((5.15 + dice.uniform(-0.15, 0.3), 0.75), (0.12 + dice.uniform(0, 0.12), 0.5)):
            if dice.random() < chance:
                x, z = plan.on(s + dice.uniform(-0.1, 0.1), out)
                kind = "grass" if dice.random() < 0.6 else "grass_long" if dice.random() < 0.6 else "flowers_a"
                result[kind].append([float(x), HIGH - 0.02, float(z), dice.uniform(0, 6.28), dice.uniform(0.5, 1.1), 1.0])
    # Ferns of grass along the steps through the rock.
    for (ax, az, ay), (bx, bz, by) in zip(RIFT[1:-1], RIFT[2:]):
        long = np.hypot(bx - ax, bz - az)
        for t in np.arange(0, 1, 0.16 / long):
            for side in (-1, 1):
                if dice.random() < 0.62:
                    w = side * dice.uniform(0.82, 1.08)
                    x, z = ax + (bx - ax) * t - (bz - az) / long * w, az + (bz - az) * t + (bx - ax) / long * w
                    kind = dice.choice(["grass", "grass_long", "grass_long", "flowers_a", "flowers_b"])
                    result[kind].append([x, ay + (by - ay) * t + 0.02, z, dice.uniform(0, 6.28), dice.uniform(0.7, 1.3), 1.0])
    # Pebbles where the water leaves them and at the foot of the rocks.
    result["pebbles"] = []
    for x, z in zip(dice.uniform(-14, 17, 9000), dice.uniform(1.8, 23, 9000)):
        c = float(coast(np.array([x]), np.array([z]))[0])
        y = float(sand(np.array([x]), np.array([z]))[0])
        line = np.exp(-((c - 3.1 - 0.6 * np.sin(x * 0.9 + z)) / 0.35) ** 2) * 0.5 + np.exp(-((c - 6.3 - 0.8 * np.sin(x * 0.6)) / 0.3) ** 2) * 0.22
        free = float(land(np.array([[x, y + 0.1, z]]))[0])
        if free > 0.1 and dice.random() < line + 0.5 * np.exp(-free / 0.35) and abs(x) + (z > 4) * 9 > 1.3:
            result["pebbles"].append([x, y + 0.005, z, dice.uniform(0, 6.28), 0.35 + 1.0 * dice.random() ** 3, 1.0])
    # A fence that can't be seen, where the water gets deep.
    fence = []
    for degrees in range(-52, 180, 7):
        a = np.radians(degrees)
        ray = np.linspace(5, 40, 800)
        inland = coast(-4 + np.cos(a) * ray, 1 + np.sin(a) * ray)
        r = ray[np.argmin(np.abs(inland + 4.6))]
        fence.append([-4 + np.cos(a) * r, 1 + np.sin(a) * r])
    result["fence"] = fence
    result["way"], result["rift"] = WAY.tolist(), RIFT.tolist()
    result = {k: [[round(float(c), 3) for c in row] for row in rows] for k, rows in result.items()}
    (ROOT / "data/finale/p80.json").write_text("{\n" + ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in result.items()) + "\n}\n")
    print({k: len(v) for k, v in result.items()})


if __name__ == "__main__":
    asked = sys.argv[1:] or ["carved", "way", "shore", "terrace", "far", "sand", "spots"]
    if "carved" in asked:
        # Finer, and shaded by the land round them.
        def shaded(shape, p):
            return np.maximum(shape(p), -cab(p))
        carve("p80_porch", lambda p: shaded(porch, p), ((-3.1, -0.3, 1.1), (3.1, 4.9, 2.9)), cell=0.045, keys=KEYS, faces=16000, solid=3000, chunk=1000)
        carve("p80_portal", portal, ((GATE[0] - 3.4, GATE[2] - 0.02, GATE[1] - 1.35), (GATE[0] + 3.4, GATE[2] + 9.0, GATE[1] + 1.0)), cell=0.045, keys=KEYS, faces=34000, solid=5000, chunk=1000)
    if "way" in asked:
        # `stands` lets the land round it shade it.
        carve("p80_way", way, ((-15.6, -0.3, 1.5), (2.2, 8.4, 18.0)), cell=0.065, keys=KEYS, faces=52000, solid=300, chunk=7, stands=lambda p: place(p) + 0.05)
        carve("p80_rift", lambda p: way(p, RIFT, 1.35, HIGH - 0.01), ((-9.9, 8.0, -9.0), (-4.9, 12.2, 0.7)), cell=0.055, keys=KEYS, faces=24000, solid=300, chunk=1000, stands=lambda p: place(p) + 0.05)
    if "shore" in asked:
        carve("p80_shore", place, ((-26, -2.4, -9.6), (22, 24, 34)), cell=0.25, keys=KEYS, faces=130000, solid=60000, paint=grass)
    if "terrace" in asked:
        carve("p80_terrace", place, ((-34, -2.4, -64), (12, 26, -9.6)), cell=0.27, keys=KEYS, faces=110000, solid=40000, paint=grass)
    if "far" in asked:
        def far(p):
            x, y, z = p.T
            d = massif(p)
            d = np.minimum(d, np.maximum(terrace_slab(p)[0] + 1.2, y - HIGH + 1.0))
            foot = np.hypot(x - CENTER[0], z - CENTER[1]) - 112 - 9 * noise(p * [1, 0, 1], 30, 3, 3) + 0.9 * np.maximum(y - SEA, 0)
            # Broken as finely as the near land where the two meet, and gone where that is.
            hole = np.minimum(box(p, (-24.5, -9, -9.6), (24, 22.5, 32.5)), box(p, (-32.5, -9, -62.5), (24, 24.5, -9)))
            d = crags(p, np.minimum(d, foot), 1.25 + 3.75 * step(hole, 0, 24), 26.0, 7, beds=9.0)
            return np.maximum(d, -hole)
        carve("p80_far", far, ((-206, -8, -126), (22, 246, 108)), cell=1.9, keys=[Key(tuple(SUN), 220, 0.07, sun=True), Key(tuple(GLOW), 220, 0.5, sun=True)], faces=70000, solid=300, chunk=60)
    if "sand" in asked:
        make_sand()
    if "spots" in asked:
        make_spots()
