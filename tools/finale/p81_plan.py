"""The plan of 81: the line of the cliff, the place where the terrace broke, its slabs and the safe way over them.

tools/finale/land/p81.py carves it, and tools/floors/purgatorio_81.py puts things on it. East is +x, and going on is -z.
"""
import heapq

import numpy as np
from scipy.spatial import Voronoi, cKDTree

GATE_BACK, GATE_ON = (-4.9, 40.0), (-3.4, -48.5)
BREAK = (3.6, -29.6) # From where to where the terrace is broken, along z.
STEP = 2.45 # About how wide a slab is.
SUN, FILL = (0.66, 0.42, -0.62), (0.55, 0.75, 0.75)
# Where the safe way turns. Between these it goes from slab to neighboring slab.
TURNS = [(2.8, 3.4), (5.2, 0.4), (10.2, -3.6), (5.2, -7.6), (-2.4, -7.0), (-6.6, -12.0), (-1.6, -16.4), (5.8, -14.4), (8.8, -18.6), (5.4, -22.6), (-1.8, -21.2), (-5.4, -26.0), (-0.4, -29.4)]


def cliff(z):
    """The foot of the wall on the left. The mountain bulges toward the sea, and is cut back at the break."""
    z = np.asarray(z, float)
    bite = 9.5 * np.clip(np.minimum((BREAK[0] - z) / 5.5, (z - BREAK[1]) / 5.5), 0, 1) ** 0.8
    return -((z + 5) / 15.0) ** 2 + 0.7 * np.sin(z * 0.23 + 1) - bite


def rim(z):
    """The edge of the terrace on the right. Where it broke, it reached farther out."""
    z = np.asarray(z, float)
    bulge = 4.6 * np.exp(-((z + 12) / 13.0) ** 2)
    return -((z + 5) / 17.0) ** 2 + 8.6 + bulge + 0.8 * np.sin(z * 0.41) + 0.45 * np.sin(z * 1.07 + 2)


def wander(xz):
    """Bends the straight cracks between the slabs."""
    x, z = xz.T
    return np.column_stack([x + 0.16 * np.sin(z * 2.1 + 1.3 * np.sin(x * 0.9)) + 0.07 * np.sin(z * 5.3 + x * 2.2), z + 0.16 * np.sin(x * 1.9 + 1.7 * np.sin(z * 0.8)) + 0.07 * np.sin(x * 4.7 - z * 1.6)])


class Slabs:
    def __init__(self):
        own = np.random.default_rng(1314)
        seeds, row = [], 0
        z = BREAK[0] + 9
        while z > BREAK[1] - 9:
            for x in np.arange(-14, 20, STEP):
                seeds.append((x + (row % 2) * STEP / 2 + own.uniform(-0.9, 0.9), z + own.uniform(-0.8, 0.8)))
            row += 1
            z -= STEP * 0.87
        self.seeds = np.array(seeds)
        self.tree = cKDTree(self.seeds)
        x, z = self.seeds.T
        inside = (z < BREAK[0]) & (z > BREAK[1]) & (x > cliff(z) + 0.9) & (x < rim(z) - 0.2)
        self.diagram = Voronoi(self.seeds)
        self.near = {}
        for (a, b), ridge in zip(self.diagram.ridge_points, self.diagram.ridge_vertices):
            if -1 not in ridge:
                p, q = self.diagram.vertices[ridge]
                if np.hypot(*(p - q)) > 0.75: # Enough to step over.
                    self.near.setdefault(a, {})[b] = (p + q) / 2
                    self.near.setdefault(b, {})[a] = (p + q) / 2
        self.land = ~inside
        self.path = self._walk(inside)
        # Some have fallen already, more of them far out. Never one of the safe ones.
        safe = np.zeros(len(seeds), bool)
        safe[self.path] = True
        out = np.clip((x - 2) / 12, 0, 1)
        gone = own.random(len(seeds)) < 0.36 + 0.2 * out
        # A wrong slab must lie beside the way in most places, or the holes give it away.
        self.present = inside & (safe | ~gone)
        self.safe = safe & inside
        self.land_tree, self.void_tree = cKDTree(self.seeds[self.land]), cKDTree(self.seeds[~self.land])
        self.line = self._line()

    def _walk(self, inside):
        """The shortest way from slab to slab that touches every turn and itself only if it must."""
        first = [int(self.tree.query(t)[1]) for t in TURNS]
        path, used = [first[0]], {first[0]}
        for goal in first[1:]:
            best, queue, came = {path[-1]: 0.0}, [(0.0, path[-1])], {}
            while queue:
                far, at = heapq.heappop(queue)
                if at == goal:
                    break
                for other in self.near.get(at, {}):
                    if (not inside[other] and other not in (first[0], first[-1])):
                        continue
                    crowd = sum(n in used for n in self.near[other]) * 0.8 + 40 * (other in used and other != goal)
                    d = far + np.hypot(*(self.seeds[at] - self.seeds[other])) + crowd
                    if d < best.get(other, 1e9):
                        best[other], came[other] = d, at
                        heapq.heappush(queue, (d, other))
            leg = [goal]
            while leg[-1] != path[-1]:
                leg.append(came[leg[-1]])
            path += leg[-2::-1]
            used |= set(path)
        return path

    def _line(self):
        """The thread: from the first gate past the people, over the slabs and on to the gate."""
        points = [(GATE_BACK[0], GATE_BACK[1] - 2.2), (-3.4, 34), (-0.4, 28), (3.0, 21), (4.2, 15), (4.0, 10), (3.2, 6.5)]
        for a, b in zip(self.path[:-1], self.path[1:]):
            points += [tuple(self.seeds[a]), tuple(self.near[a][b])]
        points += [tuple(self.seeds[self.path[-1]]), (0.0, -33.5), (-1.0, -38), (GATE_ON[0], -43.5)]
        p = np.array(points)
        for _ in range(3): # Rounded off, but still over the middle of every slab.
            q = np.empty((len(p) * 2 - 2, 2))
            q[0::2], q[1::2] = p[:-1] * 0.75 + p[1:] * 0.25, p[:-1] * 0.25 + p[1:] * 0.75
            p = np.vstack([p[:1], q, p[-1:]])
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        at = np.linspace(0, far[-1], int(far[-1] / 0.3) + 1)
        q = np.column_stack([np.interp(at, far, p[:, 0]), np.interp(at, far, p[:, 1])])
        for _ in range(7):
            q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
        return q

    def cell(self, i):
        """The corners of a slab, in order round it."""
        region = self.diagram.regions[self.diagram.point_region[i]]
        p = self.diagram.vertices[region]
        way = np.arctan2(*(p - p.mean(0)).T[::-1])
        return p[np.argsort(way)]

    def edge(self, i, share=0.93, step=0.16):
        """The outline of a slab as it is carved, with the bends of its cracks, a little within them."""
        cell = self.seeds[i] + (self.cell(i) - self.seeds[i]) * share
        points = []
        for a, b in zip(cell, np.roll(cell, -1, axis=0)):
            n = max(1, int(np.hypot(*(b - a)) / step))
            points += [a + (b - a) * k / n for k in range(n)]
        goal = np.array(points)
        at = goal.copy()
        for _ in range(12):
            at = goal - (wander(at) - at)
        return at

    def shore(self):
        """The cells of whole ground that border the break."""
        return [self.cell(i) for i in np.flatnonzero(self.land) if any(not self.land[j] for j in self.near.get(i, {})) and -1 not in self.diagram.regions[self.diagram.point_region[i]]]

    def inside(self, i, xz):
        """How far points are outside slab i, up to the middle of its cracks. Negative inside."""
        xz = wander(xz)
        d = np.full(len(xz), -9.0)
        for j in range(len(self.seeds)):
            way = self.seeds[j] - self.seeds[i]
            far = np.hypot(*way)
            if 0 < far < STEP * 2.6:
                d = np.maximum(d, (xz - self.seeds[i]) @ way / far - far / 2)
        return d

    def into_land(self, xz):
        """How far points are from the break, positive on whole ground."""
        xz = wander(xz)
        near, a = self.land_tree.query(xz)
        void, b = self.void_tree.query(xz)
        between = np.hypot(*(self.seeds[self.land][a] - self.seeds[~self.land][b]).T)
        return (void ** 2 - near ** 2) / (2 * np.maximum(between, 0.5))


if __name__ == "__main__":
    from PIL import Image, ImageDraw
    slabs = Slabs()
    print(len(slabs.path), "safe,", int(slabs.present.sum()), "slabs,", round(len(slabs.line) * 0.3), "m of line")
    size = 22
    picture = Image.new("RGB", (40 * size, 56 * size), "#223")
    draw = ImageDraw.Draw(picture)
    at = lambda p: [((x + 18) * size, (z + 44) * size) for x, z in p]
    for i in range(len(slabs.seeds)):
        if -1 not in slabs.diagram.regions[slabs.diagram.point_region[i]]:
            draw.polygon(at(slabs.cell(i)), fill="#555" if slabs.land[i] else "#c96" if slabs.safe[i] else "#99a" if slabs.present[i] else "#114", outline="black")
    draw.line(at(slabs.line), fill="yellow", width=4)
    z = np.linspace(-43, 11, 90)
    draw.line(at(np.column_stack([cliff(z), z])), fill="red", width=3)
    draw.line(at(np.column_stack([rim(z), z])), fill="lime", width=3)
    picture.save("/tmp/plan81.png")
