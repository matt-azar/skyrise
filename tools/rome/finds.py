#!/usr/bin/env python3
"""Packs scanned pots and food into two light model files for the Julius Caesar floor.

  tools/rome/finds.py              Both, into art/models/rome_pots/ and art/models/rome_food/
  tools/rome/finds.py rome_food    Only one

Every pot is a museum's own CC0 scan, and the bread and fruit are photo scans from ambientCG and Poly Haven.
Each is thinned out and its colors are drawn again into one picture that the whole set shares, so a stall
full of them is drawn as a single thing. Each stands on y = 0 with its middle at the origin.
rome_kit.find("pear_ripe", ...) places one, and RomeFinds.mesh("pear_ripe") gives it to a script.

To add one, give it a line in SETS. Museum scans come from Sketchfab by way of the Objaverse data set on
Hugging Face (allenai/objaverse): look for uploads by museums whose licence there is "cc0".
Needs numpy, scipy, Pillow, trimesh, xatlas and fast-simplification.
"""
import csv
import io
import json
import sys
import urllib.request
import zipfile
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import trimesh
import xatlas
from PIL import Image
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path.home() / ".cache" / "skyrise-tools" / "finds"
OBJAVERSE = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/"
MORBASE, HUNT, KRAKOW = "Morbase, Museu Virtual", "The Hunt Museum", "Wirtualne Muzea Małopolski"

# name: (source, longest side in meters, triangles, more). A source is "<folder>/<id>" in Objaverse, an ambientCG
# asset, or a model in art/models. More can hold a `turn` (degrees), the `piece` to keep, a `tint`, and
# for a museum scan its title and owner.
SETS = {
    "rome_pots": (4, {
        "jug_round": ("000-026/02bf25719a3848e2b04d87f16ad94012", 0.24, 1800, {"title": "Bilha Romana, Roman jug", "by": MORBASE}),
        "pot_cooking": ("000-087/a0ffb6b3da0648bc928361e8deec3093", 0.22, 1800, {"title": "Pote Romano, Roman pot", "by": MORBASE}),
        "lamp": ("000-035/3803580c3f6f41f4bba4dc3da63a8534", 0.12, 1300, {"title": "Lucerna Romana, Roman oil lamp", "by": MORBASE}),
        "jug_bronze": ("000-044/bc7fb82f750142d58602c779db467878", 0.3, 1800, {"title": "Roman, Bronze Jug", "by": HUNT}),
        "bowl_red": ("000-044/3ed836561a38480798e6f06a05d58c17", 0.18, 1400, {"title": "Terra sigillata vessel", "by": KRAKOW}),
        "strainer": ("000-057/7747730f1eb341e0a8b1f7b99e8ff387", 0.24, 1500, {"title": "Roman, Bronze, Wine Strainer", "by": HUNT}),
        "cup_tall": ("000-027/08d40fe950654611b3e80d036863d683", 0.2, 2000, {"title": "Kantharos mit Weihinschrift an Herakles", "by": "Museum für Kunst und Gewerbe Hamburg"}),
        "mortar": ("000-121/7f496438fa8d4f5184a9831933430ecc", 0.28, 1600, {"title": "Marble mortar", "by": KRAKOW}),
        "bowl_clay": ("000-130/f02f720779d744678de7cd9f3793cfac", 0.17, 1300, {"title": "Tigelas, clay bowls", "by": MORBASE, "piece": 0}),
        "jar_eared": ("000-004/0576d43d28924c948ed3bbae02e4e0cb", 0.28, 1700, {"title": "Pottery Jar", "by": HUNT}),
        "jug_clay": ("000-110/90c72bb00e0341d4a8e5c2555f77e448", 0.28, 1800, {"title": "Pottery Jug", "by": HUNT}),
        "mug": ("000-153/f11b4220bda84ca19012727e26e284c1", 0.2, 1500, {"title": "Pottery Vessel or Mug", "by": HUNT}),
        "flask": ("000-089/492aea2c451c4a90b5ab15deec980cd8", 0.24, 1800, {"title": "Decorated jug", "by": KRAKOW}),
        "amphora_painted": ("000-145/0bb2525bdd734bf69d5a7b2b051928ad", 0.48, 2600, {"title": "1970.16 Neck Amphora", "by": "The Cleveland Museum of Art"}),
        "jug_spouted": ("000-147/05ef4e69ec0b4fa1bc881c6cbc8532f1", 0.2, 1800, {"title": "Jarrinha, spouted jug", "by": MORBASE}),
        "amphora": ("made", 0.98, 2400, {}),
    }),
    "rome_food": (4, {
        "loaf_round": ("3DBread006", 0.23, 1300, {}), "loaf_scored": ("3DBread004", 0.22, 1200, {}), "loaf_long": ("3DBread003", 0.33, 1300, {}),
        "loaf_brown": ("3DBread008", 0.2, 1200, {}), "loaf_seeded": ("3DBread001", 0.17, 1200, {}), "ring_bread": ("3DBread005", 0.17, 1200, {}),
        "apple_red": ("3DApple001", 0.085, 700, {}), "apple_gold": ("3DApple002", 0.075, 700, {}), "pear_ripe": ("3DPear003", 0.125, 800, {}), "pear_green": ("3DPear004", 0.11, 800, {}),
        "fig": ("3DPear001", 0.062, 600, {"tint": (0.42, 0.29, 0.34)}), "onion": ("yellow_onion", 0.09, 800, {}), "pomegranate": ("ph:food_pomegranate_01", 0.095, 900, {}),
        "basket": ("wicker_basket_01", 0.44, 2600, {}), "basket_fish": ("000-144/c4142764f11b4640b5951b37c2c4d1a5", 0.5, 3000, {"title": "Creel Basket", "by": "cineg"}), "bowl_wood": ("wooden_bowl_01", 0.32, 1500, {}),
    }),
}
SIDE = 512 # Dots for each find


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=300).read()


def fetch(source):
    """The file of a source, kept so that the next run needs no network."""
    CACHE.mkdir(parents=True, exist_ok=True)
    if "/" in source:
        path = CACHE / (source.split("/")[1][:8] + ".glb")
        if not path.exists():
            path.write_bytes(get(OBJAVERSE + source + ".glb"))
        return path
    if source.startswith("3D"):
        folder = CACHE / source
        if not folder.exists():
            pack = zipfile.ZipFile(io.BytesIO(get(f"https://ambientcg.com/get?file={source}_SQ-1K-JPG.zip")))
            folder.mkdir()
            for name in pack.namelist():
                if Path(name).name == name and name.endswith((".obj", "_Color.jpg")):
                    (folder / name).write_bytes(pack.read(name))
        return next(folder.glob("*.obj"))
    if source.startswith("ph:"):
        name = source[3:]
        folder = CACHE / name
        if not folder.exists():
            made = json.loads(get(f"https://api.polyhaven.com/files/{name}"))["gltf"]["1k"]["gltf"]
            for file, entry in [(name + ".gltf", made), *made["include"].items()]:
                target = (folder / file).resolve()
                assert target.is_relative_to(folder.resolve())
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(get(entry["url"]))
        return folder / (name + ".gltf")
    return ROOT / "art" / "models" / source / (source + ".gltf")


def colored(mesh, points, faces, corners):
    """The colors of a mesh where the points lie on its faces."""
    visual = mesh.visual
    material = getattr(visual, "material", None)
    picture = getattr(material, "baseColorTexture", None) or getattr(material, "image", None)
    if picture is not None and getattr(visual, "uv", None) is not None:
        uv = (visual.uv[mesh.faces[faces]] * corners[:, :, None]).sum(1)
        dots = np.asarray(picture.convert("RGB"))
        return dots[((1 - uv[:, 1]) % 1 * (dots.shape[0] - 1)).astype(int), (uv[:, 0] % 1 * (dots.shape[1] - 1)).astype(int)] / 255.0
    if visual.kind == "vertex":
        return (visual.vertex_colors[mesh.faces[faces]][:, :, :3] * corners[:, :, None]).sum(1) / 255.0
    return np.full((len(points), 3), 0.6)


def sampled(source, more):
    """A plain mesh of a source, and many points on it with their directions and colors."""
    path = fetch(source)
    if path.suffix == ".obj":
        whole = trimesh.load(path, force="mesh", process=False)
        whole.visual = trimesh.visual.TextureVisuals(uv=whole.visual.uv, material=trimesh.visual.material.PBRMaterial(baseColorTexture=Image.open(next(path.parent.glob("*_Color.jpg"))).convert("RGB")))
        meshes = [whole]
    else:
        meshes = [m for m in trimesh.load(path).dump() if hasattr(m, "faces")]
    if "piece" in more: # Scans of several things in one file
        plain = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for m in meshes])
        plain.merge_vertices()
        pieces = sorted(plain.split(only_watertight=False), key=lambda m: -len(m.faces))
        low, high = pieces[more["piece"]].bounds
        for m in meshes:
            middle = m.triangles_center
            m.update_faces(((middle >= low - 1e-6) & (middle <= high + 1e-6)).all(1))
        meshes = [m for m in meshes if len(m.faces)]
    area = sum(m.area for m in meshes)
    points, ways, colors = [], [], []
    for m in meshes:
        p, f = trimesh.sample.sample_surface(m, max(50, int(900000 * m.area / area)), seed=7)
        points.append(p)
        ways.append(m.face_normals[f])
        colors.append(colored(m, p, f, trimesh.triangles.points_to_barycentric(m.triangles[f], p)))
    plain = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for m in meshes])
    plain.merge_vertices(merge_tex=True, merge_norm=True)
    return plain, np.concatenate(points), np.concatenate(ways), np.concatenate(colors)


def amphora():
    """A wine jar for shipping, which no museum offers as a free scan: thrown on a wheel, with a dented belly, dried
    wine at the lip and lime from the sea on one side."""
    dice = np.random.default_rng(4)
    outline = np.array([[0.0, 0.0], [0.022, 0.004], [0.03, 0.03], [0.034, 0.09], [0.06, 0.16], [0.105, 0.26], [0.135, 0.38], [0.148, 0.5], [0.146, 0.58], [0.128, 0.645], [0.09, 0.69], [0.062, 0.715], [0.054, 0.76],
                        [0.053, 0.86], [0.056, 0.91], [0.072, 0.925], [0.076, 0.95], [0.07, 0.975], [0.056, 0.98], [0.046, 0.965], [0.043, 0.85], [0.04, 0.72], [0.0, 0.7]])
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(outline, axis=0), axis=1))])
    t = np.linspace(0, long[-1], 420)
    r, y = np.interp(t, long, outline[:, 0]), np.interp(t, long, outline[:, 1])
    for _ in range(3):
        r[1:-1], y[1:-1] = (r[:-2] + 2 * r[1:-1] + r[2:]) / 4, (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
    angle = np.linspace(0, 2 * np.pi, 257)[:-1]
    ring, a = np.meshgrid(np.arange(len(t)), angle, indexing="ij")
    wide = r[ring] * (1 + 0.012 * np.sin(2 * a + 1) + 0.008 * np.sin(3 * a + y[ring] * 9)) + 0.0011 * np.sin(y[ring] * 330 + 0.6 * np.sin(a)) * (r[ring] > 0.03)
    wide -= 0.012 * np.exp(-(((a - 2.2) / 0.5) ** 2 + ((y[ring] - 0.42) / 0.07) ** 2)) + 0.012 * np.exp(-(((a - 4.4) / 0.13) ** 2 + ((y[ring] - 0.97) / 0.016) ** 2))
    body = np.stack([wide * np.cos(a), y[ring], wide * np.sin(a)], -1).reshape(-1, 3)
    n = len(angle)
    i, j = np.meshgrid(np.arange(len(t) - 1), np.arange(n), indexing="ij")
    p0, p1, p2, p3 = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j
    meshes = [trimesh.Trimesh(body, np.concatenate([np.stack([p0, p2, p1], -1).reshape(-1, 3), np.stack([p0, p3, p2], -1).reshape(-1, 3)]), process=False)]
    for side in (-1, 1): # Two handles, from the shoulder to under the lip
        s = np.linspace(0, 1, 40)
        path = (1 - s)[:, None] ** 3 * [0.1, 0.672, 0] + (3 * s * (1 - s) ** 2)[:, None] * [0.15, 0.78, 0] + (3 * s * s * (1 - s))[:, None] * [0.15, 0.93, 0] + (s ** 3)[:, None] * [0.045, 0.885, 0]
        way = np.gradient(path, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        out = np.cross(way, [0, 0, 1])
        around = np.linspace(0, 2 * np.pi, 25)[:-1]
        points = path[:, None] + out[:, None] * (0.0105 * np.cos(around))[None, :, None] + np.array([0, 0, 1])[None, None] * (0.0175 * np.sin(around) * (1 - 0.18 * np.cos(around) ** 2))[None, :, None]
        points[..., 0] *= side
        points[..., 2] += side * 0.003 * s[:, None]
        k, l = np.meshgrid(np.arange(39), np.arange(24), indexing="ij")
        q0, q1, q2, q3 = k * 24 + l, k * 24 + (l + 1) % 24, (k + 1) * 24 + (l + 1) % 24, (k + 1) * 24 + l
        handle = trimesh.Trimesh(points.reshape(-1, 3), np.concatenate([np.stack([q0, q1, q2], -1).reshape(-1, 3), np.stack([q0, q2, q3], -1).reshape(-1, 3)]), process=False)
        if handle.volume < 0:
            handle.invert()
        meshes.append(handle)
    if meshes[0].volume < 0:
        meshes[0].invert()
    whole = trimesh.util.concatenate(meshes)
    points, faces = trimesh.sample.sample_surface(whole, 900000, seed=7)

    def cloud(size, seed):
        """Soft noise in space."""
        d = np.random.default_rng(seed)
        total = np.zeros(len(points))
        for k in range(5):
            for _ in range(5):
                w = d.normal(size=3)
                total += np.sin(points @ (w / np.linalg.norm(w)) * (6.28 / size) * 1.9 ** k + d.uniform(0, 6.28)) / 1.7 ** k
        return total / 5
    high = points[:, 1]
    color = np.array([0.66, 0.44, 0.31]) * (1 + 0.1 * cloud(0.3, 1) + 0.05 * np.sin(high * 330) + 0.09 * dice.normal(size=len(points)) * (dice.random(len(points)) > 0.7))[:, None]
    mix = lambda color, other, much: color + (np.array(other) - color) * np.clip(much, 0, 1)[:, None]
    color = mix(color, [0.78, 0.66, 0.52], 0.35 + 0.5 * cloud(0.5, 2)) # Pale slip
    color = mix(color, [0.80, 0.77, 0.69], (cloud(0.22, 3) - 0.35 + 0.5 * np.clip(points[:, 2] / 0.15, 0, 1)) * 0.55 * (high < 0.7)) # Lime
    color = mix(color, [0.27, 0.19, 0.15], (0.2 - high) * 2.2 + 0.25 * cloud(0.15, 4)) # Earth at the foot
    color = mix(color, [0.2, 0.07, 0.07], np.exp(-((high - 0.955) / 0.03) ** 2) * (0.55 + 0.5 * cloud(0.1, 5))) # Wine
    inner = (whole.face_normals[faces] * points * [1, 0, 1]).sum(1) < -0.0002
    color[inner & (high > 0.66)] *= 0.35
    return whole, points, whole.face_normals[faces], np.clip(color, 0, 1)


def make(job):
    """One find: thinned out, unwrapped, and its colors drawn into a square."""
    name, (source, size, count, more) = job
    mesh, points, ways, colors = amphora() if source == "made" else sampled(source, more)
    if "tint" in more:
        gray = colors.mean(1, keepdims=True)
        colors = np.clip((gray * 0.75 + colors * 0.25) * np.array(more["tint"]) * 1.35, 0, 1)
    if "turn" in more:
        turn = trimesh.transformations.euler_matrix(*np.radians(more["turn"]))[:3, :3]
        mesh.vertices, points, ways = mesh.vertices @ turn.T, points @ turn.T, ways @ turn.T
    low, high = mesh.bounds
    scale = size / (high - low).max()
    middle = [(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2]
    mesh.vertices = (mesh.vertices - middle) * scale
    points = (points - middle) * scale
    pieces = mesh.split(only_watertight=False) # Without the crumbs that scans leave
    if len(pieces) > 1:
        most = max(p.area for p in pieces)
        mesh = trimesh.util.concatenate([p for p in pieces if p.area > most * 0.02])
    if len(mesh.faces) > count:
        mesh = mesh.simplify_quadric_decimation(face_count=count, aggression=4)
    mesh.update_faces(mesh.nondegenerate_faces())
    mesh.remove_unreferenced_vertices()
    normals = mesh.vertex_normals
    chart = xatlas.Atlas()
    chart.add_mesh(mesh.vertices.astype(np.float32), mesh.faces.astype(np.uint32), normals.astype(np.float32))
    options = xatlas.PackOptions()
    options.resolution, options.padding, options.bilinear = SIDE - 8, 3, True
    chart.generate(pack_options=options)
    first, faces, uv = chart[0]
    spots, normal = mesh.vertices[first], normals[first]
    # Where each dot of the picture lies on the thing
    at, facing, found = np.zeros((SIDE, SIDE, 3)), np.zeros((SIDE, SIDE, 3)), np.zeros((SIDE, SIDE), bool)
    uv = uv * (SIDE - 8) / SIDE + 4 / SIDE
    for a, b, c in faces:
        q = uv[[a, b, c]] * SIDE
        x0, y0 = np.floor(q.min(0) - 1).astype(int).clip(0, SIDE - 1)
        x1, y1 = np.ceil(q.max(0) + 1).astype(int).clip(0, SIDE - 1)
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[2, 0] - q[0, 0]) * (q[1, 1] - q[0, 1])
        if abs(d) < 1e-9:
            continue
        px, py = gx + 0.5 - q[0, 0], gy + 0.5 - q[0, 1]
        u = (px * (q[2, 1] - q[0, 1]) - py * (q[2, 0] - q[0, 0])) / d
        v = (py * (q[1, 0] - q[0, 0]) - px * (q[1, 1] - q[0, 1])) / d
        inside = (u >= -0.02) & (v >= -0.02) & (u + v <= 1.02)
        w = np.stack([1 - u - v, u, v], -1)[inside]
        at[gy[inside], gx[inside]] = w @ spots[[a, b, c]]
        facing[gy[inside], gx[inside]] = w @ normal[[a, b, c]]
        found[gy[inside], gx[inside]] = True
    reach = size * 0.06 # Keeps the inside of a bowl apart from its outside.
    tree = cKDTree(np.concatenate([points, ways * reach], 1))
    far, near = tree.query(np.concatenate([at[found], facing[found] * reach], 1), k=4)
    weight = 1 / (far + size * 0.0005)
    picture = np.zeros((SIDE, SIDE, 3))
    picture[found] = (colors[near] * weight[:, :, None]).sum(1) / weight.sum(1)[:, None]
    _, (iy, ix) = distance_transform_edt(~found, return_indices=True)
    picture = picture[iy, ix] # The gaps take the color beside them.
    return name, spots, normal, uv, faces, (picture * 255).astype(np.uint8)


def write(kit, across, finds):
    folder = ROOT / "art" / "models" / kit
    folder.mkdir(parents=True, exist_ok=True)
    rows = -(-len(finds) // across)
    sheet = Image.new("RGB", (across * SIDE, rows * SIDE))
    blob, views, accessors, meshes = b"", [], [], []
    for i, (name, spots, normal, uv, faces, picture) in enumerate(finds):
        sheet.paste(Image.fromarray(picture), (i % across * SIDE, i // across * SIDE))
        uv = (uv + [i % across, i // across]) / [across, rows]
        first = len(accessors)
        for data, kind in ((spots.astype("<f4"), "VEC3"), (normal.astype("<f4"), "VEC3"), (uv.astype("<f4"), "VEC2"), (faces.astype("<u2").reshape(-1), "SCALAR")):
            raw = data.tobytes()
            raw += b"\0" * (-len(raw) % 4)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34963 if kind == "SCALAR" else 34962})
            accessors.append({"bufferView": len(views) - 1, "componentType": 5123 if kind == "SCALAR" else 5126, "count": len(data), "type": kind})
            blob += raw
        accessors[first].update(min=spots.astype("<f4").min(0).tolist(), max=spots.astype("<f4").max(0).tolist())
        meshes.append({"name": name, "primitives": [{"attributes": {"POSITION": first, "NORMAL": first + 1, "TEXCOORD_0": first + 2}, "indices": first + 3, "material": 0}]})
    sheet.save(folder / f"{kit}.jpg", quality=86, optimize=True)
    (folder / f"{kit}.bin").write_bytes(blob)
    (folder / f"{kit}.gltf").write_text(json.dumps({
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"mesh": i, "name": m["name"]} for i, m in enumerate(meshes)], "meshes": meshes,
        "materials": [{"name": kit, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.72}}],
        "textures": [{"source": 0}], "images": [{"uri": f"{kit}.jpg"}], "accessors": accessors, "bufferViews": views, "buffers": [{"uri": f"{kit}.bin", "byteLength": len(blob)}]}, separators=(",", ":")))
    print(kit, sum(len(f[4]) for f in finds), "triangles,", sum(p.stat().st_size for p in folder.iterdir() if p.suffix != ".import") // 1024, "KB")


def record():
    """One row in docs/assets.csv for each scan, under the file it is packed in."""
    table = ROOT / "docs" / "assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    for kit, (_, finds) in SETS.items():
        for name, (source, _, _, more) in finds.items():
            old = rows.get(f"art/models/{source.removeprefix('ph:')}/", {})
            if source == "made":
                what, link, by, licence = "Wine amphora", "Made for Skyrise by tools/rome/finds.py", "Skyrise", "Own work"
            elif "/" in source:
                what, link, by, licence = more["title"], "https://sketchfab.com/3d-models/" + source.split("/")[1], more["by"], "CC0"
            elif source.startswith("3D"):
                what, link, by, licence = source, f"https://ambientcg.com/view?id={source}", "Lennart Demes", "CC0"
            else:
                a = source.removeprefix("ph:")
                by = old.get("author") or " and ".join(json.loads(get(f"https://api.polyhaven.com/info/{a}"))["authors"])
                what, link, licence = a, f"https://polyhaven.com/a/{a}", "CC0"
            rows[f"art/models/{kit}/#{name}"] = {"path": f"art/models/{kit}/#{name}", "description": what, "source": link, "author": by, "licence": licence}
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())


if __name__ == "__main__":
    for kit in sys.argv[1:] or SETS:
        across, finds = SETS[kit]
        with Pool(3) as pool:
            write(kit, across, pool.map(make, finds.items(), chunksize=1))
    record()
