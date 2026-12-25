#!/usr/bin/env python3
"""95, the Empyrean: the empty seat of the rose, and the lapis leaf that the elevator stands in.

Everything else there is light and is made by shaders in game/props/finale/paradiso/d95_*.
Their gold is wire laid on the stone, in models of its own, p95_leaf_gold and p95_seat_gold. Gold painted
on the points of the stone would end along its triangles, in rags.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

HEART = (0, 34, 50) # The same as in d95.gdshaderinc.
SEAT = 7.0 # How far south of the elevator the seat stands.


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


SHELLS = [(-0.02, 0.60, 0.74, 2.05, 0.05, 1.95, 7, 0.038), (-0.10, 0.70, 0.50, 2.55, 0.09, 1.45, 5, 0.045)] # The two petals of the seat.


def top_of(a, low, high):
    return low + (high - low) * smooth(1.25, 0.12, np.abs(a)) ** 1.15 - 0.07 * np.exp(-(a / 0.09) ** 2)


def shell(p, middle, wide, low, high, grow, reach, flutes, thick):
    """A petal that stands round an axis, open in front. Its top falls from `high` behind to `low` at the arms."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2] - middle
    a, r = np.arctan2(x, -z), np.hypot(x, z)
    top = top_of(a, low, high)
    slope = (top_of(a + 0.01, low, high) - top_of(a - 0.01, low, high)) / 0.02 / np.maximum(r, 0.3)
    near_top = np.clip(1 - (top - y) / 0.34, 0, 1)
    out = wide + grow * y + 0.17 * near_top ** 2
    ribs = 0.020 * np.abs(np.sin(a * flutes)) * smooth(0.1, 0.5, top - y)
    wall = np.abs(r - out + ribs) - thick * (0.75 + 0.5 * near_top)
    edge = np.maximum((y - top) / np.sqrt(1 + slope ** 2), (np.abs(a) - reach) * r) # A true distance, or its steep sides come out as steps.
    k = 0.04
    return np.maximum(wall, edge) + k * 0.25 * np.exp(-np.abs(wall - edge) / k), top


def seat(p):
    x, y, z = p.T
    a, r = np.arctan2(x, -z), np.hypot(x, z)
    foot = np.maximum(r - 1.12 - 0.09 * np.cos(a * 9), np.abs(y - 0.05) - 0.07)
    foot = join(foot, np.maximum(r - 0.95 - 0.07 * np.cos(a * 9 + np.pi), np.abs(y - 0.15) - 0.06), k=0.03)
    base = np.maximum(r - 0.60 - 0.05 * np.cos(a * 18) * (y < 0.36) - 0.06 * smooth(0.3, 0.42, y), np.abs(y - 0.24) - 0.21)
    inner, outer = (shell(p, *it)[0] for it in SHELLS)
    return join(foot, base, inner, outer, k=0.035) * 0.8


LEAVES = [(0.0, 5.9, 2.5), (-2.3, 4.9, 1.95), (2.3, 4.9, 1.95), (-4.3, 3.7, 1.6), (4.3, 3.7, 1.6)]


def front(x):
    """Flat round the doors, then bending forward to the shore."""
    return 1.34 + 0.055 * np.maximum(np.abs(x) - 1.35, 0) ** 2


def back_of(i):
    """How far a leaf stands behind the front one."""
    return 0.0 if i == 0 else 0.10 + 0.12 * (i > 2)


def half_at(i, y):
    _, high, wide = LEAVES[i]
    t = np.clip(y / high, 0, 1.2)
    return wide * np.sqrt(np.clip(1 - t ** 2.6, 0, 1)) * (0.86 + 0.14 * np.sin(np.pi * np.clip(t, 0, 1)))


def inside_of(i, x, y):
    slope = (half_at(i, y + 0.01) - half_at(i, y - 0.01)) / 0.02
    return np.maximum((np.abs(x - LEAVES[i][0]) - half_at(i, y)) / np.sqrt(1.1 + slope ** 2), y - LEAVES[i][1])


def covered(i, x, y):
    """How far a place on a leaf lies under one that stands before it. Above 0 it is covered."""
    return np.max([np.full(len(x), -9.0)] + [-inside_of(j, x, y) for j in range(len(LEAVES)) if back_of(j) < back_of(i)], axis=0)


def face(i, x, y):
    """The leaf's surface, as a depth before `front()`."""
    off, inside = np.abs(x - LEAVES[i][0]), inside_of(i, x, y)
    rib = 0.10 * np.exp(-(off / 0.07) ** 2) * (y > 0.1) + 0.018 * np.abs(np.sin((off * 5 + y * 1.3)))
    lip = 0.14 * smooth(-0.35, 0.0, inside)
    calm = smooth(3.15, 3.5, np.hypot(x, np.maximum(y - 1.15, 0))) # Behind the arches it lies flat.
    return (rib + lip) * calm * smooth(0.10, -0.02, covered(i, x, y)) - back_of(i) # Or they would come through the leaf before it.


def leaf(p):
    x, y, z = p.T
    depth = z - front(x)
    whole = np.full(len(p), 1e3)
    for i, (at, high, wide) in enumerate(LEAVES):
        thick = np.maximum(depth - face(i, x, y), -(z + 1.75) + 0.02 * at * at)
        whole = np.minimum(whole, np.maximum(inside_of(i, x, y), thick))
    flat = box(p, (-1.32, -1, 1.33), (1.32, 2.86, 2.4))
    shaft = box(p, (-1.23, -1, -1.4), (1.23, 2.9, 1.17))
    door = box(p, (-0.66, -1, 1.0), (0.66, 2.26, 2.4))
    return -np.minimum(np.minimum(np.minimum(-whole, flat), shaft), door) * 0.8


def bare(p, n):
    """No gold on the stone itself."""
    return np.zeros(len(p))


class Wire:
    """Gold laid on something carved. `place` is that thing, which shades it."""

    def __init__(self, place, key):
        self.place, self.key, self.v, self.n, self.f, self.count = place, key, [], [], [], 0

    def lay(self, path, r, sides=10, twist=0.0, closed=False):
        """A wire along points an even way apart. `r` is its radius, or one for each point, and `twist` turns it into a rope with so many turns in a meter."""
        path = np.asarray(path, float)
        r = np.broadcast_to(np.asarray(r, float), len(path))
        along = np.roll(path, -1, 0) - np.roll(path, 1, 0) if closed else np.gradient(path, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True)
        across = np.cross(along, (0.0, 1e-3, 1.0) if abs(along[:, 2]).max() < 0.9 else (0.0, 1.0, 0.0))
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        out = np.cross(across, along)
        went = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        a = np.arange(sides) / sides * np.pi * 2
        turn = 3 * a[None] - went[:, None] * twist * np.pi * 2
        deep = 0.20 * (twist > 0)
        size = r[:, None] * (1 + deep * np.cos(turn))
        ray = np.cos(a)[None, :, None] * across[:, None] + np.sin(a)[None, :, None] * out[:, None]
        side = -np.sin(a)[None, :, None] * across[:, None] + np.cos(a)[None, :, None] * out[:, None]
        n = ray + side * (3 * deep * np.sin(turn))[..., None]
        rows, i = len(path), np.arange(sides)
        q = np.arange(rows if closed else rows - 1)[:, None]
        a0, a1, b0, b1 = q * sides + i, q * sides + (i + 1) % sides, (q + 1) % rows * sides + i, (q + 1) % rows * sides + (i + 1) % sides
        f = np.stack([a0, b1, b0, a0, a1, b1], -1).reshape(-1, 3)
        v = (path[:, None] + ray * size[..., None]).reshape(-1, 3)
        n = n.reshape(-1, 3) / np.linalg.norm(n.reshape(-1, 3), axis=1, keepdims=True)
        c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (c * n[f[:, 0]]).sum() < 0:
            f = f[:, ::-1] # So that it is seen from outside.
        self._add(v, n, f)

    def bead(self, at, r):
        import trimesh
        ball = trimesh.creation.icosphere(2)
        self._add(np.array(ball.vertices) * r + at, np.array(ball.vertices), np.array(ball.faces))

    def _add(self, v, n, f):
        self.v.append(v)
        self.n.append(n)
        self.f.append(f + self.count)
        self.count += len(v)

    def write(self, name):
        from rock import _march
        v, n, f = np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.f)
        open_ = np.ones(len(v))
        for reach, amount in ((0.25, 0.22), (0.7, 0.26), (1.8, 0.28), (4.5, 0.24)):
            open_ -= amount * np.clip(1 - self.place(v + n * reach) / reach, 0, 1)
        way = np.array(self.key.at, float) - v
        far = np.linalg.norm(way, axis=1)
        way /= far[:, None]
        color = np.zeros((len(v), 4))
        color[:, 0], color[:, 3] = np.clip(open_, 0.02, 1), 1
        toward = (n * way).sum(1) > -0.25
        color[toward, 1] = _march(self.place, v[toward] + n[toward] * 0.03, way[toward], far[toward] - 0.3, self.key.size)
        size = write(name, [("gold", v, n, color, f)])
        print(f"{name}: {len(f)} triangles, {size // 1024} KB")


def even(path, step):
    """The same way with its points `step` apart."""
    path = np.asarray(path, float)
    went = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    to = np.linspace(0, went[-1], max(int(went[-1] / step), 2) + 1)
    return np.column_stack([np.interp(to, went, path[:, i]) for i in range(path.shape[1])])


def on_leaves(x, y):
    """The depth of the foremost leaf at a place, or far back where there is none."""
    return np.max([np.where(inside_of(i, x, y) < 0, face(i, x, y), -9.0) for i in range(len(LEAVES))], axis=0)


def leaf_gold(key):
    from scipy.ndimage import gaussian_filter1d, maximum_filter1d
    wire = Wire(leaf, key)
    # Nine arches over the doors, one for each of the rings. The first, the middle and the last are ropes.
    for k in range(9):
        r, rope = 1.72 + 0.17 * k, k % 4 == 0
        a = np.linspace(-np.pi / 2, np.pi / 2, 200)
        way = np.concatenate([[(-r, -0.05)], np.column_stack([np.sin(a) * r, 1.15 + np.cos(a) * r]), [(r, -0.05)]])
        way = even(way, 0.022 if rope else 0.045)
        x, y = way.T
        # It lies on the leaves, and goes from one to the other in a soft bow.
        step = np.linalg.norm(way[1] - way[0])
        deep = gaussian_filter1d(maximum_filter1d(on_leaves(x, y), int(0.30 / step) | 1), 0.16 / step, mode="nearest")
        wire.lay(np.column_stack([x, y, front(x) + deep + 0.008]), 0.040 if rope else 0.027, 12 if rope else 10, 4.5 if rope else 0.0)
    # The edges of the leaves, and the rib of each.
    for i, (at, high, wide) in enumerate(LEAVES):
        rise = high * np.sin(np.linspace(-0.01, np.pi / 2, 400))
        line = np.column_stack([half_at(i, rise), rise])
        way = np.gradient(line, axis=0)
        line -= 0.022 * np.column_stack([way[:, 1], -way[:, 0]]) / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        for side in (-1, 1):
            path = even(np.column_stack([at + side * np.maximum(line[:, 0], 0.0), line[:, 1]]), 0.04)
            for x, y in runs(i, path):
                wire.lay(np.column_stack([x, y, front(x) + face(i, x, y)]), 0.034, 10)
        path = even([(at, 0.0), (at, high - 0.05)], 0.05)
        for x, y in runs(i, path):
            share = np.linspace(1, 0, len(y))
            wire.lay(np.column_stack([x, y, front(x) + face(i, x, y) - 0.004]), 0.012 + 0.018 * share, 8)
            if y[0] > 0.1:
                wire.bead((x[0], y[0], front(x[:1])[0] + face(i, x[:1], y[:1])[0]), 0.055)
        wire.bead((at, high, front(at) + 0.13 - back_of(i)), 0.06)
    wire.write("p95_leaf_gold")


def runs(i, path):
    """The parts of a path on a leaf that nothing covers, and that don't cross the arches."""
    x, y = path.T
    free = np.concatenate([[False], (covered(i, x, y) < 0.02) & (np.hypot(x, np.maximum(y - 1.15, 0)) > (3.18 if i == 0 and abs(x[-1]) < 0.01 and abs(x[0]) < 0.01 else 3.08)), [False]])
    starts, ends = np.nonzero(free[1:] & ~free[:-1])[0], np.nonzero(~free[1:] & free[:-1])[0]
    return [(x[a:b], y[a:b]) for a, b in zip(starts, ends) if b - a > 2]


def seat_gold(key):
    wire = Wire(seat, key)
    a = np.linspace(0, np.pi * 2, 361)[:-1]
    for r, y, thick in ((1.12 + 0.09 * np.cos(a * 9), 0.105, 0.015), (0.95 + 0.07 * np.cos(a * 9 + np.pi), 0.200, 0.013)):
        wire.lay(np.column_stack([np.sin(a) * r, np.full(len(a), y), -np.cos(a) * r]), thick, 8, closed=True)
    # Along the lips of both petals, and down the front edges of the arms.
    for middle, wide, low, high, grow, reach, _, thick in SHELLS:
        a = np.concatenate([np.full(30, -reach), np.linspace(-reach, reach, 900), np.full(30, reach)])
        y = np.concatenate([np.linspace(0.42, low, 30, endpoint=False), top_of(np.linspace(-reach, reach, 900), low, high), np.linspace(low, 0.42, 31)[1:]])
        r = wide + grow * y + 0.17 * np.clip(1 - (top_of(a, low, high) - y) / 0.34, 0, 1) ** 2
        path = even(np.column_stack([np.sin(a) * r, y, middle - np.cos(a) * r]), 0.02)
        wire.lay(path, thick * 0.85, 10)
        for end in (path[0], path[-1]):
            wire.bead(end, thick * 1.5)
    wire.write("p95_seat_gold")


if __name__ == "__main__":
    which = sys.argv[1:] or ["seat", "leaf", "gold"]
    if "seat" in which: # Its own middle is 0.
        carve("p95_seat", seat, ((-1.35, -0.06, -1.35), (1.35, 2.75, 1.35)), cell=0.022, keys=[Key((0, 34, 43), 200, 0.3)], faces=42000, solid=1500, chunk=1000, paint=bare)
    if "leaf" in which:
        carve("p95_leaf", leaf, ((-6.1, -0.1, -2.0), (6.1, 6.2, 3.6)), cell=0.04, keys=[Key(HEART, 200, 0.3)], faces=70000, solid=3000, chunk=1000, paint=bare)
    if "gold" in which:
        leaf_gold(Key(HEART, 200, 0.3))
        seat_gold(Key((0, 34, 43), 200, 0.3))
