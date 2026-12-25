#!/usr/bin/env python3
"""The player's left hand on the great rope of 82, and the sleeve behind it: art/models/finale_figures/p82_hand.glb and
p82_sleeve.glb. The right ones, p82_hand_r and p82_sleeve_r, are the same, mirrored here: a node of negative scale would show
the light on the wrong side of them, since figure_stone.gdshader asks which side is seen.

The wrist is at 0 and the rope runs along Z on the right of it, about 0.10 m thick in half, its middle at (0.108, -0.082). The
hand lies across it from the left, and palm and fingers follow its curve. The forearm comes from below and behind.

  python3 tools/finale/p82_hand.py --look
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import figures
from body import Body, triangles

unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)
AHEAD = unit((0.815, 0.58, 0.02)) # From the wrist to the knuckles.
PALM = unit(np.array([0.58, -0.815, 0]) - AHEAD * (np.array([0.58, -0.815, 0]) @ AHEAD))
ARM = unit((0.62, 0.34, -0.71)) # From the elbow to the wrist.


def frame(ahead, palm):
    return np.column_stack([ahead, palm, np.cross(ahead, palm)])


def hand():
    body = Body(muscle=0.4)

    def posed(way):
        points = body.pose({"arm_l": ((0.2, -1, 0.1), (0, 0, 1)), "hand_l": way, "curl_l": 0.42})
        at = body.at
        ahead = unit(at["finger3-1.L"] - at["wrist.L"])
        across = at["finger5-1.L"] - at["finger2-1.L"]
        palm = unit(np.cross(unit(across - ahead * (across @ ahead)), ahead))
        if (at["finger3-3.L"] - at["finger3-1.L"]) @ palm < 0:
            palm = -palm
        turn = frame(AHEAD, PALM) @ frame(ahead, palm).T
        return points, turn, at["wrist.L"].copy(), turn @ np.array([0, 0, 1.0])

    bend = np.arccos(AHEAD @ ARM)
    ways = [np.array([np.sin(bend) * np.cos(a), np.sin(bend) * np.sin(a), np.cos(bend)]) for a in np.linspace(0, 2 * np.pi, 48, endpoint=False)]
    best = max(ways, key=lambda way: posed(way)[3] @ ARM)
    points, turn, wrist, arm = posed(best)
    print("the forearm is off by", np.degrees(np.arccos(min(arm @ ARM, 1))).round(1), "degrees")
    v = (points - wrist) @ turn.T
    keep = (np.linalg.norm(v, axis=1) < 0.24) & (v @ -ARM < 0.2)
    faces = triangles("body")
    mesh = trimesh.Trimesh(v, faces[keep[faces].all(1)], process=False)
    mesh.remove_unreferenced_vertices()
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    mesh = trimesh.Trimesh(*trimesh.remesh.subdivide_loop(mesh.vertices, mesh.faces, iterations=2), process=True)
    return mesh


def sleeve():
    """Wide wool, open at the hem, where the forearm comes out. It hangs from the arm in long folds."""
    line = np.array([-ARM * 0.085, -ARM * 0.30, (-0.24, -0.20, 0.52), (-0.30, -0.20, 1.10)])
    rows, sides = 150, 96
    t = np.linspace(0, 1, rows)[:, None]
    middle = (1 - t) ** 3 * line[0] + 3 * (1 - t) ** 2 * t * line[1] + 3 * (1 - t) * t ** 2 * line[2] + t ** 3 * line[3]
    ahead = np.gradient(middle, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    across = np.cross(ahead, (0, 1, 0))
    across /= np.linalg.norm(across, axis=1, keepdims=True)
    up = np.cross(across, ahead)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)[None]
    under = np.clip(-np.sin(a), 0, 1) # Where the cloth hangs free.
    ridge = lambda x: 1 - np.abs(np.sin(x)) ** 0.8 # Round valleys, narrow ridges.
    r = 0.066 + 0.020 * np.exp(-t * 9) + 0.022 * t + under * (0.050 * np.exp(-t * 3.5) + 0.016)
    long = ridge(a * 2.5 + 1.3 * np.sin(t * 5 + 0.7) + 0.8 * np.sin(a + 2)) * (0.35 + 0.65 * under) * 0.017 * (0.45 + 0.55 * np.cos(t * 6) ** 2)
    # Where the arm bends the cloth is pushed into slanting creases.
    bent = np.exp(-((t - 0.36) / 0.11) ** 2)
    crease = ridge(t * 46 + 1.6 * np.cos(a - 0.6) + 0.5 * np.sin(3 * a)) * bent * 0.009
    r = r + long + crease
    r[:3] += 0.0025 # The hem is folded over and stitched.
    out = middle[:, None] + (across[:, None] * np.cos(a)[..., None] + up[:, None] * np.sin(a)[..., None]) * r[..., None]
    # The inner side, which shows only at the hem.
    deep = 26
    inner = middle[:deep, None] + (across[:deep, None] * np.cos(a)[..., None] + up[:deep, None] * np.sin(a)[..., None]) * (r[:deep] - 0.006)[..., None]
    sheet = np.concatenate([inner[::-1], out])
    rows = len(sheet)
    grid = np.arange(rows * sides).reshape(rows, sides)
    next_ = np.roll(grid, -1, 1)
    q = np.stack([grid[:-1], next_[:-1], grid[1:], next_[1:]], -1).reshape(-1, 4)
    faces = np.concatenate([q[:, [0, 1, 2]], q[:, [1, 3, 2]]])
    mesh = trimesh.Trimesh(sheet.reshape(-1, 3), faces, process=False)
    middles = np.concatenate([middle[:deep][::-1], middle])[grid.reshape(-1) // sides]
    outer = grid[deep + 60:deep + 62].reshape(-1)
    if ((mesh.vertices - middles) * mesh.vertex_normals)[outer].sum() < 0:
        mesh.invert()
    return mesh


arm, wool = hand(), sleeve()
for name, mesh, faces in (("p82_hand", arm, 14000), ("p82_sleeve", wool, 14000)):
    if len(mesh.faces) > faces:
        mesh = mesh.simplify_quadric_decimation(face_count=faces)
    # The hand is shaded larger than it is, so that the light between its fingers shows.
    grow = 2.0
    big = [trimesh.Trimesh(m.vertices * grow, m.faces, process=False) for m in (mesh, wool if name == "p82_hand" else arm)]
    tone = figures.shade(big[0], big)
    figures.write(name, mesh, tone)
    other = trimesh.Trimesh(mesh.vertices * [-1, 1, 1], mesh.faces[:, ::-1], vertex_normals=mesh.vertex_normals * [-1, 1, 1], process=False)
    figures.write(name + "_r", other, np.asarray(tone) * [1, -1, 1, 1, 1])
    print(name, len(mesh.faces), mesh.bounds.round(3).tolist())
    if "--look" in sys.argv:
        figures.look(name, mesh, tone, 500)
