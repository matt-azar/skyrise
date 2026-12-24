#!/usr/bin/env python3
"""Drapes the senators' empty cloaks and Caesar's fallen mantle, for the Capitol.

  tools/rome/capitol_cloth.py            All of them, into art/models/rome_capitol_<name>/
  tools/rome/capitol_cloth.py mantle     Only one

The cloth and its folds are worked out by statues.py, which says what it needs.
"""
import sys
from multiprocessing import Pool

import numpy as np

import statues
from statues import CRIMSON, DOWN, FACE, SEAT, TRUNK, capsule

WOOL = (0.15, 0.14, 0.15)
LEAN = lambda parts, by: [(a + [0, 0, by * max(0, a[1] - 0.5)], b + [0, 0, by * max(0, b[1] - 0.5)], r, q) for a, b, r, q in parts]
KNEEL = LEAN(DOWN(TRUNK + FACE, 0.52), 0.22) + [capsule((-0.12, 0.42, 0.0), (-0.13, 0.08, 0.3), 0.1, 0.08), capsule((0.12, 0.42, 0.0), (0.15, 0.42, 0.34), 0.1, 0.08), capsule((0.15, 0.42, 0.34), (0.15, 0.05, 0.32), 0.08, 0.06),
                                                    capsule((-0.13, 0.08, 0.3), (-0.12, 0.05, -0.2), 0.07), capsule((0.2, 0.86, 0.08), (0.24, 0.72, 0.36), 0.05), capsule((-0.2, 0.86, 0.08), (-0.2, 0.66, 0.34), 0.05)]
FIGURES = {
    # Sitting up on a bench whose top is at 0.45, waiting, hooded and empty. The bench is under the cloth.
    "capitol_cloak_sit": (LEAN(DOWN(TRUNK, 0.36) + DOWN(FACE, 0.36) + SEAT, 0.1), ("disc", 1.35), (0, 0.06), WOOL, 2600),
    "capitol_cloak_stand": (LEAN(TRUNK + FACE, 0.07) + [capsule((-0.13, 0.85, 0), (-0.14, 0.05, 0), 0.1, 0.08), capsule((0.13, 0.85, 0), (0.14, 0.05, 0.05), 0.1, 0.08), capsule((0.18, 1.38, 0.02), (0.24, 1.08, 0.12), 0.055), capsule((0.24, 1.08, 0.12), (0.05, 1.06, 0.26), 0.05),
                                                       capsule((-0.18, 1.38, 0.02), (-0.24, 1.08, 0.08), 0.055), capsule((-0.24, 1.08, 0.08), (-0.04, 1.02, 0.24), 0.05)], ("disc", 1.62), (0, 0.03), WOOL, 3000),
    "capitol_cloak_kneel": (KNEEL, ("disc", 1.25), (0, 0.1), WOOL, 2600),
    # Left over a bench: its seat, at 0.45 high, and nothing else.
    "capitol_cloak_lie": ([capsule((-0.6, 0.41, z), (0.6, 0.41, z), 0.04) for z in (-0.16, -0.08, 0, 0.08, 0.16)] + [capsule((-0.6, 0.45, z), (0.6, 0.45, z), 0.03) for z in (-0.19, 0.19)] + [capsule((-0.12, 0.5, 0.02), (0.1, 0.52, -0.04), 0.06), capsule((0.22, 0.46, -0.1), (0.3, 0.46, 0.08), 0.05)], ("sheet", 0.95, 0.8), (0.02, 0.0), WOOL, 1800),
    # Fallen on the floor. The lumps are only cloth under cloth.
    "capitol_mantle": ([capsule((-0.5, 0.02, -0.2), (0.1, 0.05, 0.05), 0.05), capsule((0.1, 0.05, 0.05), (0.45, 0.03, -0.25), 0.06, 0.03), capsule((-0.1, 0.04, 0.4), (0.3, 0.05, 0.25), 0.05), capsule((-0.45, 0.02, 0.35), (-0.3, 0.04, 0.05), 0.04), capsule((0.05, 0.08, 0.02), (0.12, 0.08, 0.1), 0.07)],
                       ("sheet", 1.9, 1.5), (0, 0), CRIMSON, 4000),
    # Folded on the seat of a chair.
    "capitol_mantle_folded": ([capsule((-0.24, 0.03, z), (0.24, 0.03, z), 0.045) for z in (-0.16, -0.05, 0.06, 0.17)], ("sheet", 0.72, 0.62), (0, 0.06), CRIMSON, 1500),
}
statues.FIGURES.update(FIGURES)


def crumple(name):
    """Pulls the fallen mantle's straight edges in and rucks it up, as if somebody had dropped it."""
    import json, struct
    import trimesh
    path = statues.ROOT / "art" / "models" / ("rome_" + name) / f"rome_{name}.glb"
    raw = path.read_bytes()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    read = lambda i, t, k: np.frombuffer(raw, t, j["accessors"][i]["count"] * k, 28 + n + j["bufferViews"][i]["byteOffset"]).reshape(-1, k)
    from scipy.interpolate import LinearNDInterpolator
    v = read(0, "<f4", 3).astype(float)
    nx, nz = 105, 84 # An even net, since the draped one has few points where it lies flat.
    gx, gz = np.meshgrid(np.linspace(v[:, 0].min(), v[:, 0].max(), nx), np.linspace(v[:, 2].min(), v[:, 2].max(), nz), indexing="ij")
    x, z = gx.ravel(), gz.ravel()
    v = np.stack([x, np.nan_to_num(LinearNDInterpolator(v[:, [0, 2]], v[:, 1])(x, z), nan=0.004), z], 1)
    k = np.arange(nx * nz).reshape(nx, nz)
    corners = [c.ravel() for c in (k[:-1, :-1], k[:-1, 1:], k[1:, 1:], k[1:, :-1])]
    f = np.concatenate([np.stack([corners[0], corners[1], corners[2]], 1), np.stack([corners[0], corners[2], corners[3]], 1)])
    far, turn = np.hypot(x, z), np.arctan2(z, x)
    pull = 0.72 + 0.09 * np.sin(3 * turn + 0.7) + 0.06 * np.sin(7 * turn + 2.0) + 0.03 * np.sin(13 * turn)
    square = np.minimum(1, 0.82 / np.maximum(far, 1e-6)) # The corners come in furthest.
    v[:, 0], v[:, 2] = x * pull * square, z * pull * square
    ruck = np.zeros(len(v))
    for across, way, wide, high in ((9, 0.5, 2.1, 0.028), (13, 1.9, 3.3, 0.02), (17, -0.6, 4.1, 0.014)):
        along = x * np.cos(way) + z * np.sin(way) + 0.09 * np.sin(wide * (z * np.cos(way) - x * np.sin(way)) * 2)
        ruck += high * np.maximum(0, np.sin(along * across)) ** 1.6
    v[:, 1] = v[:, 1] + ruck * (0.55 + 0.45 * np.minimum(1, far / 0.4))
    shade = 0.62 + 0.38 * np.clip(ruck / 0.035, 0, 1)
    mesh = trimesh.Trimesh(v, f, process=False)
    statues.save(name, mesh, np.clip(shade[:, None] * np.array(CRIMSON), 0, 1))
    return name, len(mesh.faces), mesh.bounds.round(2).tolist()


def make(name):
    made = statues.drape(name)
    return crumple(name) if name == "capitol_mantle" else made


if __name__ == "__main__":
    with Pool(2) as pool:
        for made in pool.imap_unordered(make, ["capitol_" + n for n in sys.argv[1:]] or list(FIGURES)):
            print(*made, flush=True)
