"""Lucifer, in the parts that b18_titans.py makes: head, body, wing, legs and shaft."""
import sys

import numpy as np
import trimesh
from scipy.interpolate import CubicSpline
from scipy.ndimage import label, map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from __main__ import BREAST, LARGE, LUCIFER, Flesh, Head, V, _hairy, _unit, locks, posed, scowl
from body import Body
from b18_places import CAVE_A, CAVE_B, DEEP, LEGS_AT, MOUTH_AT, MOUTH_YAW
from rock import noise, write

BODY = {"muscle": 2.2, "weight": 0.1}
POSE = {"bend": (12, 3, 1.5), "head": (15, -6, 4), "mouth": 1.0, "arm_l": ((0.74, -0.40, 0.42), (-0.56, -0.10, 0.80)), "arm_r": ((-0.74, -0.40, 0.42), (0.56, -0.10, 0.80)),
        "hand_l": (-0.10, -0.30, 0.95), "hand_r": (0.10, -0.30, 0.95), "curl_l": 0.40, "curl_r": 0.40}
BASE = V(0, 1.19, 0)
NECK = 13.4 # Above the ice, where the head is put on the body.
HEAD = LARGE * 1.06 # The heads are larger than a man's would be.
SIDE = 37.0 # How far the other two faces are turned.
MOVED = V(0.118, -0.018, -0.046) # And how far they stand from the one in front.
# The shaft: its mouths are at 0 and -DEEP, the hip is halfway. The hide is at +Z of whoever climbs.
LEGS = 26.0
ICE, EYE = 3, 4 # What clay is made of, besides skin, tooth and flesh.


def _hide(p):
    """Down the body, a little toward the middle."""
    return _unit(np.column_stack([-p[:, 0] * 0.012, -np.ones(len(p)), p[:, 2] * 0.01]))


def _carved(mesh, more):
    """Makes every muscle stand out more than it does in life. `more(points)` is by how much."""
    from scipy.sparse import coo_matrix, diags
    mesh = trimesh.Trimesh(*trimesh.remesh.subdivide_loop(mesh.vertices, mesh.faces), process=False)
    e = mesh.edges_unique
    n = len(mesh.vertices)
    near = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
    near = diags(1 / np.maximum(np.asarray(near.sum(1)).ravel(), 1)) @ near
    smooth = mesh.vertices.copy()
    for _ in range(90):
        smooth = near @ smooth
    mesh.vertices = mesh.vertices + (mesh.vertices - smooth) * more(mesh.vertices)[:, None]
    return mesh


class Hide(Flesh):
    """Clay that is worked by strokes on what can be seen of it from one side."""

    def fill(self):
        """Corrects what is inside, by letting air in from above."""
        shell = np.abs(self.d) < 0.9 * self.cell
        parts, _ = label(~shell)
        outside = parts == parts[0, -1, 0]
        far = np.abs(self.d)
        self.d = np.where(shell, self.d, np.where(outside, far, -far)).astype(np.float32)

    def onto(self, points, way=(0, 0, 1), start=14.0, deep=10.0):
        """Where points meet the clay, coming from `way`."""
        way = _unit(V(*way)[None])[0]
        points = np.array(points, float)
        reach = np.arange(start, -deep, -self.cell * 0.7)
        d = self.at((points[:, None] + reach[None, :, None] * way).reshape(-1, 3)).reshape(len(points), -1)
        return points + np.where((d < 0).any(1), reach[np.argmax(d < 0, 1)], -deep)[:, None] * way

    def stroke(self, points, radii, k=0.3, way=(0, 0, 1), up=0.0, cut=False, start=14.0, fine=5, mark=-1, deep=10.0):
        """A ridge or a furrow along points on the surface. `up` lifts it, in shares of its thickness."""
        points = np.array(points, float)
        t = np.linspace(0, len(points) - 1, (len(points) - 1) * fine + 1)
        line = self.onto(CubicSpline(range(len(points)), points)(t) if len(points) > 2 else np.array([points[0] + (points[1] - points[0]) * u for u in t]), way, start, deep)
        r = np.interp(t, np.arange(len(points)), np.broadcast_to(np.array(radii, float), len(points)))
        met = np.abs(self.at(line)) < 2 * self.cell # Where nothing was met, nothing is drawn.
        line, r = line[met], r[met]
        if len(line) < 2:
            return line
        line = line + _unit(V(*way)[None]) * (r * up)[:, None]
        (self.groove if cut else self.bar)(line, r, k, **({} if cut else {"mark": mark}))
        return line


def body(look=False):
    how = Body(**BODY)
    c = Hide((-26, -2.0, -12), (26, 16.0, 32), 0.16)
    base = posed(how, POSE, LARGE, BASE)
    at = lambda j: (how.at[j] - BASE) * LARGE
    for j in ("head", "neck01", "clavicle.L", "upperarm01.L", "lowerarm01.L", "wrist.L", "finger3-1.L", "finger3-3.L", "spine01", "spine03"):
        print(j, at(j).round(1).tolist())
    wrist = at("wrist.L")
    c.skin(_carved(base, lambda v: 0.85 - 0.6 * np.clip((v[:, 2] - wrist[2] + 3) / 5, 0, 1)), fine=2)
    c.fill()
    # Without the man's own head.
    for i in range(0, c.count[0], 40):
        where = (slice(i, min(i + 40, c.count[0])), slice(0, c.count[1]), slice(0, c.count[2]))
        q = (c.points(where) - at("head")) @ how.turned["head"] / LARGE + how.head("head")
        c.d[where] = np.maximum(c.d[where], np.where(np.linalg.norm(q - how.head("head"), axis=-1) < 0.4, (1.548 + 0.25 * np.clip(0.02 - q[..., 2], 0, 0.12) - q[..., 1]) * -LARGE, -9)).astype(np.float32)
    c.true()
    _muscles(c)
    c.push(lambda p: 0.22 * noise(p, 4.0, 4, 3) + 0.15 * (0.5 - np.abs(noise(p, 1.7, 5, 4))), 1.0)
    # Sinews and veins along the arms.
    for m, mark in ((1, ".L"), (-1, ".R")):
        a, b = at("lowerarm01" + mark), at("wrist" + mark)
        c.true()
        for k in range(7):
            t = np.linspace(0, 1, 16)
            line = a + (b - a) * t[:, None] + V(np.sin(k * 2.1), 1.0, np.cos(k * 1.3)) * 1.4 + np.column_stack([np.sin(t * 5 + k) * 0.7, t * 0, np.cos(t * 4 + k * 2) * 0.7])
            for _ in range(9):
                line = line - c.out(line, 0.4) * c.at(line)[:, None]
            c.bar(line, 0.17 * np.sin(t * np.pi) + 0.02, 0.35)
        # Knuckles, tendons and claws.
        for finger in range(1, 6):
            p, q = at(f"finger{finger}-2{mark}"), at(f"finger{finger}-3{mark}")
            first = at(f"finger{finger}-1{mark}")
            if finger > 1:
                c.bar([b + V(0, 0.9, 0) + (first - b) * 0.25, first + V(0, 0.75, 0)], (0.10, 0.24), 0.5)
                c.egg(first + V(0, 0.35, 0), 0.62, 0.5)
            c.egg(p + V(0, 0.15, 0), 0.52, 0.4)
            way = _unit((q - p)[None])[0]
            tip = q + way * 0.8
            c.bar([tip, tip + way * 1.3 + V(0, 0.35, 0), tip + way * 2.6 + V(0, 0.0, 0), tip + way * 3.8 + V(0, -1.3, 0)], V(0.50, 0.46, 0.30, 0.04), 0.1, Flesh.TOOTH)
    c.d = np.maximum(c.d, c.points()[..., 1] - NECK - 0.6).astype(np.float32)

    def size(p, above=True):
        x, y, z = p.T
        trunk = np.hypot(x / 11.0, (z + 1) / 9.0) < 1
        side = np.clip((np.abs(x) - 3.6) / 3.0, 0, 1)
        flank = trunk * np.clip((2.4 + 5.0 * side * (z < 7) - y) / 2.0, 0, 1)
        breast = np.clip(1.35 - np.abs(x) / (1.0 + 0.22 * np.maximum(y - 3, 0)) + 0.5 * noise(p, 1.6, 12, 2), 0, 1) * (z > 3) * (y > 1.5) * 0.62
        flank = np.maximum(flank, breast)
        back = (z < -2.0) * (np.abs(x) < 13) * 0.95
        nape = np.clip((y - NECK + 2.6) / 1.5, 0, 1) * (np.abs(x) < 7) * (z < 0.5) * 1.0
        shoulder = np.clip((y - 9.6 - 0.12 * (np.abs(x) - 9) ** 2 + 0.5 * noise(p, 2.0, 8, 2)) / 1.4, 0, 1) * (np.abs(x) > 4) * (z < 1.8) * 0.9
        return (np.maximum.reduce([back, nape, shoulder]) if above else flank) * (np.abs(x) < 14)

    # Where the player climbs down, his side is hollowed a little.
    p, a = c.points(), np.radians(MOUTH_YAW)
    x, z = p[..., 0] - (MOUTH_AT[0] - LUCIFER[0]), p[..., 2] - (MOUTH_AT[2] - LUCIFER[2])
    across, out = x * np.cos(a) - z * np.sin(a), x * np.sin(a) + z * np.cos(a)
    y = p[..., 1]
    hollow = np.maximum(np.maximum(np.abs(across) - 2.3 + 0.10 * y, -0.42 - 0.10 * across ** 2 + 0.16 * np.maximum(y, 0) - out), y - 5.0)
    c.put(hollow, tuple(slice(0, n) for n in c.count), 0.9, -1, cut=True)
    del p, x, z, across, out, y, hollow
    # His hide: shaggy locks that hang over one another.
    c.true()
    before, dice = c.d.copy(), np.random.default_rng(3)
    points = marching_cubes(c.d[::2, ::2, ::2], 0.0)[0] * c.cell * 2 + c.low
    points = points[dice.permutation(len(points))]
    big = size(points)
    points, big = points[big > 0.15], big[big > 0.15]
    tree, gone, keep = cKDTree(points), np.zeros(len(points), bool), []
    for i in range(len(points)):
        if not gone[i]:
            keep.append(i)
            gone[tree.query_ball_point(points[i], 0.98 * (0.6 + 0.4 * big[i]))] = True
    keep = sorted(keep, key=lambda i: points[i, 1])
    print(len(keep), "locks of hide")
    for i in keep:
        out = c.out(points[i][None], 0.4)[0]
        hang(c, points[i] - out * 0.1, out * 0.35 + V(0, -0.8, 0), 3.7 * big[i] * dice.uniform(0.7, 1.25), 0.40 * (0.5 + 0.5 * big[i]), dice, pull=1.2, curl=0.9, steps=11, lift=0.55)
    c.fur(_hide, lambda p: size(p, False), 3.4, 0.42, 3, curl=0.55, lift=0.9, steps=10, apart=1.25, order=lambda p: -p[:, 1])
    hairy = lambda v: np.maximum(np.clip((map_coordinates(before, ((v - c.low) / c.cell).T, order=1, mode="nearest") - 0.05) / 0.12, 0, 1), size(v, False) * 1.5)
    c.finish("lucifer_body", 88000, LUCIFER, hairy, look, low=-1.2)


def _muscles(c):
    """What a mighty trunk shows above the ice. Places are seen from the front, in meters."""
    p = c.points() # The skin folds too sharply beneath the arm.
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
    c.d = np.where((x > 6.4) & (x < 15) & (y < 5.6) & (z < 7.5), np.maximum(c.d, 0.5), c.d).astype(np.float32)
    del p, x, y, z
    for m in (-1, 1):
        c.egg(V(m * 4.4, 0.6, 1.2), V(5.0, 6.0, 5.6), 1.8) # The cage of the ribs.
        c.bar([(m * 11.0, 8.6, 1.6), (m * 9.6, 4.6, 0.6), (m * 8.4, 0, 0.4), (m * 7.6, -4, 0)], (1.8, 2.3, 2.6, 2.6), 1.0) # Beneath the arm.
        c.egg(V(m * 1.5, 0.5, 5.0), V(2.0, 5.5, 2.0), 1.2)
    c.true()
    dice = np.random.default_rng(7)
    for m in (-1, 1):
        side = (m * 0.55, 0, 1)
        c.stroke([(m * 0.5, 5.4, 0), (m * 2.2, 4.2, 0), (m * 5.0, 4.2, 0), (m * 7.6, 5.6, 0), (m * 8.9, 8.0, 0)], (0.3, 0.75, 0.95, 0.85, 0.4), 1.2, up=-0.3) # Below the breast.
        c.stroke([(m * 0.4, 4.4, 0), (m * 2.3, 3.0, 0), (m * 5.2, 2.9, 0), (m * 8.0, 4.4, 0)], (0.15, 0.40, 0.45, 0.2), 0.7, cut=True)
        for y0, y1 in ((11.0, 9.3), (9.4, 8.7), (7.9, 8.2), (6.5, 7.6)): # Its strands.
            c.stroke([(m * 0.8, y0, 0), (m * 4.2, (y0 + y1) / 2 - 0.25, 0), (m * 8.2, y1, 0)], (0.05, 0.17, 0.12), 0.5, cut=True)
        for i in range(4): # Ribs.
            y = 2.3 - i * 1.35
            c.stroke([(m * 2.9, y - 1.2, 0), (m * 5.0, y - 0.5, 0), (m * 7.4, y + 0.8, 0), (m * 9.2, y + 2.4, 0)], (0.25, 0.42, 0.42, 0.2), 0.4, side, 0.1, start=5.0)
            c.stroke([(m * 3.0, y - 1.9, 0), (m * 5.2, y - 1.2, 0), (m * 7.6, y + 0.1, 0), (m * 9.2, y + 1.7, 0)], (0.12, 0.34, 0.34, 0.1), 0.4, side, cut=True, start=5.0)
        for i in range(3): # The belly's.
            c.stroke([(m * 0.45, 2.3 - i * 1.7, 0), (m * 2.4, 2.6 - i * 1.7, 0)], 0.20, 0.45, cut=True)
        c.stroke([(m * 0.9, 12.3, 0), (m * 4.0, 12.0, 0), (m * 7.0, 12.6, 0), (m * 9.6, 12.2, 0)], (0.5, 0.42, 0.40, 0.25), 0.35, (0, 0.55, 1), 0.1) # Collar bones.
        c.stroke([(m * 1.6, 11.2, 0), (m * 4.4, 11.0, 0), (m * 7.4, 11.4, 0)], (0.2, 0.40, 0.2), 0.6, (0, 0.55, 1), cut=True)
        way = (m * 0.75, 0.35, 0.8)
        for a, b in (((8.2, 11.0), (12.6, 6.6)), ((9.9, 11.9), (14.6, 7.0)), ((12.0, 11.6), (15.6, 7.8))): # The shoulder's strands.
            c.stroke([(m * a[0], a[1], 0), (m * (a[0] + b[0]) / 2 + m * 0.8, (a[1] + b[1]) / 2 + 0.4, 0), (m * b[0], b[1], 0)], (0.08, 0.28, 0.08), 0.4, way, cut=True, start=22.0)
        for i in range(4): # Skin drawn tight at the armpit.
            c.stroke([(m * (7.6 + i * 0.45), 8.6 - i * 0.55, 0), (m * (9.4 + i * 0.3), 7.0 - i * 0.7, 0)], (0.07, 0.16), 0.2, cut=True)
        for i in range(7): # Veins.
            a, line = dice.uniform(-0.4, 0.4), [V(m * dice.uniform(6.5, 9.0), dice.uniform(7.0, 10.5), 0)]
            for _ in range(7):
                a += dice.uniform(-0.55, 0.55)
                line.append(line[-1] + V(-m * np.cos(a), np.sin(a), 0) * 0.85)
            c.stroke(line, np.linspace(0.15, 0.03, 8), 0.16, fine=3)
        # Old wounds.
        c.stroke([(m * 3.0 - 1.4, 9.8, 0), (m * 3.0, 8.2, 0), (m * 3.0 + 1.0, 6.2, 0)], (0.03, 0.17, 0.03), 0.05, cut=True)
        c.stroke([(m * 5.2 - 0.8, 9.0, 0), (m * 5.2 + 0.4, 7.7, 0)], (0.03, 0.14), 0.05, cut=True)
    c.stroke([(0, 11.6, 0), (0, 8.0, 0), (0, 4.0, 0), (0, -1.5, 0)], (0.25, 0.42, 0.36, 0.25), 0.8, cut=True)


def heads():
    """The three heads, the one in front first."""
    how = Body(**BODY)
    how.pose(POSE)
    result = [Head(how, HEAD, BASE)]
    result[0].at = (how.at["head"] - BASE) * LARGE
    result[0].about = result[0].at
    up, middle = how.turned["head"] @ V(0, 1, 0), result[0](V(0, 1.65, 0.028))[0]
    for degrees in (-SIDE, SIDE): # On his right, at -X, and on his left.
        a = np.radians(degrees)
        k = np.array([[0, -up[2], up[1]], [up[2], 0, -up[0]], [-up[1], up[0], 0]])
        h = Head(how, HEAD, BASE, np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k, middle)
        h.at = result[0].at
        h.shift = result[0].way(MOVED * [np.sign(degrees), 1, 1]) * HEAD
        result.append(h)
    return result


def lids(c, h, s):
    """Eyes under heavy brows, and what they weep."""


def visage(c, h, s, dice, fury=1.0):
    """One face. Places are on a man who stands straight, in meters, with the skin of a man's face beneath."""
    def mark(points, radii, k, cut=True):
        """A crease or a fold, laid on the face from the front."""
        c.stroke(h(*[(x, y, 0.14) for x, y in points]), V(*radii) * s, k * s, h.way((0, 0, 1)), 0.0, cut, 0.07 * s, deep=0.08 * s)

    for m in (-1, 1):
        # Sockets, and a brow like a cliff that is drawn down over the nose.
        c.groove(h((m * 0.014, 1.655, 0.160), (m * 0.030, 1.652, 0.158), (m * 0.048, 1.650, 0.143)), V(0.009, 0.0125, 0.008) * s, 0.008 * s)
        c.bar(h((m * 0.004, 1.661, 0.166), (m * 0.018, 1.668, 0.170), (m * 0.036, 1.682, 0.164), (m * 0.053, 1.692, 0.145), (m * 0.066, 1.690, 0.118)), V(0.0085, 0.0120, 0.0125, 0.0100, 0.004) * s, 0.016 * s)
        for i in range(4): # Creases above it.
            mark(((m * 0.002, 1.690 + i * 0.012), (m * 0.024, 1.702 + i * 0.012), (m * 0.050, 1.713 + i * 0.010), (m * 0.066, 1.708 + i * 0.010)), (0.0016, 0.0030, 0.0028, 0.0008), 0.004)
            mark(((m * 0.002, 1.696 + i * 0.012), (m * 0.024, 1.708 + i * 0.012), (m * 0.050, 1.719 + i * 0.010)), (0.0020, 0.0034, 0.0012), 0.005, False)
        for x in (0.0050, 0.0125):
            mark(((m * x, 1.660), (m * (x + 0.002), 1.680), (m * (x + 0.006), 1.698)), (0.0016, 0.0028, 0.0008), 0.003)
        for i in range(4): # Beside the eye, and down the cheek.
            mark(((m * 0.054, 1.652 - i * 0.005), (m * 0.070, 1.660 - i * 0.012)), (0.0022, 0.0006), 0.003)
        for x, y0, y1 in ((0.058, 1.622, 1.570), (0.066, 1.625, 1.580), (0.051, 1.604, 1.556)):
            mark(((m * x, y0), (m * (x - 0.001), (y0 + y1) / 2), (m * (x - 0.007), y1)), (0.0008, 0.0026, 0.0008), 0.003)
        eye = h((m * 0.0310, 1.6500, 0.1385))[0]
        c.egg(eye, 0.0142 * s, 0.0, mark=EYE)
        c.egg(eye + h.way((-m * 0.12, -0.12, 1)) * 0.0142 * s, 0.0060 * s, 0.001 * s, cut=True, mark=Flesh.FLESH)
        c.bar(h((m * 0.0135, 1.6485, 0.1490), (m * 0.022, 1.6565, 0.1545), (m * 0.034, 1.6620, 0.1535), (m * 0.050, 1.6560, 0.1385)), V(0.0030, 0.0046, 0.0050, 0.0030) * s, 0.002 * s)
        c.bar(h((m * 0.0135, 1.6465, 0.1490), (m * 0.024, 1.6410, 0.1535), (m * 0.037, 1.6400, 0.1500), (m * 0.050, 1.6480, 0.1370)), V(0.0028, 0.0040, 0.0042, 0.0028) * s, 0.002 * s)
        c.bar(h((m * 0.017, 1.634, 0.1540), (m * 0.032, 1.630, 0.1500), (m * 0.048, 1.638, 0.1360)), V(0.0030, 0.0046, 0.0025) * s, 0.005 * s) # A bag beneath.
        # Cheekbone, hollow, and the fold that runs from the nose round the mouth.
        c.bar(h((m * 0.036, 1.626, 0.145), (m * 0.056, 1.634, 0.126), (m * 0.071, 1.645, 0.090)), V(0.0100, 0.0125, 0.0075) * s, 0.012 * s)
        c.groove(h((m * 0.056, 1.612, 0.124), (m * 0.058, 1.588, 0.113), (m * 0.054, 1.566, 0.105)), V(0.0065, 0.0100, 0.0060) * s, 0.012 * s)
        c.bar(h((m * 0.017, 1.630, 0.162), (m * 0.030, 1.615, 0.158), (m * 0.041, 1.590, 0.143), (m * 0.041, 1.562, 0.128)), V(0.0050, 0.0085, 0.0080, 0.0050) * s, 0.006 * s)
        mark(((m * 0.0215, 1.633), (m * 0.036, 1.620), (m * 0.0490, 1.592), (m * 0.049, 1.562)), (0.0016, 0.0034, 0.0038, 0.0014), 0.004)
    # A hooked nose with wide wings.
    c.bar(h((0, 1.668, 0.166), (0, 1.652, 0.177), (0, 1.636, 0.189), (0, 1.622, 0.191), (0, 1.613, 0.183)), V(0.0070, 0.0072, 0.0092, 0.0104, 0.0070) * s, 0.006 * s)
    for m in (-1, 1):
        c.egg(h((m * 0.0150, 1.6225, 0.1690))[0], V(0.0085, 0.0085, 0.0120) * s, 0.004 * s)
        c.groove(h((m * 0.0085, 1.6130, 0.1830), (m * 0.0110, 1.6190, 0.1740)), V(0.0046, 0.0046) * s, 0.002 * s)
    for m in (-1, 1):
        for i in range(4): # It is drawn up in wrinkles.
            mark(((m * 0.002, 1.655 - i * 0.0075), (m * 0.010, 1.652 - i * 0.0070), (m * 0.020, 1.641 - i * 0.0040)), (0.0006, 0.0020, 0.0006), 0.002)
    # The mouth: a pit with a rolled lip about it, squared by rage.
    c.egg(h((0, 1.577, 0.146))[0], V(0.0310, 0.0235, 0.0330) * s, 0.004 * s, cut=True, mark=Flesh.FLESH)
    c.egg(h((0, 1.577, 0.115))[0], V(0.0270, 0.0210, 0.0300) * s, 0.004 * s, cut=True, mark=Flesh.FLESH)
    lip = lambda q: (0.0335 * np.sign(np.cos(q)) * np.abs(np.cos(q)) ** 0.75, 1.577 + 0.0255 * np.sign(np.sin(q)) * np.abs(np.sin(q)) ** 0.8 - 0.004 * np.cos(q) ** 2, 0.1590 - 0.021 * np.cos(q) ** 2 + (0.003 if np.sin(q) > 0 else -0.012 * np.abs(np.sin(q))))
    c.bar(h(*[lip(q) for q in np.linspace(0, 2 * np.pi, 33)]), 0.0052 * s, 0.003 * s)
    # Teeth, above and below.
    for up in (1, -1):
        for i in range(-4, 5):
            if i == 0:
                continue
            m, k = np.sign(i), abs(i) - 0.5
            x = m * k * 0.0068
            long = (0.0165 if abs(i) == 3 else 0.0088 + dice.uniform(-0.001, 0.0015)) * (1.0 if up > 0 else 0.9)
            z = 0.1545 - 11 * x * x - (0.0 if up > 0 else 0.011)
            y = 1.577 + up * (0.0225 - 5 * x * x)
            c.bar(h((x, y + up * 0.004, z - 0.002), (x, y - up * long * 0.5, z + 0.001), (x * 0.98, y - up * long, z + (0.002 if up < 0 else -0.002))), V(0.0042, 0.0034, 0.0007) * s * (1.25 if abs(i) == 3 else 1), 0.0005 * s, Flesh.TOOTH)
    # Chin.
    c.bar(h((-0.014, 1.535, 0.140), (0.014, 1.535, 0.140)), 0.0125 * s, 0.010 * s)
    # "With six eyes did he weep, and down three chins trickled the tear-drops": they have frozen.
    for m in (-1, 1):
        for x, low, thick in ((0.0265, 1.575, 0.0034), (0.0400, 1.560, 0.0040)):
            t = np.linspace(0, 1, 14)
            y = 1.641 + (low - 1.641) * t
            line = c.onto(h(*np.column_stack([m * (x + 0.010 * t + 0.0015 * np.sin(t * 9 + x * 900)), y, np.full(14, 0.14)])), h.way((m * 0.1, 0, 1)), 0.07 * s, 0.08 * s)
            c.bar(line, thick * s * (0.75 + 0.45 * np.abs(np.sin(t * 7 + x * 300))) * (1 - 0.35 * t), 0.0008 * s, ICE)
            c.bar([line[-1], line[-1] + V(0, -0.016 * s * thick / 0.003, 0)], V(thick * 0.9, 0.0002) * s, 0.0005 * s, ICE)


def hang(c, start, way, long, thick, dice, pull=1.4, curl=1.0, lean=(0, 0, 0), k=0.0, steps=16, lift=0.75):
    """One great lock: three strands that leave along `way`, fall, and lie on whatever they meet."""
    p, w = np.array(start, float), _unit(np.array(way, float)[None])[0]
    phase, turn, side = dice.uniform(0, 6.28), dice.uniform(0.7, 1.3) * curl, _unit(dice.normal(size=3)[None])[0]
    path, step = [], long / steps
    for i in range(steps + 1):
        t = i / steps
        d = c.at(p)[0]
        r = thick * (1 - t ** 2) * lift
        if d < r:
            n = c.out(p[None], c.cell * 3)[0]
            p = p + n * min(r - d, step * 1.2)
        path.append(p.copy())
        w = _unit((w + (V(0, -1, 0) + V(*lean)) * pull * 1.6 / steps)[None])[0]
        sway = np.cross(w, side)
        p = p + _unit((w + sway * np.sin(phase + t * 7.5) * 0.55 * turn)[None])[0] * step
    path, t = np.array(path), np.linspace(0, 1, steps + 1)
    along = np.gradient(path, axis=0)
    out = _unit(np.cross(along, side))
    across = _unit(np.cross(along, out))
    r = thick * (np.minimum(1, 0.62 + 2 * t) * (1 - t ** 2.4) + 0.05)
    twist = phase + t * 2.6
    for j in range(4):
        a = twist + j * np.pi / 2
        c.bar(path + (out * np.cos(a)[:, None] + across * np.sin(a)[:, None]) * (r * 0.55)[:, None], r * (0.56 if j % 2 else 0.46), k, 0)


def head(look=False):
    how = Body(**BODY)
    mesh = posed(how, POSE, LARGE, BASE)
    three = heads()
    s = HEAD
    middle = three[0](V(0, 1.65, 0.05))[0]
    c = Hide(middle - V(16.5, 19.5, 13), middle + V(16.5, 18.5, 12.5), 0.105)
    # A man's skin under each face, the neck under the first.
    q = three[0].back((mesh.vertices - three[0].at) * (HEAD / LARGE) + three[0].at)
    only = trimesh.Trimesh((mesh.vertices - three[0].at) * (HEAD / LARGE) + three[0].at, mesh.faces, process=False)
    tri = q[mesh.faces].mean(1)
    only.update_faces((tri[:, 1] > 1.49) & (np.abs(tri[:, 0]) < 0.12))
    only.remove_unreferenced_vertices()
    for i, h in enumerate(three):
        was, c.d = c.d, np.full(c.count, 9.0, np.float32)
        c.skin(trimesh.Trimesh(h.turn(only.vertices), only.faces, process=False), fine=2)
        for a in range(0, c.count[0], 40): # It is open below the chin and behind.
            where = (slice(a, min(a + 40, c.count[0])), slice(0, c.count[1]), slice(0, c.count[2]))
            y = (c.points(where) - h.turn(h.at)) @ h.way((0, 1, 0)) / s + h.joint[1]
            c.d[where] = np.maximum(c.d[where], (1.515 - y) * s)
        mine, c.d = c.d, was
        c.put(mine, tuple(slice(0, n) for n in c.count), 0.4 if i else 0.0)
    c.egg(three[0]((0, 1.67, 0.0))[0], V(0.105, 0.115, 0.095) * s, 0.02 * s) # What they share.
    c.bar([three[0]((0, 1.62, 0.02))[0], V(0, NECK - 1, 1.5)], (0.085 * s, 0.10 * s), 0.02 * s)
    dice = np.random.default_rng(34)
    for h in three:
        visage(c, h, s, dice)
    c.push(lambda p: 0.06 * noise(p, 2.6, 4, 3) + 0.06 * (0.5 - np.abs(noise(p, 1.0, 5, 4))), 0.5)
    _mane(c, three, s, dice)
    for h, name in zip(three, ("front", "right", "left")):
        print(name, "mouth", h((0, 1.577, 0.150), (0, 1.577, 0.20)).round(2).tolist(), "middle", h((0, 1.64, 0.07))[0].round(2).tolist())
    c.finish("lucifer_head", 112000, LUCIFER, c.hairy, look, low=-9)


def _mane(c, three, s, dice):
    """Horns, beards and hair."""
    first = three[0]
    spot = lambda a, e, r=1.0: (0.092 * r * np.sin(a) * np.cos(e), 1.665 + 0.105 * r * np.sin(e), 0.015 + 0.100 * r * np.cos(a) * np.cos(e))
    # Great horns stand between the faces, ringed like a ram's, and a crown of lesser ones where they are joined.
    for m in (-1, 1):
        for knots, thick in ((((0.045, 1.715, 0.040), (0.082, 1.768, 0.055), (0.135, 1.805, 0.045), (0.178, 1.875, 0.010), (0.170, 1.960, 0.0), (0.135, 2.010, 0.030)), 0.0225),
                             (((0.150, 1.690, -0.040), (0.195, 1.725, -0.050), (0.243, 1.780, -0.055), (0.250, 1.850, -0.045), (0.225, 1.905, -0.020)), 0.0165)):
            line = first(*[(m * x, y, z) for x, y, z in knots])
            t = np.linspace(0, len(knots) - 1, 170)
            line, share = CubicSpline(range(len(knots)), line)(t), t / (len(knots) - 1)
            ring = np.abs(np.sin(share * 34)) ** 0.5
            c.bar(line, (thick * (1 - share ** 1.7) + 0.0006) * s * (0.74 + 0.36 * ring * (1 - share)), 0.0, Flesh.TOOTH)
    for i in range(1, 8):
        x = (i - 4) * 0.019
        y, high = 1.772 - 2.6 * x * x, 0.066 - 0.026 * (i % 2) - 0.0014 * (i - 4) ** 2
        c.bar(first((x, y - 0.012, 0.020), (x * 1.12, y + high * 0.5, 0.012), (x * 1.32, y + high, 0.020)), V(0.0105, 0.0070, 0.0006) * s, 0.001 * s, Flesh.TOOTH)
    c.true()
    before = c.d.copy()
    for h in three:
        for m in (-1, 1):
            for i in range(6): # Bristling brows.
                x = 0.012 + i * 0.0095
                hang(c, h((m * x, 1.676 + 0.32 * x, 0.172 - 5.5 * x * x))[0], h.way((m * 0.8, 0.75, 0.35)), (0.026 + 0.010 * dice.random()) * s, 0.0042 * s, dice, pull=0.35, steps=8, lift=0.9)
            for i in range(4): # The moustache.
                hang(c, h((m * (0.014 + i * 0.008), 1.609 - i * 0.003, 0.171 - i * 0.005))[0], h.way((m, 0.30 - i * 0.2, 0.15)), (0.084 - i * 0.010) * s, 0.0056 * s, dice, pull=1.1, curl=0.7)
        for row in range(5): # The beard.
            n = 12 - row % 2
            for i in range(n):
                x = (i - (n - 1) / 2) * 0.0110
                start = h((x, 1.546 + 8.5 * x * x - row * 0.007, 0.143 - row * 0.014 - 12 * x * x))[0]
                hang(c, start, h.way((x * 14, -0.3, 0.8 - row * 0.2)), (0.165 - 9 * x * x - 0.012 * abs(row - 1)) * dice.uniform(0.62, 1.12) * s, 0.0068 * s, dice, pull=1.5, curl=0.95)
    outer = 0
    for h in three: # The mane.
        for ring, e in enumerate((78, 64, 50, 37, 24, 11, -2, -14)):
            n = (8, 17, 23, 27, 28, 28, 28, 28)[ring]
            for i in range(n):
                a = 2 * np.pi * (i + 0.5 * (ring % 2)) / n + dice.uniform(-0.08, 0.08)
                off = np.degrees(np.abs((a + np.pi) % (2 * np.pi) - np.pi))
                if off < 64 and (e < 42 or off < 38 and e < 58):
                    continue
                start = h(spot(a, np.radians(e)))[0]
                if c.at(start)[0] < -0.022 * s:
                    continue
                back = off < 90 and e > 40 # Swept back from the forehead.
                if e < 58 and off < 112 and (h is first) == (np.abs(off) < 200) and dice.random() < (0.85 if off < 100 else 0.3):
                    continue # So that the faces are not covered.
                way = (np.sin(a) * 0.9, 0.55, -0.7) if back else (np.sin(a), 0.25, np.cos(a))
                hang(c, start, h.way(way), (0.115 + 0.016 * ring) * dice.uniform(0.75, 1.2) * s, 0.0086 * s, dice, pull=1.9, curl=1.0, lean=(0, 0, -0.15))
                outer += 1
    print(outer, "locks in the mane")
    c.hairy = lambda v: np.clip((map_coordinates(before, ((v - c.low) / c.cell).T, order=1, mode="nearest") - 0.05) / 0.12, 0, 1)


def _pipe(path, radii, sides=9):
    """A bar as a mesh."""
    path, n = np.asarray(path, float), len(path)
    along = _unit(np.gradient(path, axis=0))
    u = _unit(np.cross(along, V(0, 0, 1)))
    w = np.cross(along, u)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    v = (path[:, None] + (u[:, None] * np.cos(a)[:, None] + w[:, None] * np.sin(a)[:, None]) * np.broadcast_to(radii, n)[:, None, None]).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij")
    q = np.stack([i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j], -1).reshape(-1, 4)
    return v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


def wing(look=False):
    """One bat's wing, from the shoulder at the origin out along +X. Colors: green and blue are where on a sail, across
    and along the fingers, and alpha is 1 on the sail and 0 on the bones."""
    curve = lambda *knots: CubicSpline(np.linspace(0, 1, len(knots)), np.array(knots, float))
    t = np.linspace(0, 1, 34)
    arm = curve((-1.5, -1.5, 0.3), (3.8, 4.4, 1.2), (9.0, 6.6, 0.8), (13.6, 9.8, 0.0), (17, 13.6, 0.0))
    wrist = (17, 13.6, 0)
    tips = [((23.5, 18.6, -0.8), (31, 19.4, -2.0), (39, 14.2, -3.4)), ((23.0, 11.8, -0.4), (30.2, 7.2, -1.6), (36.5, -0.8, -3.4)),
            ((20.8, 7.4, 0.2), (24.8, -0.6, -0.8), (27.4, -10.2, -2.6)), ((17.4, 6.0, 0.4), (17.2, -2.4, 0.0), (15.4, -12.4, -1.6))]
    fingers = [curve(wrist, *tip) for tip in tips]
    root = curve(wrist, (9.0, 6.6, 0.8), (2.6, 2.4, 0.8), (0, -2.4, 0.4), (3.0, -9.2, -0.4))
    vs, cs, fs, count = [], [], [], 0

    def add(v, f, c):
        nonlocal count
        vs.append(v), cs.append(c), fs.append(f + count)
        count += len(v)

    lines, across, down = fingers + [root], 21, 26
    for i in range(4):
        s, u = np.meshgrid(np.linspace(0, 1, across), np.linspace(0.0, 1, down), indexing="ij")
        # The edge hangs in a bow from claw to claw, and is drawn in at each fold.
        dip = 1 - (0.25 if i < 3 else 0.30) * np.sin(np.pi * s) ** 0.62 + 0.018 * np.sin(s * np.pi * 6) ** 2 * np.sin(np.pi * s)
        w = u * dip * (0.985 if i < 3 else 1)
        a, b = lines[i](w.ravel()), lines[i + 1](w.ravel())
        p = a + (b - a) * s.ravel()[:, None]
        fold = np.abs(np.sin(s * np.pi * 5 + 0.5 * np.sin(u * 5 + i))) ** 0.7 # Folds that run out from the wrist.
        p[:, 2] += (np.sin(np.pi * s) * w * 2.3 - 0.62 * fold * w ** 1.3 * np.sin(np.pi * s) ** 0.5).ravel()
        p += 0.10 * noise(p, 2.2, 5 + i, 3)[:, None] * [0, 0, 1] * (np.sin(np.pi * s) * w).ravel()[:, None]
        ids = np.arange(across * down).reshape(across, down)
        q = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
        add(p, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), np.column_stack([1 - 0.55 * (1 - fold.ravel()) * (np.sin(np.pi * s) ** 0.4).ravel(), s.ravel(), u.ravel(), np.ones(p.shape[0])]))
    bone = lambda v: np.column_stack([np.ones(len(v)), np.zeros((len(v), 2)), np.zeros(len(v))])
    lump = 1 + 0.42 * np.exp(-((t * 3 - np.round(t * 3)) / 0.10) ** 2) * (t > 0.1) * (t < 0.95) # Joints.
    limb = np.interp(t, [0, 0.12, 0.28, 0.42, 0.52, 0.62, 0.78, 0.93, 1], [2.3, 2.5, 2.05, 1.25, 1.45, 1.5, 1.0, 0.85, 1.15])
    for path, r in [(arm(t), limb)] + [(f(t), np.interp(t, [0, 0.33, 0.66, 0.93, 1], [0.62, 0.46, 0.33, 0.22, 0.03]) * lump) for f in fingers]:
        v, f = _pipe(path, r)
        v += 0.22 * r.repeat(9)[:, None] * noise(v, 1.6, 3, 3)[:, None] * _unit(v - np.repeat(path, 9, 0))
        add(v, f, bone(v))
    for hook, r in (((wrist, (17.2, 16.4, 1.0), (19.4, 18.8, 1.9), (22.4, 18.6, 2.3)), 0.75), ((wrist, (15.8, 15.4, 0.8), (15.6, 17.4, 1.5), (16.9, 19.0, 1.9)), 0.5)):
        v, f = _pipe(curve(*hook)(np.linspace(0, 1, 12)), np.linspace(1, 0.03, 12) ** 0.7 * r)
        add(v, f, bone(v))
    v, c, f = np.concatenate(vs), np.concatenate(cs), np.concatenate(fs)
    n = trimesh.Trimesh(v, f, process=False).vertex_normals
    write("b18_wing", [("part", v, n, c, f)])
    print("b18_wing:", len(f), "triangles")


def legs(look=False):
    """What is on the other side: he holds his legs up. The floor there is at 0, and he looks north, -Z."""
    how = Body(muscle=2.1, weight=0.1)
    pose = {"tilt": (0, 0, 180), "bend": (0, 0, 0), "leg_l": ((-0.30, 1, -0.30), (-0.05, 1, 0.42)), "leg_r": ((0.26, 1, -0.10), (0.16, 1, 0.52)), "foot_l": (-0.12, 0.22, -1), "foot_r": (0.2, 0.42, -1)}
    how.pose(pose)
    base = how.at["root"] - V(0, 0.10, 0)
    c = Flesh((-10, -2.0, -11), (12, 30, 11), 0.115)
    c.skin(posed(how, pose, LEGS, base))
    print({j: ((how.at[j] - base) * LEGS).round(1).tolist() for j in ("root", "upperleg01.L", "upperleg01.R", "lowerleg01.L", "lowerleg01.R", "foot.L", "foot.R", "toe2-1.L")})
    c.push(lambda p: 0.10 * noise(p, 3.0, 4, 3) + 0.07 * (0.5 - np.abs(noise(p, 1.2, 5, 3))), 0.6)
    for mark in (".L", ".R"):
        heel = (how.at["foot" + mark] - base) * LEGS
        c.egg(heel + V(0, -0.1, -0.1), V(1.0, 1.25, 1.3), 0.5) # The skin folds too sharply there.
        for toe in range(1, 6):
            p, q = ((how.at[f"toe{toe}-{i}{mark}"] - base) * LEGS for i in (1, 2))
            way = _unit((q - p)[None])[0]
            tip = q + way * 0.5
            c.bar([tip, tip + way * 0.8, tip + way * 1.5 + V(0, -0.3, 0), tip + way * 1.9 + V(0, -0.9, 0)], V(0.34, 0.3, 0.17, 0.03) * (1.4 if toe == 1 else 1), 0.05, Flesh.TOOTH)
    knee = [(how.at["lowerleg01" + m] - base) * LEGS for m in (".L", ".R")]
    size = lambda p: np.clip((21.0 - p[:, 1]) / 5.0, 0, 1) * (0.75 + 0.25 * (p[:, 1] < 12)) * (1 - 0.6 * np.max([np.exp(-np.linalg.norm(p - k - V(0, 0, -1.5), axis=1) ** 2 / 3) for k in knee], 0))
    # The hair grows toward his feet, which is up.
    c.fur(lambda p: _unit(np.column_stack([p[:, 0] * 0.01, np.ones(len(p)), np.full(len(p), 0.1)])), size, 3.0, 0.40, 11, curl=0.5, lift=0.95, steps=9, apart=1.35, order=lambda p: p[:, 1])
    c.finish("legs", 110000, V(*LEGS_AT), lambda v: size(v) * 1.5, look, keys=(CAVE_A, CAVE_B), low=-1.2)


def shaft(look=False):
    """Between hide and ice, from breast to thigh. It is used twice: once as it stands, by the lake, and once upside down."""
    c = Flesh((-2.5, -DEEP - 5.4, -2.7), (2.5, 5.4, 2.3), 0.05)
    p = c.points()
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    flat = p.reshape(-1, 3)
    lump = lambda wide, seed, octaves=3: noise(flat, wide, seed, octaves).reshape(x.shape)
    # Ice all round, cut away in shells as it breaks, with wider mouths.
    mouth = np.clip(1 - np.minimum(-y, y + DEEP) / 2.2, 0, 1)
    bore = np.hypot(x / (1.18 + 0.75 * mouth ** 2), (z + 0.42) / (1.12 + 0.55 * mouth ** 2)) - 1
    ice = -bore * 1.0 - 0.16 * (0.5 - np.abs(lump(1.5, 3, 4))) - 0.10 * lump(0.6, 4)
    ice = np.maximum(ice, np.maximum(y + 0.05 - 0.15 * lump(1.2, 9), -DEEP + 0.05 - y))
    c.put(ice, tuple(slice(0, n) for n in c.count), 0, 0)
    wall = 0.70 - z + 0.10 * lump(1.6, 7) + 0.10 * x * x - 0.12 * np.abs(x)
    ends = np.maximum(y - 4.9, -DEEP - 4.9 - y)
    wall = np.maximum(np.maximum(wall, ends), np.abs(x) - 2.3)
    c.put(wall, tuple(slice(0, n) for n in c.count), 0.08, 0)
    c.true()
    is_hide = lambda q: q[:, 2] > 0.42 + 0.10 * noise(q, 0.8, 2, 2)
    c.fur(_hide, lambda q: is_hide(q) * (c.out(q, 0.1)[:, 2] < 0.2) * 1.0, 1.15, 0.125, 5, curl=0.6, lift=1.0, steps=9, apart=1.15, order=lambda q: -q[:, 1])
    # Thicker ones to hold on to, left and right in turn.
    n = int((DEEP + 8) / 0.42)
    for i in range(n):
        m = 1 if i % 2 else -1
        a = V(m * 0.36, 3.6 - i * 0.42, 0.52)
        c.bar([a + V(-0.24 * m, 0.10, 0.1), a + V(0.02 * m, 0.02, -0.04), a + V(0.20 * m, -0.06, -0.02), a + V(0.32 * m, -0.24, 0.06), a + V(0.30 * m, -0.52, 0.12)], (0.05, 0.075, 0.075, 0.06, 0.02), 0.03, -1)
    c.finish("shaft", 90000, V(0, 0, 0), lambda q: is_hide(q) * 1.0, look, keys=(), low=-99, shell=True)


def tears(look=False):
    """The frozen tears of the one who lies on his back, as a thing of their own that can be broken off."""
    import figures
    how = figures.figures()["b18_reversed"]
    man = Body(**how["body"])
    man.pose(how["pose"])
    sys.path.insert(0, str(figures.HERE / "figures"))
    from b18 import visor
    mesh = visor(man)
    mesh.vertices[:, 1] -= how["sink"]
    figures.write("b18_visor", mesh, np.ones(len(mesh.vertices)))
    print("b18_visor", mesh.bounds.round(2).tolist())


MAKE = {"tears": tears, "head": head, "body": body, "wing": wing, "legs": legs, "shaft": shaft}
