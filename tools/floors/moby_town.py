"""The wharf, the lane, the Try Pots and the owners' counting house, on storey 2 of the Pequod's floor."""
import random

from moby_kit import *

dice = random.Random(1841)
SCRIPT = "moby/town_"
PAINT, GREEN, SHUTTER = "#24292b r0.75", "#33403f r0.8", "#2e3b3d r0.8"
SNOWY, ICE, GRANITE, CLAY = "moby_snow", "#a9bfca r0.12", "#5c6062 r0.9", "#7a5b43 r0.9"
GLOW, DIM = "#ffa953 g1.6", "#d98a3c g0.7"
WOOL, PURPLE, OILSKIN, PEA = "#4a4640 r1", "#4b2f50 r1", "#7a6534 r0.45", "#1f2835 r1"
LEAD, FISH, SHELL = "#4b4f52 r0.55 m0.3", "#7b7a63 r0.5", "#a59d8c r0.7"
PROPS = {}


def new(kind, boxes, **k): PROPS[f"moby_town_{kind}"] = prop(boxes, **k)
def snow(w, d, x, y, z, h=0.05): return b(w, h, d, x, y, z, SNOWY, r=round(min(h, d, w) * 0.48, 3))
def icicles(x0, x1, y, z, count, long=0.3):
    out = []
    for i in range(count):
        n, r = dice.uniform(0.3, 1) * long, dice.uniform(0.008, 0.017)
        out.append(lathe([[0, 0], [r * 0.45, n * 0.45], [r, n], [0, n]], x0 + (x1 - x0) * (i + dice.random() * 0.8) / count, y - n, z + dice.uniform(-0.015, 0.015), ICE, sides=5))
    return out
def ringed(r, h, x, y, z, mat=IRON, turn=None, w=0.03): return cyl(2 * r, w, x, y + h, z, mat, turn=turn)


def cask(x, y, z, r=0.3, long=0.86, turn=None, lying=True, chalk=False):
    """A cask, lying along z or standing."""
    bulge = [[0, 0.02], [r * 0.8, 0.02], [r * 0.8, 0], [r * 0.86, 0], [r * 0.95, long * 0.2], [r, long * 0.5], [r * 0.95, long * 0.8], [r * 0.86, long], [r * 0.8, long], [r * 0.8, long - 0.02], [0, long - 0.02]]
    if not lying:
        return [lathe(bulge, x, y, z, "moby_beam", 16)] + [lathe([[r * k - 0.02, 0], [r * k + 0.006, 0], [r * k2 + 0.006, 0.04], [r * k - 0.02, 0.04]], x, y + long * h, z, IRON, 16) for h, k, k2 in ((0.05, 0.885, 0.905), (0.22, 0.955, 0.965), (0.72, 0.965, 0.955), (0.9, 0.905, 0.885))]
    t = [90, 0, 0] if turn is None else turn
    out = [lathe(bulge, x, y + r - long / 2, z, "moby_beam", 16, turn=t)]
    for h, k in ((-0.41, 0.905), (-0.25, 0.96), (0.25, 0.96), (0.41, 0.905)):
        dx, dz = (0, h * long) if t[2] == 0 else (h * long, 0)
        out.append(cyl(2 * r * k + 0.012, 0.035, x + dx, y + r - 0.0175, z + dz, IRON, turn=t))
    return out


def coil(x, y, z, r=0.24, turns=4, mat=ROPE):
    pts = [[x + math.cos(i / 10 * math.tau) * (r - i * 0.0006), y + 0.02 + i / 10 * 0.034, z + math.sin(i / 10 * math.tau) * (r - i * 0.0006)] for i in range(turns * 10 + 1)]
    return tube(pts, 0.019, mat, sides=5)


def chain(points, link=0.11, mat=IRON):
    """Links along a path, each turned a quarter from the last."""
    out, k = [], 0
    for (x0, y0, z0), (x1, y1, z1) in zip(points, points[1:]):
        n = max(1, round(math.dist((x0, y0, z0), (x1, y1, z1)) / link))
        yaw = math.degrees(math.atan2(x1 - x0, z1 - z0))
        for i in range(n):
            t = (i + 0.5) / n
            w, h = (0.075, 0.022) if k % 2 else (0.022, 0.075)
            out.append(b(w, h, link * 1.25, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t, mat, r=0.01, turn=[0, yaw, 0]))
            k += 1
    return out


def lantern(x, y, z, light=GLOW):
    """A ship's lantern that hangs from y, about 0.36 m long."""
    return [tube([[x - 0.06, y - 0.08, z], [x - 0.04, y - 0.015, z], [x, y, z], [x + 0.04, y - 0.015, z], [x + 0.06, y - 0.08, z]], 0.005, IRON, sides=5),
            lathe([[0.03, 0.07], [0.034, 0.05], [0.085, 0], [0.09, 0], [0.09, -0.008], [0, -0.008]][::-1], x, y - 0.13, z, IRON, 10),
            cyl(0.13, 0.2, x, y - 0.335, z, light), *[b(0.01, 0.21, 0.01, x + dx, y - 0.34, z + dz, IRON) for dx, dz in ((0.07, 0), (-0.07, 0), (0, 0.07), (0, -0.07))],
            cyl(0.17, 0.03, x, y - 0.365, z, IRON), cyl(0.155, 0.008, x, y - 0.24, z, IRON)]


# Fronts of the houses. The wall's face is at z = 0 and the street is toward +z.
F = 0.08 # Half a wall and a little.

def surround(x, w=0.95, h=2.1, paint=PAINT, snowed=True, lamp=False):
    """What stands around a door: posts, a hood on brackets, a stone step's worth of threshold."""
    out = [b(0.15, h, 0.07, x + s * (w / 2 + 0.075), 0, F + 0.035, paint) for s in (-1, 1)]
    out += [b(0.19, 0.16, 0.1, x + s * (w / 2 + 0.075), 0, F + 0.05, paint) for s in (-1, 1)] + [b(0.19, 0.06, 0.1, x + s * (w / 2 + 0.075), h - 0.02, F + 0.05, paint) for s in (-1, 1)]
    out += [b(w + 0.36, 0.2, 0.08, x, h + 0.04, F + 0.04, paint), b(w + 0.42, 0.04, 0.14, x, h + 0.24, F + 0.07, paint)]
    out += [b(w + 0.56, 0.045, 0.46, x, h + 0.33, F + 0.21, paint, turn=[12, 0, 0])]
    out += [b(0.05, 0.05, 0.38, x + s * (w / 2 + 0.16), h + 0.2, F + 0.18, paint, turn=[-40, 0, 0]) for s in (-1, 1)]
    if snowed:
        out += [b(w + 0.54, 0.09, 0.44, x, h + 0.37, F + 0.205, SNOWY, r=0.04, turn=[12, 0, 0])] + icicles(x - w / 2 - 0.2, x + w / 2 + 0.2, h + 0.31, F + 0.42, 9, 0.2)
    return out + [b(w + 0.1, 0.02, 0.2, x, 0, F + 0.1, GRANITE)]


def casing(x, w, h, sill, paint=PAINT, shutters=True, bars=(3, 3), snowed=True):
    """A window's trim, bars and shutters."""
    out = [b(0.09, h + 0.08, 0.05, x + s * (w / 2 + 0.045), sill - 0.02, F + 0.025, paint) for s in (-1, 1)]
    out += [b(w + 0.26, 0.11, 0.07, x, sill + h, F + 0.035, paint), b(w + 0.32, 0.03, 0.12, x, sill + h + 0.11, F + 0.06, paint), b(w + 0.26, 0.06, 0.14, x, sill - 0.07, F + 0.07, paint)]
    out += [b(0.028, h, 0.03, x - w / 2 + w * i / bars[0], sill, 0.045, paint) for i in range(1, bars[0])] + [b(w, 0.028, 0.03, x, sill + h * i / bars[1], 0.045, paint) for i in range(1, bars[1])]
    if shutters:
        for s in (-1, 1):
            c = x + s * (w / 2 + 0.31)
            out += [b(0.4, h + 0.04, 0.03, c, sill - 0.01, F + 0.02, SHUTTER)] + [b(0.32, 0.018, 0.022, c, sill + 0.08 + i * 0.085, F + 0.036, SHUTTER, turn=[28, 0, 0]) for i in range(int((h - 0.12) / 0.085))]
            out += [b(0.12, 0.02, 0.012, c - s * 0.14, sill + q * h, F + 0.045, IRON) for q in (0.15, 0.85)]
    if snowed:
        out += [snow(w + 0.2, 0.15, x, sill - 0.012, F + 0.08, 0.06), snow(w * 0.4, 0.1, x - w * 0.24, sill + 0.01, F + 0.06, 0.1), snow(0.24, 0.08, x + w * 0.42, sill + 0.01, F + 0.05, 0.12), snow(w + 0.3, 0.11, x, sill + h + 0.138, F + 0.055, 0.045)]
        out += [b(0.12, 0.12, 0.004, x - w / 2 + 0.05, sill + 0.0, 0.032, "#b9c8d2 r0.6", turn=[0, 0, 45])]
    return out


def skirting(x0, x1, paint=PAINT, corners=(True, True), skip=()):
    """Boards along the foot and the eaves, and at the corners. `skip` are doorways."""
    out, at = [], x0
    for a, c in [*skip, (x1, x1)]:
        if a - at > 0.05: out += [b(a - at, 0.22, 0.045, (a + at) / 2, 0, F + 0.022, paint), b(a - at, 0.03, 0.07, (a + at) / 2, 0.22, F + 0.035, paint)]
        at = c
    w, m = x1 - x0, (x0 + x1) / 2
    out += [b(w, 0.26, 0.06, m, 3.32, F + 0.03, paint), b(w, 0.08, 0.24, m, 3.56, F + 0.12, paint), b(w, 0.05, 0.32, m, 3.64, F + 0.16, paint)]
    out += [b(0.09, 0.09, 0.15, x0 + 0.3 + i * 0.55, 3.47, F + 0.1, paint) for i in range(int((w - 0.3) / 0.55))]
    for c, x in zip(corners, (x0 + 0.08, x1 - 0.08)):
        if c: out += [b(0.16, 3.34, 0.05, x, 0, F + 0.025, paint)]
    return out


# The inn's front is x -20..-8, so its middle is x -14.
new("front_inn", skirting(-6, 6, skip=[(2.7, 4.1)]) + casing(-3.8, 1.6, 1.3, 0.9) + casing(-0.4, 1.6, 1.3, 0.9) + surround(3.4, 1.05) + [
    b(0.05, 3.1, 0.06, 5.2, 0.2, F + 0.06, LEAD), b(0.12, 0.05, 0.02, 5.2, 1.6, F + 0.03, LEAD), tube([[5.2, 0.24, F + 0.06], [5.2, 0.1, F + 0.1], [5.2, 0.04, F + 0.22]], 0.03, LEAD), # A frozen downpipe
    lathe([[0, 0], [0.17, 0], [0.11, 0.05], [0, 0.07]], 5.2, 0, F + 0.26, ICE, 10)])
# The shipping office around the elevator, x -8..8.
new("front_core", skirting(-8, 8, skip=[(-0.85, 0.85)]) + [b(0.24, 2.3, 0.1, s * 0.74, 0, F + 0.05, GRANITE) for s in (-1, 1)] + [b(0.3, 0.12, 0.14, s * 0.74, 0, F + 0.07, GRANITE) for s in (-1, 1)] + [
    b(1.9, 0.26, 0.12, 0, 2.3, F + 0.06, GRANITE), b(2.04, 0.07, 0.2, 0, 2.56, F + 0.1, GRANITE), snow(1.9, 0.16, 0, 2.62, F + 0.09, 0.07),
    # A block and hook over the door, as warehouses have
    b(0.12, 0.14, 0.62, 0, 3.0, F + 0.31, "moby_beam"), b(0.1, 0.18, 0.12, 0, 2.8, F + 0.5, "moby_beam"), tube([[0, 2.8, F + 0.5], [0, 2.74, F + 0.5], [0.04, 2.7, F + 0.5], [0, 2.665, F + 0.5], [-0.03, 2.69, F + 0.5]], 0.009, IRON)])
new("front_counting", skirting(-4, 4) + casing(-1.6, 1.3, 1.3, 0.9) + casing(1.6, 1.3, 1.3, 0.9))
# The lane. These face it from the wall's middle, so x runs along the wall.
new("front_chapel", skirting(-5, 5, "#8f9089 r0.8", skip=[(-1.95, -0.45)]) + [
    *[b(0.2, 2.6, 0.09, x, 0, F + 0.045, "#8f9089 r0.8") for x in (-2.1, -0.3)], b(2.3, 0.3, 0.12, -1.2, 2.6, F + 0.06, "#8f9089 r0.8"),
    prism([[-1.25, 0], [1.25, 0], [0, 0.46]], 0.14, -1.2, 2.9, F + 0.07, "#8f9089 r0.8"), prism([[-1.0, 0.04], [1.0, 0.04], [0, 0.38]], 0.16, -1.2, 2.92, F + 0.07, "#6d716e r0.8"),
    *[b(1.38, 0.05, 0.18, -1.2 + s * 0.63, 3.13, F + 0.08, SNOWY, r=0.02, turn=[0, 0, -s * 20]) for s in (-1, 1)], b(1.4, 0.05, 0.34, -1.2, 0, F + 0.17, GRANITE)])
new("front_chowder", skirting(-6, 6, skip=[(0.4, 1.6)]) + surround(1.0) + casing(-3.0, 1.6, 1.3, 0.9) + [
    # The clams, cod and lost gear a fishing house nails to its wall
    *[tube([[-1.7 + i * 0.19, 2.5, F + 0.05], [-1.67 + i * 0.19, 2.1, F + 0.06], [-1.7 + i * 0.19, 1.75 - 0.1 * (i % 2), F + 0.05]], 0.004, ROPE, sides=4) for i in range(5)], *[tube([[-1.74, 2.44 - i * 0.18, F + 0.055], [-1.3, 2.38 - i * 0.18, F + 0.07], [-0.88, 2.44 - i * 0.18, F + 0.055]], 0.004, ROPE, sides=4) for i in range(5)],
    *[sph(0.09, 0.09, 0.09, -1.65 + i * 0.24, 2.36, F + 0.06, "#6b5a3e r0.7") for i in range(4)],
    b(0.03, 0.03, 0.4, 1.0, 2.62, F + 0.2, IRON), tube([[1.0, 2.3, F], [1.0, 2.62, F + 0.36]], 0.01, IRON)])
new("front_office", skirting(-2.15, 2.15, skip=[(-0.55, 0.65)]) + surround(0.05) + [
    b(0.32, 0.22, 0.012, 0.95, 1.45, F + 0.006, BRASS), b(0.03, 0.14, 0.26, 0.75, 0, F + 0.16, IRON), b(0.24, 0.012, 0.02, 0.75, 0.13, F + 0.16, IRON)])

# The gallery overhead stands on these. x is the post's, and the edge above runs along x.
new("post", [s(0.2, 3.72, 0.2, 0, 0, 0, "moby_beam"), b(0.28, 0.14, 0.28, 0, 0, 0, "moby_beam"), b(0.26, 0.1, 0.26, 0, 3.62, 0, "moby_beam"),
    *[b(0.09, 0.95, 0.12, x * 0.36, 2.86, 0, "moby_beam", turn=[0, 0, -x * 45]) for x in (-1, 1)], snow(0.24, 0.24, 0, 0.14, 0, 0.03), snow(0.3, 0.12, 0, 0, 0.18, 0.1),
    b(0.03, 0.03, 0.36, 0, 2.75, 0.24, IRON), tube([[0, 2.55, 0.08], [0, 2.75, 0.34]], 0.009, IRON), *lantern(0, 2.75, 0.38), snow(0.15, 0.15, 0, 2.675, 0.38, 0.04)])
edge = []
for i in range(20):
    w = dice.uniform(1.3, 1.95)
    edge += [b(w, 0.1, 0.12, -19 + i * 2 + dice.uniform(-0.1, 0.1), 3.83, 0.02, SNOWY, r=0.04)]
new("gallery_edge", [b(40, 0.24, 0.1, 0, 3.66, 0, "moby_beam")] + edge + icicles(-19.9, 19.9, 3.68, 0.03, 120, 0.42))

# Things to stand on the wharf
def pile(rows, r=0.34, long=0.9):
    out = []
    for level, n in enumerate(rows):
        for i in range(n):
            out += cask((i - (n - 1) / 2) * r * 2.03, level * r * 1.74, 0, r, long)
    return out
new("casks", pile((3, 2, 1)) + [hit(2.05, 0.6, 0.9, 0, 0, 0), hit(1.2, 1.7, 0.9, 0, 0, 0), snow(0.5, 0.6, 0, 1.84, 0, 0.07), snow(0.4, 0.5, 0.7, 1.24, 0.05, 0.05), snow(0.36, 0.5, -0.72, 1.25, -0.02, 0.05), b(0.12, 0.1, 0.8, -1.02, 0, 0, OAK, turn=[0, 0, 20]), b(0.12, 0.1, 0.8, 1.02, 0, 0, OAK, turn=[0, 0, -20])])
new("casks_two", cask(-0.36, 0, 0, 0.3, 0.84, lying=False) + cask(0.34, 0, 0.05, 0.28, 0.78, lying=False) + [hit(0.6, 0.86, 0.6, -0.36, 0, 0), hit(0.56, 0.8, 0.56, 0.34, 0, 0.05), snow(0.46, 0.46, -0.36, 0.81, 0, 0.09), snow(0.42, 0.42, 0.34, 0.75, 0.05, 0.05)])
new("barrels", cask(-0.36, 0, 0, 0.3, 0.84, lying=False) + cask(0.34, 0, 0.05, 0.28, 0.78, lying=False) + [hit(0.6, 0.86, 0.6, -0.36, 0, 0), hit(0.56, 0.8, 0.56, 0.34, 0, 0.05), b(0.16, 0.06, 0.1, -0.36, 0.83, 0, OAK, r=0.02), cyl(0.3, 0.02, 0.34, 0.77, 0.05, OAK)])
new("bollard", [lathe([[0.17, 0], [0.17, 0.05], [0.12, 0.09], [0.11, 0.42], [0.17, 0.5], [0.18, 0.55], [0.13, 0.62], [0, 0.64]], 0, 0, 0, IRON, 16), hit(0.32, 0.62, 0.32, 0, 0, 0), snow(0.28, 0.28, 0, 0.605, 0, 0.07),
    *[tube([[0.135 * math.cos(a / 12 * math.tau), 0.16 + k * 0.045 + a / 12 * 0.02, 0.135 * math.sin(a / 12 * math.tau)] for a in range(13)], 0.02, ROPE, sides=5) for k in range(4)]])


def quay_rope(long):
    """Low posts along the edge of the wharf with two slack ropes between them, and something unseen to lean on."""
    spans = round(long / 2.3)
    step = long / spans
    out = [hit(long, 1.05, 0.08, 0, 0, 0)]
    for i in range(spans + 1):
        x = -long / 2 + min(max(i * step, 0.07), long - 0.07)
        out += [lathe([[0.075, 0], [0.075, 0.82], [0.055, 0.87], [0.085, 0.92], [0.07, 0.99], [0, 1.0]], x, 0, 0, "moby_beam", 10), snow(0.13, 0.13, x, 0.98, 0, 0.05), snow(0.3, 0.24, x, -0.01, 0, 0.06)]
        for y in (0.84, 0.46):
            out.append(tube([[x + math.cos(a / 8 * math.tau) * 0.085, y + (a % 2) * 0.008, math.sin(a / 8 * math.tau) * 0.085] for a in range(9)], 0.018, ROPE, sides=5))
            if i < spans:
                sag = 0.13 if y > 0.6 else 0.1
                out.append(tube([[x + step * k / 8, y - sag * 4 * k / 8 * (1 - k / 8), 0] for k in range(9)], 0.016, ROPE, sides=5))
    return out
new("quay_rope_west", quay_rope(11.0)); new("quay_rope_east", quay_rope(27.4))
new("anchors", [
    # Two anchors lying one on the other, with their wooden stocks
    b(1.75, 0.1, 0.11, 0, 0.1, 0.05, IRON, r=0.03, turn=[0, 8, 3]), tube([[-0.62, 0.14, 0.62], [-0.8, 0.13, 0.36], [-0.9, 0.12, 0.06], [-0.84, 0.13, -0.26], [-0.68, 0.14, -0.5]], 0.05, IRON), *[b(0.2, 0.025, 0.2, x, 0.16, z, IRON, turn=[14, yaw, 0]) for x, z, yaw in ((-0.63, 0.55, 40), (-0.7, -0.44, -30))],
    b(0.16, 0.17, 1.2, 0.72, 0.06, 0.0, OAK, r=0.02, turn=[0, 8, 0]), tube([[0.93, 0.15, 0.09], [1.0, 0.2, 0.1], [1.07, 0.15, 0.1], [1.0, 0.1, 0.09], [0.93, 0.15, 0.09]], 0.018, IRON),
    b(1.3, 0.08, 0.09, 0.05, 0.27, -0.05, IRON, r=0.025, turn=[0, 38, -6]), tube([[0.28, 0.3, -0.72], [0.5, 0.3, -0.66], [0.66, 0.3, -0.46], [0.74, 0.3, -0.22], [0.7, 0.3, 0.02]], 0.04, IRON),
    *chain([[1.02, 0.12, 0.1], [1.15, 0.05, 0.3], [0.85, 0.05, 0.52], [0.35, 0.05, 0.42], [0.05, 0.05, 0.6], [-0.3, 0.06, 0.34], [-0.1, 0.05, 0.2]]), hit(1.9, 0.4, 1.1, 0.05, 0, 0),
    snow(0.9, 0.11, 0.1, 0.18, 0.05, 0.04), snow(0.15, 0.9, 0.72, 0.21, 0, 0.05), snow(0.7, 0.5, -0.35, 0, -0.1, 0.1)])
new("spars", [*[lathe([[0.05, 0], [0.085, long * 0.4], [0.085, long * 0.6], [0.045, long]], x, y - long / 2 + 0.09, z, "moby_deck", 10, turn=[0, 0, 90]) for x, y, z, long in ((0, 0.3, -0.18, 3.2), (0.1, 0.3, 0.02, 2.9), (-0.1, 0.3, 0.22, 3.1), (0.05, 0.45, -0.08, 2.7), (0, 0.45, 0.12, 3.0))],
    *[b(0.12, 0.3, 0.6, x, 0, 0, "moby_beam") for x in (-1, 1)], *[b(0.06, 0.34, 0.06, x, 0.28, z, "moby_beam") for x in (-1, 1) for z in (-0.29, 0.31)], *[snow(dice.uniform(0.5, 0.9), 0.3, x, 0.6, 0.02, 0.05) for x in (-0.9, 0.1, 0.95)], hit(3.2, 0.62, 0.66, 0, 0, 0.02), coil(0.4, 0.62, 0.03, 0.17, 3)])
new("bench", [s(1.5, 0.05, 0.36, 0, 0.42, 0, "moby_beam"), *[b(0.07, 0.42, 0.32, x, 0, 0, "moby_beam") for x in (-0.6, 0.6)], b(1.15, 0.08, 0.04, 0, 0.28, 0, "moby_beam"), snow(0.36, 0.2, -0.53, 0.46, -0.06, 0.05), snow(0.2, 0.24, 0.64, 0.46, -0.02, 0.04)],
    seats=[{"at": [0.05, 0.47, 0.02], "size": [1.0, 0.6, 0.45]}])
new("sled", [*[tube([[x, 0.16, 0.62], [x, 0.045, 0.5], [x, 0.012, 0.36], [x, 0.012, -0.5]], 0.014, IRON) for x in (-0.24, 0.24)], *[b(0.03, 0.16, 0.05, x, 0.02, z, "moby_beam") for x in (-0.24, 0.24) for z in (-0.4, 0, 0.36)],
    *[b(0.115, 0.022, 1.1, x, 0.18, -0.02, "#6e2a22 r0.8" if x else "#8a7440 r0.8") for x in (-0.24, -0.12, 0, 0.12, 0.24)], b(0.56, 0.03, 0.05, 0, 0.155, 0.4, "moby_beam"), b(0.56, 0.03, 0.05, 0, 0.155, -0.4, "moby_beam"),
    tube([[-0.2, 0.2, 0.52], [-0.16, 0.06, 0.8], [0.05, 0.02, 0.92], [0.2, 0.05, 0.78], [0.2, 0.2, 0.52]], 0.008, ROPE, sides=5), hit(0.56, 0.2, 1.1, 0, 0, 0)], seats=[{"at": [0, 0.22, -0.1], "size": [0.6, 0.5, 1.0]}])
new("harpoon_fence", [b(5.6, 0.035, 0.035, 0, y, 0, IRON) for y in (0.22, 0.72)] + [q for i in range(17) for x in [-2.72 + i * 0.34] for q in (cyl(0.022, 0.8, x, 0, 0, IRON), prism([[-0.045, 0.02], [-0.008, 0.055], [-0.008, 0], [0.008, 0], [0.008, 0.055], [0.045, 0.02], [0.012, 0.13], [0, 0.17], [-0.012, 0.13]], 0.012, x, 0.8, 0, IRON))] + [
    *[b(0.09, 1.0, 0.09, x, 0, 0, IRON) for x in (-2.86, 2.86)], *[sph(0.13, 0.13, 0.13, x, 1.0, 0, IRON, 10) for x in (-2.86, 2.86)], *[snow(0.12, 0.12, x, 1.1, 0, 0.05) for x in (-2.86, 2.86)], *[snow(dice.uniform(0.25, 0.6), 0.05, -2.3 + i * 0.92, 0.75, 0, 0.03) for i in range(6)], hit(5.8, 0.95, 0.09, 0, 0, 0)])
new("finger_post", [b(0.08, 0.7, 0.1, 0, 2.35, 0.05, "moby_beam"), snow(0.13, 0.13, 0, 3.03, 0.06, 0.05)] + [], script=SCRIPT + "finger_post")
new("sign_board", [], script=SCRIPT + "print")
new("print", [], script=SCRIPT + "print")
new("look", [], script=SCRIPT + "look")
new("outfitter", [ # The bay, with the shop's best in it
    b(2.7, 0.62, 0.5, 0, 0, F + 0.25, GREEN), *[b(0.78, 0.4, 0.02, x, 0.12, F + 0.505, "#2a3534 r0.8") for x in (-0.86, 0, 0.86)], b(2.8, 0.05, 0.58, 0, 0.62, F + 0.27, GREEN), b(2.8, 0.1, 0.58, 0, 2.12, F + 0.27, GREEN), b(2.9, 0.05, 0.66, 0, 2.22, F + 0.3, GREEN), snow(2.8, 0.55, 0, 2.26, F + 0.3, 0.09), *icicles(-1.4, 1.4, 2.22, F + 0.6, 16, 0.18),
    *[b(0.07, 1.46, 0.07, x, 0.67, F + 0.48, GREEN) for x in (-1.33, -0.44, 0.44, 1.33)], *[b(0.025, 1.46, 0.03, x, 0.67, F + 0.48, GREEN) for x in (-1.03, -0.74, -0.15, 0.15, 0.74, 1.03)], *[b(2.62, 0.025, 0.03, 0, y, F + 0.48, GREEN) for y in (1.15, 1.63)],
    *[b(0.03, 0.025, 0.4, x, y, F + 0.25, GREEN) for x in (-1.33, 1.33) for y in (1.15, 1.63)], b(2.6, 1.46, 0.02, 0, 0.67, F + 0.01, "#6b4a2e r0.9"), b(2.55, 0.02, 0.03, 0, 2.04, F + 0.05, GLOW), hit(2.75, 2.2, 0.54, 0, 0, F + 0.27),
    # Pea jacket, oilskins and sou'wester, on forms
    *[q for x, cloth in ((-0.88, PEA), (0.02, OILSKIN)) for q in (lathe([[0, 0], [0.2, 0], [0.19, 0.2], [0.155, 0.38], [0.18, 0.58], [0.2, 0.68], [0.13, 0.76], [0.06, 0.79], [0.055, 0.86], [0, 0.87]], x, 0.7, F + 0.23, cloth, 14), *[tube([[x + s * 0.17, 1.38, F + 0.23], [x + s * 0.235, 1.2, F + 0.24], [x + s * 0.22, 0.98, F + 0.31]], 0.05, cloth) for s in (-1, 1)], *[sph(0.022, 0.022, 0.014, x + 0.05, 1.02 + k * 0.1, F + 0.405, BRASS, 8) for k in range(4)])],
    lathe([[0, 0], [0.17, 0.01], [0.175, 0.025], [0.1, 0.06], [0.09, 0.12], [0.05, 0.16], [0, 0.17]], 0.02, 1.55, F + 0.22, OILSKIN, 14),
    lathe([[0, 0], [0.16, 0], [0.165, 0.012], [0.092, 0.018], [0.098, 0.14], [0, 0.145]], -0.88, 1.57, F + 0.23, "#17140f r0.5", 14), # A beaver hat
    *[q for x in (0.74, 0.94) for q in (b(0.09, 0.3, 0.1, x, 0.72, F + 0.2, "#1d1511 r0.4", r=0.03), b(0.095, 0.09, 0.23, x, 0.7, F + 0.26, "#1d1511 r0.4", r=0.03))],
    *[b(0.03, 0.5, 0.008, 1.12 + k * 0.05, 1.2, F + 0.08, "#8f7a55 r0.9") for k in range(3)], b(0.3, 0.012, 0.24, 0.84, 1.24, F + 0.18, OAK), coil(0.84, 1.25, F + 0.18, 0.09, 3), *[sph(0.03, 0.03, 0.02, 0.74 + k * 0.05, 1.5, F + 0.06, BRASS, 8) for k in range(5)]])
new("organ", [b(0.72, 0.62, 0.42, 0, 0.62, 0, "#4a2f22 r0.5"), b(0.78, 0.04, 0.48, 0, 0.6, 0, OAK), b(0.78, 0.05, 0.48, 0, 1.24, 0, OAK), b(0.6, 0.06, 0.36, 0, 1.29, 0, OAK), *[tube([[x, 0.6, z], [x * 1.1, 0, z * 1.15]], 0.022, OAK) for x in (-0.3, 0.3) for z in (-0.17, 0.17)],
    *[cyl(0.045, 0.16 + 0.05 * abs(i - 3), -0.24 + i * 0.08, 1.35, -0.06, PEWTER) for i in range(7)], b(0.66, 0.03, 0.03, 0, 1.42, -0.035, OAK), tube([[-0.36, 1.2, -0.16], [-0.42, 0.95, -0.24], [-0.3, 0.68, -0.22]], 0.012, "#3a2418 r0.8"), hit(0.8, 1.3, 0.5, 0, 0, 0)], script=SCRIPT + "organ")
new("brazier", [lathe([[0.1, 0], [0.17, 0.03], [0.25, 0.14], [0.27, 0.3], [0.275, 0.3], [0.265, 0.13], [0.18, 0.01], [0, 0.005]], 0, 0.42, 0, IRON, 16), *[tube([[0.17 * math.sin(a), 0.5, 0.17 * math.cos(a)], [0.27 * math.sin(a), 0.02, 0.27 * math.cos(a)]], 0.014, IRON, sides=6) for a in (0.5, 2.6, 4.7)],
    lathe([[0, 0], [0.22, 0], [0.2, 0.05], [0, 0.08]], 0, 0.6, 0, "#1b1310 r1", 14), lathe([[0, 0], [0.2, 0], [0.22, 0.035], [0.215, 0.035], [0.195, 0.008], [0, 0.008]], 0.0, 0.76, 0, "#1d1d1e r0.5 m0.6", 18), *[b(0.012, 0.05, 0.012, 0.19 * math.sin(a), 0.71, 0.19 * math.cos(a), IRON) for a in (0, 2.1, 4.2)],
    lathe([[0, 0], [0.42, 0], [0.38, 0.012], [0, 0.015]], 0, 0, 0, "#2f2b28 r1", 16), hit(0.56, 0.8, 0.56, 0, 0, 0)], script=SCRIPT + "brazier")
new("pump", [s(0.24, 1.35, 0.24, 0, 0, 0, "moby_beam"), b(0.3, 0.06, 0.3, 0, 1.35, 0, "moby_beam"), b(0.32, 0.12, 0.32, 0, 0, 0, "moby_beam"), snow(0.28, 0.28, 0, 1.4, 0, 0.07), *[b(0.26, 0.03, 0.26, 0, y, 0, IRON) for y in (0.3, 1.1)],
    tube([[0.1, 0.86, 0], [0.3, 0.88, 0], [0.36, 0.84, 0], [0.37, 0.78, 0]], 0.032, IRON), *icicles(0.2, 0.36, 0.84, 0, 5, 0.14)], script=SCRIPT + "pump")
new("trough", [s(1.5, 0.5, 0.05, 0, 0, 0.24, "moby_beam"), s(1.5, 0.5, 0.05, 0, 0, -0.24, "moby_beam"), s(0.05, 0.5, 0.5, -0.72, 0, 0, "moby_beam"), s(0.05, 0.5, 0.5, 0.72, 0, 0, "moby_beam"), hit(1.4, 0.4, 0.44, 0, 0, 0), *[b(1.56, 0.04, 0.02, 0, y, z, IRON) for y in (0.08, 0.4) for z in (0.27, -0.27)],
    b(1.42, 0.02, 0.44, 0, 0.4, 0, "#6f8792 r0.08"), *[b(q, 0.002, 0.006, x, 0.4205, z, "#c3d2d8 r0.3", turn=[0, a, 0]) for q, x, z, a in ((0.4, -0.2, 0.05, 20), (0.3, 0.05, -0.05, -50), (0.24, 0.2, 0.1, 75), (0.2, -0.42, -0.06, -30))], snow(0.5, 0.05, -0.4, 0.5, 0.24, 0.035), snow(0.7, 0.05, 0.3, 0.5, -0.24, 0.045), snow(0.34, 0.3, 0.5, 0.405, -0.06, 0.05), *icicles(-0.6, 0.6, 0.5, 0.28, 12, 0.16)])
new("elijah", [b(1.36, 0.72, 0.03, 0, 1.12, 0, TAR), b(1.44, 0.05, 0.05, 0, 1.82, 0.01, "moby_beam"), b(1.44, 0.05, 0.05, 0, 1.09, 0.01, "moby_beam"), *[b(0.05, 0.75, 0.05, x, 1.1, 0.01, "moby_beam") for x in (-0.7, 0.7)], snow(1.4, 0.06, 0, 1.86, 0.02, 0.04)], script=SCRIPT + "elijah")
new("snowballs", [sph(0.9, 0.46, 0.66, 0, -0.14, 0, SNOWY, 14), *[sph(0.1, 0.1, 0.1, x, y, z, SNOWY, 10) for x, y, z in ((0.05, 0.27, 0.02), (-0.06, 0.27, 0.05), (0, 0.27, -0.07), (0.0, 0.35, 0.01), (0.3, 0.12, 0.2), (-0.34, 0.1, 0.14))]], script=SCRIPT + "snowballs", merge=True)
new("snow_whale", [], script=SCRIPT + "snow_whale")
new("barrow", [], script=SCRIPT + "barrow")
new("crane", [s(0.34, 0.24, 0.34, 0, 0, 0, IRON), cyl(0.2, 2.5, 0, 0.24, 0, "moby_beam", solid=True), *[b(0.05, 0.42, 0.4, 0, 0.2, s_ * 0.2, IRON, turn=[s_ * 25, 0, 0]) for s_ in (-1, 1)], snow(0.24, 0.24, 0, 2.73, 0, 0.06)], script=SCRIPT + "crane")
new("icicle", [], script=SCRIPT + "icicle")
new("snow_street", [], script=SCRIPT + "snow", merge=False)
new("lane_sky", [b(3.98, 0.02, 9.9, 0, 3.86, 0, "moby_sky")], merge=False)
new("eaves", [b(9.9, 0.05, 0.9, 0, 3.32, F + 0.4, "#23211f r0.9", turn=[34, 0, 0]), b(9.9, 0.12, 0.44, 0, 3.02, F + 0.3, PAINT), b(9.9, 0.11, 0.86, 0, 3.37, F + 0.42, SNOWY, r=0.05, turn=[34, 0, 0]), b(9.9, 0.09, 0.09, 0, 3.06, F + 0.76, LEAD), *icicles(-4.9, 4.9, 3.07, F + 0.78, 46, 0.34)])
new("charity", [lathe([[0, 0], [0.2, 0], [0.24, 0.2], [0.25, 0.22], [0.23, 0.22], [0.19, 0.02], [0, 0.02]], 0, 0, 0, "#8a6a40 r0.95", 16), tube([[-0.235, 0.2, 0], [-0.2, 0.36, 0], [0, 0.42, 0], [0.2, 0.36, 0], [0.235, 0.2, 0]], 0.012, "#8a6a40 r0.95"),
    cyl(0.11, 0.18, -0.08, 0.1, 0.04, "#4c5a38 r0.2"), cyl(0.12, 0.03, -0.08, 0.28, 0.04, "#b9a981 r0.9"), cyl(0.13, 0.24, 0.09, 0.14, -0.05, "#a8564a r1", turn=[0, 0, 80]), *[tube([[0.03 + k * 0.012, 0.12, 0.1], [0.0 + k * 0.02, 0.42, 0.13 - k * 0.01]], 0.004, "#b5ab92 r0.9", sides=4) for k in range(5)],
    b(0.16, 0.05, 0.12, 0.08, 0.2, 0.1, "#1d1a18 r0.8", turn=[0, 20, 8]), hit(0.5, 0.4, 0.5, 0, 0, 0)])
new("crates", [b(0.8, 0.5, 0.55, 0, 0, 0, "moby_beam"), *[b(0.84, 0.05, 0.02, 0, y, 0.28, PINE) for y in (0.02, 0.43)], *[b(0.05, 0.5, 0.02, x, 0, 0.285, PINE) for x in (-0.38, 0.38)], b(0.56, 0.36, 0.42, 0.06, 0.5, -0.02, "moby_beam", turn=[0, 12, 0]), snow(0.5, 0.38, 0.06, 0.85, -0.02, 0.07), snow(0.2, 0.4, -0.3, 0.49, 0, 0.05), hit(0.84, 0.88, 0.56, 0, 0, 0)])
new("firewood", [q for level in range(4) for i in range(7 - level % 2) for q in [cyl(0.13, 0.5, (i - 3 + level % 2 * 0.5) * 0.14, -0.185 + level * 0.12, 0, ["moby_beam", "#5c4a36 r0.95"][(i + level) % 2], turn=[90, 0, 0])]] + [snow(0.9, 0.44, 0, 0.47, 0, 0.07), hit(1, 0.5, 0.5, 0, 0, 0)])
new("top_mast", [ # "This old top-mast looked not a little like a gallows."
    lathe([[0.15, 0], [0.13, 2.6], [0.1, 3.3], [0.09, 3.7], [0, 3.72]], 0, 0, 0, "moby_beam", 14), hit(0.28, 3, 0.28, 0, 0, 0), *[b(0.32, 0.05, 0.32, 0, y, 0, IRON, r=0.02) for y in (0.5, 2.9)], b(0.13, 0.12, 1.0, 0, 3.02, 0, "moby_beam"),
    *[b(1.25, 0.11, 0.1, 0.5, 3.14, z, "moby_beam") for z in (-0.42, 0.42)], *[b(0.012, 0.1, 0.09, -0.13, 3.145, z, PINE) for z in (-0.42, 0.42)], *[b(0.75, 0.07, 0.07, 0.42, 2.8, z * 0.6, "moby_beam", turn=[0, -z * 10, 42]) for z in (-0.42, 0.42)],
    *[snow(1.1, 0.1, 0.5, 3.24, z, 0.06) for z in (-0.42, 0.42)], snow(0.5, 0.5, 0, 0, 0, 0.09), *[tube([[0.14 * math.sin(a), 0.1 + 0.05 * k, 0.14 * math.cos(a)] for a in [i / 10 * math.tau for i in range(11)]], 0.018, ROPE, sides=5) for k in range(4)]])
new("sign", [], script=SCRIPT + "sign")
new("shells", [], script=SCRIPT + "shells")
new("door", [], script=SCRIPT + "door")

# The Try Pots
new("hearth", [s(0.45, 2.0, 0.85, -1.53, 0, 0, "moby_brick"), s(0.45, 2.0, 0.85, 1.53, 0, 0, "moby_brick"), b(3.5, 1.95, 0.85, 0, 1.95, 0, "moby_brick"), b(2.62, 1.95, 0.12, 0, 0, -0.36, "#17120f r1"), b(3.5, 0.06, 1.25, 0, 0, 0.2, GRANITE), b(3.7, 0.14, 1.05, 0, 1.84, 0.08, "moby_beam"), hit(3.5, 0.5, 0.5, 0, 0, -0.17),
    b(2.5, 0.04, 0.04, 0, 1.52, 0.1, IRON), *[tube([[x, 1.52, 0.1], [x, 1.18, 0.1], [x + 0.02, 1.14, 0.1], [x, 1.11, 0.1]], 0.012, IRON) for x in (-0.6, 0.6)],
    *[cyl(0.13, 0.8, x, 0.07 - 0.335 + dy, z, "#2a1a12 r1", turn=[0, 0, 90]) for x, dy, z in ((-0.5, 0, -0.05), (0.45, 0, -0.1), (0, 0.1, 0), (0.55, 0.1, 0.05), (-0.55, 0.1, 0.03), (-0.1, 0, 0.12))], b(2.1, 0.07, 0.5, 0, 0.06, 0, "#38302b r1", r=0.03),
    # Along the mantel
    *[cyl(0.06, 0.09, x, 1.98, 0.42, PEWTER) for x in (-1.5, -1.38)], lathe([[0, 0], [0.07, 0], [0.09, 0.06], [0.07, 0.14], [0.05, 0.17], [0.06, 0.19], [0, 0.19]], 1.4, 1.98, 0.42, CLAY, 12), b(0.05, 0.02, 0.5, 1.0, 1.98, 0.42, PEWTER, turn=[0, 80, 0])], script=SCRIPT + "pots")
new("counter", [ # The staff stand on its +z side
    s(6.2, 0.06, 0.66, 0, 0.94, 0, "moby_beam"), s(6.1, 0.94, 0.05, 0, 0, -0.26, "moby_board"), *[b(0.06, 0.94, 0.5, x, 0, 0, "moby_beam") for x in (-3.02, -1.5, 0, 1.5, 3.02)], *[b(1.46, 0.03, 0.46, x, y, 0, "moby_beam") for x in (-2.26, -0.75, 0.75, 2.26) for y in (0.1, 0.5)], hit(6.1, 0.9, 0.5, 0, 0, 0), b(6.2, 0.1, 0.07, 0, 0.12, -0.31, "moby_beam"),
    *[lathe([[0, 0], [0.05, 0], [0.09, 0.05], [0.085, 0.05], [0.045, 0.008], [0, 0.008]], -2.6 + (i % 4) * 0.21, 0.53 + (i // 4) * 0.018, 0.02, "#8a7d68 r0.4", 12) for i in range(12)], *cask(1.0, 0.13, 0.02, 0.15, 0.36, lying=False), *[cyl(0.16, 0.26, 2.0 + i * 0.22, 0.53, 0, [CLAY, "#5f5a50 r0.5"][i % 2]) for i in range(4)],
    # A crumb of the day's trade on top
    lathe([[0, 0], [0.14, 0], [0.17, 0.02], [0.165, 0.025], [0.135, 0.008], [0, 0.008]], 0.35, 1.0, -0.05, PEWTER, 16), *[b(0.075, 0.018, 0.075, 0.35 + dx, 1.01 + dy, -0.05 + dz, "#9c7a4b r0.95", r=0.006, turn=[0, a, 0]) for dx, dy, dz, a in ((-0.05, 0, 0.02, 10), (0.04, 0, -0.03, 40), (0, 0.018, 0.02, 70), (0.02, 0.036, 0, 20))]])
new("bowls", [], script=SCRIPT + "bowls")
new("mess_table", [s(2.3, 0.06, 0.8, 0, 0.7, 0, "moby_beam"), *[b(0.09, 0.7, 0.6, x, 0, 0, "moby_beam") for x in (-0.85, 0.85)], b(1.7, 0.09, 0.05, 0, 0.3, 0, "moby_beam"), hit(1.8, 0.7, 0.5, 0, 0, 0),
    # The relics of a recently concluded repast
    *[lathe([[0, 0], [0.045, 0], [0.085, 0.05], [0.08, 0.05], [0.042, 0.007], [0, 0.007]], x, 0.76, z, "#8a7d68 r0.4", 14) for x, z in ((-0.7, 0.2), (0.35, -0.22), (0.86, 0.16))], *[lathe([[0, 0], [0.11, 0], [0.13, 0.014], [0.125, 0.017], [0.105, 0.006], [0, 0.006]], x, 0.76, z, PEWTER, 16) for x, z in ((-0.2, 0.2), (0.6, 0.18))],
    *[q for x, z in ((-0.2, 0.2),) for q in (b(0.15, 0.006, 0.006, x, 0.772, z, BONE), *[b(0.004, 0.004, 0.05 - abs(k) * 0.006, x + k * 0.016, 0.774, z, BONE) for k in range(-4, 4)], b(0.03, 0.012, 0.024, x + 0.085, 0.77, z, BONE, r=0.005))],
    *[cyl(0.075, 0.1, x, 0.76, z, PEWTER) for x, z in ((-0.42, -0.16), (0.1, 0.12))], *[b(0.014, 0.006, 0.15, x, 0.762, z, PEWTER, turn=[0, a, 0]) for x, z, a in ((-0.56, 0.2, 15), (0.48, -0.2, -40), (0.75, 0.3, 80))], b(0.075, 0.018, 0.075, -0.05, 0.76, -0.2, "#9c7a4b r0.95", r=0.006), *[b(0.012, 0.006, 0.01, -0.3 + i * 0.09, 0.76, 0.03 + (i * 7 % 5) * 0.03, "#9c7a4b r0.95") for i in range(8)],
    cyl(0.09, 0.02, 0.05, 0.76, -0.06, BRASS), cyl(0.022, 0.13, 0.05, 0.78, -0.06, "#c9bd9c r0.6"), lathe([[0, 0], [0.008, 0.012], [0, 0.04]], 0.05, 0.915, -0.06, FLAME, 8)])
new("mess_bench", [s(2.1, 0.045, 0.3, 0, 0.42, 0, "moby_beam"), *[b(0.06, 0.42, 0.26, x, 0, 0, "moby_beam") for x in (-0.8, 0.8)], b(1.6, 0.07, 0.035, 0, 0.27, 0, "moby_beam")], seats=[{"at": [x, 0.465, 0], "size": [0.65, 0.6, 0.4]} for x in (-0.68, 0, 0.68)])
new("settle", [s(1.7, 0.05, 0.45, 0, 0.42, 0.03, "moby_beam"), s(1.7, 1.3, 0.04, 0, 0, -0.2, "moby_board"), b(1.7, 0.4, 0.03, 0, 0, 0.22, "moby_board"), *[prism([[-0.24, 0], [0.24, 0], [0.24, 0.62], [0.06, 0.74], [0.0, 1.3], [-0.24, 1.3]], 0.05, x, 0, 0, "moby_beam", turn=[0, -90, 0], solid=True) for x in (-0.86, 0.86)]], seats=[{"at": [x, 0.47, 0.05], "size": [0.75, 0.7, 0.5]} for x in (-0.42, 0.42)])
new("prep_table", [s(1.7, 0.06, 0.72, 0, 0.8, 0, "moby_beam"), *[b(0.08, 0.8, 0.08, x, 0, z, "moby_beam") for x in (-0.76, 0.76) for z in (-0.28, 0.28)], b(1.56, 0.03, 0.6, 0, 0.18, 0, "moby_beam"), hit(1.6, 0.8, 0.6, 0, 0, 0),
    *[lathe([[0, 0], [0.12, 0], [0.16, 0.2], [0.15, 0.21], [0.11, 0.02], [0, 0.02]], x, 0.21, 0, CLAY, 14) for x in (-0.5, -0.1)], b(0.4, 0.26, 0.4, 0.45, 0.21, 0, "#8a7c5e r1", r=0.09), b(0.12, 0.08, 0.12, 0.45, 0.45, 0, "#8a7c5e r1", r=0.03)], script=SCRIPT + "recipe")
new("dresser", [s(1.25, 0.85, 0.42, 0, 0, 0, "moby_board"), s(1.3, 0.05, 0.46, 0, 0.85, 0, "moby_beam"), *[b(0.05, 1.3, 0.26, x, 0.9, -0.08, "moby_beam") for x in (-0.62, 0.62)], *[b(1.2, 0.03, 0.24, 0, y, -0.08, "moby_beam") for y in (1.28, 1.64, 2.0)], b(1.35, 0.06, 0.32, 0, 2.2, -0.06, "moby_beam"), b(1.24, 1.3, 0.02, 0, 0.9, -0.2, "moby_board"),
    *[q for side in (-1, 1) for q in (b(0.55, 0.62, 0.02, side * 0.3, 0.12, 0.215, "moby_beam"), sph(0.03, 0.03, 0.03, side * 0.06, 0.45, 0.235, IRON, 8))],
    *[cyl(0.23, 0.012, -0.46 + i * 0.23, y + 0.145, -0.13, ["#8f8b7c r0.35", "#566a74 r0.35"][(i + k) % 2], turn=[78, 0, 0]) for k, y in enumerate((1.28, 1.64)) for i in range(5)],
    *[cyl(0.075, 0.09, -0.45 + i * 0.18, 2.03, -0.06, [CLAY, PEWTER, "#5f5a50 r0.5"][i % 3]) for i in range(6)], cyl(0.2, 0.05, 0.35, 0.9, 0.05, "#a07c48 r0.9"), cyl(0.26, 0.3, -0.35, 0.9, 0.02, "#6d675c r0.5"), cyl(0.27, 0.025, -0.35, 1.2, 0.02, OAK)])
new("harpoon_rack", [b(1.8, 0.1, 0.09, 0.08, 1.75, 0.05, "moby_beam"), b(1.8, 0.1, 0.14, 0.08, 0.12, 0.07, "moby_beam"), *[b(0.03, 0.05, 0.08, -0.65 + i * 0.26, 1.77, 0.13, "moby_beam") for i in range(6)]], script=SCRIPT + "harpoons")
herring = [b(3.0, 0.03, 0.03, 0, -0.03, 0, OAK)]
for i in range(15):
    x = -1.4 + i * 0.2 + dice.uniform(-0.03, 0.03)
    herring += [sph(0.045, 0.21, 0.02, x, -0.27, 0, "#8a6a35 r0.35", 10), prism([[-0.03, 0], [0.03, 0], [0, 0.045]], 0.005, x, -0.315, 0, "#5e4828 r0.6"), b(0.004, 0.05, 0.004, x, -0.07, 0, ROPE)]
new("herring", herring)
new("beams", [b(7.9, 0.24, 0.2, 0, 3.64, z, "moby_beam") for z in (-3.6, -1.2, 1.2, 3.6)] + [b(0.16, 0.14, 11.8, 0, 3.74, 0, "moby_beam")])
new("hanging_lamp", [tube([[0, 0, 0], [0, -0.75, 0]], 0.006, IRON, sides=5), tube([[-0.2, -0.95, 0], [-0.1, -0.78, 0], [0, -0.75, 0], [0.1, -0.78, 0], [0.2, -0.95, 0]], 0.008, IRON, sides=5), lathe([[0, 0], [0.05, 0], [0.09, 0.04], [0.09, 0.07], [0.02, 0.1], [0, 0.1]], 0, -1.08, 0, BRASS, 14), b(0.42, 0.012, 0.012, 0, -0.96, 0, IRON), *[tube([[s * 0.08, -1.02, 0], [s * 0.14, -1.0, 0], [s * 0.16, -0.97, 0]], 0.012, BRASS) for s in (-1, 1)],
    *[lathe([[0, 0], [0.011, 0.016], [0, 0.055]], s * 0.16, -0.965, 0, FLAME, 8) for s in (-1, 1)], lathe([[0.165, 0], [0.16, 0.004], [0.03, 0.066], [0, 0.066]], 0, -0.76, 0, "#3a3328 r0.6 m0.5", 16)])
new("shirt", [b(0.3, 0.05, 0.05, 0, 1.72, 0.03, OAK), lathe([[0, 0], [0.17, 0.02], [0.17, 0.3], [0.19, 0.55], [0.08, 0.64], [0.05, 0.66], [0, 0.66]], 0, 1.06, 0.1, PURPLE, 12), *[tube([[s * 0.15, 1.62, 0.1], [s * 0.21, 1.4, 0.11], [s * 0.2, 1.12, 0.12]], 0.045, PURPLE) for s in (-1, 1)]])
new("nets", [*[tube([[-0.9 + i * 0.2, 0.9, 0.02], [-0.88 + i * 0.2, 0.5, 0.05 + 0.03 * (i % 2)], [-0.8 + i * 0.17, 0.1 + 0.05 * (i % 3), 0.03]], 0.004, ROPE, sides=4) for i in range(10)], *[tube([[-0.92, 0.85 - i * 0.14, 0.03], [0, 0.72 - i * 0.14, 0.07], [0.92, 0.85 - i * 0.14, 0.03]], 0.004, ROPE, sides=4) for i in range(6)], *[sph(0.08, 0.08, 0.08, -0.85 + i * 0.28, 0.82, 0.05, "#6b5a3e r0.7", 8) for i in range(7)]])
new("oar", [cyl(0.045, 2.2, 0, 0, 0, "moby_deck"), b(0.15, 0.7, 0.025, 0, 2.0, 0, "moby_deck", r=0.012)])
new("jug", [lathe([[0, 0], [0.065, 0], [0.09, 0.07], [0.085, 0.13], [0.05, 0.19], [0.058, 0.23], [0.052, 0.23], [0.045, 0.19], [0, 0.17]], 0, 0, 0, "#8f8b7c r0.3", 16), tube([[0.055, 0.21, 0], [0.12, 0.2, 0], [0.12, 0.1, 0], [0.088, 0.08, 0]], 0.009, "#8f8b7c r0.3"), b(0.03, 0.008, 0.036, -0.062, 0.222, 0, "#8f8b7c r0.3", r=0.003), *[ringed(0.09, 0.07, 0, 0, 0, "#566a74 r0.35", w=0.012)]])
new("necklace", [b(0.05, 0.2, 0.05, 0, 0, 0, OAK), b(0.16, 0.015, 0.12, 0, 0, 0, OAK), sph(0.07, 0.07, 0.07, 0, 0.18, 0, OAK, 10), *[sph(0.022, 0.026, 0.022, math.sin(a) * 0.085, 0.14 + math.cos(a) * 0.075 - 0.013, 0.035 + 0.01 * math.cos(a), BONE, 8) for a in [i / 22 * math.tau for i in range(22)]]])
new("tub", [lathe([[0, 0.05], [0.28, 0.05], [0.3, 0], [0.34, 0.42], [0.32, 0.42], [0.29, 0.1], [0, 0.1]], 0, 0, 0, "moby_beam", 16), *[lathe([[0.3, 0], [0.32 + k, 0], [0.325 + k, 0.03], [0.3, 0.03]], 0, y, 0, IRON, 16) for y, k in ((0.08, 0), (0.3, 0.016))], cyl(0.6, 0.01, 0, 0.3, 0, "#3a4a4c r0.1"), hit(0.6, 0.42, 0.6, 0, 0, 0), *[sph(0.12, 0.05, 0.07, x, 0.29, z, SHELL, 8) for x, z in ((0.1, 0.05), (-0.1, 0.1), (-0.05, -0.12), (0.14, -0.1), (0, 0))]])

# The counting house
new("desk", [s(1.95, 0.05, 1.0, 0, 0.74, 0, "moby_beam"), *[s(0.5, 0.72, 0.9, x, 0.02, 0, "moby_beam") for x in (-0.7, 0.7)], b(1.75, 0.012, 0.84, 0, 0.782, 0, "#2c3a31 r0.9"), *[q for x in (-0.7, 0.7) for y in (0.1, 0.31, 0.52) for z in (-1, 1) for q in (b(0.42, 0.18, 0.02, x, y, z * 0.455, OAK), sph(0.03, 0.03, 0.03, x, y + 0.075, z * 0.475, BRASS, 8))],
    cyl(0.12, 0.014, -0.05, 0.794, -0.16, BRASS), lathe([[0, 0], [0.045, 0], [0.05, 0.03], [0.03, 0.055], [0.025, 0.055], [0, 0.05]], 0.0, 0.808, -0.16, "#1b2a33 r0.15", 12), cyl(0.05, 0.05, -0.12, 0.794, -0.16, PEWTER), b(0.32, 0.03, 0.24, 0.62, 0.794, -0.2, "#5b2f20 r0.7", r=0.006), b(0.3, 0.004, 0.225, 0.62, 0.825, -0.2, PAPER), b(0.24, 0.045, 0.17, -0.74, 0.794, -0.28, "#1d1a18 r0.7", r=0.008)], script=SCRIPT + "articles")
def chair(back, seat="moby_beam", carved=False):
    out = [s(0.5, 0.05, 0.48, 0, 0.44, 0, seat), *[b(0.05, 0.44, 0.05, x, 0, z, "moby_beam") for x in (-0.21, 0.21) for z in (-0.2, 0.2)], *[s(0.05, back - 0.44, 0.05, x, 0.46, -0.21, "moby_beam", turn=[-4, 0, 0]) for x in (-0.21, 0.21)], b(0.5, 0.12, 0.04, 0, back - 0.08, -0.245, "moby_beam", r=0.015)]
    if carved: # "Wriggling all over with curious carving", seated on whalebone
        out += [*[tube([[-0.2 + i * 0.1, 0.52, -0.22], [-0.17 + i * 0.1, 0.68, -0.21], [-0.22 + i * 0.1, 0.82, -0.23], [-0.18 + i * 0.1, back - 0.06, -0.24]], 0.014, OAK) for i in range(5)], *[tube([[x, 0.66, 0.2], [x * 1.12, 0.7, 0.02], [x, 0.72, -0.2]], 0.025, "moby_beam") for x in (-0.24, 0.24)], *[tube([[x, 0.46, 0.2], [x * 1.05, 0.56, 0.23], [x, 0.66, 0.2]], 0.02, "moby_beam") for x in (-0.24, 0.24)],
            *[b(0.44, 0.012, 0.04, 0, 0.488, -0.18 + i * 0.06, "#17140f r0.4") for i in range(7)]]
    else: out += [b(0.03, back - 0.5, 0.02, x, 0.48, -0.225, "moby_beam", turn=[-3, 0, 0]) for x in (-0.12, 0, 0.12)]
    return out
new("chair_peleg", chair(1.1, carved=True), seats=[{"at": [0, 0.5, 0.02], "size": [0.5, 0.7, 0.5]}])
new("chair_bildad", chair(1.25) + [b(0.03, 0.03, 0.03, 0.21, 1.2, -0.27, OAK), lathe([[0, 0], [0.19, 0], [0.2, 0.012], [0.095, 0.02], [0.09, 0.11], [0.05, 0.125], [0, 0.125]], 0.2, 1.14, -0.3, "#4b463d r1", 18, turn=[-70, 0, 0])], seats=[{"at": [0, 0.5, 0.02], "size": [0.5, 0.7, 0.5]}])
wig = [lathe([[0, 0], [0.92, 0], [0.92, 0.02], [0, 0.02]], 0, 0, 0, "#8f8468 r1", 24)]
for i in range(26): # "A circle of these slabs laced together", ten feet high, with a gap for a door
    a = math.radians(38 + i * 284 / 25)
    lean, long = 17.2, 2.86
    bx, bz = math.sin(a) * 0.86, math.cos(a) * 0.86
    wig += [prism([[-0.115, 0], [0.115, 0], [0.022, long], [-0.022, long]], 0.014, bx * 0.51, 0.0, bz * 0.51, ["#1b1a18 r0.35", "#26231f r0.4", "#141413 r0.35"][i % 3], turn=[-lean, math.degrees(a), 0])]
for y, r in ((0.5, 0.725), (1.15, 0.525), (1.8, 0.325)):
    wig += [tube([[math.sin(math.radians(38 + i * 284 / 24)) * r, y, math.cos(math.radians(38 + i * 284 / 24)) * r] for i in range(25)], 0.011, ROPE, sides=5)]
wig += [tube([[math.sin(i * 0.7) * 0.03, 2.7, math.cos(i * 0.7) * 0.03], [math.sin(i * 0.7) * 0.08, 2.95, math.cos(i * 0.7) * 0.08], [math.sin(i * 0.7) * 0.17, 2.98 - 0.04 * (i % 3), math.cos(i * 0.7) * 0.17]], 0.005, "#3a332a r1", sides=4) for i in range(18)]
wig += [hit(0.36, 1.9, 0.1, math.sin(math.radians(a)) * 0.74, 0, math.cos(math.radians(a)) * 0.74) | {"turn": [0, a, 0]} for a in range(50, 320, 24)]
new("wigwam", wig)
new("mail", [b(1.9, 1.3, 0.03, 0, 0.75, -0.14, "moby_board"), *[b(1.9, 0.035, 0.3, 0, y, 0, "moby_beam") for y in (0.75, 1.38, 2.02)], *[b(0.035, 1.3, 0.3, -0.93 + i * 0.372, 0.75, 0, "moby_beam") for i in range(6)], b(2.0, 0.07, 0.36, 0, 2.05, 0, "moby_beam"), s(1.9, 0.045, 0.5, 0, 0.7, 0.1, "moby_beam"), *[b(0.07, 0.7, 0.07, x, 0, z, "moby_beam") for x in (-0.88, 0.88) for z in (-0.08, 0.28)], hit(1.9, 0.72, 0.42, 0, 0, 0.05)], script=SCRIPT + "mail")
new("press", [s(0.6, 0.05, 0.5, 0, 0.75, 0, "moby_beam"), *[b(0.05, 0.75, 0.05, x, 0, z, "moby_beam") for x in (-0.25, 0.25) for z in (-0.2, 0.2)], b(0.5, 0.03, 0.4, 0, 0.2, 0, "moby_beam"), hit(0.5, 0.7, 0.4, 0, 0, 0), b(0.36, 0.035, 0.3, 0, 0.8, 0, IRON, r=0.01), *[tube([[x, 0.82, 0], [x, 1.02, 0], [x * 0.6, 1.1, 0], [0, 1.12, 0]], 0.02, IRON) for x in (-0.16, 0.16)], cyl(0.07, 0.07, 0, 1.08, 0, IRON), *[b(0.26, 0.05, 0.2, 0, 0.23 + i * 0.05, 0, ["#5b2f20 r0.8", "#24323a r0.8", "#6b5a3a r0.8"][i], turn=[0, i * 9, 0]) for i in range(3)]], script=SCRIPT + "press")
new("safe", [s(0.72, 0.06, 0.6, 0, 0, 0, IRON), s(0.05, 0.9, 0.56, -0.33, 0.06, 0, "#23292b r0.6 m0.4"), s(0.05, 0.9, 0.56, 0.33, 0.06, 0, "#23292b r0.6 m0.4"), s(0.71, 0.06, 0.56, 0, 0.96, 0, "#23292b r0.6 m0.4"), s(0.66, 0.9, 0.04, 0, 0.06, -0.26, "#23292b r0.6 m0.4"), b(0.62, 0.02, 0.46, 0, 0.5, -0.02, "#23292b r0.6 m0.4"), *[sph(0.03, 0.03, 0.02, x, y, 0.28, BRASS, 6) for x in (-0.33, 0.33) for y in (0.12, 0.35, 0.6, 0.85)],
    *[b(0.2, 0.05, 0.28, -0.14, 0.52 + i * 0.052, 0, ["#5b2f20 r0.8", "#24323a r0.8", "#6b5a3a r0.8", "#4b463d r0.8"][i % 4], turn=[0, i * 5, 0]) for i in range(5)], b(0.26, 0.16, 0.2, 0.05, 0.06, 0.0, "moby_beam"), *[lathe([[0, 0], [0.05, 0], [0.065, 0.05], [0.03, 0.09], [0.04, 0.12], [0, 0.11]], x, 0.06, z, "moby_canvas_loose", 10) for x, z in ((-0.2, 0.05), (-0.18, -0.12))]], script=SCRIPT + "safe")
new("globe", [*[b(0.05, 0.6, 0.05, math.sin(a) * 0.2, 0, math.cos(a) * 0.2, "moby_beam", turn=[0, math.degrees(a), 0]) for a in (0, 1.57, 3.14, 4.71)], lathe([[0.27, 0], [0.33, 0], [0.33, 0.03], [0.27, 0.03]], 0, 0.8, 0, "moby_beam", 24), *[tube([[math.sin(a) * 0.2, 0.58, math.cos(a) * 0.2], [math.sin(a) * 0.3, 0.8, math.cos(a) * 0.3]], 0.018, "moby_beam") for a in (0, 1.57, 3.14, 4.71)], b(0.4, 0.03, 0.05, 0, 0.15, 0, "moby_beam"), b(0.05, 0.03, 0.4, 0, 0.15, 0, "moby_beam"), hit(0.6, 0.85, 0.6, 0, 0, 0)], script=SCRIPT + "globe")
new("clerk_desk", [b(0.72, 0.045, 0.56, 0, 1.0, 0, "moby_beam", turn=[12, 0, 0]), b(0.7, 0.16, 0.5, 0, 0.86, 0, "moby_beam"), *[b(0.05, 0.88, 0.05, x, 0, z, "moby_beam") for x in (-0.31, 0.31) for z in (-0.2, 0.2)], b(0.62, 0.04, 0.05, 0, 0.2, 0.2, "moby_beam"), hit(0.7, 1.0, 0.5, 0, 0, 0)])
new("stool", [cyl(0.32, 0.05, 0, 0.66, 0, "moby_beam", solid=True), *[tube([[math.sin(a) * 0.1, 0.67, math.cos(a) * 0.1], [math.sin(a) * 0.19, 0, math.cos(a) * 0.19]], 0.017, "moby_beam") for a in (0.8, 2.4, 3.9, 5.5)], tube([[math.sin(i / 12 * math.tau) * 0.155, 0.25, math.cos(i / 12 * math.tau) * 0.155] for i in range(13)], 0.01, "moby_beam", sides=5)], seats=[{"at": [0, 0.71, 0], "size": [0.36, 0.8, 0.36]}])


def half_model(long, tone, mat2):
    """A half model as builders made them: boards the shape of each waterline, pinned one on the other."""
    out = [b(long + 0.14, 0.3, 0.015, 0, 0, 0.007, OAK)]
    for i, (wide, back, fore) in enumerate(((0.012, 0.9, 0.84), (0.034, 0.93, 0.9), (0.05, 0.96, 0.94), (0.058, 0.99, 0.97), (0.062, 1, 1))):
        pts = [[-long / 2 * back, 0], [long / 2 * fore, 0], [long / 2 * fore * 0.93, wide * 0.35], [long / 2 * fore * 0.72, wide * 0.8], [long * 0.1, wide], [-long * 0.28, wide * 0.94], [-long / 2 * back * 0.9, wide * 0.62], [-long / 2 * back, wide * 0.3]]
        out.append(prism(pts, 0.034, 0, 0.05 + i * 0.034 - wide / 2 + 0.017, 0.015 + wide / 2, tone if i > 2 else mat2, turn=[90, 0, 0]))
    return out + [b(long * 0.97, 0.008, 0.05, 0, 0.222, 0.04, BONE)] + [cyl(0.01, 0.055, x * long, 0.226, 0.028, OAK) for x in (-0.28, 0.02, 0.3)] + [tube([[long * 0.48, 0.226, 0.02], [long * 0.6, 0.26, 0.02]], 0.004, OAK)]
new("half_model", half_model(0.95, "#1d1f1e r0.4", "#7a4a34 r0.5")); new("half_model_small", half_model(0.7, "#3a2f22 r0.4", "#8b7a58 r0.5"))
new("counting_beams", [b(7.9, 0.2, 0.18, 0, 3.68, z, "moby_beam") for z in (-1.1, 1.1)] + [b(7.9, 0.1, 0.03, 0, 0.0, s * 2.07, "moby_beam") for s in (-1, 1)] + [b(7.9, 0.06, 0.05, 0, 1.0, -2.06, "moby_beam")] + [b(0.16, 3.72, 0.16, 3.9, 0, z, "moby_beam") for z in (-2.05, 2.05)])
new("snuff_lamp", [lathe([[0, 0], [0.07, 0], [0.075, 0.012], [0.02, 0.03], [0.016, 0.12], [0.05, 0.15], [0.055, 0.19], [0.03, 0.22], [0, 0.225]], 0, 0, 0, BRASS, 16)], script=SCRIPT + "lamp")

LANE_W, LANE_E = 8.0, 12.0


def place():
    q = []
    def put(id, kind, x, z, yaw=0, y=None, **k): q.append(P(f"town_{id}", kind if kind == "document" else f"moby_town_{kind}", x, z, yaw, y, **k))
    def look(id, x, z, y, prompt, text, size, yaw=0, sound="", **k): put(id, "look", x, z, yaw, y, prompt=prompt, text=text, size=size, noise=sound, **k)
    def paper(id, text, x, z, yaw, y, **k): put(id, "document", x, z, yaw, y, text=f"moby_town/{text}", **k)
    # Fronts
    put("front_inn", "front_inn", -14, 1.3); put("front_core", "front_core", 0, 1.3); put("front_counting", "front_counting", 16, 1.3)
    put("front_chapel", "front_chapel", LANE_W, -10, 90); put("front_chowder", "front_chowder", LANE_E, -9, -90); put("front_office", "front_office", LANE_E, -0.85, -90)
    put("eaves_east", "eaves", LANE_E, -10, -90); put("eaves_west", "eaves", LANE_W, -10, 90); put("lane_sky", "lane_sky", 10, -10)
    for i, x in enumerate((-17.4, -12.7, -5.3, 5.3, 12.7, 18.9)): put(f"post_{i + 1}", "post", x, 3.62)
    put("gallery_edge", "gallery_edge", 0, 3.6)
    put("snow", "snow_street", 0, 0)
    put("spouter_sign", "sign", -10.6, 1.38, 0, 3.32, what="spouter"); put("counting_sign", "sign_board", 16, 1.4, 0, 2.95, picture="counting", width=3.0)
    put("chapel_sign", "sign_board", LANE_W + 0.225, -8.8, 90, 2.75, picture="chapel", width=1.9); put("outfits_sign", "sign_board", -5.4, 1.4, 0, 2.72, picture="outfits", width=2.7)
    put("pots_board", "sign_board", LANE_E - 0.1, -12, -90, 2.62, picture="try_pots", width=1.5); put("finger_post", "finger_post", 7.55, 1.42)
    # The wharf
    put("casks_west", "casks", -18.7, 3.75); put("crane", "crane", -15.2, 3.75); put("casks_inn", "casks_two", -12.6, 1.8); put("bench_inn", "bench", -16.1, 1.72)
    put("quay_rope_west", "quay_rope_west", -14.5, 4.35); put("quay_rope_east", "quay_rope_east", 6.3, 4.35)
    put("bollard_1", "bollard", -10.55, 4.0); put("spars", "spars", -12.75, 4.03); put("bollard_2", "bollard", -3.2, 4.0); put("bollard_3", "bollard", 3.2, 4.0); put("bollard_4", "bollard", 11.4, 4.0)
    put("charity", "charity", -6.7, 3.95); look("charity_look", -6.7, 3.95, 0.25, "Look in Aunt Charity's basket", "A jar of pickles for the steward’s pantry. A bunch of quills for the chief mate’s desk. A roll of flannel for the small of some one’s rheumatic back.", [0.5, 0.5, 0.5])
    put("barrow", "barrow", -7.3, 2.05, 90)
    put("outfitter", "outfitter", -5.4, 1.3); look("outfitter_look", -5.0, 1.93, 1.35, "Look in the window", "He orders bell-buttons to his waistcoats; straps to his canvas trowsers. Ah, poor Hay-Seed!", [1.6, 1.0, 0.1]); put("outfitter_card", "print", -4.46, 1.73, 0, 0.9, picture="ticket", width=0.36, lit=0.3)
    put("organ", "organ", -2.85, 1.85); put("bench_fire", "bench", 3.3, 1.72); put("brazier", "brazier", 2.15, 1.95)
    put("pump", "pump", 5.48, 1.78); put("trough", "trough", 6.55, 1.75); put("elijah", "elijah", 6.5, 1.4)
    look("trough_look", 6.55, 1.75, 0.46, "Knock on the ice", "Frozen to the bottom. Something has scratched the date in it, but not the year.", [1.4, 0.14, 0.44], sound="moby_town_ice_knock")
    put("snowballs", "snowballs", 6.4, 3.95); put("anchors", "anchors", 14.4, 3.72); put("snow_whale", "snow_whale", 17.1, 3.5); put("harpoon_fence", "harpoon_fence", 16, 1.85)
    put("crates", "crates", 8.9, 3.95); put("sled", "sled", 19.35, 2.2, 14)
    for i, (text, x, y) in enumerate((("bill_fates", 4.15, 1.62), ("bill_pequod", 4.62, 1.7))): paper(f"bill_{i + 1}", text, x, 1.406, 0, y, standing=True, fixed=True)
    paper("bill_3", "bill_devil_dam", -1.45, 1.406, 0, 1.7, standing=True, fixed=True); paper("bill_4", "bill_tit_bit", -1.9, 1.406, 0, 1.62, standing=True, fixed=True)
    look("dog_look", 1.1, 3.2, 0.05, "Look at the tracks", "A dog came along the wharf, and stopped here. That is all it did.", [0.5, 0.12, 0.6])
    look("shells_look", 11.0, -8.4, 0.04, "Look at the tracks", "A cow went by, with each foot in a cod’s head.", [0.9, 0.1, 1.2])
    put("icicle", "icicle", -13.45, 1.47, 0, 2.3)
    # The lane
    put("top_mast", "top_mast", 11.62, -6.35, 180); put("pots_sign", "sign", 10.95, -6.35, 0, 3.14, what="pots"); put("red_lamp", "sign", LANE_E - 0.42, -8, 0, 2.64, what="lamp")
    put("shells", "shells", 11.1, -7.8); put("sword_fish", "door", LANE_W, -13.35, 90, what="sword_fish"); put("sword_fish_sign", "sign_board", LANE_W + 0.12, -13.35, 90, 2.62, picture="sword_fish", width=1.0)
    put("firewood", "firewood", 11.55, -14.55); put("casks_lane", "casks_two", 11.45, -10.35, -90); put("bench_lane", "bench", 8.42, -11.3, 90); paper("chapel_notice", "chapel_notice", LANE_W + 0.106, -7.35, 90, 1.6, standing=True, fixed=True)
    put("plate", "print", LANE_E - 0.115, -1.8, -90, 1.56, picture="counting", width=0.3)
    # The Try Pots
    put("hearth", "hearth", 16, -14.5); put("counter", "counter", 16.85, -11.3, 180)
    put("bowls", "bowls", 14.35, -11.25, 0, 1.0); put("milk", "jug", 15.85, -11.35, 0, 1.0); look("milk_look", 15.85, -11.35, 1.12, "Taste the milk", "There was a fishy flavor to the milk, too, which I could not at all account for.", [0.24, 0.26, 0.24], sound="moby_town_sip")
    paper("accounts", "accounts", 18.2, -11.25, 0, 1.03); put("necklace", "necklace", 19.2, -11.35, 0, 1.0); look("necklace_look", 19.2, -11.3, 1.14, "Try on the necklace", "Codfish vertebra, polished. It is cold, and then it is not.", [0.26, 0.3, 0.2], sound="moby_town_beads")
    put("counter_lamp", "snuff_lamp", 17.3, -11.4, 0, 1.0); put("slate", "print", 16.6, -11.3, 0, 2.45, picture="slate", width=0.7, chains=True)
    put("harpoon_rack", "harpoon_rack", 12.08, -10.0, 90); put("rule", "sign_board", 12.1, -10.0, 90, 2.68, picture="rule", width=1.05)
    put("dresser", "dresser", 12.32, -13.95, 90); put("prep_table", "prep_table", 19.55, -13.3, -90); paper("recipe", "recipe", 19.84, -13.3, -90, 1.62, standing=True, fixed=True)
    put("biscuit_barrel", "barrels", 13.4, -14.55); put("tub", "tub", 18.4, -14.55)
    for i, z in enumerate((-8.6, -5.6)):
        put(f"table_{i + 1}", "mess_table", 16.9, z); put(f"mess_bench_{i + 1}a", "mess_bench", 16.9, z - 0.66); put(f"mess_bench_{i + 1}b", "mess_bench", 16.9, z + 0.66, 180); put(f"lamp_{i + 1}", "hanging_lamp", 16.9, z, 0, 3.5)
    put("beams", "beams", 16, -9); put("herring_1", "herring", 17.8, -10.2, 0, 3.4); put("herring_2", "herring", 14.0, -12.6, 0, 3.4)
    put("cow", "print", 16.4, -3.09, 180, 1.75, picture="cow", width=1.05, framed=True, note="Hosea’s brindled cow, looking very slip-shod."); put("nantucket", "print", 14.2, -3.09, 180, 2.0, picture="nantucket", width=0.62, framed=True, note="Nantucket! Take out your map and look at it.")
    put("settle", "settle", 14.2, -3.36, 180); put("scold", "door", 18.95, -3.08, 180, what="scold"); put("shirt", "shirt", 17.75, -3.08, 180); put("nets", "nets", 19.84, -8.1, -90, 1.7); put("oar_1", "oar", 19.78, -5.5, -86, 0); put("oar_2", "oar", 19.78, -5.72, -92, 0)
    # The counting house
    put("desk", "desk", 16.0, -1.15); put("chair_peleg", "chair_peleg", 16.55, -2.1); put("chair_bildad", "chair_bildad", 15.35, -2.15); put("wigwam", "wigwam", 18.75, 0.15, -100); put("wigwam_chair", "chair_peleg", 18.95, 0.13, -95)
    put("mail", "mail", 13.75, -2.75); put("safe", "safe", 19.45, -2.55); put("chart", "print", 16.1, -2.91, 0, 1.95, picture="chart", width=1.5, framed=True, note="The Line runs through the middle of it. So does a dotted one, in ink.")
    put("model_1", "half_model", 17.95, -2.92, 0, 1.45); put("model_2", "half_model", 17.95, -2.92, 0, 1.85); put("model_3", "half_model_small", 17.95, -2.92, 0, 2.25)
    put("press", "press", 14.3, 0.92, 180); put("clerk_desk", "clerk_desk", 16.0, 0.98, 180); put("stool", "stool", 15.3, 0.85); put("globe", "globe", 12.6, 0.8, 115); put("counting_beams", "counting_beams", 16, -0.85)
    paper("stores", "stores", 16.0, 0.94, 180, 1.075); paper("bible", "bible", 15.27, -1.4, 0, 0.845); paper("tract", "tract", 15.45, -0.92, 14, 0.795); paper("lading", "lading", 16.7, -0.86, -10, 0.795); put("desk_lamp", "snuff_lamp", 16.12, -1.4, 0, 0.79)

    lights = [Lt(f"town_{id}", x, z, y, (0.2, 0.2), e, r, c, panel=False) for id, x, z, y, e, r, c in (
        *[(f"street_{i + 1}", x, 4.0, 2.4, 1.3, 7, OIL) for i, x in enumerate((-17.4, -12.7, -5.3, 5.3, 12.7, 18.9))], ("window", -5.4, 2.1, 1.7, 0.7, 3.5, OIL), ("lane_dusk", 10, -11.5, 3.5, 0.9, 8, DUSK), ("lane_lamp", 11.3, -8, 2.3, 0.9, 5, "#ff6a48"), ("sword_fish", 8.6, -13.35, 1.7, 0.6, 3.5, "#ff5a40"), ("pots", 9.9, -6.4, 1.7, 0.7, 3, OIL), ("lane_mouth", 11.4, 0.4, 2.8, 0.8, 5, OIL),
        ("table_1", 16.9, -8.6, 2.3, 1.5, 6.5, OIL), ("table_2", 16.9, -5.6, 2.3, 1.5, 6.5, OIL), ("kitchen", 16.6, -12.4, 2.6, 1.2, 6, OIL), ("pots_door", 13.2, -8, 2.6, 0.6, 5, OIL), ("bar", 13.4, -12.8, 2.5, 0.8, 4.5, OIL),
        ("desk", 16.0, -0.5, 2.6, 1.2, 5.5, OIL), ("mail", 13.7, -1.5, 2.4, 0.9, 4, OIL), ("wigwam", 18.3, -0.9, 2.3, 0.7, 4, OIL))]
    return {"props": on(WHARF, *q), "lights": on(WHARF, *lights)}


def V(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "level": 55, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
VIEWS = [V("arrival", 0.3, 1.9, 205, 0), V("west", -3.5, 2.7, 82, 0), V("east", 3.0, 3.0, 285, 0), V("inn", -13.4, 3.4, 330, 8), V("crane", -11.5, 2.4, 105, 2), V("shop", -5.4, 3.5, 0, 0), V("organ", -2.7, 3.4, 5, -4), V("pump", 5.4, 3.3, 345, -4), V("whale", 14.6, 2.9, 245, -14),
    V("counting_front", 15.4, 4.1, 350, 8), V("lane", 11.0, 0.6, 5, 2), V("pots", 9.0, -7.9, 303, 24), V("lane_back", 10.2, -14, 170, 0), V("sword_fish", 10.8, -11.6, 60, 0), V("chowder", 12.8, -4.2, 325, -4), V("hearth", 14.0, -12.6, 330, -8), V("counter", 16.4, -9.6, 0, -8), V("cow", 16.6, -6.6, 200, 2),
    V("harpoons", 14.0, -9.6, 95, 0), V("counting", 12.7, -0.2, 285, -4), V("desk", 16.0, 0.35, 0, -20), V("wigwam", 16.6, -0.6, 262, 0), V("mail", 13.7, -1.0, 0, -4), V("kitchen", 17.4, -12.3, 290, -10), V("tracks", 1.0, 4.0, 20, -42)]
