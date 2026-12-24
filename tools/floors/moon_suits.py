"""The moon base's suit room, airlock and porch, and the works with its air, water and power.

See docs/moon_base.md. The suits themselves come from tools/assets/moon_suits.py. What doesn't move is
laid out here, and the scripts in game/props/moon/suits_*.gd add what does. Props that stand against a
wall have their origin at the wall and face away from it.
"""
from moon_kit import *

DARK_SAGE = "#38463e r0.6"
FACE, INK = "#f1eee0 r0.5", "#23282a r0.6"
RUBBER = "#1c1e1e r0.9"
BRASS = "#a98a4a r0.35 m0.8"
GLASS = "#dfe8e2 r0.05 a0.16"


def disc(r, deep, x, y, z, mat):
    """A round plate that faces +z, by its middle."""
    return cyl(2 * r, deep, x, y - deep / 2, z, mat, turn=[90, 0, 0])


def bezel(r, x, y, z, mat=ALUMINUM, w=0.012, deep=0.022):
    return lathe([(r - 0.002, 0), (r + w, 0), (r + w, deep * 0.6), (r + w * 0.5, deep), (r - 0.002, deep * 0.7)], x, y - deep / 2, z, mat, sides=28, turn=[90, 0, 0])


def dial(x, y, z, r, ticks=11, sweep=240, green=None):
    """A dial with its marks. The script's needle turns at the same place, from +sweep/2 to -sweep/2."""
    out = [disc(r, 0.012, x, y, z, FACE), bezel(r, x, y, z + 0.004)]
    def mark(share, long, wide, mat, inner=0.9):
        a = math.radians(sweep / 2 - sweep * share)
        d = r * inner - long / 2
        px, py = x - math.sin(a) * d, y + math.cos(a) * d
        return b(wide, long, 0.002, px, py - long / 2, z + 0.0068, mat, turn=[0, 0, math.degrees(a)])
    if green:
        for i in range(9):
            out.append(mark(green[0] + (green[1] - green[0]) * i / 8, r * 0.1, r * 0.2 * (green[1] - green[0]) * 2.6, "#5f8f5c r0.6", 1.0))
    out += [mark(i / (ticks - 1), r * (0.2 if i % 5 == 0 else 0.11), max(0.0022, r * 0.022), INK) for i in range(ticks)]
    return out


def screws(w, h, x, y, z, inset=0.02): return [disc(0.0055, 0.004, x + sx * (w / 2 - inset), y + sy * (h / 2 - inset), z, STEEL) for sx in (-1, 1) for sy in (-1, 1)]


def cabinet(w, h, d, x, y, z, mat=ENAMEL, r=0.025): return s(w, h, d, x, y, z, mat, r=r)


# --- The suit room

W = 0.77 # Between two hooks

def rack():
    out = [s(7 * W + 0.06, 0.10, 0.42, 0, 0, 0.21, SAGE_DARK, r=0.02), b(7 * W + 0.02, 1.0, 0.03, 0, 0.10, 0.015, SAGE), b(7 * W + 0.02, 0.98, 0.03, 0, 1.10, 0.015, PANEL),
           s(7 * W + 0.06, 0.035, 0.40, 0, 2.08, 0.20, PANEL, r=0.012), b(7 * W + 0.06, 0.03, 0.012, 0, 2.115, 0.394, ALUMINUM), b(7 * W, 0.02, 0.05, 0, 1.09, 0.05, ALUMINUM),
           b(7 * W + 0.02, 0.006, 0.34, 0, 0.10, 0.22, RUBBER)]
    for i in range(8):
        out.append(s(0.03, 2.3, 0.40, (i - 3.5) * W, 0.0, 0.20, PANEL, r=0.012))
    for i in range(7):
        x = (i - 3) * W
        out += [b(0.46, 0.085, 0.008, x, 1.99, 0.403, ORANGE, r=0.003), b(0.10, 0.06, 0.012, x, 1.86, 0.035, ALUMINUM, r=0.004),
                tube([(0, 0, 0), (0, -0.012, 0.09), (0, 0.0, 0.15), (0, 0.05, 0.165)], 0.009, ALUMINUM, x, 1.88, 0.035), sph(0.026, 0.026, 0.026, x, 1.92, 0.20, ORANGE)]
        if i < 6: # What two years of boots leave behind
            out += [b(0.11, 0.003, 0.29, x + k * 0.075, 0.106, 0.23, "#6e6b65 r1", r=0.001) for k in (-1, 1)]
    return out


def shelf_things():
    """What each of the six keeps over their hook."""
    y, out = 2.115, []
    x = -3 * W # Brandywine
    out += [b(0.30, 0.035, 0.24, x - 0.03, y, 0.2, "#7a7466 r0.95", r=0.015), b(0.29, 0.035, 0.23, x - 0.03, y + 0.034, 0.2, "#867f70 r0.95", r=0.015), b(0.13, 0.03, 0.05, x + 0.24, y, 0.25, "#3b2a20 r0.6", r=0.012)]
    x = -2 * W # Calloway
    for i, (w, t) in enumerate(((0.10, "#6d6a66 r1"), (0.075, "#8c8880 r1"), (0.09, "#55524e r1"), (0.055, "#a09a8c r1"), (0.065, "#77726a r1"))):
        out += [sph(w, w * 0.7, w * 0.85, x - 0.22 + i * 0.115, y, 0.24 - 0.05 * (i % 2), t, sides=7), b(0.035, 0.02, 0.002, x - 0.22 + i * 0.115, y, 0.32, PAPER)]
    x = -1 * W # Pokorny
    out += [b(0.26, 0.11, 0.17, x - 0.1, y, 0.2, "#7f3a24 r0.5 m0.3", r=0.012), b(0.27, 0.02, 0.18, x - 0.1, y + 0.10, 0.2, "#8d4028 r0.5 m0.3", r=0.008), tube([(-0.05, 0, 0), (-0.05, 0.03, 0), (0.05, 0.03, 0), (0.05, 0, 0)], 0.006, STEEL, x - 0.1, y + 0.12, 0.2)]
    x = 0 # Sorrell
    out += [b(0.12, 0.022, 0.18, x - 0.2, y, 0.22, "#a84e2a r0.8", turn=[0, 12, 0]), b(0.115, 0.02, 0.175, x - 0.2, y + 0.022, 0.22, "#c89a34 r0.8", turn=[0, -6, 0]), b(0.12, 0.018, 0.18, x - 0.2, y + 0.042, 0.22, "#6f7a3a r0.8", turn=[0, 20, 0]),
            cyl(0.075, 0.11, x + 0.16, y, 0.22, "#e8e2d0 r0.4"), *[cyl(0.008, 0.17, x + 0.16 + dx, y + 0.02, 0.22 + dz, c, turn=[a, 0, d]) for dx, dz, a, d, c in ((0.01, 0.01, 6, -9, ORANGE), (-0.012, 0, -5, 8, MUSTARD), (0, -0.012, 9, 3, INK))]]
    x = 1 * W # Achterberg
    out += [lathe([(0, 0), (0.05, 0), (0.055, 0.01), (0.055, 0.10), (0.042, 0.115), (0.042, 0.12)], x - 0.17, y, 0.23, "#d9e4dc r0.08 a0.3"), cyl(0.092, 0.075, x - 0.17, y + 0.006, 0.23, "#f4f1e6 r0.6"), cyl(0.094, 0.022, x - 0.17, y + 0.118, 0.23, ORANGE)]
    x = 2 * W # Lamb
    out += [sph(0.043, 0.043, 0.043, x - 0.22 + 0.055 * i, y, 0.26, "#f2f0e8 r0.35", sides=12) for i in range(2)]
    x = 3 * W
    return out


def hook_board():
    """Who is in and who is out."""
    w, h = 0.86, 0.80
    out = [b(w, h, 0.03, 0, 1.18, 0.015, SAGE_DARK, r=0.012), b(w - 0.05, 0.085, 0.008, 0, 1.865, 0.032, ORANGE, r=0.003), *screws(w, h, 0, 1.58, 0.032)]
    for i in range(7):
        y = 1.775 - i * 0.084
        out += [b(0.44, 0.066, 0.006, -0.17, y - 0.033, 0.032, PANEL, r=0.002), b(0.27, 0.03, 0.006, 0.235, y - 0.015, 0.0315, BLACK, r=0.002)]
    return out


def dust_station():
    out = [s(1.25, 0.035, 0.62, 0, 0, 0.36, ALUMINUM, r=0.01), b(1.15, 0.004, 0.52, 0, 0.034, 0.36, "#1a1b1b r1")]
    out += [b(1.15, 0.012, 0.012, 0, 0.034, 0.115 + 0.049 * i, STEEL) for i in range(11)] + [b(0.012, 0.012, 0.52, -0.55 + 0.11 * i, 0.034, 0.36, STEEL) for i in range(11)]
    out += [b(1.2, 0.05, 0.025, 0, 0.98, 0.012, ALUMINUM, r=0.006)]
    for x, l in ((-0.1, 0.30), (0.12, 0.22)): # Two brushes stay. The script holds the third.
        out += brush(x, 0.99 - l, 0.045, l)
    out += [cabinet(0.26, 0.26, 0.07, 0.46, 0.86, 0.035, r=0.02), *dial(0.46, 1.0, 0.074, 0.085)]
    return out


def brush(x, y, z, l): return [b(0.026, l, 0.018, x, y, z, OAK, r=0.008), b(0.055, l * 0.55, 0.02, x, y - 0.02, z, OAK, r=0.008), b(0.047, l * 0.5, 0.035, x, y - 0.012, z + 0.027, "#cfc7b0 r1"), cyl(0.016, 0.01, x, y + l - 0.02, z + 0.012, STEEL, turn=[90, 0, 0])]


def scale():
    out = [s(0.62, 0.045, 0.62, 0, 0, 0.42, SAGE_DARK, r=0.015), b(0.55, 0.006, 0.55, 0, 0.044, 0.42, RUBBER, r=0.002), *[b(0.5, 0.004, 0.012, 0, 0.049, 0.2 + 0.055 * i, "#2d3030 r0.9") for i in range(9)],
           s(0.16, 1.15, 0.12, 0, 0, 0.07, ENAMEL, r=0.03), b(0.03, 0.9, 0.006, 0, 0.12, 0.131, ALUMINUM)]
    out += [lathe([(0, 0), (0.20, 0), (0.225, 0.02), (0.225, 0.08), (0.205, 0.10)], 0, 1.38 - 0.05, 0.08, ENAMEL, sides=32, turn=[90, 0, 0]), *dial(0, 1.38, 0.13, 0.19, 13)]
    return out


def toss():
    """The crate the bags are thrown from, and the board 4.4 m away."""
    out = [s(0.46, 0.03, 0.34, 0, 0, 0.2, OAK), *[b(0.46, 0.09, 0.018, 0, 0.05 + 0.115 * i, 0.03 + 0.34 * k, OAK) for i in range(4) for k in (0, 1)], *[b(0.018, 0.09, 0.34, sx * 0.23, 0.05 + 0.115 * i, 0.2, OAK) for i in range(4) for sx in (-1, 1)],
           *[b(0.03, 0.5, 0.03, sx * 0.205, 0, 0.055 + 0.29 * k, "#8f6d45 r0.7") for sx in (-1, 1) for k in (0, 1)], hit(0.48, 0.5, 0.38, 0, 0, 0.2)]
    out += [b(0.9, 0.004, 0.05, 0, 0.001, 0.62, ORANGE)]
    z, a = 4.55, 30 # The board leans back.
    def on(size, u, v, mat, deep=0.0, **k): # u across, v up the board from its foot
        return b(*size, u, 0.14 + (v * math.cos(math.radians(a)) + deep * math.sin(math.radians(a))) - size[1] / 2, z - 0.25 + v * math.sin(math.radians(a)) - deep * math.cos(math.radians(a)), mat, turn=[a, 0, 0], **k)
    out += [on((1.0, 1.0, 0.03), 0, 0.5, PANEL, r=0.012), on((0.94, 0.025, 0.004), 0, 0.03, ORANGE, 0.017), on((0.94, 0.025, 0.004), 0, 0.97, ORANGE, 0.017), *[on((0.025, 0.94, 0.004), sx * 0.4575, 0.5, ORANGE, 0.017) for sx in (-1, 1)]]
    for u, v, r in HOLES:
        def ring(rr, deep, th, mat): return b(2 * rr, th, 2 * rr, u, 0.14 + v * math.cos(math.radians(a)) + deep * math.sin(math.radians(a)) - th / 2, z - 0.25 + v * math.sin(math.radians(a)) - deep * math.cos(math.radians(a)), mat, shape="cylinder", solid=False, turn=[a - 90, 0, 0])
        out += [ring(r + 0.02, 0.0155, 0.004, SAGE_DARK), ring(r, 0.0165, 0.005, "#0b0c0c r1")]
    out += [b(0.04, 0.95, 0.04, sx * 0.42, 0, z + 0.3, OAK, turn=[-8, 0, 0]) for sx in (-1, 1)] + [b(0.88, 0.05, 0.03, 0, 0.12, z + 0.32, OAK), hit(1.0, 0.95, 0.5, 0, 0, z + 0.05)]
    return out


HOLES = [(0.0, 0.26, 0.15), (-0.24, 0.55, 0.12), (0.2, 0.80, 0.095)] # Also in suits_toss.gd


def slate():
    return [b(1.1, 0.72, 0.03, 0, 1.32, 0.015, OAK, r=0.008), b(1.02, 0.64, 0.006, 0, 1.36, 0.031, "#20262a r0.95"), b(0.8, 0.025, 0.06, 0, 1.30, 0.05, OAK), *[b(0.05, 0.012, 0.012, -0.2 + 0.09 * i, 1.325, 0.055, "#f0eee4 r1") for i in range(3)]]


def bench(w):
    out = [s(w, 0.06, 0.40, 0, 0.40, 0.25, ORANGE, r=0.025), b(w - 0.02, 0.02, 0.36, 0, 0.385, 0.25, SAGE_DARK)]
    for x in (-w / 2 + 0.15, w / 2 - 0.15):
        out += [tube([(0, 0.39, 0.15), (0, 0.02, 0.17), (0, 0.02, -0.17), (0, 0.39, -0.15)], 0.016, ALUMINUM, x, 0, 0.25)]
    out += [b(w, 0.02, 0.02, 0, 0.12, 0.25, ALUMINUM)]
    n = max(1, int(w / 0.75))
    seats = [{"at": [rn((i - (n - 1) / 2) * w / n), 0.46, 0.25], "yaw": 0, "size": [rn(w / n - 0.03), 0.6, 0.44]} for i in range(n)]
    return prop(out, seats=seats)


def sign():
    """The station's name over the way out, and its mark: a still pool."""
    out = [b(4.3, 0.46, 0.04, 0, 0, 0.02, SAGE_DARK, r=0.018), b(4.22, 0.38, 0.01, 0, 0.04, 0.043, ENAMEL, r=0.005), b(4.22, 0.035, 0.004, 0, 0.055, 0.049, ORANGE)]
    x = -1.76
    out += [disc(0.115, 0.012, x, 0.285, 0.052, ORANGE), *[b(w, 0.018, 0.008, x, y, 0.054, SAGE_DARK, r=0.003) for w, y in ((0.36, 0.148), (0.26, 0.118), (0.15, 0.09))]]
    return out


def hard_stand():
    return [lathe([(0, 0), (0.44, 0), (0.44, 0.03), (0.41, 0.06), (0, 0.06)], 0, 0, 0.44, SAGE_DARK, sides=36), b(0.05, 1.3, 0.04, 0, 0.05, 0.06, ALUMINUM), b(0.3, 0.04, 0.10, 0, 1.2, 0.07, ALUMINUM), hit(0.8, 1.9, 0.6, 0, 0, 0.42)]


def dado(w):
    """Sage up to the hips, with a rail."""
    return [b(w, 0.88, 0.006, 0, 0.0, 0.003, SAGE), b(w, 0.035, 0.018, 0, 0.88, 0.009, ALUMINUM, r=0.005), b(w, 0.09, 0.012, 0, 0, 0.006, SAGE_DARK)]


def stripes():
    """Two lines on the floor from the elevator to the airlock."""
    return [b(0.05, 0.002, 5.3, sx * 0.72, 0.0008, 0, ORANGE) for sx in (-1, 1)] + [b(0.02, 0.002, 5.3, sx * 0.79, 0.0008, 0, SAGE_DARK) for sx in (-1, 1)]


def clipboard(): return [b(0.32, 0.46, 0.012, 0, 0, 0.006, "#6b4a30 r0.6", r=0.004), b(0.10, 0.03, 0.02, 0, 0.435, 0.014, STEEL, r=0.006)]


# --- The airlock and the porch

def chamber():
    """What lines the airlock. Its hatches and lever are in airlock.gd. The origin is the middle of its floor."""
    out = [b(3.0, 0.006, 3.02, 0, 0, 0, "#202322 r0.95")] + [b(3.0, 0.014, 0.014, 0, 0.004, -1.47 + 0.098 * i, STEEL) for i in range(31)] + [b(0.014, 0.012, 3.0, -1.4 + 0.4 * i, 0.004, 0, STEEL) for i in range(8)]
    for sx in (-1, 1):
        for z in (-1.02, 1.02): # Ribs
            out += [b(0.09, 2.6, 0.12, sx * 1.51, 0, z, ALUMINUM, r=0.02)]
        out += [b(0.012, 1.0, 3.1, sx * 1.548, 0, 0, SAGE), b(0.02, 0.05, 3.1, sx * 1.545, 1.0, 0, ORANGE, r=0.006)]
        if sx < 0:
            out += [tube([(0, 0.92, -0.85), (0.07, 0.92, -0.8), (0.07, 0.92, 0.8), (0, 0.92, 0.85)], 0.019, ORANGE, -1.55), *lockers(-1.53)]
    out += [b(2.95, 0.12, 0.09, 0, 2.48, z, ALUMINUM, r=0.02) for z in (-1.02, 1.02)]
    out += [tube([(-1.2, 2.45, -1.4), (-1.2, 2.45, 1.4)], 0.035, SAGE), tube([(-1.08, 2.47, -1.4), (-1.08, 2.47, 1.4)], 0.018, STEEL), tube([(1.2, 2.45, -1.4), (1.2, 2.45, 0.0), (1.42, 2.4, 0.0), (1.47, 2.3, 0.0), (1.47, 1.7, 0.0)], 0.028, ORANGE)]
    out += [b(0.30, 0.14, 0.05, 0.0, 2.36, z, SAGE_DARK, r=0.01) for z in (-1.49, 1.49)]
    return out


def lockers(x):
    return [b(0.05, 0.34, 0.30, x, 1.25, z, PANEL, r=0.012) for z in (-0.5, 0.5)] + [b(0.012, 0.02, 0.08, x + 0.03, 1.40, z, ALUMINUM) for z in (-0.5, 0.5)]


PORCH, RAMP = 1.55, 1.95 # How long the platform and the ramp are

def porch():
    """Outside the hatch: a platform, and a ramp with bars to climb by. The origin is where the airlock's floor ends."""
    w, out = 2.3, []
    out += [s(w, 0.06, PORCH, 0, -0.06, PORCH / 2, "#7d8587 r0.7 m0.3"), *[b(w - 0.1, 0.008, 0.012, 0, 0, 0.06 + 0.075 * i, STEEL) for i in range(20)], *[b(0.012, 0.006, PORCH - 0.1, x, 0, PORCH / 2, STEEL) for x in (-0.9, -0.45, 0, 0.45, 0.9)]]
    out += [b(w, 0.09, 0.04, 0, -0.10, PORCH - 0.02, ORANGE, r=0.01), *[b(0.04, 0.09, PORCH, sx * (w / 2), -0.10, PORCH / 2, ALUMINUM, r=0.01) for sx in (-1, 1)]]
    out += [cyl(0.07, 0.75, sx * 1.0, -0.85, z, ALUMINUM) for sx in (-1, 1) for z in (0.25, PORCH - 0.12)] + [lathe([(0, 0), (0.17, 0), (0.17, 0.02), (0.05, 0.07), (0, 0.07)], sx * 1.0, -0.56, z, STEEL, sides=16) for sx in (-1, 1) for z in (0.25, PORCH - 0.12)]
    slope = math.degrees(math.atan2(0.56, RAMP)); long = math.hypot(0.56, RAMP)
    out += [b(1.5, 0.05, long, 0, -0.28 - 0.05 + 0.002, PORCH + RAMP / 2 - 0.006, "#7d8587 r0.7 m0.3", turn=[slope, 0, 0], solid=True)]
    for i in range(12):
        t = (i + 0.6) / 12
        out += [b(1.42, 0.014, 0.022, 0, -0.56 * t - 0.001, PORCH + RAMP * t, STEEL, turn=[slope, 0, 0])]
    out += [b(0.05, 0.11, long, sx * 0.775, -0.28 - 0.055, PORCH + RAMP / 2, ORANGE, r=0.012, turn=[slope, 0, 0], solid=True) for sx in (-1, 1)]
    for sx in (-1, 1): # Rails
        x, y = sx * 1.1, 0.98
        out += [tube([(x, 0, 0.12), (x, y, 0.12), (x, y, PORCH - 0.06), (sx * 0.86, y, PORCH + 0.10), (sx * 0.86, y - 0.56 * 0.93, PORCH + RAMP * 0.93), (sx * 0.86, y - 0.56 * 0.93 - 0.08, PORCH + RAMP * 0.97), (sx * 0.86, -0.42, PORCH + RAMP * 0.97)], 0.021, ORANGE),
                tube([(x, 0.5, 0.12), (x, 0.5, PORCH - 0.06), (sx * 0.86, 0.5, PORCH + 0.10), (sx * 0.86, 0.5 - 0.56 * 0.97, PORCH + RAMP * 0.97)], 0.013, ALUMINUM), cyl(0.036, 0.98, x, 0, PORCH - 0.06, ALUMINUM), cyl(0.036, 1.15, sx * 0.86, -0.42, PORCH + RAMP * 0.5, ALUMINUM),
                s(0.05, 0.98, PORCH - 0.1, x, 0, PORCH / 2, "none"), b(0.05, 1.5, RAMP, sx * 0.86, -0.56, PORCH + RAMP / 2, "none", solid=True)]
        out += [b(0.05, 0.98, 0.05, sx * 0.98, 0, PORCH, "none", solid=True)]
    # The scraper: two bristle rolls and a bar.
    out += [b(0.42, 0.02, 0.34, 0.68, 0.0, 0.62, SAGE_DARK, r=0.006), *[b(0.34, 0.07, 0.05, 0.68, 0.015, 0.51 + 0.11 * i, "#b7ab8c r1", r=0.012) for i in range(3)]]
    # The lamp and the station's name beside the hatch
    out += [b(0.07, 2.5, 0.07, -1.32, -0.55, 0.42, ALUMINUM, r=0.012), b(0.62, 0.42, 0.03, -1.32, 1.38, 0.47, ENAMEL, r=0.014), b(0.62, 0.05, 0.004, -1.32, 1.41, 0.487, ORANGE), lathe([(0, 0), (0.055, 0), (0.12, 0.10), (0.10, 0.10), (0.05, 0.02)], -1.32, 1.93, 0.52, SAGE_DARK, turn=[150, 0, 0])]
    return out


def hop_pole():
    """How high anybody has been. Marks every foot from the ground."""
    out = [lathe([(0, 0), (0.24, 0), (0.24, 0.03), (0.07, 0.10), (0, 0.10)], 0, -0.03, 0, STEEL, sides=20), s(0.09, 4.6, 0.09, 0, 0, 0, ENAMEL, r=0.012)]
    out += [b(0.094, 0.3048, 0.094, 0, i * 0.3048, 0, ORANGE) for i in range(1, 15, 2)]
    for x in (-1, 1):
        out += [tube([(x * 0.04, 2.4, -0.02), (x * 1.0, -0.12, -0.7)], 0.004, STEEL)]
    return out


# --- The works

def step(n, x, y, z): return [disc(0.034, 0.01, x, y, z, ORANGE)]


def board():
    """The breakers. The main switch is in the middle, and six circuits with a seventh beside them."""
    out = [cabinet(2.1, 1.62, 0.16, 0, 0.62, 0.08, ENAMEL, 0.03), b(2.0, 1.36, 0.012, 0, 0.72, 0.162, SAGE, r=0.005), b(2.0, 0.11, 0.014, 0, 2.095, 0.162, SAGE_DARK, r=0.005), s(1.9, 0.62, 0.12, 0, 0, 0.06, SAGE_DARK, r=0.02), *screws(2.0, 1.36, 0, 1.40, 0.169)]
    out += [b(0.46, 0.80, 0.02, -0.68, 0.86, 0.172, "#1d2022 r0.55", r=0.01), *[b(0.05, 0.09, 0.035, -0.68 + sx * 0.09, y, 0.195, BRASS, r=0.008) for sx in (-1, 1) for y in (0.98, 1.36)]]
    for i in range(7):
        x = -0.26 + 0.19 * i
        out += [b(0.12, 0.30, 0.03, x, 0.98, 0.18, "#1d2022 r0.5", r=0.012), b(0.03, 0.16, 0.006, x, 1.05, 0.196, "#060707 r1"), b(0.165, 0.04, 0.006, x, 0.90, 0.171, PANEL, r=0.002)]
    out += dial(0.0, 1.76, 0.172, 0.13, green=(0.42, 0.62)) + dial(0.36, 1.76, 0.172, 0.13) + dial(0.72, 1.76, 0.172, 0.13)
    return out + step(4, -0.86, 1.78, 0.172) + step(5, -0.26, 1.42, 0.172)


def fuel_cell():
    """Two cells that make electricity out of oxygen and hydrogen, and water by the way."""
    out = [s(2.1, 0.12, 0.66, 0, 0, 0.35, SAGE_DARK, r=0.02), *[s(0.06, 1.75, 0.06, sx * 1.0, 0.1, z, ALUMINUM, r=0.012) for sx in (-1, 1) for z in (0.08, 0.62)], b(2.06, 0.06, 0.60, 0, 1.82, 0.35, ALUMINUM, r=0.015), hit(2.1, 1.9, 0.64, 0, 0, 0.35)]
    for y in (0.42, 0.98): # The cells, on their sides
        shell = [(0, 0), (0.08, 0.005), (0.16, 0.03), (0.21, 0.08), (0.225, 0.14), (0.225, 1.36), (0.21, 1.42), (0.16, 1.47), (0.08, 1.495), (0, 1.50)]
        out += [lathe(shell, 0, y - 0.75, 0.32, "#d9dbd4 r0.35 m0.15", sides=28, turn=[0, 0, 90])]
        out += [lathe([(0.226, 0), (0.236, 0), (0.236, 0.045), (0.226, 0.045)], x, y - 0.0225, 0.32, ORANGE if x == 0 else STEEL, sides=28, turn=[0, 0, 90]) for x in (-0.5, 0, 0.5)]
    out += [tube([(sx * 0.8, 0.98, 0.32), (sx * 0.9, 1.0, 0.32), (sx * 0.9, 1.3, 0.32), (sx * 0.62, 1.45, 0.42), (sx * 0.62, 1.52, 0.55)], 0.022, SAGE if sx < 0 else ORANGE) for sx in (-1, 1)]
    out += [b(2.0, 0.40, 0.03, 0, 1.36, 0.64, PANEL, r=0.012), *screws(2.0, 0.40, 0, 1.56, 0.656)]
    out += dial(0.0, 1.60, 0.657, 0.085, green=(0.45, 0.7)) + dial(0.24, 1.60, 0.657, 0.085) + dial(-0.24, 1.60, 0.657, 0.085)
    out += step(1, -0.9, 1.66, 0.657) + step(3, 0.40, 1.45, 0.657) + [disc(0.058, 0.01, 0.52, 1.47, 0.657, STEEL)]
    out += [tube([(0.75, 0.32, 0.45), (0.75, 0.3, 0.62), (0.75, 0.26, 0.66)], 0.012, STEEL), cyl(0.09, 0.20, 0.75, 0.13, 0.62, GLASS)]
    out += [b(0.6, 0.05, 0.02, -0.3, 1.24, 0.60, BLACK, r=0.004)]
    return out


def pump():
    out = [lathe([(0, 0), (0.19, 0), (0.19, 0.03), (0.09, 0.06), (0.075, 0.10), (0.075, 0.62), (0.10, 0.66), (0.10, 0.72), (0.05, 0.76), (0, 0.76)], 0, 0, 0.34, SAGE, sides=28), lathe([(0.076, 0), (0.09, 0), (0.09, 0.04), (0.076, 0.04)], 0, 0.3, 0.34, ORANGE),
           tube([(0, 0.55, 0.28), (0, 0.55, 0.12), (0, 0.65, 0.05), (0, 2.2, 0.05), (-0.03, 2.27, 0.05), (-0.10, 2.3, 0.05), (-1.12, 2.3, 0.05)], 0.024, ORANGE), b(0.36, 0.34, 0.05, 0, 1.2, 0.075, PANEL, r=0.02), *dial(0, 1.38, 0.102, 0.12, green=(0.665, 0.98)), hit(0.4, 0.95, 0.5, 0, 0, 0.27)]
    return out + step(2, -0.14, 1.23, 0.102)


def pipes(long, colors):
    """Runs of pipe under the ceiling, held up by brackets. They say what they carry by their color."""
    out = [b(0.03, 0.10 * len(colors) + 0.06, 0.03, x, 2.62 - 0.1 * len(colors), 0.015, ALUMINUM) for x in [-long / 2 + 0.3 + i * (long - 0.6) / 4 for i in range(5)]]
    for i, (color, r) in enumerate(colors):
        y = 2.6 - 0.1 * i
        out += [b(2 * r, long, 2 * r, 0, y - long / 2, 0.06, color, shape="cylinder", solid=False, turn=[0, 0, 90]), *[lathe([(r, 0), (r + 0.012, 0), (r + 0.012, 0.04), (r, 0.04)], x, y - 0.02, 0.06, STEEL, sides=16, turn=[0, 0, 90]) for x in (-long / 2 + 0.9, 0.2, long / 2 - 1.1)]]
    return out


def battery():
    out = [s(1.6, 0.10, 0.46, 0, 0, 0.25, SAGE_DARK, r=0.015), s(1.6, 0.05, 0.46, 0, 0.62, 0.25, ALUMINUM, r=0.012), *[b(0.05, 0.55, 0.42, x, 0.09, 0.25, ALUMINUM) for x in (-0.775, 0.775)], hit(1.6, 0.66, 0.46, 0, 0, 0.25)]
    for i in range(8):
        x = -0.63 + 0.18 * i
        out += [b(0.15, 0.36, 0.34, x, 0.10, 0.26, "#22282a r0.4", r=0.015), b(0.13, 0.05, 0.30, x, 0.455, 0.26, SAGE, r=0.01), *[cyl(0.022, 0.03, x + sx * 0.04, 0.50, 0.33, BRASS) for sx in (-1, 1)], b(0.10, 0.10, 0.004, x, 0.24, 0.431, PAPER)]
        if i < 7:
            out += [tube([(0, 0, 0), (0.05, 0.022, 0), (0.10, 0, 0)], 0.007, ORANGE, x + 0.04, 0.525, 0.33)]
    out += [b(0.62, 0.34, 0.12, 0.35, 0.67, 0.12, ENAMEL, r=0.02), *dial(0.18, 0.86, 0.184, 0.10), disc(0.075, 0.01, 0.48, 0.86, 0.184, ALUMINUM)]
    return out


def water():
    """Three columns, and the tap where the last one ends."""
    out = [s(1.8, 0.75, 0.50, 0, 0, 0.27, ENAMEL, r=0.03), b(1.74, 0.03, 0.46, 0, 0.74, 0.26, ALUMINUM, r=0.01), b(1.8, 1.35, 0.05, 0, 0.75, 0.03, SAGE, r=0.015), *[b(0.55, 0.6, 0.012, x, 0.08, 0.521, PANEL, r=0.006) for x in (-0.58, 0, 0.58)], *[b(0.12, 0.018, 0.02, x, 0.60, 0.532, ALUMINUM, r=0.006) for x in (-0.58, 0, 0.58)]]
    for i, x in enumerate((-0.66, -0.26, 0.14)):
        out += [lathe([(0, 0), (0.15, 0), (0.15, 0.04), (0.12, 0.06), (0.12, 0.08)], x, 0.77, 0.24, SAGE_DARK, sides=28), lathe([(0.12, 0), (0.12, 0.02), (0.15, 0.04), (0.15, 0.08), (0, 0.08)], x, 1.83, 0.24, SAGE_DARK, sides=28), cyl(0.235, 1.0, x, 0.84, 0.24, GLASS)]
        if i < 2:
            out += [tube([(0, 0, 0), (0, 0.06, 0), (0.1, 0.1, 0), (0.3, 0.1, 0), (0.4, 0.06, 0), (0.4, 0, 0)], 0.018, STEEL, x, 1.90, 0.24)]
    out += [tube([(0.14, 1.9, 0.24), (0.14, 1.97, 0.24), (0.3, 2.0, 0.2), (0.62, 2.0, 0.1), (0.62, 1.9, 0.08), (0.62, 1.32, 0.08), (0.62, 1.30, 0.12)], 0.018, STEEL)]
    out += [b(0.36, 0.03, 0.30, 0.62, 0.765, 0.32, STEEL, r=0.01), *[b(0.30, 0.006, 0.012, 0.62, 0.795, 0.22 + 0.03 * i, "#4b5153 r0.4 m0.7") for i in range(8)], lathe([(0.03, 0), (0.042, 0.0), (0.046, 0.34), (0.042, 0.35)], 0.84, 1.2, 0.12, ALUMINUM), b(0.05, 0.1, 0.05, 0.84, 1.3, 0.07, STEEL)]
    return out


def scrubber():
    """Takes out what everybody breathes out."""
    out = [s(1.4, 2.0, 0.46, 0, 0, 0.24, ENAMEL, r=0.035), b(1.3, 0.09, 0.012, 0, 1.86, 0.471, SAGE_DARK, r=0.005), b(1.3, 0.62, 0.012, 0, 0.92, 0.469, SAGE, r=0.006)]
    for x in (-0.36, 0.06):
        out += [disc(0.165, 0.01, x, 1.23, 0.476, "#121413 r0.9"), bezel(0.165, x, 1.23, 0.478, ALUMINUM, 0.022, 0.03)]
    out += [*dial(0.45, 1.27, 0.478, 0.12, green=(0.0, 0.4)), b(1.2, 0.20, 0.008, 0, 1.60, 0.469, "#2b302e r0.8", r=0.004), *[b(1.14, 0.008, 0.012, 0, 1.62 + 0.026 * i, 0.474, STEEL) for i in range(7)]]
    out += [b(0.56, 0.52, 0.01, -0.36, 0.14, 0.470, "#1b1e1d r0.9", r=0.004), b(0.5, 0.60, 0.012, 0.36, 0.12, 0.470, PANEL, r=0.006), b(0.36, 0.09, 0.012, 0.36, 0.52, 0.478, BLACK, r=0.004)]
    return out


def oxygen():
    out = [s(1.9, 0.08, 0.46, 0, 0, 0.26, SAGE_DARK, r=0.015), *[b(1.9, 0.05, 0.03, 0, y, 0.44, ALUMINUM, r=0.008) for y in (0.45, 1.05)], hit(1.9, 1.7, 0.42, 0, 0, 0.26), b(1.9, 0.6, 0.03, 0, 1.45, 0.02, PANEL, r=0.012)]
    for i in range(5):
        x = -0.74 + 0.37 * i
        out += [lathe([(0, 0), (0.13, 0), (0.15, 0.03), (0.15, 1.08), (0.135, 1.17), (0.09, 1.24), (0.045, 1.28), (0.04, 1.33), (0, 1.33)], x, 0.08, 0.25, SAGE if i != 3 else "#dcdccf r0.45", sides=24), cyl(0.03, 0.07, x, 1.41, 0.25, BRASS), b(0.075, 0.02, 0.02, x, 1.475, 0.25, ORANGE, r=0.006), tube([(0, 0, 0), (0, 0.02, -0.06), (0, 0.10, -0.13), (0, 0.16, -0.14)], 0.008, BRASS, x, 1.44, 0.25)]
    out += [tube([(-0.85, 1.60, 0.10), (0.78, 1.60, 0.10)], 0.02, BRASS), *dial(-0.55, 1.83, 0.042, 0.12, green=(0.35, 1.0))]
    out += [b(0.10, 0.42, 0.03, 0.62, 1.62, 0.045, ENAMEL, r=0.01), cyl(0.036, 0.34, 0.62, 1.66, 0.085, GLASS), *[b(0.02, 0.003, 0.002, 0.65, 1.70 + 0.06 * i, 0.061, INK) for i in range(5)]]
    return out


def air_plant():
    """The middle of the room: a slow fan under glass, and ribbons that say it is working."""
    out = [lathe([(0, 0), (0.60, 0), (0.60, 0.06), (0.55, 0.10), (0.55, 0.74), (0.58, 0.80), (0.58, 0.86), (0.0, 0.86)], 0, 0, 0, SAGE, sides=40), lathe([(0.551, 0), (0.562, 0), (0.562, 0.05), (0.551, 0.05)], 0, 0.45, 0, ORANGE, sides=40), lathe([(0, 0), (0.58, 0), (0.58, 0.08), (0.50, 0.24), (0.34, 0.36), (0.30, 0.42), (0.30, 1.06), (0, 1.06)], 0, 1.82, 0, SAGE, sides=40), lathe([(0.301, 0), (0.34, 0), (0.34, 0.03), (0.301, 0.03)], 0, 2.3, 0, ALUMINUM, sides=32)]
    out += [cyl(0.035, 0.98, 0.54 * math.sin(math.radians(a)), 0.85, 0.54 * math.cos(math.radians(a)), ALUMINUM) for a in (45, 135, 225, 315)] + [lathe([(0.525, 0), (0.53, 0), (0.53, 0.97), (0.525, 0.97)], 0, 0.855, 0, GLASS, sides=40)]
    out += [b(0.10, 0.12, 0.40, 0.33 * sx, 2.48, 0, ENAMEL, r=0.02) for sx in (-1, 1)] + [b(0.40, 0.12, 0.10, 0, 2.48, 0.33 * sz, ENAMEL, r=0.02) for sz in (-1, 1)]
    out += [hit(1.0, 2.0, 1.0, 0, 0, 0), b(0.5, 0.12, 0.03, 0, 0.58, 0.545, BLACK, r=0.006)]
    return out


def workbench():
    out = [s(2.3, 0.05, 0.72, 0, 0.86, 0.38, OAK, r=0.012), b(2.3, 0.05, 0.02, 0, 0.855, 0.74, ALUMINUM), *[s(0.05, 0.86, 0.05, sx * 1.1, 0, z, SAGE_DARK) for sx in (-1, 1) for z in (0.08, 0.68)], s(0.52, 0.62, 0.62, 0.78, 0.22, 0.38, SAGE, r=0.012), b(1.5, 0.03, 0.5, -0.3, 0.2, 0.36, SAGE_DARK)]
    # A tin case, spools and jars underneath and at the back
    out += [b(0.42, 0.2, 0.3, -0.85, 0.23, 0.36, "#7f3a24 r0.5 m0.3", r=0.015), tube([(-0.08, 0, 0), (-0.08, 0.04, 0), (0.08, 0.04, 0), (0.08, 0, 0)], 0.008, STEEL, -0.85, 0.43, 0.36), *[lathe([(0, 0), (0.08, 0), (0.08, 0.01), (0.03, 0.012), (0.03, 0.088), (0.08, 0.09), (0.08, 0.10), (0, 0.10)], -0.42 + 0.19 * i, 0.23, 0.36, c) for i, c in enumerate((BRASS, "#a84e2a r0.4 m0.5", STEEL))]]
    for i in range(5):
        out += [cyl(0.06, 0.075, -1.02 + 0.075 * i, 0.91, 0.12, "#dfe8e2 r0.08 a0.3"), cyl(0.055, 0.02 + 0.012 * (i * 3 % 4), -1.02 + 0.075 * i, 0.912, 0.12, (BRASS, STEEL, ORANGE, INK, ALUMINUM)[i]), cyl(0.063, 0.014, -1.02 + 0.075 * i, 0.985, 0.12, SAGE_DARK)]
    # The vise
    out += [b(0.14, 0.05, 0.16, -0.95, 0.91, 0.62, SAGE_DARK, r=0.01), b(0.12, 0.09, 0.05, -0.95, 0.95, 0.58, SAGE_DARK, r=0.012), b(0.12, 0.025, 0.012, -0.95, 1.02, 0.607, STEEL)]
    # What is being mended: a brass plate on feet, standing up, with four pins
    out += [b(0.62, 0.02, 0.24, -0.1, 0.91, 0.34, WALNUT, r=0.008), b(0.60, 0.36, 0.012, -0.1, 0.93, 0.26, BRASS, r=0.006), *[cyl(0.022, 0.05, -0.1 + sx * 0.28, 0.965, 0.265, STEEL, turn=[90, 0, 0]) for sx in (-1, 1)]]
    return out


def pegboard():
    """Every tool has its own shadow painted behind it."""
    out = [b(1.55, 0.62, 0.02, 0, 0, 0.01, SAGE, r=0.006)]
    def tool(parts, dx=0.0):
        for q in parts:
            shade = {**q, "material": DARK_SAGE, "at": [rn(q["at"][0] + 0.007), rn(q["at"][1] - 0.007), 0.0212], "size": [rn(q["size"][0] * 1.12), rn(q["size"][1]), 0.003]}
            shade.pop("radius", None)
            if q.get("shape") in (None,):
                out.append(shade)
            out.append(q)
    z = 0.035
    for i, l in enumerate((0.30, 0.26, 0.22, 0.18)): # Wrenches
        x = -0.68 + 0.075 * i
        tool([b(0.018, l, 0.008, x, 0.50 - l, z, STEEL, r=0.003), b(0.045, 0.04, 0.009, x, 0.49, z, STEEL, r=0.008), b(0.04, 0.035, 0.009, x, 0.48 - l, z, STEEL, r=0.008)])
    for i, c in enumerate((ORANGE, MUSTARD, ORANGE, SAGE_DARK)): # Screwdrivers
        x, l = -0.32 + 0.065 * i, 0.12 + 0.03 * (i % 3)
        tool([b(0.026, 0.09, 0.026, x, 0.43, z, c, r=0.009), b(0.007, l, 0.007, x, 0.43 - l, z, STEEL)])
    tool([b(0.024, 0.30, 0.02, 0.06, 0.16, z, OAK, r=0.007), b(0.12, 0.04, 0.035, 0.06, 0.45, z, STEEL, r=0.008)])
    tool([b(0.016, 0.17, 0.01, 0.20, 0.2, z, ORANGE, r=0.004, turn=[0, 0, 9]), b(0.016, 0.17, 0.01, 0.245, 0.2, z, ORANGE, r=0.004, turn=[0, 0, -9]), b(0.03, 0.08, 0.012, 0.222, 0.36, z, STEEL, r=0.004)])
    out += [b(0.18, 0.012, 0.012, 0.40, 0.44, z, STEEL), lathe([(0.055, 0), (0.075, 0), (0.075, 0.03), (0.055, 0.03)], 0.40, 0.28, z, MUSTARD, turn=[90, 0, 0]), lathe([(0.045, 0), (0.062, 0), (0.062, 0.03), (0.045, 0.03)], 0.56, 0.3, z, BLACK, turn=[90, 0, 0])]
    # One shape is painted with nothing over it.
    out += [b(0.09, 0.09, 0.003, 0.70, 0.40, 0.0212, DARK_SAGE, r=0.001), b(0.022, 0.2, 0.003, 0.70, 0.2, 0.0212, DARK_SAGE)]
    return out


def stool():
    return prop([lathe([(0, 0), (0.15, 0), (0.17, 0.02), (0.17, 0.05), (0.15, 0.07), (0, 0.07)], 0, 0.55, 0, ORANGE, sides=28), cyl(0.05, 0.5, 0, 0.06, 0, ALUMINUM), *[tube([(0, 0.12, 0), (0.12 * math.sin(a), 0.07, 0.12 * math.cos(a)), (0.24 * math.sin(a), 0.015, 0.24 * math.cos(a))], 0.015, ALUMINUM) for a in (0.3, 0.3 + TAU5, 0.3 + 2 * TAU5, 0.3 + 3 * TAU5, 0.3 + 4 * TAU5)], hit(0.34, 0.62, 0.34, 0, 0, 0)],
                seats=[{"at": [0, 0.62, 0], "yaw": 180, "size": [0.36, 0.7, 0.36]}])


TAU5 = 2 * math.pi / 5
SCRIPT = "moon/suits_"

PROPS = {
    "moon_suits_stripes": prop(stripes()),
    **{f"moon_suits_dado_{n}": prop(dado(w)) for n, w in (("south", 5.27), ("west", 5.45), ("north", 3.65), ("works", 4.25), ("works_west", 7.9))},
    "moon_suits_pipes_west": prop(pipes(9.7, [(SAGE, 0.035), (STEEL, 0.02), (BRASS, 0.016)])), "moon_suits_pipes_east": prop(pipes(9.7, [(ORANGE, 0.035), (SAGE, 0.028), (STEEL, 0.018)])),
    "moon_suits_photo": prop([], script=SCRIPT + "photo"),
    "moon_suits_rack": prop(rack() + shelf_things(), script=SCRIPT + "rack"),
    "moon_suits_sign": prop(sign(), script=SCRIPT + "sign"),
    "moon_suits_hard": prop(hard_stand(), script=SCRIPT + "hard"),
    "moon_suits_hooks": prop(hook_board(), script=SCRIPT + "hooks"),
    "moon_suits_dust": prop(dust_station(), script=SCRIPT + "dust"),
    "moon_suits_scale": prop(scale(), script=SCRIPT + "scale"),
    "moon_suits_toss": prop(toss(), script=SCRIPT + "toss"),
    "moon_suits_slate": prop(slate(), script=SCRIPT + "slate"),
    "moon_suits_bench": bench(1.55), "moon_suits_bench_short": bench(1.4),
    "moon_suits_clipboard": prop(clipboard()),
    "moon_suits_chamber": prop(chamber(), script=SCRIPT + "chamber"),
    "moon_suits_helmet": prop([], script=SCRIPT + "helmet"),
    "moon_suits_porch": prop(porch(), script=SCRIPT + "porch"),
    "moon_suits_pole": prop(hop_pole(), script=SCRIPT + "pole"),
    "moon_suits_board": prop(board(), script=SCRIPT + "board"),
    "moon_suits_cell": prop(fuel_cell(), script=SCRIPT + "cell"),
    "moon_suits_pump": prop(pump(), script=SCRIPT + "pump"),
    "moon_suits_battery": prop(battery(), script=SCRIPT + "battery"),
    "moon_suits_water": prop(water(), script=SCRIPT + "water"),
    "moon_suits_scrubber": prop(scrubber(), script=SCRIPT + "scrubber"),
    "moon_suits_oxygen": prop(oxygen(), script=SCRIPT + "oxygen"),
    "moon_suits_air": prop(air_plant(), script=SCRIPT + "air"),
    "moon_suits_workbench": prop(workbench(), script=SCRIPT + "bench"),
    "moon_suits_pegboard": prop(pegboard()),
    "moon_suits_stool": stool(),
}
EAST, WEST, SOUTH, NORTH = 5.92, -5.92, 6.85, 1.405 # The suit room's walls, inside


def paper(id, text, x, y, z, yaw): return P(id, "document", x, z, yaw, y=y, text="moon_suits/" + text, standing=True)


def photo(name, x, hung, caption): return P("suits_photo_" + name, "moon_suits_photo", x, NORTH, 0, y=1.62, texture=f"res://art/textures/moon_suits/{name}.jpg", width=0.62, hung=hung, caption=caption)


def place():
    props = [
        P("suits_helmet", "moon_suits_helmet", 0, 4), P("suits_stripes", "moon_suits_stripes", 0, 4.1),
        P("suits_rack", "moon_suits_rack", EAST, 4.14, 270), P("suits_sign", "moon_suits_sign", 0, SOUTH, 180, y=2.31),
        P("suits_hard", "moon_suits_hard", -2.15, SOUTH, 180), P("suits_hooks", "moon_suits_hooks", 2.45, SOUTH, 180), P("suits_dust", "moon_suits_dust", 2.35, SOUTH, 180),
        P("suits_scale", "moon_suits_scale", WEST, 6.15, 90), P("suits_toss", "moon_suits_toss", -3.75, NORTH + 0.04, 0), P("suits_slate", "moon_suits_slate", WEST, 4.35, 90),
        P("suits_bench_west", "moon_suits_bench", WEST, 4.35, 90), P("suits_bench_window", "moon_suits_bench_short", 3.85, SOUTH, 180), P("suits_bench_north", "moon_suits_bench", 2.7, NORTH, 0),
        P("suits_clipboard_tonight", "moon_suits_clipboard", 1.55, SOUTH, 180, y=1.35), paper("suits_tonight", "tonight", 1.55, 1.56, SOUTH - 0.03, 180),
        P("suits_clipboard_out", "moon_suits_clipboard", -1.45, SOUTH, 180, y=1.33), paper("suits_going_out", "going_out", -1.45, 1.54, SOUTH - 0.03, 180),
        paper("suits_dust_note", "dust", 1.7, 1.12, SOUTH - 0.012, 180), paper("suits_hard_tag", "hard_suit", -2.82, 1.35, SOUTH - 0.012, 180),
        P("suits_chamber", "moon_suits_chamber", 0, 8.75), P("suits_porch", "moon_suits_porch", 0, 10.5), P("suits_pole", "moon_suits_pole", 1.95, 13.0, y=rn(ground(1.95, 13.0))),
        P("suits_dado_south_west", "moon_suits_dado_south", -3.285, SOUTH, 180), P("suits_dado_south_east", "moon_suits_dado_south", 3.285, SOUTH, 180), P("suits_dado_west", "moon_suits_dado_west", WEST, 4.1, 90),
        P("suits_dado_north_west", "moon_suits_dado_north", -2.58, NORTH, 0), P("suits_dado_north_east", "moon_suits_dado_north", 2.58, NORTH, 0),
        photo("walk_1964", 1.95, 90, "GRAVITY PRACTICE, 1964. THIS WAY UP."), photo("walk_1965", 2.7, -90, "GRAVITY PRACTICE, 1965. SO IS THIS ONE."), photo("ranger_1964", 3.5, 0, "FIRST LOOK, 1964. WE LIVE OFF THE EDGE."),
        # The works
        P("suits_works_pipes_west", "moon_suits_pipes_west", 6.08, -5.96, 90), P("suits_works_pipes_east", "moon_suits_pipes_east", 11.92, -5.96, 270),
        P("suits_works_dado_west", "moon_suits_dado_works_west", 6.08, -6.88, 90), P("suits_works_dado_east", "moon_suits_dado_works", 11.92, -3.27, 270), P("suits_works_dado_north_east", "moon_suits_dado_works", 11.92, -8.7, 270),
        P("suits_works_board", "moon_suits_board", 11.92, -8.35, 270), P("suits_works_cell", "moon_suits_cell", 11.92, -3.7, 270), P("suits_works_pump", "moon_suits_pump", 10.75, -1.08, 180),
        P("suits_works_battery", "moon_suits_battery", 7.35, -1.08, 180), P("suits_works_water", "moon_suits_water", 6.08, -4.3, 90), P("suits_works_scrubber", "moon_suits_scrubber", 6.08, -6.25, 90),
        P("suits_works_oxygen", "moon_suits_oxygen", 6.08, -8.4, 90), P("suits_works_air", "moon_suits_air", 9.0, -5.9), P("suits_works_bench", "moon_suits_workbench", 9.0, -10.85, 0),
        P("suits_works_stool", "moon_suits_stool", 9.0, -9.75), P("suits_works_pegboard", "moon_suits_pegboard", 10.9, -10.84, 0, y=1.25),
        paper("suits_works_restart", "restart", 11.90, 1.45, -6.95, 270), paper("suits_works_water_label", "water", 6.115, 1.50, -4.83, 90),
        paper("suits_works_scrubber_card", "scrubber", 6.095, 1.45, -5.4, 90), P("suits_works_bench_note", "document", 9.75, -10.4, 8, y=0.915, text="moon_suits/bench"),
    ]
    lights = [Lt("suits_light_rack", 4.7, 5.6, H, (0.3, 1.2), 0.6, 5, TUBE), Lt("suits_light_hard", -2.15, 5.3, H, (0.3, 0.3), 0.7, 4, TUBE),
              Lt("suits_works_light", 7.6, -5.5, H, (0.3, 1.2), 0.35, 6, TUBE, panel=False), Lt("suits_works_light_east", 10.4, -5.5, H, (0.3, 1.2), 0.35, 6, TUBE, panel=False), Lt("suits_works_lamp", 9.0, -10.3, 1.9, (0.3, 0.2), 0.5, 3, LAMP, panel=False)]
    return {"props": props, "lights": lights}


def V(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("arrival", 0, 1.7, 180, 2), V("rack", 1.6, 4.4, -92, 0), V("ivy", 3.7, 6.1, -95, 2), V("shelf", 4.35, 3.2, -90, 18), V("hard", -2.0, 4.9, 175, -2), V("hooks", 2.3, 5.6, 180, -8), V("west", 0.5, 3.4, 105, -4), V("scale", -4.6, 5.9, 110, -8),
    V("north", 0.2, 6.4, -20, 0), V("photos", 2.7, 3.4, 0, 0), V("toss", -3.75, 2.1, 180, -8), V("chamber", -0.9, 9.9, 0 - 35, -4), V("chamber_out", 0.7, 7.5, 170, -6),
    V("porch", 0.0, 17.0, 0, -2, 1.17), V("porch_side", 4.4, 14.6, 58, -6, 1.3), V("pole", 1.0, 16.4, -14, 8, 1.17),
    V("works", 6.9, -2.3, -35, -4), V("works_door", 9.0, -1.5, 0, 0), V("works_board", 10.1, -8.35, -90, -4), V("works_cell", 9.7, -3.6, -90, -8), V("works_pump", 10.5, -2.9, 190, -14), V("works_battery", 7.6, -2.9, 170, -20),
    V("works_water", 7.7, -4.3, 90, -6), V("works_scrubber", 7.8, -6.3, 90, -10), V("works_oxygen", 8.0, -8.4, 90, -4), V("works_bench", 9.0, -9.2, 0, -14), V("works_west", 11.2, -9.6, 60, -4),
    V("bench_use", 9.0, -9.2, 0, -14, station="Generated/Props/SuitsWorksBench/Station", use=True), V("toss_use", -3.75, 2.1, 180, 0, station="Generated/Props/SuitsToss/Station", use=True),
]
