"""Clothes for tint_kit: a body, sleeves and laid-on strips that share the same folds."""
from tint_kit import *
import tint_kit

kit = tint_kit.kit


class Garment:
    """Something worn on the upper body, hanging from its shoulders. `rows` are [y, half width, half depth],
    from the hem up. It faces +z, and its colors only shade: the game or `color` gives the cloth."""

    def __init__(self, rows, folds=0.012, count=28, waves=5, color="#ffffff", rough=0.92, seed=1, dark="#8f8f8f"):
        self.rows, self.folds, self.waves, self.seed = rows, folds, waves, seed
        self.color, self.rough, self.dark, self.count = color, rough, dark, count

    def size(self, y):
        for (y0, w0, d0), (y1, w1, d1) in zip(self.rows, self.rows[1:]):
            if y <= y1:
                t = max(0, min(1, (y - y0) / (y1 - y0)))
                return w0 + (w1 - w0) * t, d0 + (d1 - d0) * t
        return self.rows[-1][1:]

    def wave(self, a, y):
        low, high = self.rows[0][0], self.rows[-1][0]
        hang = max(0, 1 - (y - low) / (high - low))
        return self.folds * hang ** 0.8 * (math.sin(a * self.waves + self.seed) + 0.5 * math.sin(a * (self.waves * 2 + 1) + y * 3 + self.seed * 2))

    def at(self, a, y, off=0.0):
        """The cloth's surface `a` radians around from the front."""
        w, d = self.size(y)
        k = self.wave(a, y) + off
        s, c = math.sin(a), math.cos(a)
        return [math.copysign(abs(s) ** 0.85, s) * w + s * k, y, math.copysign(abs(c) ** 0.8, c) * d + c * k]

    def cloth(self, thing, dark=None):
        folds = self

        def color(p, n):
            a = math.atan2(p.x, p.z)
            crease = ease(-folds.folds * 1.3, folds.folds * 0.8, folds.wave(a, p.y)) if folds.folds else 1
            return mix(dark or folds.dark, folds.color, 0.25 + 0.75 * crease)
        return tint(thing, color, self.rough)

    def body(self, levels=15):
        low, high = self.rows[0][0], self.rows[-1][0]
        ys = sorted({*(r[0] for r in self.rows), *(low + (high - low) * k / levels for k in range(levels))})
        rings = [[self.at(-math.tau * k / self.count, y) for k in range(self.count)] for y in ys]
        rings.insert(0, [[p[0] * 0.93, p[1] + 0.02, p[2] * 0.9] for p in rings[0]]) # The hem turns in.
        return self.cloth(loft(rings, smooth=70))

    def sleeve(self, side, path, radii, flat=0.8):
        rings = []
        for i, ((x, y, z), r) in enumerate(zip(path, radii)):
            ring = []
            for k in range(12):
                a = math.tau * k / 12
                pucker = 1 + 0.07 * math.sin(a * 3 + i * 2.1)
                ring.append([side * x + r * pucker * math.cos(a), y, z - r * flat * pucker * math.sin(a)])
            rings.append(ring)
        end = rings[0]
        middle = [sum(p[k] for p in end) / 12 for k in range(3)]
        rings.insert(0, [[middle[0] + (p[0] - middle[0]) * 0.8, p[1] + 0.05, middle[2] + (p[2] - middle[2]) * 0.8] for p in end])
        thing = loft(rings, smooth=70)
        return tint(thing, lambda p, n: mix(self.dark, self.color, 0.55 + 0.45 * speck((p.x, p.y * 0.4, p.z), 0.035, side)), self.rough)

    def strip(self, spine, wide, off=0.007, thick=0.004, color=None, across=3):
        """A band laid over the front along [angle, y] points, `wide` meters toward each side of them."""
        points = []
        for (a, y), w in zip(spine, wide):
            half, _ = self.size(y)
            for k in range(across + 1):
                u = 2 * k / across - 1
                points.append(self.at(a + u * w / max(half, 0.05), y, off + 0.003 * (1 - u * u)))
        n = across + 1
        sheet = mesh(points, [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(spine) - 1) for i in range(across)], "strip", 60)
        kit._outward(sheet)
        # Its face has to look out of the garment.
        sheet.data.update()
        if sum(f.normal.dot(Vector((f.center.x, 0, f.center.z))) for f in sheet.data.polygons) < 0:
            for f in sheet.data.polygons:
                f.flip()
        solid = sheet.modifiers.new("t", "SOLIDIFY")
        solid.thickness = thick
        apply(sheet)
        return tint(sheet, color or self.color, self.rough)


def named(things, name):
    """Gives a surface a name the game can look for."""
    for thing in things:
        thing.data.materials[0] = thing.data.materials[0].copy() if name not in bpy.data.materials else bpy.data.materials[name]
        thing.data.materials[0].name = name
