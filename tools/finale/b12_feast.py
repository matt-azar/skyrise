#!/usr/bin/env python3
"""B12's feast: a long table of stone, broken in the mud, with all that was on it carved from the same block.

  tools/finale/b12_feast.py [--look]     writes art/models/finale_rock/b12_feast.glb, and draws it in out/figures/

The food and the pots are models that other floors have, cut to one mesh. b12_feast.gd gives it the stone, and the cup
that can be set upright. The points' red says how open a place is.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
from rock import ROOT, noise, write

V = lambda *a: np.array(a, float)
LONG, WIDE, THICK = 1.5, 0.62, 0.13 # Half the length, half the width, and the slab.


def turned(outline, around=36, flute=0.0, count=12):
    """A shape spun about y, from (radius, height) rows going up. `flute` cuts grooves up it."""
    r, y = np.array(outline, float).T
    a = np.linspace(0, 2 * np.pi, around, endpoint=False)
    cut = 1 - flute * np.abs(np.sin(a * count / 2))[None] ** 0.6 if flute else 1
    v = np.stack([r[:, None] * np.cos(a) * cut, np.repeat(y[:, None], around, 1), r[:, None] * np.sin(a) * cut], -1).reshape(-1, 3)
    f = []
    for i in range(len(r) - 1):
        for j in range(around):
            k = (j + 1) % around
            f += [(i * around + j, (i + 1) * around + j, i * around + k), (i * around + k, (i + 1) * around + j, (i + 1) * around + k)]
    return trimesh.Trimesh(v, f, process=False)


def slab():
    """The table top: a molded edge with a frieze of leaves, broken across and worn at the corners."""
    nx = 170
    # Its section from the middle of the top round the edge to the middle below: how far out, and how high.
    section = [(0, 0), (.3, 0), (.5, 0), (.560, 0), (.572, -.006), (.578, -.014), (.590, -.012), (.606, -.006), (.620, -.010), (.628, -.022), (.626, -.036), (.612, -.046), (.600, -.050), (.596, -.056),
               (.597, -.068), (.597, -.080), (.597, -.092), (.597, -.100), (.590, -.106), (.576, -.112), (.560, -.122), (.55, -.130), (.4, -.130), (0, -.130)]
    fine = []
    for (a, b), (c, d) in zip(section[:-1], section[1:]):
        for t in np.linspace(0, 1, 8 if a < .55 and c <= .55 else 2, endpoint=False):
            fine.append((a + (c - a) * t, b + (d - b) * t))
    fine.append(section[-1])
    ring = np.array(fine)
    whole = np.concatenate([ring, (ring * [-1, 1])[::-1][1:-1]])
    pieces = []
    for low, high in ((-LONG, 0.36), (0.36, LONG)):
        xs = np.linspace(low, high, int(nx * (high - low) / (2 * LONG)))
        v = np.stack([np.repeat(xs[:, None], len(whole), 1), np.repeat(whole[None, :, 1], len(xs), 0), np.repeat(whole[None, :, 0], len(xs), 0)], -1)
        # The ends are molded like the sides.
        for end, inner in ((low, low == -LONG), (high, high == LONG)):
            near = np.abs(v[..., 0] - end)
            if inner:
                draw = np.interp(near, [0, .008, .02, .04], [.045, .02, .008, 0])
                v[..., 1] = np.minimum(v[..., 1], 0) * 1 - draw * (v[..., 1] > -.05)
        # Leaves in the hollow of the edge.
        band = np.exp(-((v[..., 1] + .080) / .018) ** 2) * (np.abs(v[..., 2]) > .59)
        t = (v[..., 0] / .075) % 1 - .5
        up = (v[..., 1] + .080) / .024
        leaf = np.clip(1 - np.abs(t) / (.36 * np.sqrt(np.clip(1 - up * up, 0, 1)) + 1e-3), 0, 1)
        v[..., 2] += np.sign(v[..., 2]) * band * (.016 * np.sqrt(leaf) - .006 * (np.abs(t) < .035))
        # Broken: a jagged line, and one part has sunk.
        if low > 0 or high < LONG:
            side = -1 if low > 0 else 1
            at = np.abs(v[..., 0] - .36)
            jag = .05 * noise(np.column_stack([v[..., 2].ravel() * 1.0, 0 * v[..., 2].ravel(), 0 * v[..., 2].ravel() + 3]), .3, 3, 3).reshape(at.shape) + .012 * noise(v.reshape(-1, 3), .05, 4, 2).reshape(at.shape)
            v[..., 0] += jag * np.exp(-at / .12)
            v[..., 1] -= .02 * np.exp(-at / .012) * (v[..., 1] > -.03)
        n = len(whole)
        i, j = np.meshgrid(np.arange(len(xs) - 1), np.arange(n), indexing="ij")
        k = (j + 1) % n
        a, b, c, d = i * n + j, (i + 1) * n + j, (i + 1) * n + k, i * n + k
        f = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
        flat = v.reshape(-1, 3)
        caps = []
        half = len(ring)
        for base, flip in ((0, False), ((len(xs) - 1) * n, True)): # Between the top and the bottom of each end.
            for m in range(half - 1):
                p, q = base + m, base + m + 1
                r, s = base + (n - m) % n, base + (n - m - 1) % n
                quad = [(p, q, s), (p, s, r)]
                caps += [t_[::-1] if flip else t_ for t_ in quad]
        mesh = trimesh.Trimesh(flat, np.concatenate([f, np.array(caps)]), process=False)
        mesh.update_faces(mesh.nondegenerate_faces())
        # Chips along the edges.
        p = mesh.vertices
        gone = np.clip(noise(p, .16, 9, 3) - .32, 0, 1) * (np.abs(p[:, 2]) > .56) * .12
        p = p - np.column_stack([0 * gone, .5 * gone * np.sign(p[:, 1] + .05), np.sign(p[:, 2]) * gone])
        if low > 0:
            spin = trimesh.transformations.rotation_matrix(-0.115, [0, 0, 1], [.36, -.06, 0]) @ trimesh.transformations.rotation_matrix(.03, [0, 1, 0], [.36, 0, 0])
            p = trimesh.transform_points(p, spin)
            slab.fallen = spin
        mesh = trimesh.Trimesh(p, mesh.faces, process=False)
        pieces.append(mesh)
    return pieces


def model(name, part="", node=None):
    """A model of another floor as one mesh, without its materials."""
    scene = trimesh.load(ROOT / f"art/models/{name}/{name}.gltf")
    made = []
    for id_ in scene.graph.nodes_geometry:
        matrix, geometry = scene.graph[id_]
        if geometry.startswith("colors") or part and not (geometry == part or id_ == part):
            continue
        mesh = scene.geometry[geometry]
        made.append(trimesh.Trimesh(trimesh.transform_points(mesh.vertices, matrix), mesh.faces, process=False))
    mesh = trimesh.util.concatenate(made)
    mesh.merge_vertices(merge_tex=True, merge_norm=True)
    low, high = mesh.bounds
    mesh.vertices -= [(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2]
    return mesh


def put(mesh, at, turn=(0, 0, 0), size=1.0, long=None):
    """`turn` in degrees about x, y and z. With `long`, its longest side becomes that many meters."""
    mesh = mesh.copy()
    if long:
        size = long / (mesh.bounds[1] - mesh.bounds[0]).max()
    mesh.vertices *= size
    a, b, c = np.radians(turn)
    mesh.vertices = trimesh.transform_points(mesh.vertices, trimesh.transformations.euler_matrix(a, b, c, "sxyz"))
    low = mesh.bounds[0][1]
    mesh.vertices += V(*at) - [0, low, 0]
    return mesh


def plate(r, deep=.025):
    return turned([(0, .006), (r * .5, .006), (r * .62, .008), (r * .70, deep * .7), (r * .97, deep), (r, deep * 1.1), (r * 1.005, deep * .9), (r * .72, deep * .3), (r * .6, 0), (0, 0)][::-1], 56)


def shell(r):
    """A charger with a fluted rim."""
    mesh = plate(r, .035)
    p = mesh.vertices
    out, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 2], p[:, 0])
    p[:, 1] += .007 * np.cos(a * 28) * np.clip(out / r - .72, 0, 1) * 3.4
    return trimesh.Trimesh(p, mesh.faces, process=False)


def leg():
    return turned([(.05, -.66), (.085, -.655), (.09, -.63), (.07, -.61), (.075, -.6), (.06, -.585), (.052, -.52), (.066, -.46), (.09, -.41), (.1, -.36), (.092, -.31), (.066, -.27), (.05, -.25), (.07, -.235), (.074, -.22), (.05, -.205), (.08, -.17), (.1, -.13), (0, -.13)], 36, .10, 12)


def build():
    parts = slab()
    fallen = slab.fallen
    parts += [trimesh.Trimesh(leg().vertices + [a, 0, b], leg().faces, process=False) for a, b in ((-1.2, -.38), (-1.2, .38))]
    for a, b in ((1.18, -.38), (1.18, .38)):
        q = leg()
        parts.append(trimesh.Trimesh(trimesh.transform_points(q.vertices + [a, 0, b], fallen), q.faces, process=False))
    left, right = [], []
    # A boar's place in the middle: the great charger with a ham on the bone, and fruit round it.
    left += [put(shell(.33), (-.42, 0, 0)), put(model("food_ham"), (-.42, .03, 0), (0, 0, 78), long=.50)]
    fruit = [("apple_red", -.20, .19), ("apple_gold", -.12, .10), ("pear_ripe", -.66, .19), ("fig", -.28, .23), ("fig", -.60, .24), ("apple_red", -.70, .08), ("pear_green", -.18, -.17), ("fig", -.26, -.22)]
    dice = np.random.default_rng(4)
    left += [put(model("rome_food", n), (x, .025, z), (dice.uniform(-50, 50), dice.uniform(0, 360), dice.uniform(-40, 40)), 1.0) for n, x, z in fruit]
    left += [put(plate(.19), (-1.1, 0, .26)), put(model("food_chicken"), (-1.1, .02, .26), (0, 40, 0), long=.27)]
    left += [put(plate(.24, .02), (-1.08, 0, -.27)), put(model("food_fish"), (-1.08, .02, -.27), (0, 12, 0), long=.44)]
    left += [put(model("rome_food", "loaf_scored"), (-.80, 0, .42), (0, 30, 0)), put(model("rome_food", "loaf_long"), (.10, 0, -.42), (0, 15, 0)), put(model("rome_food", "ring_bread"), (-.72, 0, -.45), (0, 0, 0))]
    left += [put(model("brass_goblets", "brass_goblet_01"), (-.84, 0, .03), (0, 0, 0), .8), put(model("brass_goblets", "brass_goblet_02"), (.02, 0, .47), (0, 20, 88), .8)]
    left += [put(model("food_grapes"), (.12, 0, .30), (0, 60, 0), long=.24), put(model("food_grapes"), (-.05, .0, .56), (70, 20, 0), long=.22)]
    # What was on the other end has slid down it.
    right += [put(model("metal_jug"), (.88, .0, -.10), (0, 40, 86), 1.0), put(model("rome_pots", "bowl_red"), (.66, 0, .33), (0, 0, 0), 1.2), put(model("food_grapes"), (.67, .04, .33), (0, 0, 0), long=.2)]
    right += [put(plate(.17), (1.18, 0, .30), (0, 0, 0)), put(model("food_joint"), (1.18, .02, .30), (0, 70, 0), long=.24), put(model("rome_food", "loaf_round"), (.66, 0, -.42), (0, 0, 0)), put(model("brass_goblets", "brass_goblet_03"), (1.24, 0, -.36), (0, 100, 88), .8)]
    right = [trimesh.Trimesh(trimesh.transform_points(m.vertices, fallen), m.faces, process=False) for m in right]
    return parts + left + right


def shade(mesh):
    """How open each point is, by looking along ways all round it."""
    n = mesh.vertex_normals
    dice = np.random.default_rng(2)
    seen = np.zeros(len(n))
    tests = 20
    for _ in range(tests):
        way = dice.normal(size=n.shape)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        way += n
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
        start = mesh.vertices + n * .004
        free = np.ones(len(n))
        for far in (.012, .03, .06, .11, .18, .28):
            near, _ = shade.tree.query(start + way * far)
            free = np.minimum(free, np.clip(near / (far * .55), 0, 1))
        seen += free
    return np.clip(seen / tests, .05, 1) ** 1.3


if __name__ == "__main__":
    from scipy.spatial import cKDTree
    pieces = build()
    whole = trimesh.util.concatenate(pieces)
    dense = trimesh.sample.sample_surface(whole, 160000, seed=1)[0]
    shade.tree = cKDTree(dense)
    for m in pieces: # All turned outward.
        if m.volume < 0:
            m.invert()
    # Sharp edges stay sharp, and round things round.
    v, n, f, start = [], [], [], 0
    for m in pieces:
        m = trimesh.graph.smooth_shade(m, angle=np.radians(38))
        v.append(m.vertices); n.append(m.vertex_normals); f.append(m.faces + start)
        start += len(m.vertices)
    mesh = trimesh.Trimesh(np.concatenate(v), np.concatenate(f), vertex_normals=np.concatenate(n), process=False)
    tone = shade(mesh)
    color = np.column_stack([tone, 0 * tone, 0 * tone, np.ones(len(tone))])
    print("b12_feast", len(mesh.faces), write("b12_feast", [("part", mesh.vertices, mesh.vertex_normals, color, mesh.faces)]) // 1024, "KB", mesh.bounds.round(2).tolist())
    if "--look" in sys.argv:
        import b12_hound
        b12_hound.draw("feast", mesh.vertices, np.asarray(mesh.vertex_normals), color, np.asarray(mesh.faces), views=((20, 40), (200, 35), (90, 60)))
