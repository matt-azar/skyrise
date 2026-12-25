"""Models soft forms the way clay is built up, for the beasts on the cathedral's roof.

  c = Clay()
  c.ball((0, .2, 0), (.1, .12, .1)); c.limb([(0, .1, 0), (0, .3, .2)], [.05, .03]); c.cut_ball(...)
  c.into(mesh, "cathedral_carved", cell=0.012)

Every lump melts into what is there by `soft` meters. Meters, +Y up, the beast looks toward +Z.
"""
import numpy as np


class Clay:
    def __init__(self):
        self.steps = []

    def _add(self, way, field, soft):
        self.steps.append((way, field, soft))
        return self

    @staticmethod
    def _ball(at, size, basis=None):
        at, size = np.asarray(at, float), np.broadcast_to(np.asarray(size, float), (3,))

        def field(p):
            q = p - at
            q = q if basis is None else q @ basis
            k = np.linalg.norm(q / size, axis=-1)
            return k * (k - 1) / (np.linalg.norm(q / size ** 2, axis=-1) + 1e-9)
        return field

    @staticmethod
    def _limb(path, sizes, flat=None):
        path, sizes = np.asarray(path, float), np.broadcast_to(np.asarray(sizes, float), (len(path),))

        def field(p):
            best = np.full(p.shape[:-1], 9.0)
            q = p if flat is None else p / np.asarray(flat)
            for a, b, r, s in zip(path, path[1:], sizes, sizes[1:]):
                a, b = (a, b) if flat is None else (a / np.asarray(flat), b / np.asarray(flat))
                d = b - a
                t = np.clip((q - a) @ d / (d @ d + 1e-12), 0, 1)
                best = np.minimum(best, np.linalg.norm(q - a - t[..., None] * d, axis=-1) - (r + (s - r) * t))
            return best if flat is None else best * min(flat)
        return field

    def ball(self, at, size, soft=0.03, basis=None): return self._add("add", self._ball(at, size, basis), soft)
    def cut_ball(self, at, size, soft=0.01, basis=None): return self._add("cut", self._ball(at, size, basis), soft)
    def limb(self, path, sizes, soft=0.03, flat=None): return self._add("add", self._limb(path, sizes, flat), soft)
    def cut_limb(self, path, sizes, soft=0.006): return self._add("cut", self._limb(path, sizes), soft)
    def flat(self, y=0.0): return self._add("cut", lambda p: p[..., 1] - y, 0.0) # Nothing below here.
    def rough(self, field): return self._add("push", field, 0.0)

    def both(self, way, at, *more, **k):
        """The same on both sides: `at` is a point, or a path for limbs."""
        for s in (1, -1):
            getattr(self, way)((np.asarray(at, float) * [s, 1, 1]).tolist(), *more, **k)
        return self

    def __call__(self, p):
        d = np.full(p.shape[:-1], 9.0)
        for way, field, soft in self.steps:
            f = field(p)
            if way == "push":
                d = d + f
                continue
            if way == "cut":
                f, d = -f, d
            sign = 1 if way == "add" else -1
            a, b = d * sign, (f if way == "add" else -(-f) * -1)
            if way == "add":
                h = np.clip(0.5 + 0.5 * (a - b) / soft, 0, 1) if soft else (a > b).astype(float)
                d = a * (1 - h) + b * h - soft * h * (1 - h)
            else: # Smooth maximum of what is there and what is outside the cutter.
                h = np.clip(0.5 + 0.5 * (f - d) / soft, 0, 1) if soft else (f > d).astype(float)
                d = d * (1 - h) + f * h + soft * h * (1 - h)
        return d

    def surface(self, low, high, cell):
        """Points, normals and triangles, by surface nets: one point in every cell the surface passes through."""
        low = np.asarray(low, float) - cell * 1.5
        n = np.ceil((np.asarray(high, float) + cell * 1.5 - low) / cell).astype(int) + 1
        axes = [low[i] + cell * np.arange(n[i]) for i in range(3)]
        f = self(np.stack(np.meshgrid(*axes, indexing="ij"), -1))
        total, count = np.zeros((*(n - 1), 3)), np.zeros(n - 1)
        corners = [np.array([(i >> 2) & 1, (i >> 1) & 1, i & 1]) for i in range(8)]
        part = lambda c: f[c[0]:n[0] - 1 + c[0], c[1]:n[1] - 1 + c[1], c[2]:n[2] - 1 + c[2]]
        for a in corners:
            for k in range(3):
                if a[k]:
                    continue
                b = a.copy()
                b[k] = 1
                u, v = part(a), part(b)
                hit = (u < 0) != (v < 0)
                t = np.where(hit, u / np.where(hit, u - v, 1), 0)
                spot = np.broadcast_to(a.astype(float), (*u.shape, 3)).copy()
                spot[..., k] = t
                total += spot * hit[..., None]
                count += hit
        used = count > 0
        index = np.full(used.shape, -1)
        index[used] = np.arange(used.sum())
        cells = np.argwhere(used)
        points = low + (cells + total[used] / count[used][:, None]) * cell
        triangles = []
        for k in range(3):
            i, j = (k + 1) % 3, (k + 2) % 3
            u, v = np.moveaxis(f, k, 0)[:-1], np.moveaxis(f, k, 0)[1:]
            hit = np.moveaxis((u < 0) != (v < 0), 0, k)
            inside = np.moveaxis(u < 0, 0, k)
            at = np.argwhere(hit)
            at = at[(at[:, i] > 0) & (at[:, j] > 0) & (at[:, i] < n[i] - 1) & (at[:, j] < n[j] - 1)]
            q = []
            for di, dj in ((1, 1), (0, 1), (0, 0), (1, 0)):
                c = at.copy()
                c[:, i] -= di
                c[:, j] -= dj
                q.append(index[tuple(c.T)])
            q = np.stack(q, 1)
            out = inside[tuple(at.T)]
            q[~out] = q[~out][:, ::-1]
            triangles += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
        e = cell * 0.5
        normals = np.stack([self(points + np.eye(3)[k] * e) - self(points - np.eye(3)[k] * e) for k in range(3)], -1)
        return points, normals, np.vstack(triangles)

    def into(self, mesh, material, low, high, cell=0.012, at=(0, 0, 0), basis=None):
        points, normals, triangles = self.surface(low, high, cell)
        basis = np.eye(3) if basis is None else np.asarray(basis)
        mesh.add(material, points @ basis.T + np.asarray(at, float), triangles, normals @ basis.T)
        return mesh
