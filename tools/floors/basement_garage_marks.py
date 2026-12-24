"""Paint, numbers and stains on the garage's concrete, for basement_garage.py.

Marks end up in data/garage/marks.json as [cell, tint, middle, right, up], where the
cell is a square of art/textures/garage/marks.png and a tint multiplies the concrete.
"""
import json, math, random

LETTERS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
AHEAD, LEFT, RIGHT, SOLID, HATCH, SHADE, OIL, SPOTS, DAMP, DARK, TRACK, RING, RUN, CAR, STAIRS = range(36, 51)
TINTS = { # Red, green, blue and how fresh. 0 means it doesn't wear.
    "white": [2.3, 2.25, 2.1, .62], "yellow": [2.6, 1.9, .45, .66], "orange": [2.7, 1.05, .30, .74], "rust": [1.7, .62, .28, .72], "brown": [.85, .48, .30, .74],
    "cream": [2.5, 2.2, 1.7, .74], "teal": [.45, 1.35, 1.3, .74], "navy": [.42, .75, 1.15, .74], "sky": [1.1, 1.75, 1.8, .72], "red": [2.2, .42, .30, .7],
    "oil": [.28, .27, .26, 0], "damp": [.55, .56, .57, 0], "tire": [.62, .61, .6, 0], "rusty": [.95, .66, .45, 0], "fresh": [2.7, 2.6, 2.4, .95],
}
NAMES = list(TINTS)


class Marks:
    def __init__(self, ground=lambda x, z: 0.0):
        self.list, self.ground = [], ground

    def add(self, cell, tint, at, right, up):
        self.list.append([cell, NAMES.index(tint)] + [round(v, 3) for v in (*at, *right, *up)])

    def flat(self, cell, x, z, w, d, yaw=0.0, tint="white", lift=.006):
        """On the floor. At yaw 0 its top points north."""
        a = math.radians(yaw)
        r, u = (math.cos(a), -math.sin(a)), (-math.sin(a), -math.cos(a))
        def h(dx, dz): return self.ground(x + dx, z + dz) + lift
        rx, rz, ux, uz = r[0] * w / 2, r[1] * w / 2, u[0] * d / 2, u[1] * d / 2
        ry = (h(rx * .9, rz * .9) - h(-rx * .9, -rz * .9)) / 1.8
        uy = (h(ux * .9, uz * .9) - h(-ux * .9, -uz * .9)) / 1.8
        self.add(cell, tint, (x, h(0, 0), z), (rx, ry, rz), (ux, uy, uz))

    def word(self, words, x, z, size, yaw=0.0, tint="white", gap=.62, stretch=1.0):
        """Letters on the floor, `size` tall, in the middle of [x, z]."""
        a = math.radians(yaw)
        for i, ch in enumerate(words):
            if ch == " ": continue
            off = (i - (len(words) - 1) / 2) * size * gap
            self.flat(LETTERS.index(ch), x + math.cos(a) * off, z - math.sin(a) * off, size, size * stretch, yaw, tint)

    def line(self, x0, z0, x1, z1, wide=.1, tint="white", cell=SOLID):
        """Long lines are cut up, so they follow ramps and are culled in pieces."""
        long = math.hypot(x1 - x0, z1 - z0)
        n = max(1, math.ceil(long / 9))
        yaw = math.degrees(math.atan2(-(x1 - x0), -(z1 - z0)))
        for i in range(n):
            t = (i + .5) / n
            self.flat(cell, x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, wide, long / n, yaw, tint)

    def hatch(self, x0, z0, x1, z1, tint="yellow", size=1.2):
        nx, nz = max(1, round((x1 - x0) / size)), max(1, round((z1 - z0) / size))
        w, d = (x1 - x0) / nx, (z1 - z0) / nz
        for i in range(nx):
            for j in range(nz): self.flat(HATCH, x0 + (i + .5) * w, z0 + (j + .5) * d, w, d, 0, tint)
        for a in ((x0, z0, x1, z0), (x0, z1, x1, z1), (x0, z0, x0, z1), (x1, z0, x1, z1)): self.line(*a, wide=.1, tint=tint)

    def wall(self, cell, x, y, z, w, h, yaw=0.0, tint="white", out=.008):
        """On a wall that faces `yaw`, as props do: 0 is south, 90 is east."""
        a = math.radians(yaw)
        n = (math.sin(a), math.cos(a))
        r = (math.cos(a), -math.sin(a))
        self.add(cell, tint, (x + n[0] * out, y, z + n[1] * out), (r[0] * w / 2, 0, r[1] * w / 2), (0, h / 2, 0))

    def wall_word(self, words, x, y, z, size, yaw=0.0, tint="white", gap=.66, out=.01):
        a = math.radians(yaw)
        for i, ch in enumerate(words):
            if ch == " ": continue
            off = (i - (len(words) - 1) / 2) * size * gap
            self.wall(LETTERS.index(ch), x + math.cos(a) * off, y, z - math.sin(a) * off, size, size, yaw, tint, out)

    def band(self, x0, z0, x1, z1, yaw, bands):
        """Stripes along a wall: [(height, tall, tint), ...]."""
        long = math.hypot(x1 - x0, z1 - z0)
        n = max(1, math.ceil(long / 9))
        for i in range(n):
            t = (i + .5) / n
            for y, h, tint in bands: self.wall(SOLID, x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t, long / n, h, yaw, tint, .005)

    def column(self, x, z, half, letter, number, colors):
        for yaw in (0, 90, 180, 270):
            a = math.radians(yaw)
            cx, cz = x + math.sin(a) * half, z + math.cos(a) * half
            self.wall(SOLID, cx, 1.62, cz, half * 2, .92, yaw, colors[0], .004)
            self.wall(SOLID, cx, 1.10, cz, half * 2, .12, yaw, colors[1], .004)
            self.wall(LETTERS.index(letter), cx, 1.72, cz, .42, .46, yaw, colors[2], .009)
            self.wall_word(str(number), cx, 1.34, cz, .2, yaw, colors[2], .6, .009)
            self.wall(HATCH, cx, .5, cz, half * 2, half * 2, yaw, "yellow", .004)


def grime(marks, rng, spots, bounds):
    """Oil where engines stood, damp along the joints and tracks where tires turned."""
    for x, z in spots:
        if rng.random() < .75: marks.flat(rng.choice([OIL, SPOTS, OIL]), x + rng.uniform(-.4, .4), z + rng.uniform(-.5, .5), rng.uniform(.6, 1.5), rng.uniform(.6, 1.5), rng.uniform(0, 360), "oil", .004)
    x0, z0, x1, z1 = bounds
    for _ in range(46): marks.flat(rng.choice([DAMP, DARK]), rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(2, 6), rng.uniform(2, 6), rng.uniform(0, 360), "damp", .003)


def skid(marks, x, z, r, a0, a1, tint="tire", wide=.2, gap=1.5):
    """Two tire tracks round a corner."""
    n = max(2, int(abs(a1 - a0) / 9))
    for off in (-gap / 2, gap / 2):
        rr = r + off
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * (i + .5) / n)
            marks.flat(TRACK, x + math.cos(a) * rr, z + math.sin(a) * rr, wide, abs(math.radians(a1 - a0)) * rr / n * 1.02, math.degrees(-a), tint, .005)


def write(path, decks):
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = ['{', '"tints": ' + json.dumps(list(TINTS.values())) + ',']
    for i, (name, m) in enumerate(decks.items()):
        lines.append(f'"{name}": [')
        lines += [json.dumps(q, separators=(",", ":")) + ("," if j < len(m.list) - 1 else "") for j, q in enumerate(m.list)]
        lines.append("]" + ("," if i < len(decks) - 1 else ""))
    path.write_text("\n".join(lines + ["}"]) + "\n")
