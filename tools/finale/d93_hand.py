#!/usr/bin/env python3
"""The player's hand on the ladder of Saturn: a left hand round a rung, with some of its arm.

  tools/finale/d93_hand.py [--look]

The rung lies along X through the origin. The arm comes from +Z and below.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import figures
from body import Body, triangles

if __name__ == "__main__":
    body = Body(muscle=0.35, weight=-0.1)
    posed = body.pose({"arm_l": ((0.2, -1, 0.1), (0, -0.05, 1)), "curl_l": 0.72})
    mesh = trimesh.Trimesh(posed, triangles("body"), process=False)
    wrist, knuckle, tip = body.at["wrist.L"], body.at["finger3-1.L"], body.at["finger3-3.L"]
    across = body.at["finger5-1.L"] - body.at["finger2-1.L"]
    ahead = knuckle - wrist
    ahead -= across * (across @ ahead) / (across @ across)
    ahead /= np.linalg.norm(ahead)
    across /= np.linalg.norm(across)
    palm = np.cross(across, ahead)
    if (tip - knuckle) @ palm < 0:
        palm = -palm
    # The middle of the fist, where the rung goes through.
    middle = knuckle * 0.62 + body.at["finger3-2.L"] * 0.1 + tip * 0.28 + palm * 0.012
    # The knuckles look at the climber and a little up, the fingers go over the rung and down behind it.
    basis = np.column_stack([-across * 1.0, ahead, np.cross(-across, ahead)])
    v = (mesh.vertices - middle) @ basis
    if (palm @ basis)[2] > 0: # The palm looks away from the climber.
        v[:, 0] *= -1
        v[:, 2] *= -1
    keep = (np.linalg.norm(v, axis=1) < 0.36) & (v[:, 1] > -0.34)
    mesh = trimesh.Trimesh(v, mesh.faces[keep[mesh.faces].all(1)], process=False)
    mesh.remove_unreferenced_vertices()
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=True)
    trimesh.smoothing.filter_taubin(mesh, iterations=4)
    lean = np.radians(38) # The arm hangs back toward the climber.
    y, z = mesh.vertices[:, 1].copy(), mesh.vertices[:, 2].copy()
    mesh.vertices = np.column_stack([mesh.vertices[:, 0], y * np.cos(lean) - z * -np.sin(lean) * 1.0, -y * np.sin(lean) + z * np.cos(lean)])
    gray = figures.shade(mesh, [mesh])
    figures.write("d93_hand", mesh, gray)
    print("d93_hand:", len(mesh.faces), mesh.bounds.round(3).tolist())
    if "--look" in sys.argv:
        figures.look("d93_hand", mesh, gray, 640)
