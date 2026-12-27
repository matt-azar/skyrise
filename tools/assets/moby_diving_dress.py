#!/usr/bin/env python3
"""Shapes the standard diving dress of about 1840 that hangs on the racks of the Moby Dick floor.

  python3 tools/assets/moby_diving_dress.py [--look FILE.png]

Nothing free was to be had (searched Poly Haven, BlenderKit and Sketchfab for divers and helmets).
Dress: twill with folds, seams and patches, on its brass breastplate, with lead weights, belt, knife and
boots with lead soles. It hangs with its boots on y = 0 and faces +z. Helmet: tinned copper, standing on
y = 0. Hose: a coil lying on y = 0. Needs bpy, numpy, scipy and scikit-image.
"""
import sys

import numpy as np
from skimage.measure import marching_cubes

from shape_kit import *

CLOTH, PATCH = "#ffb76b", "#d99a5a" # The canvas picture is blue, and these make tan of it.
RUBBER, LEATHER, STRAP = "#33271f", "#4a2f1d", "#2b1c12"
LEAD, BRASS, COPPER, IRON, ROPE = "#5d5d5a", "#a5803e", "#c8916c", "#2b2c2e", "#8f7b55"
rng = np.random.default_rng(1837)


# Cloth, as a function that says how far each point is from its surface

def lattice(i, j, k, seed):
    q = np.sin(i * 127.1 + j * 311.7 + k * 74.7 + seed * 53.3) * 43758.5453
    return q - np.floor(q)


def smooth_noise(x, y, z, seed=0):
    i, j, k = np.floor(x), np.floor(y), np.floor(z)
    a, b, c = (t * t * (3 - 2 * t) for t in (x - i, y - j, z - k))
    out = 0
    for u in (0, 1):
        for v in (0, 1):
            for w in (0, 1):
                out = out + lattice(i + u, j + v, k + w, seed) * (a if u else 1 - a) * (b if v else 1 - b) * (c if w else 1 - c)
    return out * 2 - 1


def blob(a, b, r):
    h = np.clip(0.5 + 0.5 * (b - a) / r, 0, 1)
    return b + (a - b) * h - r * h * (1 - h)


def limb(x, y, z, path, flat=1.0):
    """A sleeve or leg through [x, y, z, radius]. Also says how far along it each point is, and how far around."""
    best, along = np.full(x.shape, 9.0), np.zeros(x.shape)
    done = 0.0
    for a, b in zip(path, path[1:]):
        a, b = np.array(a, float), np.array(b, float)
        d = b[:3] - a[:3]
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / d.dot(d), 0, 1)
        r = a[3] + (b[3] - a[3]) * t
        far = np.sqrt((x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + ((z - a[2] - t * d[2]) / flat) ** 2) - r
        closer = far < best
        best = np.where(closer, far, best)
        along = np.where(closer, done + t * np.linalg.norm(d), along)
        done += np.linalg.norm(d)
    return best, along


def creases(along, across, seed, often=11.0, sharp=2.0):
    """Folds that run around a limb, askew, and end here and there."""
    n = smooth_noise(along * often + 1.6 * smooth_noise(across * 7, along * 5, 0 * along, seed), across * 5.5, 0 * along, seed + 3)
    return (1 - np.abs(n)) ** sharp - 0.45


def sagging(along, across, seed, often, wander=2.4):
    """Cloth that has slid down and lies in rolls, each askew and none all the way around."""
    phase = along * often + wander * smooth_noise(across * 6, along * 3.5, 0 * along, seed) + 1.3 * smooth_noise(across * 15, along * 6, 0 * along, seed + 1)
    roll = np.sin(phase)
    return np.where(roll > 0, roll, 0.75 * roll) * (0.55 + 0.6 * smooth_noise(across * 9, along * 8, 0 * along, seed + 2))


def cloth_of(field, low, high, step, faces, name="cloth"):
    axes = [np.arange(low[i], high[i] + step, step) for i in range(3)]
    x, y, z = np.meshgrid(*axes, indexing="ij")
    p, f, _, _ = marching_cubes(field(x, y, z).astype(np.float32), 0.0, spacing=(step,) * 3)
    p += low
    thing = mesh(p.tolist(), f[:, ::-1].tolist(), name, 75)
    outward(thing)
    return thin(thing, faces)


def outward(thing):
    import bmesh
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.recalc_face_normals(edit, faces=edit.faces)
    edit.to_mesh(thing.data)
    edit.free()


def suit(x, y, z):
    s = np.where(x < 0, -1.0, 1.0)
    q = np.abs(x)
    # The body hangs from its collar, empty: flat, wider at the seat, drawn in by the belt.
    w = np.interp(y, [0.70, 0.80, 0.92, 1.00, 1.08, 1.22, 1.32, 1.40, 1.47], [0.150, 0.192, 0.196, 0.168, 0.192, 0.208, 0.205, 0.165, 0.120])
    d = np.interp(y, [0.70, 0.80, 0.92, 1.00, 1.08, 1.22, 1.32, 1.40, 1.47], [0.085, 0.112, 0.118, 0.100, 0.122, 0.128, 0.122, 0.115, 0.110])
    a = np.arctan2(x / w, z / d)
    rr = (np.abs(x / w) ** 2.3 + np.abs(z / d) ** 2.3) ** (1 / 2.3)
    body = (rr - 1) * np.minimum(w, d) * 0.9
    hang = np.sin(a * 9 + 3 * smooth_noise(a * 1.4, y * 4, 0 * y, 5) + 1.0) # Folds that fall from the shoulders and gather at the belt
    body -= 0.013 * hang * np.clip(1 - np.abs(y - 1.0) / 0.24, 0.14, 1)
    body -= 0.017 * creases(y, a * 0.15, 21, 9.0) * np.clip(1 - np.abs(y - 0.88) / 0.22, 0.35, 1)
    body -= 0.012 * sagging(y + 0.25 * np.abs(x), a * 0.15, 25, 52.0) * np.clip(1 - np.abs(y - 1.09) / 0.09, 0, 1)
    body += 0.012 * np.clip(1 - np.abs(y - 1.0) / 0.03, 0, 1)
    body = np.maximum(body, np.maximum(y - 1.425, 0.735 - y))
    # Legs, with cloth to spare that has sunk down over the boots
    leg, u = limb(q, y, z, [(0.088, 0.86, 0.0, 0.098), (0.103, 0.62, 0.012, 0.094), (0.108, 0.50, 0.020, 0.090), (0.112, 0.34, 0.006, 0.086), (0.114, 0.205, -0.012, 0.074)], 1.0)
    around = np.arctan2(q - 0.105, z)
    loose = np.interp(u, [0, 0.12, 0.3, 0.42, 0.56, 0.68], [0.35, 0.5, 1.0, 0.7, 1.25, 1.1])
    leg -= 0.018 * loose * creases(u, around * 0.11 + s * 3, 31 + 7 * (s > 0), 12.0)
    leg -= 0.015 * sagging(u, around * 0.11 + s * 3, 35 + 7 * (s > 0), 78.0) * np.interp(u, [0, 0.22, 0.34, 0.44, 0.56, 0.68], [0.1, 0.25, 0.75, 0.35, 1.0, 0.8])
    leg = np.maximum(leg, 0.185 - y)
    # Sleeves: they hang a little forward, and are thick with folds inside the elbow.
    arm, v = limb(q, y, z, [(0.150, 1.355, 0.0, 0.078), (0.215, 1.27, 0.004, 0.078), (0.262, 1.12, 0.012, 0.071), (0.276, 1.00, 0.028, 0.068), (0.280, 0.88, 0.056, 0.058), (0.279, 0.800, 0.074, 0.046)], 0.92)
    about = np.arctan2(q - 0.265, z)
    slack = np.interp(v, [0, 0.12, 0.28, 0.38, 0.5, 0.6], [0.3, 0.6, 1.0, 1.35, 1.0, 0.9])
    arm -= 0.014 * slack * creases(v, about * 0.09 + s * 5, 51 + 9 * (s > 0), 13.0)
    arm -= 0.013 * sagging(v, about * 0.09 + s * 5, 55 + 9 * (s > 0), 82.0) * np.interp(v, [0, 0.15, 0.3, 0.4, 0.5, 0.6], [0.1, 0.3, 0.9, 0.9, 0.7, 0.9])
    arm = np.maximum(arm, 0.792 - y)
    all_ = blob(blob(body, leg, 0.035), arm, 0.022)
    # Seams: down the outside of the legs, up the middle, and around the armholes
    for line, only in ((z + 0.01, (y < 0.8) & (q > 0.11)), (x, (y < 0.98) & (y > 0.76)), (q - 0.175 - 0.12 * (1.36 - y), (y > 1.16))):
        all_ += 0.0045 * np.clip(1 - np.abs(line) / 0.009, 0, 1) * only
    return all_ + 0.0018 * smooth_noise(x * 45, y * 45, z * 45, 2)


def patch(zone, faces, low, high, thick=0.0045):
    """A second layer of canvas sewn on, wherever `zone` is below 0."""
    return cloth_of(lambda x, y, z: np.maximum(np.maximum(suit(x, y, z) - thick, zone(x, y, z)), -suit(x, y, z) - 0.014), low, high, 0.007, faces, "patch")


def boot(x, y, z):
    """The right one, its middle on x = 0, with the heel at z = -0.09 and the toe at 0.2."""
    foot = np.sqrt((x / 0.056) ** 2 + ((y - 0.045) / 0.058) ** 2 + ((z - 0.095) / 0.108) ** 2) - 1
    instep = np.sqrt((x / 0.052) ** 2 + ((y - 0.07) / 0.075) ** 2 + ((z - 0.015) / 0.100) ** 2) - 1
    heel = np.sqrt((x / 0.047) ** 2 + ((y - 0.05) / 0.07) ** 2 + ((z + 0.035) / 0.062) ** 2) - 1
    shaft = np.hypot(x / 0.93, z + 0.022 + 0.05 * (0.15 - y)) - np.interp(y, [0.05, 0.12, 0.20, 0.25], [0.050, 0.055, 0.066, 0.070])
    shaft = np.maximum(shaft, y - 0.225 - 0.10 * z)
    d = blob(blob(blob(foot * 0.055, instep * 0.055, 0.03), heel * 0.05, 0.03), shaft, 0.03)
    d -= 0.0045 * creases(y * 1.0 + z * 0.7, x, 71, 24.0) * np.clip(1 - np.abs(y - 0.12) / 0.07, 0, 1)
    d += 0.003 * np.clip(1 - np.abs(z - 0.045 - 0.4 * y) / 0.004, 0, 1) # Where the vamp is sewn on
    return np.maximum(d, 0.022 - y)


def sole_outline(grow=0.0, count=26):
    out = []
    for i in range(count):
        a = math.tau * i / count
        z = 0.052 + (0.152 + grow) * math.sin(a)
        wide = np.interp(z, [-0.10, -0.05, 0.02, 0.10, 0.16, 0.205], [0.042, 0.049, 0.046, 0.058, 0.052, 0.036]) + grow
        out.append([wide * math.copysign(abs(math.cos(a)) ** 0.75, math.cos(a)), z])
    return out


def plate_at(a, t, off=0.0):
    """The breastplate: `a` around from the front, `t` from 0 at its rim to 1 at the neck."""
    s, c = math.sin(a), math.cos(a)
    rim = np.array([0.196 * math.copysign(abs(s) ** 0.9, s), 1.338 - 0.075 * abs(c) ** 1.5 * (1.0 if c > 0 else 0.8) + 0.012, 0.136 * math.copysign(abs(c) ** 0.8, c)])
    neck = np.array([0.112 * s, 1.448, 0.112 * c])
    out = 1 - (1 - t) ** 1.0
    p = rim + (neck - rim) * out
    p[1] = rim[1] + (neck[1] - rim[1]) * math.sin(t * math.pi / 2) ** 0.85 # It swells over the shoulders.
    return p + np.array([s, 0.8, c]) * off


def dress():
    cloth = cloth_of(suit, (-0.40, 0.17, -0.20), (0.40, 1.46, 0.20), 0.007, 5600)
    paint(cloth, CLOTH, rough=0.95, texture="moby_canvas", tile=0.22)
    knees = [patch(lambda x, y, z, s=s: np.maximum(np.maximum(np.abs(x - s * 0.108) - 0.066, np.abs(y - 0.49) - 0.085), 0.02 - z), 420, (s * 0.108 - 0.12, 0.36, -0.02), (s * 0.108 + 0.12, 0.62, 0.16)) for s in (-1, 1)]
    elbows = [patch(lambda x, y, z, s=s: np.maximum(np.maximum(np.abs(y - 1.03) - 0.075, 0.265 - x * s), -z - 0.05), 300, (min(s * 0.24, s * 0.38), 0.93, -0.12), (max(s * 0.24, s * 0.38), 1.13, 0.14)) for s in (-1, 1)]
    paint([*knees, *elbows], PATCH, rough=0.95, texture="moby_canvas", tile=0.22)

    ring = lambda t, off, n=36: [list(plate_at(-math.tau * i / n, t, off)) for i in range(n)]
    collar = loft([ring(-0.10, -0.004), ring(-0.13, 0.004), ring(-0.10, 0.011), ring(0.12, 0.010), ring(0.16, 0.002)], caps=False, smooth=50) # Rubber, clamped under the rim
    cuffs = [lathe([[0.034, -0.030], [0.043, -0.030], [0.048, -0.022], [0.0485, 0.0], [0.052, 0.006], [0.052, 0.016], [0.045, 0.022], [0.030, 0.022]], [s * 0.279, 0.792, 0.0755], 16, [-12, 0, 0]) for s in (-1, 1)]
    paint([collar, *cuffs], RUBBER, rough=0.7)

    plate = loft([ring(0.02, 0.008), ring(0.02, 0.014), *[ring(t, 0.016) for t in (0.12, 0.25, 0.4, 0.55, 0.7, 0.85, 1.0)]], caps=False, smooth=50)
    paint(plate, COPPER, rough=0.42, metal=0.75, texture="greenhouse_copper", tile=0.55)
    neck = lathe([[0.104, 1.440], [0.128, 1.440], [0.130, 1.447], [0.130, 1.456], [0.122, 1.460], [0.122, 1.484], [0.117, 1.488], [0.106, 1.488], [0.104, 1.480]], sides=36)
    metal = [neck]
    for k in range(4): # The brass straps that clamp the collar, meeting at the shoulders and in the middle
        a0, a1 = math.tau * k / 4 + 0.03, math.tau * (k + 1) / 4 - 0.03
        steps = [a0 + (a1 - a0) * i / 9 for i in range(10)]
        section = ((0.005, 0.016), (0.005, 0.022), (0.105, 0.022), (0.105, 0.016))
        points = [list(plate_at(a, t, off)) for a in steps for t, off in section]
        faces = [(i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j) for i in range(9) for j in range(4)] + [(0, 1, 2, 3), (39, 38, 37, 36)]
        strap = mesh(points, faces, "strap", 40)
        outward(strap)
        metal.append(strap)
    for k in range(12): # Wing nuts
        a = math.tau * (k + 0.5) / 12
        p, q = plate_at(a, 0.055, 0.021), plate_at(a, 0.055, 0.05)
        up = (q - p) / np.linalg.norm(q - p)
        tilt = [math.degrees(math.atan2(math.hypot(up[0], up[2]), up[1])), math.degrees(math.atan2(up[0], up[2])), 0]
        metal.append(lathe([[0.0085, 0], [0.0085, 0.007], [0.0045, 0.008], [0.0045, 0.020], [0, 0.021]], list(p), 8, tilt))
        wing = slab([[-0.017, 0.013], [-0.013, 0.005], [0, 0.003], [0.013, 0.005], [0.017, 0.013], [0.012, 0.017], [0.004, 0.011], [-0.004, 0.011], [-0.012, 0.017]], 0.0035, round=0)
        place(wing, turn=[0, float(rng.uniform(0, 180)), 0])
        metal.append(place(wing, list(p), tilt))
    paint(metal, BRASS, rough=0.38, metal=0.8)

    # Lead: a shield on the breast and one on the back, hung by lanyards from the studs
    shield = [[0.088, 0.115], [0.094, 0.05], [0.082, -0.03], [0.05, -0.095], [0, -0.122], [-0.05, -0.095], [-0.082, -0.03], [-0.094, 0.05], [-0.088, 0.115], [-0.04, 0.127], [0, 0.120], [0.04, 0.127]][::-1]
    shield = [[x * 0.86, y * 0.86] for x, y in shield]
    front = slab(shield, 0.034, [0, 1.135, 0.158], 0.008, [-3, 0, 0])
    back = slab(shield, 0.034, [0, 1.13, -0.148], 0.008, [3, 180, 0], 1)
    rim = [slab([[x * 0.8, y * 0.8 + 0.002] for x, y in shield], 0.008, [0, 1.135, 0.1775], 0.003, [-3, 0, 0], 1)]
    lead = [front, back, *rim]
    for s in (-1, 1): # Lead soles
        turn = [0, s * 7, 0]
        sole = slab([[x, z] for x, z in sole_outline(0.004)], 0.022, round=0.004, steps=1)
        place(sole, [0, 0.011, 0], [90, 0, 0])
        bend(sole, lambda x, y, z: [x, y, z])
        lead.append(place(sole, [s * 0.116, 0, -0.005], turn))
    paint(lead, LEAD, rough=0.62, metal=0.35)
    ropes = []
    for s in (-1, 1):
        stud = plate_at(s * math.tau * 1.5 / 12, 0.055, 0.032)
        ropes += [tube([list(stud), [s * 0.085, 1.262, 0.176], [s * 0.066, 1.232, 0.166]], 0.0045, 6, steps=3), tube([[s * 0.066, 1.245, 0.172], [s * 0.066, 1.226, 0.184], [s * 0.066, 1.214, 0.168]], 0.0045, 6, steps=3)]
        ropes.append(tube([[s * 0.075, 1.09, 0.166], [s * 0.15, 1.05, 0.120], [s * 0.195, 1.04, 0.02], [s * 0.15, 1.05, -0.11], [s * 0.075, 1.09, -0.155]], 0.0045, 6, steps=4))
    for s in (-1, 1): # Lashings over the boots
        for y, z0, z1, w in ((0.205, -0.085, 0.052, 0.074), (0.225, -0.088, 0.055, 0.077)):
            ropes.append(tube([[s * 0.116 + w * math.sin(a), y + 0.006 * math.sin(a * 2 + y * 90), (z0 + z1) / 2 + (z1 - z0) / 2 * 1.02 * math.cos(a) - 0.004] for a in [math.tau * i / 14 for i in range(14)]], 0.0042, 5, True, 1))
    paint(ropes, ROPE, rough=0.95)

    # Belt with a buckle, and a knife in a brass sheath
    def belt_at(a, y, off):
        s, c = math.sin(a), math.cos(a)
        w, d = 0.183 + off, 0.117 + off
        k = (abs(s) ** 2.3 + abs(c) ** 2.3) ** (-1 / 2.3)
        return [w * k * s, y + 0.012 * c, d * k * c]
    belt = loft([[belt_at(-math.tau * i / 32, y, off) for i in range(32)] for y, off in ((0.978, 0.002), (0.978, 0.010), (1.022, 0.010), (1.022, 0.002))], caps=False, smooth=30)
    tongue = box([0.10, 0.032, 0.004], [0.055, 0.986, 0.1305], 0.001, 1, [0, 7, -4])
    frog = box([0.05, 0.085, 0.012], [0.166, 0.925, 0.092], 0.004, 1, [0, 58, 0])
    leather = [belt, tongue, frog]
    uppers = [place(cloth_of(boot, (-0.085, 0.0, -0.115), (0.085, 0.27, 0.22), 0.0075, 620, "boot"), [s * 0.116, 0, -0.005], [0, s * 7, 0]) for s in (-1, 1)]
    paint(leather + uppers, LEATHER, rough=0.6)
    straps = []
    for s in (-1, 1):
        for z, high in ((0.085, 0.108), (0.02, 0.142)):
            path = [[-0.062, 0.018, z], [-0.057, 0.055, z], [-0.03, high - 0.006, z - 0.006], [0, high, z - 0.008], [0.03, high - 0.006, z - 0.006], [0.057, 0.055, z], [0.062, 0.018, z]]
            points = [[x * (1 + o * 0.05), y + o * 0.0035, zz + w] for x, y, zz in path for w, o in ((-0.011, 0), (-0.011, 1), (0.011, 1), (0.011, 0))]
            band = mesh(points, [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for i in range(6) for j in range(4)], "strap", 30)
            outward(band)
            straps.append(place(band, [s * 0.116, 0, -0.005], [0, s * 7, 0]))
    paint(straps, STRAP, rough=0.65)
    bright = [slab([[-0.026, -0.030], [0.026, -0.030], [0.026, 0.030], [-0.026, 0.030]], 0.004, [-0.004, 1.0, 0.1335], 0.0015, [0, 0, 0], 1),
        place(lathe([[0, -0.20], [0.012, -0.195], [0.0165, -0.17], [0.0165, -0.02], [0.019, -0.018], [0.019, 0.0], [0, 0.0]], sides=12), [0.176, 0.955, 0.100], [-4, 0, 5])]
    for s in (-1, 1): # Toe caps
        cap = cloth_of(lambda x, y, z: np.maximum(np.maximum(boot(x, y, z) - 0.003, 0.142 - z), -boot(x, y, z) - 0.004), (-0.075, 0.0, 0.12), (0.075, 0.11, 0.22), 0.0065, 110, "cap")
        bright.append(place(cap, [s * 0.116, 0, -0.005], [0, s * 7, 0]))
        bright.append(box([0.018, 0.02, 0.005], [s * 0.116 + s * 0.052, 0.075, 0.02], 0.001, 1, [0, 90, 0]))
    paint(bright, BRASS, rough=0.38, metal=0.8)
    handle_ = place(lathe([[0, 0], [0.013, 0], [0.0145, 0.03], [0.012, 0.06], [0.0155, 0.09], [0.012, 0.098], [0, 0.10]], sides=10), [0.176, 0.955, 0.100], [-4, 0, 5])
    paint(handle_, "#5b4128", rough=0.55)
    # Two iron hooks take the breastplate's neck from inside, up to the rail
    hooks = [tube([[s * 0.075, 1.462, 0.05], [s * 0.078, 1.44, 0.075], [s * 0.08, 1.452, 0.094], [s * 0.078, 1.50, 0.080], [s * 0.07, 1.57, 0.020], [s * 0.068, 1.625, -0.012], [s * 0.068, 1.642, -0.034], [s * 0.068, 1.625, -0.054]], 0.0045, 6, steps=3) for s in (-1, 1)]
    paint(hooks, IRON, rough=0.6, metal=0.5)
    return [cloth, *knees, *elbows, collar, *cuffs, plate, *metal, *lead, *ropes, *leather, *uppers, *straps, *bright, handle_, *hooks]


def helmet():
    """0.36 m tall. Its front port looks along +z."""
    bowl = lathe([[0.100, 0.020], [0.118, 0.022], [0.118, 0.052], [0.128, 0.070], [0.143, 0.100], [0.1525, 0.140], [0.155, 0.180], [0.151, 0.222], [0.139, 0.262], [0.118, 0.298], [0.088, 0.325], [0.050, 0.341], [0.018, 0.346], [0, 0.3465]], sides=32, sharp=60)
    bend(bowl, lambda x, y, z: [x * 0.97, y, z * (1.02 if z > 0 else 1.05)])
    copper = [bowl]
    brass = [lathe([[0.100, 0.0], [0.127, 0.0], [0.130, 0.004], [0.130, 0.020], [0.124, 0.025], [0.124, 0.031], [0.112, 0.034]], sides=32)]
    dark, bolts = [], []

    def port(yaw, pitch, y, out, wide, bars, nuts):
        """A window: flange on the bowl, tube, glass, and a guard."""
        flange = lathe([[wide * 1.42, -0.018], [wide * 1.42, 0.003], [wide * 1.36, 0.007], [wide * 1.14, 0.008], [wide * 1.14, 0.022], [wide * 1.08, 0.027], [wide * 0.97, 0.027], [wide * 0.94, 0.010]], sides=22)
        glass = lathe([[wide * 0.96, 0.009], [wide * 0.5, 0.0115], [0, 0.012]], sides=14)
        parts, inner = [flange], [glass]
        for k in range(nuts):
            a = math.tau * (k + 0.5) / nuts
            parts.append(lathe([[0.006, 0.004], [0.006, 0.012], [0, 0.0125]], [wide * 1.27 * math.sin(a), 0, wide * 1.27 * math.cos(a)], 6))
        for k in range(bars):
            u = (k - (bars - 1) / 2) * wide * 2 / (bars + 1)
            reach = math.sqrt(max((wide * 1.02) ** 2 - u * u, 0))
            parts.append(tube([[u, 0.024, -reach], [u, 0.038, -reach * 0.72], [u, 0.041, 0], [u, 0.038, reach * 0.72], [u, 0.024, reach]], 0.0034, 4, steps=1))
        if bars:
            for v in (-0.36, 0.36):
                reach = wide * math.sqrt(1 - v * v)
                parts.append(tube([[-reach, 0.024, v * wide], [-reach * 0.7, 0.041, v * wide], [reach * 0.7, 0.041, v * wide], [reach, 0.024, v * wide]], 0.0034, 4, steps=1))
        way = Matrix.Rotation(math.radians(yaw), 3, "Y") @ Matrix.Rotation(math.radians(pitch), 3, "X") @ Vector((0, 0, 1))
        at = [way.x * out, y + way.y * out, way.z * out]
        for thing in parts + inner:
            place(thing, at, [90 + pitch, yaw, 0])
        brass.extend(parts)
        dark.extend(inner)
    port(0, 0, 0.182, 0.150, 0.056, 0, 0) # The face port unscrews: it has lugs instead of nuts.
    for k in range(2):
        brass.append(box([0.014, 0.020, 0.030], [0, 0.182 + (0.056 * 1.12) * (1 if k else -1) - 0.010, 0.172], 0.003, 1))
    brass.append(tube([[0.055, 0.115, 0.150], [0.078, 0.135, 0.150], [0.084, 0.15, 0.142]], 0.003, 6)) # The chain it hangs by
    port(82, 0, 0.186, 0.142, 0.047, 3, 8)
    port(-82, 0, 0.186, 0.142, 0.047, 3, 8)
    port(0, -52, 0.182, 0.150, 0.036, 3, 6)
    # Behind: the elbow for the air pipe, and the valve that lets the used air out
    brass += [lathe([[0.030, -0.01], [0.030, 0.008], [0.019, 0.012], [0.017, 0.02]], [0.052, 0.222, -0.143], 16, [-90, -20, 0]),
        tube([[0.052, 0.222, -0.140], [0.058, 0.224, -0.168], [0.062, 0.212, -0.186], [0.063, 0.186, -0.190]], 0.0155, 12, steps=4),
        lathe([[0, -0.016], [0.021, -0.016], [0.021, 0.0], [0.018, 0.004]], [0.063, 0.186, -0.190], 6),
        lathe([[0.027, -0.012], [0.027, 0.006], [0.022, 0.010], [0.022, 0.026], [0.026, 0.028], [0.026, 0.036], [0.018, 0.040], [0, 0.040]], [-0.105, 0.150, -0.105], 16, [-90, 45, 0]),
        lathe([[0.012, -0.01], [0.012, 0.012], [0.008, 0.014], [0.008, 0.030], [0, 0.030]], [-0.090, 0.128, 0.128], 10, [78, -36, 0]),
        box([0.006, 0.010, 0.036], [-0.110, 0.115, 0.150], 0.002, 1, [0, 50, 0])]
    for s in (-1, 1): # Eyes for the lanyards of the front weight
        brass.append(tube([[s * 0.070, 0.090, 0.112], [s * 0.076, 0.094, 0.132], [s * 0.086, 0.092, 0.128], [s * 0.088, 0.088, 0.106]], 0.0035, 6))
    paint(copper, COPPER, rough=0.4, metal=0.75, texture="greenhouse_copper", tile=0.55)
    paint(brass, BRASS, rough=0.36, metal=0.8)
    paint(dark, "#0a1413", rough=0.08)
    return copper + brass + dark


def hose():
    """Forty feet of canvas pipe, in a loose coil."""
    path = []
    for i in range(57):
        a = math.tau * i / 14
        r = 0.112 + 0.012 * math.sin(i * 1.7) + 0.006 * math.sin(i * 0.61)
        path.append([r * math.cos(a), 0.014 + 0.0275 * i / 14 + 0.003 * math.sin(i * 2.3), r * math.sin(a)])
    path += [[0.15, 0.10, 0.03], [0.155, 0.055, 0.085], [0.135, 0.015, 0.125]]
    pipe = tube(path, 0.0135, 6, steps=1)
    paint(pipe, "#4b3b2a", rough=0.85)
    tip = [lathe([[0, 0], [0.019, 0], [0.019, 0.018], [0.015, 0.022], [0.015, 0.032], [0, 0.032]], [0.135, 0.0165, 0.122], 6, [90, 0, 0])]
    paint(tip, BRASS, rough=0.38, metal=0.8)
    return [pipe, *tip]


def look(path):
    """A picture of all of it, from the front and from the side."""
    scene = bpy.context.scene
    import mathutils
    for surface in bpy.data.materials: # The canvas picture's own blue, which isn't loaded here
        if surface.get("texture") == "moby_canvas":
            socket = surface.node_tree.nodes["Principled BSDF"].inputs["Base Color"]
            socket.default_value = [a * b for a, b in zip(socket.default_value, (0.274, 0.407, 0.655, 1))]
    for name, at, turn in (("Dress", (0, 0, 0), 0), ("Helmet", (0, 0, 1.62), 0), ("Hose", (0.55, 0, 1.2), 0)):
        thing = bpy.data.objects[name]
        thing.location = at
        for x, more in ((0.95, 75), (-0.95, 180)):
            twin = thing.copy()
            scene.collection.objects.link(twin)
            twin.location = (at[0] + x, at[1], at[2])
            twin.rotation_euler = (0, 0, math.radians(more))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.location, camera.rotation_euler = (0.0, -4.6, 1.15), (math.radians(88), 0, 0)
    camera.data.lens = 58
    scene.collection.objects.link(camera)
    scene.camera = camera
    for at, power, size in (((-2.5, -3, 3), 230, 0.8), ((3, -2.5, 1.5), 50, 2)):
        light = bpy.data.objects.new("light", bpy.data.lights.new("light", "AREA"))
        light.data.energy, light.data.size, light.location = power, size, at
        light.rotation_euler = (mathutils.Vector((0, 0, 1)) - mathutils.Vector(at)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(light)
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.12, 0.11, 0.10, 1)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1000
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    start(1)
    save("moby_diving_dress", "Standard diving dress with breastplate, weights and boots, its helmet and a coil of air pipe", parts={"Dress": dress(), "Helmet": helmet(), "Hose": hose()}, shade=0.75)
    if "--look" in sys.argv:
        look(sys.argv[sys.argv.index("--look") + 1])
