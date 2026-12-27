#!/usr/bin/env python3
"""Sculpts the people of the finale: souls in ash and bronze, marble penitents and saints.

  tools/finale/figures.py                 All of them, into art/models/finale_figures/<name>.glb
  tools/finale/figures.py ferryman ...    Only these
  tools/finale/figures.py --look NAME ... Also a picture of each, in out/figures/

Each file in tools/finale/figures/ holds a dictionary FIGURES, and each entry makes one mesh:

  "name": {
    "body": {"sex", "old", "weight", "muscle", "height"},   see Body in body.py. What is left out differs from figure to figure
    "pose": {...},                                          see body.py
    "cloth": {"kind": "cloak" | "shroud", "length": 1.3},   or left out. "torn": 0.4 frays its hem that deep
    "hair": "long",                                         one of STYLES in sculpt.py, "shorn", True for any, or left out for any or none
    "beard": 0.06,                                          how long, or False, or left out. "torn": 0.4 frays its hem that deep
    "face": "grief",                                        one of FACES in body.py, or left out for one that suits the pose
    "seed": 7,                                              who it is, if not the one that goes with the name. None is the plain body
    "add": [function(body) -> trimesh.Trimesh],             things worn or held, placed by body.at and body.turned
    "cut": {"above": 1.0},                                  a bust, or somebody sunk in ice
    "faces": 6000,
    "shell": True,                                          one closed skin round it all, for somebody in cloth with few faces
  }

A cloak hangs from the neck and leaves the head bare. A shroud covers the head, and with "face": True
leaves the face open, like a hood. With "follows" the opening is where the head is turned. For a raised chin "face" can say where: (from the crown to its middle, half its width,
half its height). With "brow": 0.1 it is a veil that ends that far in front of the crown. "wide" cuts a cloak off at both sides.
"cloth" can be a list, and one with "over": True lies on those before it. "under" is a list like "add", worn under the cloth.
plate.py makes armor for "under", and helmets, crowns and shields. Each thing worn or held is thinned by itself and keeps its edges.
"edge": (0.7, -0.4, 0.1) is for somebody on a drum: how wide it is, how high the ground round it is, and how much higher for each meter behind.
"only": "add" makes only what is worn or held, for a material of its own. "cut" also takes "ahead": 0.3, which keeps what is
farther forward, such as a hand held out. Lengths are from the neck or crown to the hem, in meters.

The figures stand on y = 0, or as deep as "sink" puts them, and face +Z. They have no material worth keeping: give them
one in the game with FinaleFigures. Their points hold a gray that darkens folds and hollows, and for figure_stone.gdshader
also which way each place is open (UV2) and how raised it is (CUSTOM0.x). A name with _far at its end is the same person.

A crowd wants 700 to 1,500 faces for each, and a figure the player stands in front of 9,000 to 20,000. Above 700, up to
twice as many are made as "faces" says, since the game leaves some out by itself with distance. Face and hands get the most of them.

Needs numpy, scipy, scikit-image, trimesh, fast-simplification, numba and Pillow.
"""
import importlib.util
import json
import struct
import sys
import zlib
from multiprocessing import Pool
from pathlib import Path

import numba
import numpy as np
import trimesh
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import sculpt
from body import Body, triangles, _WEIGHTS

ROOT = HERE.parents[1]
GAP = 0.009 # Between skin and cloth.


def figures():
    result = {}
    for path in sorted((HERE / "figures").glob("*.py")):
        spec = importlib.util.spec_from_file_location(path.stem, path)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        result.update(module.FIGURES)
    return result


class Skin:
    """The posed body as something cloth can lie on."""

    def __init__(self, mesh):
        fine = mesh.copy()
        self.points = np.concatenate([fine.vertices, fine.triangles_center])
        self.normals = np.concatenate([fine.vertex_normals, fine.face_normals])
        self.tree = cKDTree(self.points)

    def nearest(self, p):
        """The place on the body closest to each point, and which way is out there."""
        near = self.tree.query(p, distance_upper_bound=0.16)[1] # Looking farther takes much longer.
        far = near == len(self.points)
        near[far] = 0
        places = self.points[near]
        places[far] = 1e3
        return places, self.normals[near]


@numba.njit(cache=True)
def pull_straight(p, first, second, rests, stiff, rounds, near, out, held, anchor):
    """Pulls every thread to its length, and lets the body hold the cloth up meanwhile."""
    touching = np.zeros(len(p), np.bool_)
    for turn in range(rounds):
        for n in range(len(first)):
            i, j = first[n], second[n]
            dx, dy, dz = p[j, 0] - p[i, 0], p[j, 1] - p[i, 1], p[j, 2] - p[i, 2]
            size = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-9
            push = 0.5 * stiff[n] * (size - rests[n]) / size
            p[i, 0] += dx * push
            p[i, 1] += dy * push
            p[i, 2] += dz * push
            p[j, 0] -= dx * push
            p[j, 1] -= dy * push
            p[j, 2] -= dz * push
        if turn % 3 == 2:
            for i in range(len(p)):
                ax, ay, az = p[i, 0] - near[i, 0], p[i, 1] - near[i, 1], p[i, 2] - near[i, 2]
                deep = GAP - (ax * out[i, 0] + ay * out[i, 1] + az * out[i, 2])
                touching[i] = deep > 0 and ax * ax + ay * ay + az * az < 0.02
                if touching[i]:
                    p[i] += out[i] * deep
            for n in range(len(held)):
                p[held[n]] = anchor[n]
    return touching


def hang(cloth, body, skin, across, steps, rounds, before=None):
    """Lets a round cloth fall, first a coarse one and then finer ones from where that lay."""
    shroud = cloth["kind"] == "shroud"
    length = cloth.get("length", 1.45)
    hole = 0.0 if shroud else cloth.get("neck", 0.085)
    step = 2 * (length + hole) / across
    n = across + 1
    gx, gz = np.meshgrid(np.arange(n) * step - length - hole, np.arange(n) * step - length - hole, indexing="ij")
    far = np.hypot(gx, gz)
    keep = (far <= length + hole) & (far >= hole)
    if cloth.get("open"): # Down the front, like a cape.
        keep &= ~((np.abs(gx) < cloth["open"] * np.maximum(gz, 0)) & (gz > 0))
    if shroud and cloth.get("face"):
        out, wide, tall = (0.25, 0.085, 0.13) if cloth["face"] is True else cloth["face"]
        yaw = 0.0
        if cloth.get("follows"): # The opening goes where the head is turned.
            ahead = body.turned["head"] @ np.array([0, 0, 1.0])
            yaw = np.arctan2(ahead[0], ahead[2])
        keep &= ~((np.hypot((gx * np.cos(yaw) - gz * np.sin(yaw)) / wide, (gz * np.cos(yaw) + gx * np.sin(yaw) - out) / tall) < 1))
    if cloth.get("brow"): # A veil that ends above the forehead and falls down on both sides of the face.
        keep &= ~((gz > cloth["brow"] - 0.5 * gx ** 2) & (np.abs(gx) < cloth.get("wide", 0.075) + cloth.get("part", 0.3) * np.maximum(gz - cloth["brow"], 0)))
    elif cloth.get("wide"): # For somebody lying down, whose cloak would else be a disc on the ground.
        keep &= np.abs(gx) < cloth["wide"] * (1 + 0.07 * np.sin(gz * 11) + 0.05 * np.sin(gz * 23 + 1))
    ids = -np.ones((n, n), int)
    ids[keep] = np.arange(keep.sum())
    flat = np.stack([gx[keep], gz[keep]], 1)
    from_middle = np.hypot(*flat.T)
    crown = body.at["head"] + body.turned["head"] @ (body.joints["head-2"] - body.head("head")) if "head-2" in body.joints else None
    top = skin.points[skin.points[:, 1].argmax()]
    if shroud:
        middle = np.array([top[0], top[1] + 0.02, top[2] + (0.02 if not cloth.get("face") else 0.0)])
    else:
        middle = body.at["neck01"] + np.array([0, 0.055, 0.012])
    if before is None:
        lift = cloth.get("lift", 0.12)
        p = np.stack([flat[:, 0] * 0.9 + middle[0], middle[1] + lift * np.clip((from_middle - hole) * 6, 0, 1), flat[:, 1] * 0.9 + middle[2]], 1)
        if shroud:
            p[:, 1] = middle[1] + 0.02
        around = np.arctan2(flat[:, 1], flat[:, 0])
        p[:, 1] += 0.03 * np.sin(around * cloth.get("folds", 9) + 1.3) * from_middle
    else:
        from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
        p = LinearNDInterpolator(before[0], before[1])(flat)
        gone = np.isnan(p[:, 0])
        p[gone] = NearestNDInterpolator(before[0], before[1])(flat[gone])
        p += np.random.default_rng(7).normal(0, 0.0006, p.shape)
    links = []
    for dx, dz, stiff in ((1, 0, 1), (0, 1, 1), (1, 1, 0.12), (1, -1, 0.12), (2, 0, 0.02), (0, 2, 0.02)):
        i, j = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
        ok = (i + dx < n) & (j + dz < n) & (j + dz >= 0)
        i, j = i[ok], j[ok]
        ok = (ids[i, j] >= 0) & (ids[i + dx, j + dz] >= 0)
        i, j = i[ok], j[ok]
        links.append((ids[i, j], ids[i + dx, j + dz], np.full(len(i), step * np.hypot(dx, dz)), np.full(len(i), float(stiff))))
    links = [np.concatenate(column) for column in zip(*links)]
    # The collar, or the crown of the head, holds the cloth.
    held = from_middle < (max(0.06, step * 1.1) if shroud else hole + step * 1.01) # Held at one point alone, a hood slips off.
    anchor = p[held].copy()
    if not shroud:
        ring = flat[held] / np.maximum(from_middle[held], 1e-6)[:, None]
        lean = body.turned["spine01"]
        anchor = middle + np.stack([ring[:, 0], np.zeros(len(ring)), ring[:, 1]], 1) @ lean.T * cloth.get("collar", 0.078)
    pull = np.array(cloth.get("wind", (0, 0, 0)), float) + [0, -9.8, 0]
    old, pull = p.copy(), pull / 160 ** 2
    floor = cloth.get("floor", 0.004)
    for _ in range(steps):
        move = (p - old) * (0.955 if before is None else 0.9)
        old = p.copy()
        p = p + move + pull
        near, out = skin.nearest(p)
        inside = pull_straight(p, *links, rounds, near, out, np.flatnonzero(held), anchor)
        old[inside] += (p[inside] - old[inside]) * 0.8
        edge, below, slope = cloth.get("edge", (99.0, 0, 0))
        level = np.where(np.hypot(p[:, 0], p[:, 2]) > edge, below - slope * p[:, 2], floor)
        low = p[:, 1] < level
        p[low, 1] = level[low]
        old[low] = p[low]
    return flat, p, ids


def drape(cloth, body, skin):
    done = None
    # A hood that is woven too wide slips through the head.
    first = max(52, round(cloth.get("length", 1.45) * 39)) if cloth.get("follows") else 52
    for across, steps, rounds in ((first, 700, 12), (first * 2, 220, 14), (max(cloth.get("fine", 170), first * 2 + 40) if first > 52 else cloth.get("fine", 170), 90, 12)):
        done = hang(cloth, body, skin, across, steps, rounds, done)
    flat, p, ids = done
    if cloth.get("torn"): # Slits and tatters that run up from the hem, and a few holes.
        around, r = np.arctan2(*flat.T), np.hypot(*flat.T)
        seed = cloth.get("seed", 0)
        fray = sum(a * np.abs(np.sin(around * k + seed + r * 1.5 * np.sin(k + seed))) ** 3 for a, k in ((0.55, 3.5), (0.45, 7.5), (0.3, 17.0)))
        spots = np.sin(flat[:, 0] * 17 + seed) * np.sin(flat[:, 1] * 14 + seed * 2) + 0.4 * np.sin(flat[:, 0] * 41 + flat[:, 1] * 33)
        gone = (r > r.max() - cloth["torn"] * (0.08 + fray)) | ((spots > 1.08) & (r > 0.45 * r.max()))
        ids = np.where(ids >= 0, np.where(gone[ids], -1, ids), -1)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    mesh = trimesh.Trimesh(p, np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]]), process=False)
    mesh.remove_unreferenced_vertices()
    trimesh.smoothing.filter_taubin(mesh, iterations=5)
    return mesh


def comb(mesh, body, posed, tonsure=False):
    """Short hair that has the same points in every pose of a body, for those who move."""
    if not hasattr(body, "combed"):
        used, grow, faces = sculpt.finer("body")
        rest = grow @ body.rest[used]
        still = trimesh.Trimesh(rest, faces, process=False)
        still.rest = rest
        at, turned = body.at, body.turned
        body.at, body.turned = {"head": body.head("head")}, {"head": np.eye(3)}
        body.combed = sculpt.locks(body, still, "tonsure" if tonsure else "short", None, 3).simplify_quadric_decimation(face_count=1800)
        body.at, body.turned = at, turned
    hair = body.combed
    # Where the skull of this pose is, as `body` may have been posed again since.
    ids = np.array([int(i) for i, w in _WEIGHTS["head"] if w > 0.95])
    home, there = body.rest[ids], posed[ids]
    u, _, v = np.linalg.svd((home - home.mean(0)).T @ (there - there.mean(0)))
    turned = v.T @ np.diag([1, 1, np.sign(np.linalg.det(v.T @ u.T))]) @ u.T
    return trimesh.Trimesh(there.mean(0) + (hair.vertices - home.mean(0)) @ turned.T, hair.faces, process=False)


def suits(how, dice):
    """A face that goes with the pose."""
    pose = how.get("pose", {})
    mouth = pose.get("mouth", 0)
    lies = abs(np.array(pose.get("tilt", (0, 0, 0)))[[0, 2]]).max() > 60
    if mouth >= 0.55:
        return dice.choice(["pain", "fear", "anger", "weeping"], p=[0.4, 0.3, 0.12, 0.18])
    if mouth > 0:
        return dice.choice(["calm", "grief", "pain"], p=[0.4, 0.35, 0.25])
    if lies:
        return dice.choice(["sleep", "weeping", "pain"], p=[0.45, 0.3, 0.25])
    if "cloth" in how:
        return dice.choice(["calm", "stern", "grief"], p=[0.5, 0.35, 0.15])
    return dice.choice(["grief", "pain", "stern", "weeping"], p=[0.4, 0.3, 0.15, 0.15])


def crisp(mesh):
    """Folds with a sharper crest and a deeper hollow, and a hem that has some thickness."""
    p = sculpt.sharpen(mesh.vertices, mesh.faces, ((3, 0.6), (12, 0.6), (40, 0.35)), 0.010)
    return trimesh.Trimesh(p, mesh.faces, process=False)


def carve(name, how):
    """One figure with all its detail, and what each of its points knows of the light."""
    who = how.get("seed", zlib.crc32(name.encode()) % 100000)
    seed = who or 0
    dice = np.random.default_rng(seed + 1)
    body = Body(seed=who, **how.get("body", {}))
    how = {**how, "face": how.get("face", str(suits(how, dice)))}
    posed = body.pose({"face": how["face"], **how.get("pose", {})})
    skin, balls = sculpt.skin(body, posed, how), sculpt.eyes(body, posed)
    if how.get("stand", True): # On its lowest point.
        low = skin.vertices[:, 1].min()
        for thing in (skin, balls):
            thing.vertices = thing.vertices - [0, low, 0]
        posed[:, 1] -= low
        for joint in body.at.values():
            joint[1] -= low
    body.posed = posed # For things worn.
    under = [thing(body) for thing in how.get("under", [])]
    bears = [thing.metadata.get("bears", thing) for thing in under]
    pieces, drapes, hair = [skin, balls], [], None
    cloths = how.get("cloth", [])
    cloths = cloths if isinstance(cloths, list) else [cloths]
    if cloths:
        plain = trimesh.Trimesh(posed, triangles("body"), process=False)
        plain.remove_unreferenced_vertices()
        surface = Skin(trimesh.util.concatenate([plain] + bears))
        for cloth in cloths:
            if cloth.get("over"): # Lies on what is worn already.
                surface = Skin(trimesh.util.concatenate([plain] + bears + drapes))
            drapes.append(crisp(drape(cloth, body, surface)))
    style, beard = sculpt.choose(how, body, seed)
    adds = [thing(body) for thing in how.get("add", [])]
    crown = skin.vertices[skin.vertices[:, 1].argmax()]
    if how.get("hair") in (None, True) and any((np.linalg.norm(m.vertices - crown, axis=1) < 0.07).any() for m in adds):
        style = False # Under a hat or a helmet.
    if any(c["kind"] == "shroud" for c in cloths):
        style = False # It would come through the hood.
        beard = beard if any(c.get("face") for c in cloths) else None
    if style or beard:
        hair = sculpt.locks(body, skin, style, beard, seed, trimesh.util.concatenate(drapes) if drapes else None, next((c["wind"] for c in cloths if "wind" in c), None))
        if hair is not None:
            pieces.append(hair)
    for worn_ in under: # Skin under plates would only come through them.
        hides = worn_.metadata.get("plate")
        if hides is not None:
            covered = hides[cKDTree(posed).query(skin.vertices)[1]]
            skin.update_faces(~covered[skin.faces].all(1))
            skin.remove_unreferenced_vertices()
    if drapes:
        # What the cloth hides is left out.
        cover = cKDTree(np.concatenate([m.vertices for m in drapes]))
        for m in pieces:
            far, _ = cover.query(m.vertices + m.vertex_normals * GAP * 1.6)
            if any(c.get("follows") for c in cloths): # All of a face stays, up to the edge of its hood.
                far[np.linalg.norm(m.vertices - body.at["head"] - body.turned["head"] @ np.array([0, 0.045, 0.075]), axis=1) < 0.095] = 1.0
            m.update_faces(~(far < 0.014)[m.faces].all(1))
            m.remove_unreferenced_vertices()
    drapes += under
    worn = len(drapes)
    for added in adds:
        if added.volume < 0: # Inside out.
            added.invert()
        drapes.append(added)
    kinds = [(m, m is hair, False) for m in pieces] + [(m, False, "plate" not in m.metadata) for m in drapes]
    kinds = [one for one in kinds if len(one[0].faces)]
    pieces = [one[0] for one in kinds]
    of_hair, thin = (np.concatenate([np.full(len(one[0].faces), one[i]) for one in kinds]) for i in (1, 2))
    of_skin = np.concatenate([np.full(len(one[0].faces), one[0] is skin) for one in kinds])
    made = {id(m): n + 1 for n, m in enumerate([m for m in under if "plate" in m.metadata] + adds)} # Things, not people or cloth.
    of_thing = np.concatenate([np.full(len(one[0].faces), made.get(id(one[0]), 0)) for one in kinds])
    whole = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for m in pieces])
    sheet = np.zeros(len(whole.vertices), bool)
    sheet[whole.faces[thin].ravel()] = True
    tone = shade(whole, [whole], sheet)
    if how.get("only") == "add":
        added = np.concatenate([np.full(len(m.faces), any(m is other for other in drapes[worn:])) for m, *_ in kinds])
        whole.update_faces(added)
        of_hair, thin, of_skin, of_thing = of_hair[added], thin[added], of_skin[added], of_thing[added]
    cut = how.get("cut", {})
    # Nobody will see what no light finds, such as the inside of a shut mouth.
    keep = (np.asarray(tone)[:, 0][whole.faces] > 0.041).any(1) | thin
    if cloths:
        keep &= ~crumbs(whole, of_skin & keep)
    whole.update_faces(keep)
    of_hair, of_thing = of_hair[keep], of_thing[keep]
    if cut:
        keep = np.ones(len(whole.faces), bool)
        for key, y in cut.items():
            if key == "ahead":
                keep &= whole.vertices[whole.faces][:, :, 2].min(1) > y
                continue
            height = whole.vertices[whole.faces][:, :, 1]
            keep &= (height.max(1) > y) if key == "above" else (height.min(1) < y)
        whole.update_faces(keep)
        of_hair, of_thing = of_hair[keep], of_thing[keep]
    sink = np.array([0, how.get("sink", 0), 0])
    whole.vertices = whole.vertices - sink
    places = [(body.at["head"] + body.turned["head"] @ np.array([0, 0.075, 0.03]) - sink, 0.15, 2.7)]
    places += [(body.at["wrist" + mark] * 0.3 + body.at["finger3-1" + mark] * 0.7 - sink, 0.10, 1.5) for mark in (".L", ".R")]
    lens = sculpt.Lens(places)
    lens.of_hair = of_hair # Which faces are hair.
    lens.of_thing = of_thing # Which belong to something made, by its number, or 0.
    lens.shell = how.get("shell", False)
    lens.favor = how.get("favor", 1.0) # How far the face and hands are finer than the rest.
    ahead = body.turned["head"] @ np.array([0, 0, 1.0])
    lens.yaw = float(np.degrees(np.arctan2(ahead[0], ahead[2]))) # Which way it looks.
    return whole, tone, lens


def shade(mesh, others, sheet=None):
    """What each point knows of the light: how open it is (from 0 to 1), which way, and how raised it is (-1 to 1).
    Where `sheet` is true, as on cloth, it is the more open of its two sides."""
    p, faces = np.concatenate([m.vertices for m in others]), []
    count = 0
    for m in others:
        faces.append(m.faces + count)
        count += len(m.vertices)
    faces = np.concatenate(faces)
    open_, way = sculpt.daylight(mesh.vertices, mesh.vertex_normals, p, faces)
    if sheet is not None and sheet.any():
        behind, back = sculpt.daylight(mesh.vertices[sheet], -mesh.vertex_normals[sheet], p, faces)
        better = behind > open_[sheet]
        open_[sheet] = np.where(better, behind, open_[sheet])
        way[sheet] = np.where(better[:, None], back, way[sheet])
    raised = sculpt.shape_of(mesh.vertices, mesh.faces)
    open_ = np.clip(open_ * (1 + 0.45 * np.minimum(raised, 0)), 0.04, 1)
    return Tone(np.column_stack([open_, way, raised]))


def crumbs(mesh, faces, least=0.006):
    """Which of these faces belong to shreds smaller than that many square meters, cut off from the rest. They are bits
    of skin that lie under cloth. They look like holes, and thinning can't merge them, so they take the faces of all else."""
    ids = np.flatnonzero(faces)
    if not len(ids):
        return np.zeros(len(mesh.faces), bool)
    some = mesh.faces[ids]
    group = trimesh.graph.connected_component_labels(np.concatenate([some[:, :2], some[:, 1:]]), node_count=len(mesh.vertices))[some[:, 0]]
    small = np.bincount(group, mesh.area_faces[ids]) < least
    result = np.zeros(len(mesh.faces), bool)
    result[ids[small[group]]] = True
    return result


class Tone(np.ndarray):
    """The five numbers of each point. Used as plain gray by tools that know no better."""

    def __new__(cls, values):
        return np.asarray(values).view(cls)


def gray_of(tone):
    tone = np.asarray(tone)
    return tone[:, 0] if tone.ndim == 2 else tone


def shell_of(whole, want, cell=0.018):
    """One closed skin round everything. Folded cloth falls into scraps when so few faces are left of it."""
    from scipy.ndimage import distance_transform_edt, gaussian_filter, label
    from skimage.measure import marching_cubes
    dots = np.concatenate([whole.vertices, trimesh.sample.sample_surface_even(whole, 60000, seed=1)[0]])
    low = dots.min(0) - 4 * cell
    count = np.ceil((dots.max(0) + 4 * cell - low) / cell).astype(int)
    free = np.ones(count, bool)
    free[tuple(np.floor((dots - low) / cell).astype(int).T)] = False
    free = distance_transform_edt(free) > 1.5
    under = int(np.ceil((dots[:, 1].min() - low[1]) / cell)) # Nothing gets in under the hem.
    parts, _ = label(free[:, under:])
    solid = np.ones(count, bool)
    solid[:, under:] = parts != parts[0, -1, 0]
    solid[:, :under - 1] = False
    solid[:, under - 1] = solid[:, under]
    deep = distance_transform_edt(solid) - distance_transform_edt(~solid)
    v, f, _, _ = marching_cubes(gaussian_filter(deep, 0.7), 1.0) # As far in as the dots were spread out.
    skin = trimesh.Trimesh(v * cell + low + cell / 2, f, process=True)
    if skin.volume < 0:
        skin.invert()
    skin = max(skin.split(only_watertight=False), key=lambda m: len(m.faces))
    return skin.simplify_quadric_decimation(face_count=want)


def edged(mesh, angle=52):
    """The same with its own normals, and a sharp edge wherever two faces meet at more than that angle."""
    mesh = trimesh.Trimesh(mesh.vertices, mesh.faces, process=True)
    mesh.update_faces(mesh.nondegenerate_faces())
    parts = trimesh.graph.smooth_shade(mesh, angle=np.radians(angle))
    return trimesh.Trimesh(parts.vertices, parts.faces, vertex_normals=parts.vertex_normals, process=False)


def thing_of(whole, faces, want):
    """Something worn or held, thinned by itself. Little is lost of what has few faces, and flat sides stay flat."""
    thing = whole.submesh([np.flatnonzero(faces)], append=True, repair=False)
    thing = trimesh.Trimesh(thing.vertices, thing.faces, process=True)
    if len(thing.faces) > want:
        thing = thing.simplify_quadric_decimation(face_count=want)
    return edged(thing)


def thinned(whole, tone, lens, want):
    if want > 700:
        want = min(int(want * np.interp(want, [700, 800, 2000, 4500, 9000, 16000], [1.0, 1.7, 2.3, 2.3, 1.9, 1.6])), 26000)
    thin, things = whole, []
    if lens.shell:
        thin = shell_of(whole, want)
    elif len(whole.faces) > want:
        # What is made has edges and flat sides, which folds and skin have not, so it gets faces of its own.
        numbers = [n for n in np.unique(lens.of_thing) if n]
        for n in numbers:
            mine = lens.of_thing == n
            share = 1.4 if mine.sum() > 20000 else 0.45 # Armor, or something smaller.
            things.append(thing_of(whole, mine, max(int(want * share), 220)))
        # Hair is so finely cut that it would take most of them.
        hair = whole.submesh([np.flatnonzero(lens.of_hair)], append=True, repair=False) if lens.of_hair.any() else None
        for_hair = min(int(want * np.interp(want, [700, 3000, 9000], [0.13, 0.24, 0.32])), len(hair.faces)) if hair is not None else 0
        rest = whole.submesh([np.flatnonzero(~lens.of_hair & (lens.of_thing == 0))], append=True, repair=False)
        near = lens.eased(np.interp(want, [900, 4000, 9000], [0.12, 0.6, 1.0]) * lens.favor)
        rest = trimesh.Trimesh(near.swell(rest.vertices), rest.faces, process=False)
        if len(rest.faces) > want - for_hair:
            rest = rest.simplify_quadric_decimation(face_count=want - for_hair)
        thin = trimesh.Trimesh(near.shrink(rest.vertices), rest.faces, process=False)
        if hair is not None:
            thin = trimesh.util.concatenate([thin, hair.simplify_quadric_decimation(face_count=for_hair)])
    thin = thin.copy()
    thin.remove_unreferenced_vertices()
    own = np.zeros(len(thin.vertices), bool)
    if things:
        normals = np.concatenate([thin.vertex_normals] + [m.vertex_normals for m in things])
        own = np.arange(len(normals)) >= len(thin.vertices)
        thin = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for m in [thin] + things])
        thin = trimesh.Trimesh(thin.vertices, thin.faces, vertex_normals=normals, process=False)
    # The nearest few points that face the same way say what light it gets.
    near = cKDTree(whole.vertices).query(thin.vertices, k=4)[1]
    alike = np.clip((whole.vertex_normals[near] * thin.vertex_normals[:, None]).sum(2), 0.02, 1)
    values = (np.asarray(tone)[near] * alike[:, :, None]).sum(1) / alike.sum(1, keepdims=True)
    # The detail that is thinned away still bends the light.
    normal = (whole.vertex_normals[near] * alike[:, :, None]).sum(1)
    normal = normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9) * 0.7 + thin.vertex_normals * 0.3
    normal[own] = thin.vertex_normals[own]
    thin = trimesh.Trimesh(thin.vertices, thin.faces, vertex_normals=normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9), process=False)
    values[:, 1:4] /= np.maximum(np.linalg.norm(values[:, 1:4], axis=1, keepdims=True), 1e-6)
    return thin, Tone(values)


def write(name, mesh, tone):
    v, n, f = mesh.vertices.astype("<f4"), mesh.vertex_normals.astype("<f4"), mesh.faces
    tone = np.asarray(tone)
    gray = gray_of(tone)
    c = np.full((len(v), 4), 255, "u1")
    c[:, :3] = np.round(np.clip(gray, 0, 1) * 255)[:, None]
    columns = [("POSITION", v, "VEC3", 5126), ("NORMAL", n, "VEC3", 5126), ("COLOR_0", c, "VEC4", 5121)]
    if tone.ndim == 2:
        # The way it is open, as an angle from above and a way round, flattened on a disk.
        way = tone[:, 1:4]
        r = np.arccos(np.clip(way[:, 1], -1, 1)) / np.pi
        flat = way[:, [0, 2]] / np.maximum(np.linalg.norm(way[:, [0, 2]], axis=1, keepdims=True), 1e-6) * r[:, None]
        shape = np.column_stack([tone[:, 4] * 0.5 + 0.5, np.zeros(len(v))])
        columns += [("TEXCOORD_1", np.round((flat * 0.5 + 0.5) * 65535).astype("<u2"), "VEC2", 5123), ("TEXCOORD_2", np.round(np.clip(shape, 0, 1) * 65535).astype("<u2"), "VEC2", 5123)]
    small = len(v) < 65535
    columns.append(("", f.reshape(-1).astype("<u2" if small else "<u4"), "SCALAR", 5123 if small else 5125))
    blob, views, accessors, attributes = b"", [], [], {}
    for key, data, kind, component in columns:
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34962 if key else 34963})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind, **({"normalized": True} if key and component != 5126 else {})})
        blob += raw
        if key:
            attributes[key] = len(accessors) - 1
    accessors[0].update(min=v.min(0).tolist(), max=v.max(0).tolist())
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
                       "meshes": [{"name": name, "primitives": [{"attributes": attributes, "indices": len(accessors) - 1, "material": 0}]}],
                       "materials": [{"name": "figure", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.7}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = ROOT / "art/models/finale_figures"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                                         + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def look(name, mesh, tone, size=560, face=None):
    """Three views side by side with the light from the left, and the face, if it is said where that is."""
    from PIL import Image
    tone = np.asarray(tone)
    low, high = mesh.bounds
    middle, scale = (low + high) / 2, size * 0.94 / np.linalg.norm((high - low) * [0.85, 1, 0.85])
    views = [(0, middle, scale), (50, middle, scale), (180, middle, scale)]
    if face is not None:
        views += [(face[1] + 25, face[0], size / 0.36)]
    sheet = np.concatenate([sculpt.picture(mesh, tone, size, *view) for view in views], 1)
    folder = ROOT / "out/figures"
    folder.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    Image.fromarray(sheet).save(folder / f"{name}.png")


def _one(job):
    names, wants_look = job
    whole, tone, lens = carve(names[0].removesuffix("_far"), all_[names[0]])
    said = []
    for name in names:
        thin, light = thinned(whole, tone, lens, all_[name].get("faces", 6000))
        write(name, thin, light)
        said.append((name, len(thin.faces), thin.bounds.round(2).tolist()))
        if wants_look:
            look(name, thin, light, face=(lens.places[0][0], lens.yaw))
    return said


if __name__ == "__main__":
    all_ = figures()
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(all_)
    # Those that differ only in how fine they are come from one sculpture.
    same = {}
    for name in names:
        how = {key: value for key, value in all_[name].items() if key != "faces"}
        same.setdefault((name.removesuffix("_far"), repr(how)), []).append(name)
    with Pool(min(2, len(same))) as pool:
        for made in pool.imap_unordered(_one, [(group, "--look" in sys.argv) for group in same.values()], chunksize=1):
            for one in made:
                print(*one, flush=True)
