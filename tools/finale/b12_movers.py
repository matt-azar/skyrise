#!/usr/bin/env python3
"""The people of B12 who move, and the player's hands.

  tools/finale/b12_movers.py [--look]

A mover is one body in several poses, from lying to risen. All of its poses have the same points, so the game can go
from one to the next (`B12Mover`). They go to data/finale/b12_movers.json, since Godot sorts the points of an imported
model anew, and then they would no longer be the same ones.
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import figures
from body import Body, triangles

LIE = {"tilt": (88, 0, 0), "bend": (0, 0, 0), "head": (14, 24, 0), "arm_l": ((0.9, -0.05, 0.45), (-0.45, 0.0, 0.9)), "arm_r": ((-0.9, -0.05, 0.5), (0.55, 0.05, 0.8)), "leg_l": ((0.2, -0.03, -1), (0.05, -0.04, -1)),
       "leg_r": ((-0.2, -0.03, -1), (-0.06, -0.04, -1)), "foot_l": (0.35, -0.3, -1), "foot_r": (-0.35, -0.3, -1), "hand_l": (-0.3, -0.05, 1), "hand_r": (0.4, 0.0, 1)}

MOVERS = {
    # Ciacco: he pushes himself up on his hands, sits, with his legs beside him, and turns his face up.
    "b12_ciacco": {"body": {"weight": 1.0, "muscle": 0.6, "fat": 1.1}, "faces": 9000, "between": 3, "poses": [
        LIE,
        {**LIE, "tilt": (76, 0, 0), "bend": (-22, 0, 0), "head": (6, 10, 0), "arm_l": ((0.75, -0.5, 0.4), (0.0, -0.75, 0.5)), "arm_r": ((-0.75, -0.5, 0.35), (0.0, -0.75, 0.5)), "hand_l": (0.1, -0.2, 1), "hand_r": (-0.1, -0.2, 1)},
        {**LIE, "tilt": (46, 6, 0), "bend": (-14, 8, 0), "head": (-10, -6, 0), "arm_l": ((0.4, -1, 0.35), (0.05, -1, 0.1)), "arm_r": ((-0.45, -1, 0.3), (-0.05, -1, 0.15)), "leg_l": ((0.75, -0.4, -0.15), (-0.3, -0.12, -1)), "leg_r": ((0.25, -0.5, -0.9), (0.4, -0.15, -0.9)),
         "hand_l": (0.2, -0.3, 1), "hand_r": (-0.2, -0.3, 1)},
        {"tilt": (10, 8, -6), "bend": (10, 14, 4), "head": (-22, 24, 0), "mouth": 0.35, "arm_l": ((0.35, -0.85, 0.5), (-0.5, -0.1, 0.85)), "arm_r": ((-0.55, -1, -0.1), (-0.25, -1, 0.1)), "leg_l": ((0.75, -0.08, 0.75), (-0.75, -0.18, -0.5)),
         "leg_r": ((0.55, -0.12, 0.85), (0.55, -0.12, -0.8)), "foot_l": (-0.8, -0.3, 0.2), "foot_r": (0.8, -0.3, -0.4), "hand_l": (-0.7, -0.35, 0.6), "hand_r": (-0.5, -0.25, 0.8)}]},
    # Those who turn in their sleep: from the belly to one side, an arm drawn over the head.
    "b12_turner": {"body": {"weight": 1.0, "muscle": 0.6, "fat": 0.8}, "faces": 4200, "between": 3, "poses": [
        LIE,
        {**LIE, "tilt": (88, 0, 0), "bend": (-8, 24, 8), "head": (0, 34, 0), "arm_l": ((0.6, 0.2, 0.8), (-0.6, 0.0, 0.8)), "arm_r": ((-0.8, -0.1, 0.65), (0.7, 0.0, 0.7)), "leg_l": ((0.5, 0.06, -0.8), (-0.3, -0.05, -1))},
        {**LIE, "tilt": (90, 0, 0), "bend": (0, 46, 10), "head": (10, 40, 0), "arm_l": ((0.15, 0.3, 0.9), (-0.9, -0.3, 0.3)), "arm_r": ((-0.7, -0.12, 0.8), (0.75, 0.0, 0.5)), "leg_l": ((0.85, 0.1, -0.35), (-0.45, -0.1, -0.9)), "leg_r": ((-0.1, -0.03, -1), (0.3, -0.05, -1))}]},
}


def between(a, b, t):
    """A pose between two. Directions are turned, not only mixed."""
    def mix(x, y):
        x, y = np.array(x, float), np.array(y, float)
        return x * (1 - t) + y * t
    def way(x, y):
        x, y = np.array(x, float), np.array(y, float)
        return mix(x / np.linalg.norm(x), y / np.linalg.norm(y))
    made = {}
    for key in {**a, **b}:
        if key == "mouth":
            made[key] = a.get(key, 0) * (1 - t) + b.get(key, 0) * t
        elif key[:3] in ("arm", "leg"):
            made[key] = tuple(way(x, y) for x, y in zip(a[key], b[key]))
        elif key[:4] in ("hand", "foot"):
            made[key] = way(a[key], b[key])
        else:
            made[key] = mix(a.get(key, (0, 0, 0)), b.get(key, (0, 0, 0)))
    return made


def move(name, how, look):
    body = Body(**how["body"])
    n = how["between"]
    poses = [between(a, b, i / n) for a, b in zip(how["poses"], how["poses"][1:]) for i in range(n)] + [how["poses"][-1]]
    skin = np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")])
    steps, grays = [], []
    for pose in poses:
        posed = body.pose(pose)
        mesh = trimesh.Trimesh(posed, skin, process=False)
        mesh.remove_unreferenced_vertices()
        hair = figures.comb(mesh, body, posed)
        whole = trimesh.util.concatenate([mesh, hair])
        # The hips stay where they are, and he lies on his lowest point.
        hips = body.at["upperleg01.L"] * 0.5 + body.at["upperleg01.R"] * 0.5
        whole.vertices -= [hips[0], whole.vertices[:, 1].min(), hips[2]]
        steps.append(whole)
    # Thinned as he sits, and every point is then found again in each of the other poses.
    from_ = steps[-1]
    thin = from_.simplify_quadric_decimation(face_count=how["faces"])
    near = cKDTree(from_.triangles_center).query(thin.vertices, k=10)[1]
    spots = np.stack([trimesh.triangles.closest_point(from_.triangles[near[:, i]], thin.vertices) for i in range(10)], 1)
    best = np.linalg.norm(spots - thin.vertices[:, None], axis=2).argmin(1)
    at, which = spots[np.arange(len(best)), best], near[np.arange(len(best)), best]
    share = trimesh.triangles.points_to_barycentric(from_.triangles[which], at)
    share = np.nan_to_num(share, nan=1 / 3)
    parts = []
    for i, whole in enumerate(steps):
        v = (whole.triangles[which] * share[:, :, None]).sum(1)
        mesh = trimesh.Trimesh(v, thin.faces, process=False)
        gray = figures.shade(mesh, [mesh])
        parts.append((f"step_{i}", v, mesh.vertex_normals.copy(), np.column_stack([gray, gray, gray, np.ones(len(gray))]), thin.faces))
        if look:
            figures.look(f"{name}_{i}", mesh, gray, 400)
    code = lambda data, kind: base64.b64encode(np.round(data).astype(kind).tobytes()).decode()
    print(f"{name}: {len(steps)} poses of {len(thin.faces)} triangles")
    return {"points": [code(v * 10000, "<i2") for _, v, _, _, _ in parts], "normals": [code(n * 127, "i1") for _, _, n, _, _ in parts],
            "gray": code(np.mean([c[:, 0] for _, _, _, c, _ in parts], 0) * 255, "u1"), "triangles": code(thin.faces, "<u2")}


def hand(look):
    """The left hand with some of its arm, palm up, fingers toward -Z, the wrist at the origin."""
    body = Body(muscle=0.35)
    posed = body.pose({"arm_l": ((0.2, -1, 0.1), (0, -0.05, 1)), "curl_l": 0.38})
    mesh = trimesh.Trimesh(posed, triangles("body"), process=False)
    wrist, knuckle = body.at["wrist.L"], body.at["finger3-1.L"]
    first, last = body.at["finger2-1.L"], body.at["finger5-1.L"]
    ahead = (knuckle - wrist) / np.linalg.norm(knuckle - wrist)
    across = last - first
    across -= ahead * (across @ ahead)
    across /= np.linalg.norm(across)
    up = np.cross(across, ahead)
    # The palm is the side to which the fingers bend.
    if (body.at["finger3-3.L"] - knuckle) @ up < 0:
        up = -up
    right = np.cross(ahead, up)
    v = (mesh.vertices - wrist) @ np.column_stack([right, up, -ahead])
    keep = (np.linalg.norm(v, axis=1) < 0.27) & (v[:, 2] < 0.2)
    mesh = trimesh.Trimesh(v, mesh.faces[keep[mesh.faces].all(1)], process=False)
    mesh.remove_unreferenced_vertices()
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=True)
    trimesh.smoothing.filter_taubin(mesh, iterations=4)
    gray = figures.shade(mesh, [mesh])
    figures.write("b12_hand", mesh, gray)
    print("b12_hand:", len(mesh.faces), mesh.bounds.round(2).tolist())
    if look:
        figures.look("b12_hand", mesh, gray, 400)


if __name__ == "__main__":
    look = "--look" in sys.argv
    hand(look)
    made = {name: move(name, how, look) for name, how in MOVERS.items()}
    (figures.ROOT / "data/finale/b12_movers.json").write_text(json.dumps(made))
