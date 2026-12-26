#!/usr/bin/env python3
"""Pieces of broken ice for B18, as large as a hand: art/models/finale_rock/b18_shards.glb, with the nodes part_0 to part_2."""
from pathlib import Path

import numpy as np
import trimesh

OUT = Path(__file__).resolve().parents[2] / "art/models/finale_rock/b18_shards.glb"


def shard(seed):
    """A flat piece of a crust, broken off all round: a slab cut by leaning planes, with its edges chipped."""
    dice = np.random.default_rng(seed)
    a = np.sort(dice.uniform(0, 2 * np.pi, 7))
    r = dice.uniform(0.055, 0.10, 7)
    points = []
    for high, grow in ((-0.018, dice.uniform(0.72, 1.0, 7)), (0.018, dice.uniform(0.72, 1.0, 7))):
        points += [(np.cos(x) * y * g, high + dice.uniform(-0.004, 0.004), np.sin(x) * y * g) for x, y, g in zip(a, r, grow)]
    points = np.array(points)
    chipped = np.concatenate([points * [0.93, 1, 0.93], points * [1, 0.72, 1]]) # A narrow plane along each edge catches the light.
    mesh = trimesh.convex.convex_hull(chipped)
    mesh.unmerge_vertices() # Each plane is flat.
    return mesh


if __name__ == "__main__":
    scene = trimesh.Scene()
    for i in range(3):
        mesh = shard(180 + i)
        mesh.vertex_normals
        scene.add_geometry(mesh, node_name=f"part_{i}", geom_name=f"part_{i}")
        print(i, len(mesh.faces), mesh.extents.round(3))
    OUT.write_bytes(scene.export(file_type="glb", include_normals=True))
