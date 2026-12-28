#!/usr/bin/env python3
"""Makes the giant in the ice of B18 from scans of two sculptures, both CC0:

  the head   Auguste Rodin, Heroic Head of Pierre de Wissant (Cleveland Museum of Art 1917.722)
  the body   Zeus or Poseidon from the Artemision, a cast (SMK, National Gallery of Denmark)

The arms are lowered into the ice and the two are joined at the neck into one skin. Writes
art/models/inferno_b18_giant/giant.glb, which stands with the ice at height 0, and a picture of how deep
the rest of him lies under the ice, for inferno_b18_ice.gdshader.

  tools/inferno/b18_giant.py    Needs bpy, trimesh, scipy and Pillow
"""
import sys
from pathlib import Path
import urllib.request

import bpy
import numpy as np
import trimesh
from PIL import Image
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/models/inferno_b18_giant"
CACHE = Path.home() / ".cache/skyrise-models"
FROM = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/"
HEAD, BODY = "000-087/6af79e37f2bd4ee0b6c16342b2b06bad", "000-113/d4876aa609304682945145debedfc77e"
SIZE = 11.6 # The body is 2 m tall in its file.
ICE = 1.40 # Where the ice stands on it, in its file.
FACES = 110000
REACH = 5.2 # Half the width of the picture of what is under the ice, in meters.
DEEP = 5.0


def scan(source):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / (Path(source).name + ".glb")
    if not path.exists():
        request = urllib.request.Request(FROM + source + ".glb", headers={"User-Agent": "asset-fetch/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=300).read())
    mesh = trimesh.load(path).to_geometry()
    mesh.merge_vertices(merge_tex=True, merge_norm=True)
    return trimesh.Trimesh(mesh.vertices, mesh.faces)


def turn(axis, degrees):
    return trimesh.transformations.rotation_matrix(np.radians(degrees), axis)[:3, :3]


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def body():
    mesh = scan(BODY)
    v = mesh.vertices.copy()
    keep = (v[:, 1] < 1.672 + 0.6 * np.maximum(0.05 - v[:, 2], 0)) | (np.abs(v[:, 0]) > 0.17) # Without his head, and without the beard before the chest.
    beard = (v[:, 1] > 1.60) & (v[:, 2] > 0.235) & (np.abs(v[:, 0]) < 0.2)
    keep = keep & ~beard & (v[:, 1] > 0.98)
    for side, joint, down, back in ((-1, (-0.205, 1.612, 0.05), 74, 8), (1, (0.205, 1.622, 0.05), 74, -8)):
        along = side * v[:, 0]
        for part in range(8): # A little at a time, each a bit farther out, as a joint and its muscles give.
            w = step(0.135 + part * 0.006, 0.235 + part * 0.010, along)[:, None]
            r = turn((0, 0, 1), -side * down / 8) @ turn((0, 1, 0), back / 8)
            v = v * (1 - w) + ((v - joint) @ r.T + joint) * w
    mesh.vertices = v
    mesh.update_faces(keep[mesh.faces].all(1))
    parts = mesh.split(only_watertight=False)
    return max(parts, key=lambda q: len(q.faces))


def head():
    mesh = scan(HEAD)
    v = mesh.vertices - mesh.bounds.mean(0)
    v = v @ turn((0, 1, 0), 78).T * 0.345
    v = v - [0, v[:, 1].min(), 0]
    v = v @ turn((1, 0, 0), 9).T
    mesh.vertices = v + [-0.006, 1.60, 0.035]
    return mesh


def capped(mesh):
    """Closes the holes that cutting leaves, each with a fan to its middle."""
    mesh.remove_unreferenced_vertices()
    f = np.asarray(mesh.faces)
    edges = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    code = np.sort(edges, 1)
    _, first, count = np.unique(code, axis=0, return_index=True, return_counts=True)
    rim = edges[first[count == 1]]
    v, more = list(np.asarray(mesh.vertices)), []
    import networkx
    graph = networkx.Graph(rim.tolist())
    for group in networkx.connected_components(graph):
        middle = len(v)
        v.append(np.mean([v[i] for i in group], 0))
        more += [[b, a, middle] for a, b in rim if a in group]
    print("holes closed:", networkx.number_connected_components(graph) if len(rim) else 0)
    return trimesh.Trimesh(np.array(v), np.concatenate([f, np.array(more).reshape(-1, 3)]).astype(int), process=False)


def blend(mesh, name):
    data = bpy.data.meshes.new(name)
    data.from_pydata(np.asarray(mesh.vertices).tolist(), [], np.asarray(mesh.faces).tolist())
    thing = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(thing)
    return thing


def solid(mesh, voxel):
    """One closed skin round everything."""
    thing = blend(mesh, "skin")
    bpy.context.view_layer.objects.active = thing
    change = thing.modifiers.new("voxels", "REMESH")
    change.mode, change.voxel_size = "VOXEL", voxel
    done = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    done.calc_loop_triangles()
    p = np.array([q.co[:] for q in done.vertices])
    f = np.array([t.vertices[:] for t in done.loop_triangles])
    bpy.data.objects.remove(thing)
    return p, f


def neighbors(p, f):
    from scipy.sparse import coo_matrix, diags
    i, j = f[:, [0, 1, 1, 2, 2, 0]].ravel(), f[:, [1, 0, 2, 1, 0, 2]].ravel()
    a = coo_matrix((np.ones(len(i)), (i, j)), (len(p), len(p))).tocsr()
    a.data[:] = 1
    return diags(1 / np.maximum(np.asarray(a.sum(1)).ravel(), 1)) @ a


def lumps(p, size, seed):
    """Soft noise in space, about from -1 to 1, with flats and edges as clay has them."""
    from scipy.ndimage import map_coordinates
    field = np.random.default_rng(seed).normal(size=(48, 48, 48))
    value = map_coordinates(field, (p / size + 20.3).T, order=3, mode="grid-wrap")
    return np.tanh(value * 1.6)


def openness(p, f, n, rays=96, reach=3.0):
    """How much of the sky each point sees."""
    tree = trimesh.Trimesh(p, f, process=False)
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    thinned = tree
    bvh = BVHTree.FromPolygons(thinned.vertices.tolist(), thinned.faces.tolist())
    rng = np.random.default_rng(3)
    d = rng.normal(size=(rays, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    result = np.zeros(len(p))
    for i, (point, normal) in enumerate(zip(p, n)):
        way = d + normal * 1.02
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        start = Vector(point + normal * 0.03)
        result[i] = sum(bvh.ray_cast(start, Vector(w), reach)[0] is None for w in way[:rays])
    return result / rays


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    torso, face = capped(body()), capped(head())
    fill = trimesh.creation.icosphere(4) # Closes the gap that the two leave at the nape.
    fill.vertices = fill.vertices * [0.125, 0.06, 0.085] + [0.0, 1.655, 0.008]
    joined = trimesh.util.concatenate([torso, face, fill])
    p, f = solid(joined, 0.0030)
    # Largest piece only: the inside of a hollow shell goes.
    mesh = trimesh.Trimesh(p, f, process=False)
    pieces = mesh.split(only_watertight=False)
    print("pieces", sorted(len(q.faces) for q in pieces)[-4:])
    mesh = max(pieces, key=lambda q: len(q.faces))
    p, f = np.asarray(mesh.vertices).copy(), np.asarray(mesh.faces)
    near = neighbors(p, f)
    # Where neck and shoulders meet, and where the arms turned, the skin is smoothed.
    seam = np.exp(-((p[:, 1] - 1.665 - 0.02 * np.abs(p[:, 0]) * 10) / 0.05) ** 2) * step(0.23, 0.12, np.abs(p[:, 0]))
    chest = np.exp(-(np.linalg.norm((p - [0.03, 1.60, 0.2]) / [0.13, 0.085, 0.09], axis=1)) ** 2)
    arm = np.exp(-(np.linalg.norm((np.abs(p) * [1, 1, 0] - [0.2, 1.55, 0]) / [0.07, 0.1, 1], axis=1)) ** 2)
    where = np.clip(seam * 1.2 + chest * 1.2 + arm * 0.5, 0, 1)[:, None]
    for _ in range(60):
        p += 0.6 * where * (near @ p - p)
    collar = np.exp(-(np.linalg.norm((p - [0.005, 1.672, 0.09]) / [0.17, 0.055, 0.15], axis=1)) ** 2)[:, None]
    pit = np.exp(-(np.linalg.norm((np.abs(p) * [1, 1, 1] - [0.215, 1.50, 0.08]) / [0.05, 0.10, 0.14], axis=1)) ** 2)[:, None]
    for _ in range(160):
        p += 0.6 * np.clip(collar * 1.1 + pit, 0, 1) * (near @ p - p)
    nape = np.exp(-(np.linalg.norm((p - [0.01, 1.655, -0.02]) / [0.16, 0.095, 0.085], axis=1)) ** 2)[:, None]
    for _ in range(400):
        p += 0.6 * np.clip(nape * 1.2, 0, 1) * (near @ p - p)
    # Bones and muscles stand out more than on the cast, as frost and age would have them.
    soft = p.copy()
    normal = trimesh.Trimesh(p, f, process=False).vertex_normals
    push = 0
    for rounds, strong in ((40, 0.9), (400, 0.55)):
        for _ in range(rounds):
            soft += 0.6 * (near @ soft - soft)
        push = push + ((p - soft) * normal).sum(1) * strong
    p = p + normal * (np.tanh(push / 0.02) * 0.02 * step(1.76, 1.68, p[:, 1]))[:, None]
    p = (p - [0.0, ICE, 0.09]) * SIZE
    # The body gets the marks of the hand that the head has, or the two look like different works.
    normal = trimesh.Trimesh(p, f, process=False).vertex_normals
    rough = 0.5 * lumps(p, 0.62, 5) + 0.35 * lumps(p, 0.30, 6) + 0.2 * lumps(p, 0.16, 7)
    p = p + normal * (rough * 0.02 * step(4.6, 3.2, p[:, 1]))[:, None]
    print("points", len(p), "low", p.min(0), "high", p.max(0))
    trimesh.Trimesh(p, f, process=False).export("/tmp/ts/giant_full.ply")
    # How deep he lies under the ice, seen from above.
    n = 256
    grid = np.full((n, n), DEEP)
    under = p[p[:, 1] < 0.02]
    ij = np.floor((under[:, [2, 0]] + REACH) / (2 * REACH) * n).astype(int)
    fine = ((ij >= 0) & (ij < n)).all(1)
    np.minimum.at(grid, (ij[fine, 0], ij[fine, 1]), np.clip(-under[fine, 1], 0, DEEP))
    from scipy.ndimage import gaussian_filter, grey_closing
    grid = gaussian_filter(-grey_closing(-grid, 5), 1.2)
    # What is above the ice is solid there.
    Path(ROOT / "art/textures/inferno_b18").mkdir(parents=True, exist_ok=True)
    Image.fromarray((grid / DEEP * 255).clip(0, 255).astype(np.uint8)).save(ROOT / "art/textures/inferno_b18/giant_under.png")
    # What shows is thinned and finished.
    import fast_simplification
    show = trimesh.Trimesh(p, f, process=False)
    show.update_faces((p[f][:, :, 1].max(1) > -0.5))
    show.remove_unreferenced_vertices()
    # The face keeps more triangles: the shoulders are thinned first.
    face_part = (show.triangles_center[:, 1] > 3.0)
    q, g = fast_simplification.simplify(np.asarray(show.vertices, np.float32), np.asarray(show.faces, np.int32), target_count=FACES, agg=3)
    show = trimesh.Trimesh(q, g, process=False)
    normals = np.asarray(show.vertex_normals)
    light = openness(np.asarray(show.vertices), np.asarray(show.faces), normals)
    OUT.mkdir(parents=True, exist_ok=True)
    show.visual = trimesh.visual.ColorVisuals(show, vertex_colors=np.stack([light, light, light, np.ones(len(light))], 1).clip(0, 1) * 255)
    show.export(OUT / "giant.glb", include_normals=True)
    print("faces", len(show.faces), "light", light.min(), light.mean())


if __name__ == "__main__":
    main()
