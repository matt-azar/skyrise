#!/usr/bin/env python3
"""The player's left hand with its seven marks, for PurgatorioMark: art/models/finale_rock/purgatorio_hand.glb.

The wrist is at 0, the fingers point to -Z and the palm looks up. The nodes mark_0 to mark_6 are the cuts
that the angel's sword made, lying on the palm.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from body import Body, triangles, _WEIGHTS
from figures import shade
from rock import write

body = Body(muscle=0.35, height=1.8)
posed = body.pose({"arm_l": ((0.2, -1, 0.1), (0, 0, 1)), "hand_l": (0, 0.03, 1), "curl_l": 0.16})
share = np.zeros(len(posed))
for bone, rows in _WEIGHTS.items():
    if bone.endswith(".L") and bone.startswith(("lowerarm02", "lowerarm01", "wrist", "metacarpal", "finger")):
        for i, w in rows:
            share[int(i)] += w
faces = triangles("body")
faces = faces[(share[faces] > 0.6).all(1)]
wrist = body.at["wrist.L"]
ahead = body.at["finger3-1.L"] - wrist
ahead /= np.linalg.norm(ahead)
thumb = body.at["finger2-1.L"] - body.at["finger5-1.L"]
thumb -= ahead * (thumb @ ahead)
thumb /= np.linalg.norm(thumb)
palm = np.cross(ahead, thumb)
# On a left hand that is held palm up, the thumb is on the left.
turned = np.stack([-thumb, np.cross(ahead, thumb), -ahead], 1)
if np.linalg.det(turned) < 0:
    turned[:, 1] *= -1
p = (posed - wrist) @ turned
hand = trimesh.Trimesh(p, faces, process=False)
hand.remove_unreferenced_vertices()
if hand.volume < 0:
    hand.invert()
hand = trimesh.Trimesh(*trimesh.remesh.subdivide_loop(hand.vertices, hand.faces, iterations=2), process=False)
hand = hand.simplify_quadric_decimation(face_count=16000)
tone = shade(trimesh.Trimesh(hand.vertices * 2.4, hand.faces, process=False), [trimesh.Trimesh(hand.vertices * 2.4, hand.faces, process=False)])
# The hand is seen from close by: a hint of lines where the palm folds.
v = np.asarray(hand.vertices)
up = np.asarray(hand.vertex_normals)[:, 1]
for a, b, bend in (((-0.045, -0.075), (0.035, -0.06), 0.012), ((-0.04, -0.062), (0.03, -0.035), 0.016), ((-0.032, -0.07), (-0.004, -0.012), -0.014)):
    a, b = np.array(a), np.array(b)
    t = np.clip(((v[:, [0, 2]] - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    side = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a)
    line = a + t[:, None] * (b - a) + side * (bend * np.sin(t * np.pi))[:, None]
    tone *= 1 - 0.35 * np.exp(-(np.linalg.norm(v[:, [0, 2]] - line, axis=1) / 0.0016) ** 2) * (up > 0.2)
color = np.ones((len(v), 4))
color[:, :3] = tone[:, None]
parts = [("hand", v, up[:, None] * 0 + np.asarray(hand.vertex_normals), color, np.asarray(hand.faces))]
top = v[up > 0.15]
for i in range(7):
    x = (i - 3) * 0.0098 + 0.001
    points, normals, tris, colors = [], [], [], []
    for k, t in enumerate(np.linspace(0, 1, 15)):
        z = -0.034 - 0.036 * t - 0.004 * np.cos(i * 1.9)
        across = 0.0019 * np.sin(np.pi * np.clip(t * 0.94 + 0.03, 0, 1)) ** 0.6
        lean = 0.004 * (t - 0.5) * np.sin(i * 2.3)
        for side in (-1, 0, 1):
            q = np.array([x + lean + side * across, z])
            far = np.linalg.norm(top[:, [0, 2]] - q, axis=1)
            near = np.argsort(far)[:6]
            w = 1 / (far[near] + 1e-4)
            points.append([q[0], (top[near, 1] * w).sum() / w.sum() + 0.0009, q[1]])
            normals.append([0, 1, 0])
            colors.append([1 - abs(side), t, i / 6, 1])
        if k:
            for s in (0, 1):
                a = (k - 1) * 3 + s
                tris += [[a, a + 1, a + 4], [a, a + 4, a + 3]]
    parts.append((f"mark_{i}", np.array(points), np.array(normals, float), np.array(colors, float), np.array(tris)))
print(hand.bounds.round(3).tolist(), len(hand.faces), write("purgatorio_hand", parts))
if "--look" in sys.argv:
    sys.path.insert(0, "/tmp/w80")
    from prev import show
    show(hand, "/tmp/w80/hand.png", ((0, 60), (90, 10), (180, -60)), 500)
