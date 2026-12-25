#!/usr/bin/env python3
"""Sculpts the people of the finale: souls in ash and bronze, marble penitents and saints.

  tools/finale/figures.py                 All of them, into art/models/finale_figures/<name>.glb
  tools/finale/figures.py ferryman ...    Only these
  tools/finale/figures.py --look NAME ... Also a picture of each, in out/figures/

Each file in tools/finale/figures/ holds a dictionary FIGURES, and each entry makes one mesh:

  "name": {
    "body": {"sex", "old", "weight", "muscle", "height"},   see Body in body.py
    "pose": {...},                                          see body.py
    "cloth": {"kind": "cloak" | "shroud", "length": 1.3},   or left out
    "hair": True | "tonsure",                               close, combed back, or with a shaven crown
    "add": [function(body) -> trimesh.Trimesh],             things worn or held, placed by body.at and body.turned
    "cut": {"above": 1.0},                                  a bust, or somebody sunk in ice. "ahead": 0.3 keeps a hand held out
    "only": "add",                                          only what is worn or held, for a material of its own
    "faces": 6000,
  }

A cloak hangs from the neck and leaves the head bare. A shroud covers the head, and with "face": True
leaves the face open, like a hood. For a raised chin say where: (from the crown to its middle, half its width, half its height). Lengths are from the neck or crown to the hem, in meters.

The figures stand on y = 0, or as deep as "sink" puts them, and face +Z. They have points, normals and a gray in
the points' colors that darkens folds and hollows, and no material worth keeping: give them one in
the game with FinaleFigures. A crowd wants 700 to 1,500 faces for each, and a figure the player
stands in front of 9,000 or more.

Needs numpy, scipy, trimesh, fast-simplification, numba and Pillow.
"""
import importlib.util
import json
import struct
import sys
from multiprocessing import Pool
from pathlib import Path

import numba
import numpy as np
import trimesh
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from body import Body, triangles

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
    if cloth.get("wide"): # Cut off at both sides, for somebody lying down, whose cloak would else be a disc on the ground.
        keep &= np.abs(gx) < cloth["wide"] * (1 + 0.07 * np.sin(gz * 11) + 0.05 * np.sin(gz * 23 + 1))
    if shroud and cloth.get("face"):
        out, wide, tall = (0.25, 0.085, 0.13) if cloth["face"] is True else cloth["face"]
        keep &= ~((np.hypot(gx / wide, (gz - out) / tall) < 1))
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
    held = from_middle < (0.06 if shroud else hole + step * 1.01)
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
        low = p[:, 1] < floor
        p[low, 1] = floor
        old[low] = p[low]
    return flat, p, ids


def drape(cloth, body, skin):
    done = None
    for across, steps, rounds in ((52, 700, 12), (104, 220, 14), (cloth.get("fine", 170), 90, 12)):
        done = hang(cloth, body, skin, across, steps, rounds, done)
    _, p, ids = done
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    mesh = trimesh.Trimesh(p, np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]]), process=False)
    mesh.remove_unreferenced_vertices()
    trimesh.smoothing.filter_taubin(mesh, iterations=5)
    return mesh


def comb(mesh, body, posed, tonsure=False):
    """Hair: MakeHuman's plain cap of it, with locks combed into it. A tonsure leaves out the crown."""
    ids = triangles("helper-hair")
    rest = trimesh.Trimesh(body.rest, ids, process=False)
    rest.remove_unreferenced_vertices()
    used = np.unique(ids)
    hair = trimesh.Trimesh(posed[used], np.searchsorted(used, ids), process=False)
    first = body.rest[used]
    for _ in range(2):
        first = trimesh.remesh.subdivide(first, hair.faces)[0]
        hair = trimesh.Trimesh(*trimesh.remesh.subdivide(hair.vertices, hair.faces), process=False)
    middle = body.head("head") + [0, 0.1, 0]
    way = first - middle
    around, up = np.arctan2(way[:, 0], way[:, 2]), way[:, 1]
    lock = np.sin(around * 21 + np.sin(up * 38 + around * 3) * 1.6) * 0.6 + np.sin(around * 47 + up * 60) * 0.4
    # Cut off above the shoulders, thinning out toward the end.
    depth = np.clip((up + 0.12) / 0.1, 0, 1)
    hair.vertices = hair.vertices - hair.vertex_normals * (0.002 + 0.03 * (1 - depth))[:, None] + hair.vertex_normals * (lock * 0.0045)[:, None]
    keep = (up[hair.faces] > -0.125).all(1)
    if tonsure:
        top = first[first[:, 1].argmax()]
        bald = np.linalg.norm(first - top - [0, 0, -0.02], axis=1) < 0.088
        keep &= ~bald[hair.faces].all(1)
    hair.update_faces(keep)
    hair.remove_unreferenced_vertices()
    return hair


def shade(mesh, others):
    """How open the surface is at each point, from 0 to 1, by looking for surfaces a little way out."""
    points = np.concatenate([m.vertices for m in others] + [m.triangles_center for m in others])
    normals = np.concatenate([m.vertex_normals for m in others] + [m.face_normals for m in others])
    tree = cKDTree(points)
    open_ = np.ones(len(mesh.vertices))
    for reach, amount in ((0.012, 0.25), (0.03, 0.3), (0.07, 0.3), (0.15, 0.25)):
        p = mesh.vertices + mesh.vertex_normals * reach
        far, near = tree.query(p)
        open_ -= amount * np.clip(1 - far / reach, 0, 1) * 1.25
    return np.clip(open_, 0.12, 1) ** 1.2


def make(name, how):
    body = Body(**how.get("body", {}))
    posed = body.pose(how.get("pose", {}))
    skin = trimesh.Trimesh(posed, np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")]), process=False)
    skin.remove_unreferenced_vertices()
    if how.get("stand", True): # On its lowest point.
        low = skin.vertices[:, 1].min()
        for moved in (skin.vertices, posed):
            moved[:, 1] -= low
        skin = trimesh.Trimesh(skin.vertices, skin.faces, process=False)
        for joint in body.at.values():
            joint[1] -= low
    pieces = [skin]
    if how.get("hair"):
        pieces.append(comb(skin, body, posed, how["hair"] == "tonsure"))
    if "cloth" in how:
        surface = Skin(trimesh.util.concatenate(pieces) if how.get("hair") else skin)
        drapes = how["cloth"] if isinstance(how["cloth"], list) else [how["cloth"]]
        for cloth in drapes:
            pieces.append(drape(cloth, body, surface))
        # What the cloth hides is left out.
        cover = cKDTree(np.concatenate([m.vertices for m in pieces[-len(drapes):]]))
        for m in pieces[:-len(drapes)]:
            far, _ = cover.query(m.vertices + m.vertex_normals * GAP * 1.6)
            hidden = far < 0.014
            m.update_faces(~hidden[m.faces].all(1))
            m.remove_unreferenced_vertices()
    pieces += [thing(body) for thing in how.get("add", [])]
    light = [shade(m, pieces) for m in pieces]
    if how.get("only") == "add":
        kept = len(how["add"])
        pieces, light = pieces[-kept:], light[-kept:]
    whole = trimesh.util.concatenate(pieces)
    gray = np.concatenate(light)
    cut = how.get("cut", {})
    if cut:
        keep = np.ones(len(whole.faces), bool)
        for key, y in cut.items():
            if key == "ahead":
                keep &= whole.vertices[whole.faces][:, :, 2].min(1) > y
                continue
            height = whole.vertices[whole.faces][:, :, 1]
            keep &= (height.max(1) > y) if key == "above" else (height.min(1) < y)
        whole.update_faces(keep)
    if how.get("sink"):
        whole.vertices[:, 1] -= how["sink"]
    whole.remove_unreferenced_vertices()
    was = cKDTree(np.concatenate([m.vertices for m in pieces]) - [0, how.get("sink", 0), 0])
    want = how.get("faces", 6000)
    thin = whole.simplify_quadric_decimation(face_count=want) if len(whole.faces) > want else whole
    tone = gray[was.query(thin.vertices)[1]]
    write(name, thin, tone)
    return name, len(thin.faces), thin.bounds.round(2).tolist(), thin, tone


def write(name, mesh, tone):
    v, n, f = mesh.vertices.astype("<f4"), mesh.vertex_normals.astype("<f4"), mesh.faces.astype("<u4")
    c = np.ones((len(v), 4), "<f4")
    c[:, :3] = tone[:, None]
    blob, views, accessors = b"", [], []
    for data, kind, target in ((v, "VEC3", 34962), (n, "VEC3", 34962), (c, "VEC4", 34962), (f.reshape(-1), "SCALAR", 34963)):
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": 5125 if kind == "SCALAR" else 5126, "count": data.size if kind == "SCALAR" else len(data), "type": kind})
        blob += raw
    accessors[0].update(min=v.min(0).tolist(), max=v.max(0).tolist())
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
                       "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
                       "materials": [{"name": "figure", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.7}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = ROOT / "art/models/finale_figures"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                                         + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def look(name, mesh, tone, size=640):
    """Three views side by side, by scattering points over the surface."""
    from PIL import Image
    points, faces = trimesh.sample.sample_surface(mesh, 2500000, seed=1)
    corners = mesh.triangles[faces]
    weight = trimesh.triangles.points_to_barycentric(corners, points)
    gray = (tone[mesh.faces[faces]] * weight).sum(1)
    normals = (mesh.vertex_normals[mesh.faces[faces]] * weight[:, :, None]).sum(1)
    low, high = mesh.bounds
    middle, scale = (low + high) / 2, size * 0.92 / (high - low).max()
    sheet = np.full((size, size * 3), 40, np.uint8)
    for view, degrees in enumerate((0, 55, 180)):
        a = np.radians(degrees)
        spin = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
        p, n = (points - middle) @ spin.T, normals @ spin.T
        n = np.where(n[:, 2:3] < 0, -n, n)
        lit = np.clip(n @ (np.array([0.55, 0.65, 0.5]) / 0.99), 0, 1) * 0.85 + 0.15
        x, y = (size / 2 + p[:, 0] * scale).astype(int), (size / 2 - p[:, 1] * scale).astype(int)
        ok = (x >= 0) & (x < size) & (y >= 0) & (y < size)
        order = np.argsort(p[:, 2])
        order = order[ok[order]]
        sheet[y[order], x[order] + view * size] = (np.clip(lit * gray, 0, 1)[order] ** 0.8 * 235).astype(np.uint8)
    folder = ROOT / "out/figures"
    folder.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    Image.fromarray(sheet).save(folder / f"{name}.png")


def _one(job):
    name, wants_look = job
    *said, mesh, tone = make(name, all_[name])
    if wants_look:
        look(name, mesh, tone)
    return said


if __name__ == "__main__":
    all_ = figures()
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(all_)
    with Pool(min(3, len(names))) as pool:
        for made in pool.imap_unordered(_one, [(name, "--look" in sys.argv) for name in names]):
            print(*made, flush=True)
