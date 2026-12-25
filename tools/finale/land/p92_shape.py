"""The open book of 92 as a surface: where a place of the page lies in the level.

A place on the page is (s, t) in meters along the vellum: s to the right, t down the page. `page(s, t)`
gives (x, y, z). The middle is flat. The page falls into the gutter at the left, and its other
edges rise and curl like waves. More leaves stand or curl behind it.
"""
import numpy as np

S = (-49.0, 74.0)
T = (-68.0, 78.0)
FOOT = 0.0 # The height of the flat middle.
CREST = 16.4 # Of the top edge, where the way on stands.
GATE = (0.0, CREST, -45.6) # The way on, facing south.
BACK = (0.0, 9.0, 47.6) # The way back, facing north.
POOL = (0.0, 14.6) # The ink.
SUN = np.array([0.78, 0.60, 0.24]) / np.linalg.norm([0.78, 0.60, 0.24])
EAGLE = (0.0, 52.0, -92.0)


def ease(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def walk(angles, step):
    """Follows a line whose steepness is given at each step. Gives how far along and how high it is."""
    return np.concatenate([[0], np.cumsum(np.cos(angles[:-1]) * step)]), np.concatenate([[0], np.cumsum(np.sin(angles[:-1]) * step)])


def table(angle_of, longest, across, step=0.1):
    """walk() for many lines side by side: arrays [along, across]."""
    d = np.arange(0, longest + step, step)
    a = np.broadcast_to(angle_of(d[:, None], across[None, :]), (len(d), len(across)))
    out = np.vstack([np.zeros(len(across)), np.cumsum(np.cos(a[:-1]) * step, 0)])
    up = np.vstack([np.zeros(len(across)), np.cumsum(np.sin(a[:-1]) * step, 0)])
    return d, out, up


def look_up(d, tab, dist, i, f):
    """Reads such a table at distances, between two of its lines."""
    k = np.clip(dist / (d[1] - d[0]), 0, len(d) - 1.001)
    j = k.astype(int)
    g = k - j
    a = tab[j, i] * (1 - g) + tab[j + 1, i] * g
    b = tab[j, i + 1] * (1 - g) + tab[j + 1, i + 1] * g
    return a * (1 - f) + b * f


ACROSS = np.linspace(-60, 90, 301)


def north(d, s):
    """The top of the page. In the middle it ends in a level crest, at the sides it rises on and curls."""
    side = ease(13, 40, np.abs(s - 1)) # 0 at the gate, 1 far from it.
    steep = np.radians(58)
    a = ease(0, 14, d) * steep
    level = a * (1 - ease(20.2, 30.2, d)) - ease(37.5, 47, d) * np.radians(150)
    high = np.radians(58 + 10 * np.sin(s * 0.11)) * ease(0, 14, d) - ease(27, 47, d) * np.radians(200 + 30 * np.sin(s * 0.09 + 1))
    return level * (1 - side) + high * side


def south(d, s):
    """The foot of the page, a slope to walk on, a ledge, and a tall curl behind it."""
    a = np.radians(23) * (ease(0, 9, d) - ease(20.0, 29.0, d))
    wave = np.radians(118 + 22 * np.sin(s * 0.08 + 0.6)) * ease(33.5, 50, d) + np.radians(80) * ease(48, 56, d)
    side = ease(16, 40, np.abs(s))
    return a + wave + side * np.radians(16) * ease(2, 18, d) * (1 - ease(20, 33, d))


def east(d, t):
    """The outer edge, a wave that turns back in."""
    wave = 0.5 + 0.5 * np.sin(t * 0.075 + 0.8)
    return np.radians(84 - 14 * wave) * ease(0, 20 + 4 * wave, d) + np.radians(120 + 50 * wave) * ease(17 + 5 * wave, 34, d)


def west(d, t):
    """Down into the gutter, never too steep to walk back up."""
    return -np.radians(34) * ease(0, 8, d) + np.radians(34) * ease(13, 18, d)


D_N, OUT_N, UP_N = table(north, 60, ACROSS)
D_S, OUT_S, UP_S = table(south, 64, ACROSS)
D_E, OUT_E, UP_E = table(east, 40, ACROSS)
D_W, OUT_W, UP_W = table(west, 22, ACROSS)
UP_N[:] = UP_N * CREST / UP_N[np.argmin(np.abs(D_N - 32)), np.argmin(np.abs(ACROSS - 0))]
UP_S[:] = UP_S * BACK[1] / UP_S[np.argmin(np.abs(D_S - 31)), np.argmin(np.abs(ACROSS - 0))]
NORTH, SOUTH, EAST, WEST = -20.0, 21.0, 38.0, -31.0 # Where the page begins to bend.


def page(s, t):
    s, t = np.broadcast_arrays(np.asarray(s, float), np.asarray(t, float))
    k = np.clip((s - ACROSS[0]) / (ACROSS[1] - ACROSS[0]), 0, len(ACROSS) - 1.001)
    i, f = k.astype(int), k - k.astype(int)
    k = np.clip((t - ACROSS[0]) / (ACROSS[1] - ACROSS[0]), 0, len(ACROSS) - 1.001)
    j, g = k.astype(int), k - k.astype(int)
    dn, ds = np.maximum(NORTH - t, 0), np.maximum(t - SOUTH, 0)
    de, dw = np.maximum(s - EAST, 0), np.maximum(WEST - s, 0)
    z = np.clip(t, NORTH, SOUTH) - look_up(D_N, OUT_N, dn, i, f) + look_up(D_S, OUT_S, ds, i, f)
    x = np.clip(s, WEST, EAST) + look_up(D_E, OUT_E, de, j, g) - look_up(D_W, OUT_W, dw, j, g)
    rise = look_up(D_N, UP_N, dn, i, f) + look_up(D_S, UP_S, ds, i, f)
    corner = ease(0, 14, dn + ds) * ease(0, 14, de)
    y = rise + look_up(D_E, UP_E, de, j, g) * (1 - 0.35 * corner) + look_up(D_W, UP_W, dw, j, g)
    # Vellum never lies quite flat.
    far = ease(14, 34, np.hypot(s - 2, t - 4))
    y = y + far * (0.22 * np.sin(s * 0.21 + 1.3) * np.sin(t * 0.17 + 0.4) + 0.1 * np.sin(s * 0.53 + t * 0.31))
    return np.stack([x, y + FOOT, z], -1)


def frame(s, t, e=0.05):
    """The place, and the ways right, down the page and out of it."""
    at = page(s, t)
    right = page(np.asarray(s) + e, t) - page(np.asarray(s) - e, t)
    down = page(s, np.asarray(t) + e) - page(s, np.asarray(t) - e)
    right /= np.maximum(np.linalg.norm(right, axis=-1, keepdims=True), 1e-9)
    down /= np.maximum(np.linalg.norm(down, axis=-1, keepdims=True), 1e-9)
    out = np.cross(down, right)
    out /= np.maximum(np.linalg.norm(out, axis=-1, keepdims=True), 1e-9)
    return at, right, down, out


def leaf(which, s, t):
    """The leaves that stand in the gutter, half turned. s from 0 at the gutter to 1 at the outer edge, t from 0 at the top to 1."""
    s, t = np.broadcast_arrays(np.asarray(s, float), np.asarray(t, float))
    long, start, bend, late, wavy, z0, z1, off = LEAVES[which]
    n = 160
    u = np.linspace(0, 1, n)
    lines = np.linspace(0, 1, 61)
    uu, vv = np.meshgrid(u, lines, indexing="ij")
    w = np.sin(vv * np.pi * 2 * (0.8 + 0.13 * which) + which * 1.7)
    a = np.radians(start + 5 * w) + np.radians(bend + wavy * w) * uu ** late
    x = -np.cumsum(-np.cos(a), 0) * long / n
    y = np.cumsum(np.sin(a), 0) * long / n
    k = np.clip(s, 0, 1) * (n - 1.001)
    i, f = k.astype(int), k - k.astype(int)
    k = np.clip(t, 0, 1) * 59.999
    j, g = k.astype(int), k - k.astype(int)

    def read(tab):
        return (tab[i, j] * (1 - f) + tab[i + 1, j] * f) * (1 - g) + (tab[i, j + 1] * (1 - f) + tab[i + 1, j + 1] * f) * g

    z = z0 + (z1 - z0) * t + np.sin(s * 3 + which) * 1.5 * s
    return np.stack([-48.6 - off + read(x), -5.6 + read(y), z], -1)


# Length, first steepness, how much it bends (degrees), how late, how wavy, from z, to z, how far left.
LEAVES = [
    (58.0, 82.0, 62.0, 2.2, 12.0, -50.0, 47.0, 0.0),
    (72.0, 97.0, 16.0, 1.6, 13.0, -58.0, 40.0, 1.6),
    (78.0, 107.0, 24.0, 1.3, 14.0, -66.0, 52.0, 3.4),
    (80.0, 116.0, 44.0, 1.1, 10.0, -60.0, 58.0, 5.4),
    (84.0, 118.0, 60.0, 1.0, 14.0, -70.0, 50.0, 7.6),
]


def under(which, s, t):
    """The leaves under the page, whose edges curl behind its own. In the middle of the top they stay low, for the sky."""
    s, t = np.broadcast_arrays(np.asarray(s, float), np.asarray(t, float))
    k = which + 1
    p = page(s, t)
    side = ease(26, 52, np.abs(s - 1)) * ease(33, 48, -t)
    out = ease(6, 26, s - EAST) * (1 - 0.6 * ease(30, 60, np.abs(t)))
    foot = ease(38, 53, t)
    up = ease(17, 32, s - EAST) * (1 - 0.6 * ease(30, 60, np.abs(t))) # Only where the page itself is steep, or it would come through.
    p[..., 0] += out * 5.0 * k + ease(40, 60, s) * np.sin(t * 0.09 + k * 2.0) * 2.0
    p[..., 1] += -0.6 * k - 0.8 * out * (1 - up) + side * 4.2 * k * (0.7 + 0.5 * np.sin(s * 0.13 + k * 2.2)) + up * 3.4 * k * (0.7 + 0.5 * np.sin(t * 0.08 + k)) + foot * 2.5 * k * (0.6 + 0.5 * np.sin(s * 0.1 + k * 1.4))
    p[..., 2] += -side * 6.5 * k + foot * 4.0 * k - (1 - side) * ease(30, 40, -t) * 1.2 * k
    return p


if __name__ == "__main__":
    for name, at in (("gate", (0, -53)), ("middle", (0, 0)), ("back", (0, 52)), ("east", (72, 0)), ("corner", (72, -66)), ("gutter", (-49, 0)), ("top", (0, -40))):
        print(name, page(*at).round(2))
    t = np.arange(-68, 78, 2.0)
    print(np.column_stack([t, page(0, t), page(40, t)[:, 1:], page(-25, t)[:, 1:]]).round(1))
    for i in range(5):
        p = leaf(i, np.linspace(0, 1, 6), 0.5)
        print(i, p.round(1).tolist())
