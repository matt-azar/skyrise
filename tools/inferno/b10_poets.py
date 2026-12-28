#!/usr/bin/env python3
"""Makes the four marble busts of Limbo from scans of real ones, all CC0, thinned and shaded in their points.

  tools/inferno/b10_poets.py    Needs trimesh, fast-simplification, scipy and bpy

Writes art/models/inferno_b10_poets/poets.glb with a part for each.
"""
import sys
from pathlib import Path

import bpy # For the light in the points.
import fast_simplification
import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).parent))
from b18_giant import neighbors, openness, scan, turn

OUT = Path(__file__).resolve().parents[2] / "art/models/inferno_b10_poets"
# name: (in Objaverse, how it is turned to face +z, height in meters, triangles)
BUSTS = {"mickiewicz": ("000-077/0526d2ad6d2843579809a432231a15ec", 0, .86, 15000), "aurelius": (None, -42, .44, 11000), "roman": (None, 0, .62, 14000), "potulicki": (None, 0, .72, 13000)}


def main():
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "assets"))
    import find_model
    where = {m["id"][3:]: m["path"][5:-4] for m in find_model.objaverse()}
    ids = {"aurelius": "fc442ce1d47a49b0aea6ee03e86b5080", "roman": "9c148f09ec5e4b95835ef34e15f2acc0", "potulicki": "9facedbad89e4bb19b8331f1f5bd4abf"}
    scene = trimesh.Scene()
    for name, (source, yaw, tall, faces) in BUSTS.items():
        mesh = scan(source or where[ids[name]])
        mesh = trimesh.util.concatenate([q for q in mesh.split(only_watertight=False) if len(q.faces) > 2000] or [mesh])
        v = np.asarray(mesh.vertices) @ turn((0, 1, 0), yaw).T
        low, high = v.min(0), v.max(0)
        v = (v - [(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2]) * tall / (high[1] - low[1])
        q, g = np.asarray(v, float), np.asarray(mesh.faces)
        if len(g) > faces:
            q, g = fast_simplification.simplify(q.astype(np.float32), g.astype(np.int32), target_count=faces, agg=3)
        n = np.asarray(trimesh.Trimesh(q, g, process=False).vertex_normals)
        light = openness(q * 8, g, n, 64, 2.5) # As if it were large, for the reach of its own shadows.
        tone = (0.25 + 0.75 * light)[:, None] * np.array([1.0, 0.985, 0.95])
        part = trimesh.Trimesh(q, g, process=False)
        part.visual = trimesh.visual.ColorVisuals(part, vertex_colors=(np.concatenate([tone, np.ones((len(q), 1))], 1) * 255).astype(np.uint8))
        scene.add_geometry(part, node_name=name, geom_name=name)
        print(name, len(g), q.min(0), q.max(0))
    OUT.mkdir(parents=True, exist_ok=True)
    scene.export(OUT / "poets.glb", include_normals=True)


if __name__ == "__main__":
    main()
