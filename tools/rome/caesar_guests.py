#!/usr/bin/env python3
"""Sculpts the veiled marble guests who lie at dinner in Caesar's house.

  tools/rome/caesar_guests.py      Into art/models/rome_caesar_guest_<pose>/

Each lies on the left elbow, on a cushion, with the head up and the legs drawn in behind, as people
did at a Roman table. A veil covers the head and face. The hands and feet are bare. The origin is on
top of the couch at the front, and +Z is toward the table.

One sheet over someone lying down hangs like a tent, so these have three pieces: a body in a tunic,
carved here, and a short veil and a mantle over the legs, draped by the loom in statues.py. Needs numpy, scipy, scikit-image, trimesh and fast-simplification.
"""
from multiprocessing import Pool

import numpy as np
import trimesh
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

import statues
from statues import MARBLE

STEP = 0.0065
CUSHION = [(np.array([-0.12, 0.085, -0.02]), np.array([0.32, 0.085, -0.02]), 0.085, 0.085)]
LOW, HIGH = np.array([-0.55, 0.0, -1.32]), np.array([0.55, 0.9, 0.3])


def limb(a, b, r, r2=None, folds=0, twist=0.0, deep=0.0, flat=1.0):
    """A rounded part from `a` to `b`. `folds` creases run along it, turning by `twist`, `deep` meters deep.
    `flat` squashes it from above."""
    return np.array(a, float), np.array(b, float), r, r if r2 is None else r2, folds, twist, deep, flat


def hand(wrist, tips, spread):
    """A bare hand, lying flat: its palm, four fingers and a thumb."""
    wrist, tips, spread = (np.array(v, float) for v in (wrist, tips, spread))
    way = tips - wrist
    palm = wrist + way * 0.5
    parts = [limb(wrist, wrist + way * 0.25, 0.024, 0.026), limb(wrist + way * 0.25 - spread * 0.018, palm - spread * 0.024, 0.02, 0.017), limb(wrist + way * 0.25 + spread * 0.018, palm + spread * 0.024, 0.02, 0.017)]
    for i, long in enumerate((0.88, 1.0, 0.97, 0.8)):
        side = spread * (i - 1.5) * 0.021
        knuckle = palm + side * 0.9
        middle = wrist + way * (0.5 + (long - 0.5) * 0.55) + side + [0, 0.006, 0]
        parts += [limb(knuckle, middle, 0.0115, 0.0105), limb(middle, wrist + way * long + side * 1.05 - [0, 0.006, 0], 0.0105, 0.008)]
    return parts + [limb(wrist + way * 0.2 - spread * 0.025, wrist + way * 0.52 - spread * 0.056, 0.014, 0.01)]


def foot(heel, toes):
    heel, toes = np.array(heel, float), np.array(toes, float)
    way = toes - heel
    side = np.cross(way / np.linalg.norm(way), [0, 1, 0])
    parts = [limb(heel, heel + way * 0.6, 0.034, 0.032), limb(heel + way * 0.3 + [0, 0.02, 0], heel + way * 0.7, 0.03, 0.026)]
    return parts + [limb(heel + way * 0.65 + side * o, heel + way * n + side * o * 1.15, 0.016, r) for o, n, r in ((0.026, 1.0, 0.014), (0.007, 1.0, 0.01), (-0.008, 0.96, 0.009), (-0.021, 0.91, 0.009), (-0.032, 0.86, 0.008))]


def lying(head, right, knee):
    """The cloth and the skin of a guest. `head` is where the head is and how far the face turns (degrees),
    `right` is the right elbow, wrist and fingertips, and `knee` how high the upper knee stands."""
    at, turn = np.array(head[:3]), np.radians(head[3])
    face = lambda side, up, out: at + [side * np.cos(turn) + out * np.sin(turn), up, out * np.cos(turn) - side * np.sin(turn)]
    neck = np.array([0.03, 0.55, -0.21])
    elbow, wrist, tips = right
    cloth = [
        limb(face(0, 0.035, -0.025), face(0, 0.03, 0.012), 0.103, 0.098, 7, 0.4, 0.004), # The head, the brow, the nose and the chin under a veil
        limb(face(0, 0.0, 0.045), face(0, -0.06, 0.05), 0.066, 0.052), limb(face(0, 0.03, 0.098), face(0, -0.012, 0.114), 0.011, 0.016), limb(face(0, -0.085, 0.064), face(0, -0.088, 0.066), 0.03),
        limb(face(-0.05, 0.052, 0.07), face(0.05, 0.052, 0.07), 0.026), limb(face(-0.018, -0.05, 0.088), face(0.018, -0.05, 0.088), 0.012),
        limb(face(0, -0.02, -0.03), neck, 0.092, 0.115, 9, 1.4, 0.009), limb(face(0, -0.08, -0.02), neck + [0, -0.03, 0.05], 0.066, 0.105, 7, 1.0, 0.009),
        limb((0.19, 0.475, -0.19), (-0.14, 0.52, -0.23), 0.088, 0.082, 6, 1.0, 0.008),
        limb((0.03, 0.45, -0.23), (0.0, 0.24, -0.45), 0.165, 0.155, 6, 1.0, 0.008), limb((0.03, 0.33, -0.27), (0.04, 0.08, -0.24), 0.15, 0.2, 8, 0.5, 0.013), limb((-0.07, 0.19, -0.56), (0.08, 0.16, -0.56), 0.152, 0.145, 10, 1.2, 0.015),
        limb((0.21, 0.46, -0.19), (0.26, 0.21, -0.08), 0.08, 0.07, 8, 2.2, 0.011), limb((0.26, 0.195, -0.09), (0.15, 0.2, 0.0), 0.07, 0.052, 7, 1.5, 0.01),
        limb((-0.15, 0.51, -0.22), elbow, 0.08, 0.066, 8, 2.0, 0.011), limb(elbow, np.array(elbow) * 0.42 + np.array(wrist) * 0.58, 0.064, 0.052, 7, 2.0, 0.01),
        limb((-0.08, 0.22, -0.56), (-0.17, knee, -0.83), 0.118, 0.085, 10, 1.6, 0.014), limb((-0.17, knee, -0.83), (-0.12, 0.08, -1.05), 0.084, 0.062, 8, 1.2, 0.013),
        limb((0.08, 0.14, -0.56), (0.21, 0.09, -0.85), 0.12, 0.088, 10, 1.4, 0.014), limb((0.21, 0.085, -0.85), (0.0, 0.07, -1.05), 0.082, 0.06, 8, 1.0, 0.012)]
    skin = hand((0.13, 0.2, 0.015), (-0.02, 0.182, 0.1), (0.42, 0.0, 0.9)) + [limb(np.array(elbow) * 0.45 + np.array(wrist) * 0.55, wrist, 0.032, 0.023)] + hand(wrist, tips, (0.95, 0.0, 0.2)) + foot((-0.1, 0.06, -1.09), (0.1, 0.045, -1.17)) + foot((0.02, 0.05, -1.08), (0.22, 0.036, -1.12))
    sheets = {"veil": (("disc", 0.62), (at[0], at[2])), "mantle": (("sheet", 0.84, 0.96), (0.02, -0.7))}
    return cloth, skin, sheets


def gaps(p, part):
    """How far points are from a part, and the depth of its creases there."""
    a, b, r, r2, folds, twist, deep, flat = part
    squash = np.array([1, 1 / flat, 1])
    a, b, q = a * squash, b * squash, p * squash
    way = b - a
    long = np.linalg.norm(way)
    t = np.clip(((q - a) @ way) / max(long * long, 1e-9), 0, 1)
    d = q - (a + t[:, None] * way)
    gap = (np.sqrt((d * d).sum(1)) - (r + (r2 - r) * t)) * (flat ** 0.5)
    if not folds:
        return gap, 0.0
    along = way / max(long, 1e-9)
    side = np.cross(along, [0.31, 0.9, 0.29])
    side /= np.linalg.norm(side)
    angle = np.arctan2(d @ np.cross(along, side), d @ side)
    sway = 0.55 * np.sin(p[:, 0] * 17 + p[:, 2] * 11 + folds) + 0.45 * np.sin(p[:, 1] * 23 - p[:, 0] * 9 + twist * 3)
    wave = 0.5 + 0.5 * np.sin(folds * angle + twist * 6 * t + sway * 1.7)
    fine = 0.5 + 0.5 * np.sin(folds * 2 * angle - twist * 4 * t + sway * 2.3)
    # Broad ridges with narrow creases, shallow where the cloth is pulled tight over the top.
    tight = 0.45 + 0.55 * np.clip(0.75 - d[:, 1] / (np.sqrt((d * d).sum(1)) + 1e-9), 0, 1)
    return gap, deep * tight * (0.8 * (1 - np.sqrt(wave)) + 0.25 * (1 - np.sqrt(fine)))


def blend(p, parts, k):
    """The distance to several parts, melted together, and their creases."""
    found = [gaps(p, part) for part in parts]
    near = np.min([g for g, _ in found], 0)
    total, crease = np.zeros(len(p)), np.zeros(len(p))
    for gap, deep in found:
        w = np.exp(-k * np.minimum(gap - near, 1.0))
        total += w
        crease += w * deep
    return near - np.log(total) / k + crease / total


def carve(pose):
    """The body, in a tunic."""
    cloth, skin = POSES[pose][:2]
    shape = np.ceil((HIGH - LOW) / STEP).astype(int) + 1
    grid = np.stack(np.meshgrid(*[LOW[i] + np.arange(shape[i]) * STEP for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
    rough = np.min([gaps(grid, (*part[:4], 0, 0, 0, part[7]))[0] for part in cloth + skin], 0)
    near = rough < 0.07
    field = rough.copy()
    field[near] = np.minimum(blend(grid[near], cloth, 38.0), blend(grid[near], skin, 170.0))
    field = np.maximum(field, 0.002 - grid[:, 1]).reshape(shape) # Flat where it lies on the couch.
    points, faces, _, _ = marching_cubes(field, 0.0, spacing=(STEP,) * 3)
    mesh = trimesh.Trimesh(points + LOW, faces[:, ::-1], process=True)
    if mesh.volume < 0:
        mesh.invert()
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    trimesh.smoothing.filter_taubin(mesh, iterations=5)
    return mesh, field < 0


def drape(pose, piece):
    """The veil or the mantle, let fall over the body."""
    cloth, skin, sheets = POSES[pose]
    name = f"{pose}_{piece}"
    statues.FIGURES[name] = ([part[:4] for part in cloth + skin + CUSHION], *sheets[piece], MARBLE, 0)
    flat, p, ids = statues.settle(name, 90, 110, 12, statues.settle(name, 30, 500, 15))
    if piece == "veil": # The loom holds the crown flat. Lay it on the head.
        top = np.hypot(*flat.T) < 0.11
        for _ in range(4):
            gap, out = statues.distance(p[top], statues.FIGURES[name][0])
            p[top] -= out * ((gap - 0.007) * np.clip((0.11 - np.hypot(*flat[top].T)) / 0.03, 0, 1))[:, None]
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    mesh = trimesh.Trimesh(p, np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]]), process=False)
    mesh.remove_unreferenced_vertices()
    trimesh.smoothing.filter_laplacian(mesh, iterations=5 if piece == "veil" else 1) # Fine pleats would look like hair.
    return mesh


def make(pose):
    body, solid = carve(pose)
    solid = solid.astype(np.float32)
    solid = gaussian_filter(solid, 0.024 / STEP) * 0.5 + gaussian_filter(solid, 0.05 / STEP) * 0.5
    thin, shades = [], []
    for mesh, faces in ((body, 6000), (drape(pose, "veil"), 1800), (drape(pose, "mantle"), 2800)):
        # Darker where the stone is hemmed in, and in the folds.
        smooth = mesh.copy()
        trimesh.smoothing.filter_laplacian(smooth, iterations=14)
        fold = ((smooth.vertices - mesh.vertices) * mesh.vertex_normals).sum(1)
        where = np.clip(np.round((mesh.vertices + mesh.vertex_normals * 0.012 - LOW) / STEP).astype(int), 0, np.array(solid.shape) - 1)
        shade = np.clip(1.3 - solid[tuple(where.T)] - fold * 45, 0.4, 1.12) * 1.7 - 0.85
        less = mesh.simplify_quadric_decimation(face_count=faces)
        thin.append(less)
        shades.append(shade[cKDTree(mesh.vertices).query(less.vertices)[1]])
    whole = trimesh.util.concatenate(thin)
    statues.save("caesar_guest_" + pose, whole, np.clip(np.concatenate(shades)[:, None] * np.array(MARBLE), 0, 1))
    return pose, len(whole.faces), whole.bounds.round(2).tolist()


POSES = {
    "resting": lying((0.02, 0.7, -0.17, 14), ((-0.29, 0.33, -0.36), (-0.235, 0.4, -0.6), (-0.17, 0.4, -0.8)), 0.31),
    "listening": lying((0.05, 0.69, -0.15, -22), ((-0.31, 0.29, -0.2), (-0.21, 0.1, -0.01), (-0.12, 0.022, 0.11)), 0.27),
}

if __name__ == "__main__":
    with Pool(2) as pool:
        for made in pool.imap_unordered(make, POSES):
            print(*made, flush=True)
