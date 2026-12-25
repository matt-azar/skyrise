#!/usr/bin/env python3
"""Small carved things of 83: the starting stone, the sundial and its bench, the spout, the siren's shell, the posts
and the wreath. Into art/models/finale_rock/p83_<name>.glb, and the dial's lines into art/textures/finale_p83/dial.png.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
from p83 import merge, outward, split_edges
from rock import Key, box, carve, column, join, noise, sphere, tube, write

ROOT = HERE.parents[1]


def spun(outline, sides=40, flutes=0, deep=0.0, between=(0, 0)):
    """A lathe. Outline: [radius, height] from the bottom up."""
    line = np.array(outline, float)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    r = np.repeat(line[:, :1], sides + 1, 1)
    if flutes:
        inside = ((line[:, 1] > between[0]) & (line[:, 1] < between[1]))[:, None]
        r = r - inside * deep * (1 - np.abs(np.sin(a * flutes / 2)))[None]
    v = np.stack([np.cos(a)[None] * r, np.repeat(line[:, 1:], sides + 1, 1), np.sin(a)[None] * r], -1)
    return grid(v)


def grid(v, hard=0.5):
    n, m = v.shape[:2]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
    ids = lambda di, dj: ((i + di) * m + j + dj).ravel()
    f = np.concatenate([np.stack([ids(0, 0), ids(1, 0), ids(1, 1)], 1), np.stack([ids(0, 0), ids(1, 1), ids(0, 1)], 1)])
    return split_edges(v.reshape(-1, 3), f, hard)


def bar(path, radii, sides=14):
    """A bent bar."""
    from scipy.interpolate import CubicSpline
    path = np.array(path, float)
    fine = np.linspace(0, 1, len(path) * 7)
    q = CubicSpline(np.linspace(0, 1, len(path)), path)(fine)
    r = np.interp(fine, np.linspace(0, 1, len(radii)), radii)
    way = np.gradient(q, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way, [1.0, 0.03, 0.02])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, way)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    v = q[:, None] + (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None]) * r[:, None, None]
    mesh = grid(v)
    tree = cKDTree(q)
    return outward(mesh, lambda p: p - q[tree.query(p)[1]])


def leaf(at, way, out, long, wide, curl):
    """One laurel leaf with its middle rib, as six triangles on both sides."""
    way, out = way / np.linalg.norm(way), out - way * (out @ way)
    out = out / np.linalg.norm(out)
    side = np.cross(way, out)
    line = [(0, 0.0), (0.28, 0.8), (0.55, 1.0), (0.82, 0.62), (1.0, 0.0)]
    rows = [[at + way * long * t + out * (curl * t * t * long - 0.0) + side * s_ * wide * w - out * abs(s_) * -0.18 * wide * w for s_ in (-1, 0, 1)] for t, w in line]
    return grid(np.array(rows), 3.0)


def out_of(name, mesh, parts=None):
    v, n, f = mesh
    points = v + 0
    tree = cKDTree(points)
    open_ = np.ones(len(v))
    for reach, amount in ((0.02, 0.2), (0.06, 0.3), (0.16, 0.3)):
        open_ -= amount * np.clip(1 - tree.query(v + n * reach)[0] / reach, 0, 1)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(open_, 0.15, 1)
    color[:, 1] = color[:, 2] = color[:, 0]
    print(name, len(f), write(name, [("part_0_0", v, n, color, f)]) // 1024, "KB")


def starting_stone():
    """A sill across the track with two grooves for the toes, as at Olympia, and holes for the posts between places."""
    def place(p):
        d = box(p, (-1.95, -0.2, -0.27), (1.95, 0.055, 0.27), 0.02)
        for z in (0.03, -0.15): # The left foot stands ahead.
            groove = np.maximum(np.abs(p[:, 2] - z) - 0.028, 0.055 - 0.030 + (p[:, 2] - z) * 0.35 - p[:, 1])
            d = np.maximum(d, -np.maximum(groove, np.abs(p[:, 0]) - 1.82))
        for x in (-1.3, 0, 1.3):
            d = np.maximum(d, -np.maximum(np.maximum(np.abs(p[:, 0] - x), np.abs(p[:, 2] + 0.06)) - 0.045, 0.0 - p[:, 1]))
        chip = noise(p, 0.5, 3, 3) * 0.012
        return d + chip
    carve("p83_starting_stone", place, ((-2.1, -0.06, -0.4), (2.1, 0.15, 0.4)), cell=0.016, keys=[Key((0.3, 1, 0.2), 5, sun=True)], faces=9000, solid=50, chunk=1000)


def dial():
    foot = spun([[0.0, 0], [0.30, 0], [0.30, 0.09], [0.25, 0.12], [0.26, 0.17], [0.17, 0.24], [0.145, 0.30], [0.13, 0.78], [0.17, 0.84], [0.24, 0.90], [0.44, 0.94], [0.46, 0.96], [0.46, 1.03], [0.44, 1.045], [0.0, 1.045]], 60, 20, 0.014, (0.27, 0.80))
    foot = outward(foot, lambda p: p * [1, 0, 1] + [0, 1e-3, 0])
    out_of("p83_dial", foot)
    # A fin of bronze that points at the pole of the sky.
    line = np.array([[-0.07, 0.0], [0.19, 0.0], [0.16, 0.05], [0.13, 0.20], [0.105, 0.235], [0.07, 0.17], [-0.02, 0.05]])
    sides = [np.column_stack([np.full(len(line), x), line[:, 1] + 1.045, line[:, 0]]) for x in (-0.006, 0.006)]
    from p83 import ears
    f = np.array(ears(line))
    count = len(line)
    band_ = np.array([[i, (i + 1) % count, count + (i + 1) % count] for i in range(count)] + [[i, count + (i + 1) % count, count + i] for i in range(count)])
    fin = merge(outward(split_edges(sides[0], f), lambda p: np.array([-1.0, 0, 0])), outward(split_edges(sides[1], f), lambda p: np.array([1.0, 0, 0])),
                outward(split_edges(np.concatenate(sides), band_), lambda p: p - [0, 1.11, 0.06]))
    out_of("p83_dial_fin", fin)
    size = 1024
    image = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(image)
    middle = size / 2
    font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), 62)
    for r, w in ((0.96, 5), (0.76, 4), (0.30, 3)):
        draw.ellipse([middle * (1 - r), middle * (1 - r), middle * (1 + r), middle * (1 + r)], outline=255, width=w)
    names = ["VI", "VII", "VIII", "IX", "X", "XI", "XII", "I", "II", "III", "IV", "V", "VI"]
    for i, name in enumerate(names):
        a = np.pi * (1 - i / 12) * 1.0
        x, y = np.cos(a), np.sin(a) # The hours lie on the side away from the sun.
        draw.line([middle + x * middle * 0.30, middle + y * middle * 0.30, middle + x * middle * 0.76, middle + y * middle * 0.76], 255, 4)
        for half in (0.25, 0.5, 0.75):
            b = a - np.pi / 12 * half
            if i < 12:
                draw.line([middle + np.cos(b) * middle * 0.70, middle + np.sin(b) * middle * 0.70, middle + np.cos(b) * middle * 0.76, middle + np.sin(b) * middle * 0.76], 255, 2)
        tag = Image.new("L", (150, 80), 0)
        ImageDraw.Draw(tag).text((75, 40), name, 255, font, anchor="mm", stroke_width=1, stroke_fill=255)
        tag = tag.rotate(-np.degrees(a) + 90 - 0, expand=True, resample=Image.BICUBIC)
        px, py = middle + x * middle * 0.86, middle + y * middle * 0.86
        image.paste(255, (int(px - tag.width / 2), int(py - tag.height / 2)), tag)
    for i in range(16): # A star on the empty half.
        a = np.pi + np.pi * (i + 0.5) / 16
        draw.line([middle + np.cos(a) * middle * 0.34, middle + np.sin(a) * middle * 0.34, middle + np.cos(a) * middle * (0.70 if i % 2 else 0.52), middle + np.sin(a) * middle * (0.70 if i % 2 else 0.52)], 255, 3)
    image.save(ROOT / "art/textures/finale_p83/dial.png", optimize=True)


def bench():
    """A curved seat that stands on two lion's feet, for looking at the sea."""
    a = np.radians(np.linspace(-34, 34, 26))
    seat = np.array([[1.62, 0.40], [1.62, 0.47], [1.65, 0.49], [2.12, 0.49], [2.15, 0.47], [2.15, 0.40], [2.10, 0.37], [1.67, 0.37], [1.62, 0.40]])
    v = np.stack([np.sin(a)[:, None] * seat[None, :, 0], np.repeat(seat[None, :, 1], len(a), 0), np.cos(a)[:, None] * seat[None, :, 0]], -1) - [0, 0, 1.88]
    middle = np.array([0, 0.43, -1.88])
    def away(p):
        q = p - middle * [1, 0, 1]
        r = np.hypot(q[:, 0], q[:, 2])[:, None]
        return q * [1, 0, 1] / r * (r - 1.88) * 0.3 + np.array([0, 1.0, 0]) * (p[:, 1:2] - 0.43) * 4
    pieces = [outward(grid(v), away)]
    from p83 import ears
    f = np.array(ears(seat[:-1]))
    for end in (0, -1):
        along = np.array([np.cos(a[end]), 0, -np.sin(a[end])]) * (-1 if end == 0 else 1)
        pieces.append(outward(split_edges(v[end][:-1], f), lambda p, along=along: along))
    for turn in (-25, 25):
        b = np.radians(turn)
        foot = np.array([[-0.17, 0], [0.19, 0], [0.20, 0.06], [0.14, 0.09], [0.10, 0.16], [0.15, 0.29], [0.19, 0.37], [-0.19, 0.37], [-0.15, 0.27], [-0.10, 0.15], [-0.15, 0.07]])
        out, side = np.array([np.sin(b), 0, np.cos(b)]), np.array([np.cos(b), 0, -np.sin(b)])
        at = out * 1.88 - [0, 0, 1.88]
        g = np.array(ears(foot))
        q = [at + out * foot[:, :1] + np.array([0, 1.0, 0]) * foot[:, 1:] + side * w for w in (-0.07, 0.07)]
        count = len(foot)
        band_ = np.array([[i, (i + 1) % count, count + (i + 1) % count] for i in range(count)] + [[i, count + (i + 1) % count, count + i] for i in range(count)])
        pieces += [outward(split_edges(q[0], g), lambda p, side=side: -side), outward(split_edges(q[1], g), lambda p, side=side: side), outward(split_edges(np.concatenate(q), band_), lambda p, at=at: p - at - [0, 0.18, 0])]
    out_of("p83_bench", merge(*pieces))


def spout():
    """A stone with a bronze spout, and its basin."""
    def place(p):
        slab = box(p, (-0.36, -0.1, -0.16), (0.36, 1.52 , 0.10), 0.03)
        slab = join(slab, np.maximum(np.hypot(p[:, 0], p[:, 1] - 1.50) - 0.36, np.abs(p[:, 2] + 0.03) - 0.13), k=0.02)
        slab = np.maximum(slab, -np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1] - 1.42) - 0.27) - 0.012, 0.085 - p[:, 2])) # A ring round the spout's flower.
        petals = np.hypot(p[:, 0], p[:, 1] - 1.42) - 0.15 - 0.05 * np.cos(np.arctan2(p[:, 1] - 1.42, p[:, 0]) * 8)
        slab = np.minimum(slab, np.maximum(petals, np.abs(p[:, 2] - 0.08) - 0.045 + 0.10 * np.hypot(p[:, 0], p[:, 1] - 1.42)))
        r = np.hypot(p[:, 0], (p[:, 2] - 0.52) * 1.12)
        bowl = np.maximum(r - 0.46 + 0.35 * np.clip(0.52 - p[:, 1], 0, 1) ** 2 * 2.0, np.maximum(p[:, 1] - 0.56, -0.1 - p[:, 1]))
        bowl = np.maximum(bowl, -(np.sqrt((r / 0.39) ** 2 + ((p[:, 1] - 0.58) / 0.26) ** 2) - 1) * 0.26)
        return np.minimum(slab, bowl) + noise(p, 0.4, 5, 3) * 0.008
    carve("p83_spout", place, ((-0.6, -0.1, -0.3), (0.6, 2.0, 1.15)), cell=0.018, keys=[Key((0.3, 1, 0.4), 5, sun=True)], faces=16000, solid=400, chunk=1000)
    out_of("p83_spout_pipe", merge(bar([(0, 1.42, 0.08), (0, 1.43, 0.22), (0, 1.41, 0.34), (0, 1.34, 0.40)], [0.05, 0.034, 0.030, 0.036])))


def shell():
    """A whelk as long as an arm, on a stand, and behind it a fan of stone that lines the hollow."""
    turns, sides = 5.2, 40
    t = np.linspace(0, 1, 210)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    grow = np.exp(3.4 * (t - 1))
    around = t * turns * 2 * np.pi
    ridge = 1 + 0.07 * np.cos(around * 7)[:, None] * np.exp(-((a - 1.1) / 0.5) ** 2)[None] * 2.0 + 0.012 * np.sin(a * 13)[None]
    tube_ = 0.165 * grow[:, None] * ridge * (1 + 0.55 * np.clip((t[:, None] - 0.93) / 0.07, 0, 1) ** 2 * np.clip(np.cos(a - 0.4), 0, 1)[None])
    at = 0.150 * grow
    down = 0.52 * (1 - grow)
    x = np.cos(around)[:, None] * (at[:, None] + tube_ * np.cos(a)[None])
    z = np.sin(around)[:, None] * (at[:, None] + tube_ * np.cos(a)[None])
    y = down[:, None] + tube_ * np.sin(a)[None] * 1.25
    v = np.stack([x, y, z], -1)
    mesh = grid(v, 1.0)
    axis = np.stack([np.cos(around) * at, down, np.sin(around) * at], 1)
    tree = cKDTree(axis)
    mesh = outward(mesh, lambda p: p - axis[tree.query(p)[1]])
    inner = grid(np.stack([np.cos(around)[:, None] * (at[:, None] + tube_ * 0.93 * np.cos(a)[None]), down[:, None] + tube_ * 0.93 * np.sin(a)[None] * 1.25, np.sin(around)[:, None] * (at[:, None] + tube_ * 0.93 * np.cos(a)[None])], -1)[-34:], 1.0)
    inner = outward(inner, lambda p: axis[tree.query(p)[1]] - p)
    whole = merge(mesh, inner)
    lay = trimesh.transformations.rotation_matrix(np.radians(-68), [0, 0, 1])[:3, :3] @ trimesh.transformations.rotation_matrix(np.radians(200), [0, 1, 0])[:3, :3]
    points, normals = whole[0] @ lay.T, whole[1] @ lay.T
    points = points - [(points[:, 0].min() + points[:, 0].max()) / 2, points[:, 1].min(), (points[:, 2].min() + points[:, 2].max()) / 2]
    out_of("p83_shell", (points * 1.25, normals, whole[2]))
    out_of("p83_shell_stand", outward(spun([[0, 0], [0.24, 0], [0.24, 0.07], [0.19, 0.11], [0.12, 0.17], [0.10, 0.26], [0.115, 0.62], [0.16, 0.72], [0.24, 0.80], [0.27, 0.83], [0.27, 0.88], [0.20, 0.885], [0.0, 0.85]], 48, 16, 0.010, (0.2, 0.68)), lambda p: p * [1, 0, 1] + [0, 1e-3, 0]))
    # The fan: ribs that spread from the foot of the hollow over its roof.
    u, w = np.linspace(-1, 1, 111), np.linspace(0.04, 1, 34)
    angle = u[None] * np.radians(88)
    rib = np.abs(np.cos(u * np.pi * 6.5))[None] ** 0.7
    r = w[:, None] * (1.55 + 0.09 * rib)
    deep = -1.02 * np.sin(np.clip(w[:, None], 0, 1) * np.pi / 2 * 1.0) ** 0.8 * np.cos(angle * 0.92) ** 0.35 * 0 - 0.95 * np.sqrt(np.clip(1 - (w[:, None] * 0.97) ** 2, 0, 1))
    v = np.stack([np.sin(angle) * r * 0.92, 0.10 + np.cos(angle) * r * 1.42, deep + rib * 0.055 * w[:, None]], -1)
    out_of("p83_fan", outward(grid(v, 1.2), lambda p: np.array([0.0, 0.8, 1.0]) - p * [1, 1, 0.3]))


def post():
    """A herm without a head: a square pillar, smaller at the foot, with a peg of bronze."""
    line = [[0.17, 0], [0.17, 0.10], [0.115, 0.13], [0.15, 1.36], [0.19, 1.40], [0.19, 1.47], [0.15, 1.50], [0.0, 1.55]]
    a = np.array([45, 135, 225, 315, 405]) * np.pi / 180
    rows = []
    for r, y in line:
        rows.append([[np.cos(b) * r * 1.414, y, np.sin(b) * r * 1.414] for b in a])
    out_of("p83_post", outward(grid(np.array(rows)), lambda p: p * [1, 0, 1] + [0, 1e-3, 0]))
    out_of("p83_peg", bar([(0, 1.22, 0.10), (0, 1.22, 0.17), (0, 1.235, 0.235), (0, 1.265, 0.25)], [0.013, 0.013, 0.013, 0.017], 10))


def wreath():
    """Two boughs of laurel tied below and open above. It lies in the plane of X and Y, about its middle."""
    own = np.random.default_rng(5)
    pieces, berries = [], []
    for side in (-1, 1):
        a = np.linspace(-np.pi / 2, np.pi * 0.44, 20)
        path = np.stack([side * np.cos(a) * 0.155, np.sin(a) * 0.165, 0.012 * np.sin(a * 5)], 1)
        pieces.append(bar(path[::3], [0.006, 0.0045, 0.002], 6))
        for i in range(1, 20):
            way = path[i] - path[i - 1]
            for k in range(3):
                turn = (k * 2.1 + i * 1.3)
                out = path[i] / np.linalg.norm(path[i]) * np.cos(turn) + np.array([0, 0, 1.0]) * np.sin(turn)
                aim = way / np.linalg.norm(way) + out * own.uniform(0.45, 0.8)
                pieces.append(leaf(path[i], aim, out, own.uniform(0.05, 0.075), own.uniform(0.010, 0.014), own.uniform(-0.15, 0.25)))
            if i % 4 == 0:
                ball = trimesh.creation.icosphere(1, 0.0075)
                berries.append((ball.vertices + path[i] * 1.06 + [0, 0, 0.014], ball.vertex_normals, ball.faces))
    out_of("p83_wreath", merge(*pieces))
    out_of("p83_berries", merge(*berries))


if __name__ == "__main__":
    for name in sys.argv[1:] or ["starting_stone", "dial", "bench", "spout", "shell", "post", "wreath"]:
        globals()[name]()
