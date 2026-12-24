#!/usr/bin/env python3
"""The Lapwing club's pool: the basin, the deck, the diving boards, the underwater gallery
and the pump room. gym_floor.py reads this. Scripts are in game/props/gym/pool_*.gd.

The basin, the pipes and the marks on the deck are written in the floor's own
coordinates and stand at [0, 0]. Windows and lamps must agree with pool_data.gd and
pool_water.gdshaderinc.
"""
from gym_kit import *

W, N, E, S = POOL
POOL_TILE, STEP = "gym_pool_tile", "gym_pool_step"
CONCRETE, GRAY, DARK = "#9a9d9f r0.9", "#8a8f94 r0.6", "#3b4148 r0.5"
WHITE_PAINT, RUBBER = "#f1ece0 r0.35", "#17191d r0.8"
kinds = {}


def add(kind, boxes, **more):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    boxes = sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))
    kinds["gym_pool_" + kind] = prop([{k: v for k, v in q.items() if v is not None} for q in boxes], **more)


def slab(w, h, r, depth, x, y, z, material, turn=None):
    """An upright panel with round corners."""
    out = []
    for cx, cy, start in ((w / 2 - r, h - r, 0), (-w / 2 + r, h - r, 90), (-w / 2 + r, r, 180), (w / 2 - r, r, 270)):
        out += arc(cx, cy, r, start, start + 90, 6)
    return prism(out, depth, x, y - 0.0, z, material, turn)


def ring(w, h, r, x, y, z, side, thick, material):
    """A round-cornered hoop of tube facing `side`: "x" or "z". x, y, z is its middle."""
    out = []
    for cx, cy, start in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        out += arc(cx, cy, r, start, start + 90, 8)
    out.append(out[0]), out.append(out[1])
    points = [[0, v + h / 2, u] if side == "x" else [u, v + h / 2, 0] for u, v in out]
    o = tube(points, thick, material, x, y - h / 2, z, sides=10)
    o["size"] = [rn(o["size"][0] + thick), rn(h), rn(o["size"][2] + thick)] # The generator tells tubes apart by size.
    return o


# Basin

WEST_HOLES = [(-10.0, 1.95, 2.6, 2.3, 0.35), (-7.0, 1.95, 2.6, 2.3, 0.35), (-4.0, 1.95, 2.6, 2.3, 0.35),
              (-1.35, 2.2, 1.1, 1.1, 0.55), (0.75, 2.65, 0.9, 0.9, 0.45)]
NORTH_HOLES = [(12.45, 1.95, 2.6, 2.3, 0.35), (16.25, 1.95, 2.6, 2.3, 0.35)]


def basin_wall(axis, at, a, c, low, holes, inner, outer, out_low=None):
    """A wall along `axis` ("z" or "x") from a to c, its inside face at `at`, 0.2 thick outward."""
    q = []
    way = -1 if inner < 0 else 1

    def piece(u0, u1, y0, y1):
        if u1 - u0 < 0.01 or y1 - y0 < 0.01:
            return
        for layer, material in ((0.05, POOL_TILE), (0.15, outer)):
            m = at + way * layer
            if axis == "z":
                q.append(b(0.1, y1 - y0, u1 - u0, m, y0, (u0 + u1) / 2, material))
            else:
                q.append(b(u1 - u0, y1 - y0, 0.1, (u0 + u1) / 2, y0, m, material))
    here = a
    for u, y, w, h, r in sorted(holes):
        piece(here, u - w / 2, low, 3.94)
        piece(u - w / 2, u + w / 2, low, y - h / 2)
        piece(u - w / 2, u + w / 2, y + h / 2, 3.94)
        here = u + w / 2
        for sx in (-1, 1):
            for sy in (-1, 1):
                points = [[sx * w / 2, 0 if sy < 0 else r]] + [[sx * (w / 2 - r + r * math.sin(t)), (r - r * math.cos(t)) if sy < 0 else (r * math.cos(t))]
                                                                for t in [math.pi / 2 * i / 8 for i in range(8, -1, -1)]]
                base = y - h / 2 if sy < 0 else y + h / 2 - r
                for layer, material in ((0.05, POOL_TILE), (0.15, outer)):
                    m = at + way * layer
                    q.append(prism(points, 0.1, m, base, u, material, [0, 90, 0]) if axis == "z" else prism(points, 0.1, u, base, m, material))
        for off, thick in ((0.2, 0.05), (0.0, 0.028)):
            m = at + way * off
            q.append(ring(w, h, r, *((m, y, u) if axis == "z" else (u, y, m)), "x" if axis == "z" else "z", thick, CHROME))
        count = 16 if w < 1.5 else 28 # Bolts round the frame
        for i in range(count):
            t = math.tau * i / count
            bx, by = math.cos(t), math.sin(t)
            k = 1 / max(abs(bx) / (w / 2 + 0.11), abs(by) / (h / 2 + 0.11))
            if w < 1.5:
                k = w / 2 + 0.1
            px, py = bx * k, by * k
            cut = max(abs(px) - (w / 2 - r), 0), max(abs(py) - (h / 2 - r), 0)
            if min(cut) > 0:
                far = math.hypot(*cut)
                px = math.copysign(w / 2 - r + cut[0] / far * (r + 0.11), px)
                py = math.copysign(h / 2 - r + cut[1] / far * (r + 0.11), py)
            m = at + way * 0.2
            q.append(b(0.02, 0.03, 0.03, m, y + py - 0.015, u + px, STEEL) if axis == "z" else b(0.03, 0.03, 0.02, u + px, y + py - 0.015, m, STEEL))
    piece(here, c, low, 3.94)
    return q


def basin():
    q = []
    t = 0.2
    # West and east walls stand on the ground beside the gallery, and hang under the deck in the pump room.
    q += basin_wall("z", W, -12.7, 4.2, 0, WEST_HOLES, -1, "gym_tile_cobalt")
    q += basin_wall("z", W, 4.2, 12.7, 2.4, [], -1, CONCRETE)
    q += basin_wall("z", E, -12.7, 4.2, 0, [], 1, CONCRETE)
    q += basin_wall("z", E, 4.2, 12.7, 2.4, [], 1, CONCRETE)
    q += basin_wall("x", N, W, E, 0, NORTH_HOLES, -1, "gym_tile_cobalt")
    q += basin_wall("x", S, W, E, 2.4, [], 1, CONCRETE)
    q += [hit(t, 4, 25.4, W - t / 2, 0, 0), hit(t, 4, 25.4, E + t / 2, 0, 0), hit(7.5, 4, t, 14.35, 0, N - t / 2), hit(7.5, 1.6, t, 14.35, 2.4, S + t / 2)]
    q += [b(0.2, 4 - 0.06, 0.012, x, 0, -12.706, "gym_tile_cobalt") for x in (W - 0.1, E + 0.1)] # The corners seen from the gallery
    # The bottom: shallow, falling, deep.
    long, tilt = math.hypot(6, 2.4), math.degrees(math.atan2(2.4, 6))
    q += [b(7.5, 0.08, 9.5, 14.35, 2.6, 7.75, POOL_TILE), b(7.9, 0.2, 8.5, 14.35, 2.4, 8.45, CONCRETE), hit(7.9, 0.28, 9.6, 14.35, 2.4, 7.8)]
    q += [b(7.5, 0.1, 9.5, 14.35, 0.18, -7.75, POOL_TILE), hit(7.9, 0.28, 9.6, 14.35, 0, -7.8)]
    down = 0.05
    q += [b(7.5, 0.1, long, 14.35, 1.48 - down * math.cos(math.radians(tilt)) - 0.05, down * math.sin(math.radians(tilt)), POOL_TILE, turn=[-tilt, 0, 0])]
    down = 0.15
    q += [{**hit(7.9, 0.3, long + 0.1, 14.35, 1.48 - down * math.cos(math.radians(tilt)) - 0.15, down * math.sin(math.radians(tilt))), "turn": [rn(-tilt), 0, 0]}]
    # Coping, with a rounded nose, and the gutter behind it.
    for x in (W - 0.12, E + 0.12):
        q += [b(0.30, 0.07, 25.42, x, 3.934, 0, "gym_tile", r=0.03), b(0.18, 0.004, 25.9, x + (-0.25 if x < 14 else 0.25), 4.0, 0, "gym_pool_grate")]
    for z in (N - 0.12, S + 0.12):
        q += [b(7.6, 0.07, 0.30, 14.35, 3.934, z, "gym_tile", r=0.03), b(8.42, 0.004, 0.18, 14.35, 4.0, z + (-0.25 if z < 0 else 0.25), "gym_pool_grate")]
    # Broad steps in the south-west corner, 1.5 m wide.
    for i in range(6):
        top = 3.78 - 0.2 * i
        front = S - 0.36 * (i + 1)
        if top < 2.7:
            break
        q += [b(1.5, top - 2.68, 0.36, W + 0.75, 2.68, front + 0.18, STEP), b(1.5, 0.006, 0.05, W + 0.75, top, front + 0.03, COBALT), b(1.5, 0.05, 0.006, W + 0.75, top - 0.05, front - 0.003, COBALT)]
    run, rise = 2.16, 1.32
    slope, deg = math.hypot(run, rise), math.degrees(math.atan2(rise, run))
    mid = (S - run / 2 - 0.03, 4.004 - rise / 2) # A hair above the wall, or its edge would stop people
    q += [{**hit(1.5, 0.2, slope, W + 0.75, mid[1] - 0.1 * math.cos(math.radians(deg)) - 0.1, mid[0] + 0.1 * math.sin(math.radians(deg))), "turn": [rn(-deg), 0, 0]}]
    rail_x = W + 1.44
    q += [tube([[0, 0, 0.45], [0, 0.98, 0.45], [0, 1.02, 0.4], [0, 1.02, 0.1], [0, 0.98, 0.0], [0, -0.32, -2.05], [0, -0.42, -2.12], [0, -1.32, -2.12]][::1], 0.021, CHROME, rail_x, 4.0, S)]
    q[-1]["size"][1] = 1.02
    q += [cyl(0.09, 0.012, rail_x, 4.0, S + 0.45, CHROME), tube([[0, 0.0, 0], [0, 1.18, 0]], 0.018, CHROME, rail_x, 3.36, S - 1.0)]
    q += [hit(0.05, 1.0, 0.5, rail_x, 4.0, S + 0.2)]
    # Rims of the lamps, and small round inlets.
    for x, y, z in ((E, 2.5, -10), (E, 2.5, -5), (E, 2.7, 0), (E, 3.25, 5), (E, 3.25, 9.5), (W, 3.25, 4), (W, 3.25, 8.5)):
        q += [ring(0.34, 0.34, 0.17, x, y, z, "x", 0.02, CHROME)]
    q += [ring(0.34, 0.34, 0.17, 14.35, 1.9, N, "z", 0.02, CHROME)]
    for z in (-11.5, -7.5, -2.5, 2.5, 7.2, 11.4):
        q += [ring(0.09, 0.09, 0.045, E, 3.3 if z > 2 else 2.0, z, "x", 0.012, STEEL), sph(0.06, 0.09, 0.09, E, (3.3 if z > 2 else 2.0) - 0.045, z, RUBBER)]
    for x, z in ((12.4, -9.5), (16.3, -9.5)): # Drains
        q += [b(0.45, 0.012, 0.45, x, 0.28, z, DARK, r=0.005)] + [b(0.4, 0.006, 0.02, x, 0.291, z - 0.17 + i * 0.057, STEEL) for i in range(7)]
    return q


add("basin", basin(), script="gym/pool")


# Deck

def block():
    """A starting block. +Z is the side the swimmer climbs up, so the pool is at -Z."""
    q = [b(0.46, 0.6, 0.40, 0, 0, 0.02, WHITE_PAINT, r=0.05, solid=True), b(0.5, 0.05, 0.62, 0, 0.63, -0.05, COBALT, r=0.02, turn=[-9, 0, 0]),
         b(0.44, 0.008, 0.54, 0, 0.6815, -0.05, "#12336e r0.95", turn=[-9, 0, 0]), b(0.42, 0.2, 0.26, 0, 0, 0.33, WHITE_PAINT, r=0.03, solid=True), b(0.36, 0.006, 0.2, 0, 0.2, 0.33, "#12336e r0.95")]
    for x in (-0.19, 0.19): # Bars for backstroke
        q += [tube([[0, 0, 0], [0, 0, -0.1], [0, 0.02, -0.12]], 0.013, CHROME, x, 0.42, -0.18)]
    q += [tube([[-0.19, 0.02, 0], [0.19, 0.02, 0]], 0.013, CHROME, 0, 0.42, -0.30)]
    return q


add("block", block(), script="gym/pool_block")


def springboard():
    """The one-meter board without the plank, which moves. +Z is the ladder; the pool is at -Z."""
    q = [hit(0.62, 1.0, 1.05, 0, 0, 0.35)]
    for x in (-0.3, 0.3):
        q += [tube([[0, 0.02, 0.78], [0, 0.9, 0.78]], 0.028, CHROME, x), tube([[0, 0.02, 0.1], [0, 0.88, -0.1]], 0.028, CHROME, x), tube([[0, 0.02, -0.32], [0, 0.88, -0.1]], 0.028, CHROME, x),
              tube([[0, 0.12, 0.78], [0, 0.12, -0.26]], 0.018, CHROME, x), b(0.11, 0.012, 0.11, x, 0, 0.78, CHROME), b(0.1, 0.012, 0.56, x, 0, -0.1, CHROME)]
        # Rail beside the plank
        q += [tube([[0, 0.02, 1.16], [0, 1.72, 0.95], [0, 1.8, 0.86], [0, 1.8, -0.1], [0, 1.72, -0.18], [0, 0.88, -0.18]], 0.018, CHROME, x * 1.1)]
    q += [tube([[-0.3, 0.9, 0], [0.3, 0.9, 0]], 0.03, CHROME, 0, 0, 0.78), cyl(0.11, 0.5, 0, 0.64, -0.1, COBALT, turn=[0, 0, 90])]
    for i in range(4):
        q += [b(0.6, 0.025, 0.11, 0, 0.2 + i * 0.21, 1.12 - i * 0.026, "#12336e r0.9", r=0.01)]
    return q


add("springboard", springboard(), script="gym/pool_springboard")


def platform():
    """The four-meter platform, off the edge of the track. +Z is the track; the pool is at -Z."""
    q = [b(1.5, 0.18, 2.5, 0, -0.18, -1.15, WHITE_PAINT, solid=True), b(1.52, 0.09, 2.42, 0, -0.135, -1.21, COBALT), b(1.36, 0.012, 2.3, 0, 0.0, -1.2, "#12336e r0.95"),
         b(1.36, 0.004, 0.1, 0, 0.0125, -2.26, WHITE_PAINT)]
    for x in (-0.5, 0.5): # Arms that carry it, under the track
        q += [prism([[-1.0, 0], [1.0, 0.0], [1.0, 0.05], [-1.0, 0.30]], 0.1, x, -0.48, -0.95, WHITE_PAINT, turn=[0, 90, 0])]
    for x in (-0.71, 0.71):
        q += [tube([[0, 0, 0.02], [0, 1.05, 0.02], [0, 1.1, -0.05], [0, 1.1, -1.75], [0, 1.03, -1.84], [0, 0, -1.84]], 0.022, CHROME, x), tube([[0, 0.55, 0.02], [0, 0.55, -1.84]], 0.014, CHROME, x)]
        q += [tube([[0, 0, z], [0, 1.1, z]], 0.016, CHROME, x) for z in (-0.6, -1.2)] + [hit(0.06, 1.2, 1.9, x, 0, -0.92)]
    return q


add("platform", platform(), script="gym/pool_platform")


def lifeguard():
    """Nadia's chair. It faces the water, +Z."""
    q = [hit(0.72, 1.7, 0.7, 0, 0, -0.05)]
    for x in (-1, 1):
        q += [tube([[x * 0.36, 0, 0.42], [x * 0.27, 1.72, 0.2]], 0.026, WHITE_PAINT), tube([[x * 0.36, 0, -0.42], [x * 0.27, 2.45, -0.3]], 0.026, WHITE_PAINT),
              tube([[x * 0.3, 1.95, -0.28], [x * 0.3, 1.97, 0.25]], 0.02, WHITE_PAINT), tube([[x * 0.285, 1.72, 0.2], [x * 0.3, 1.97, 0.25]], 0.02, WHITE_PAINT),
              b(0.07, 0.022, 0.42, x * 0.3, 1.965, 0.02, COBALT, r=0.01), tube([[x * 0.33, 0.45, 0.36], [x * 0.33, 0.45, -0.4]], 0.016, WHITE_PAINT)]
    for i in range(5):
        q += [b(0.62 - i * 0.03, 0.03, 0.1, 0, 0.28 + i * 0.29, 0.385 - i * 0.037, WHITE_PAINT, r=0.012)]
    q += [b(0.52, 0.04, 0.48, 0, 1.7, -0.04, WHITE_PAINT, r=0.015), b(0.48, 0.05, 0.44, 0, 1.735, -0.04, VINYL_BLUE, r=0.022), b(0.48, 0.42, 0.045, 0, 1.98, -0.285, VINYL_BLUE, r=0.02, turn=[-5, 0, 0]),
          b(0.62, 0.03, 0.2, 0, 1.38, 0.34, WHITE_PAINT, r=0.012)]
    return q


add("lifeguard", lifeguard(), script="gym/pool_lifeguard", seats=[{"at": [0, 1.76, -0.03], "size": [0.75, 2.45, 0.8]}])


def judges():
    """A long table with three empty chairs behind it. It faces the boards, +Z."""
    q = [b(2.6, 0.035, 0.5, 0, 0.71, 0, WHITE_PAINT, r=0.015, solid=True), b(2.62, 0.02, 0.52, 0, 0.695, 0, COBALT, r=0.009), hit(2.6, 0.7, 0.35, 0, 0, 0),
         b(2.5, 0.42, 0.012, 0, 0.27, 0.2, COBALT), b(2.5, 0.07, 0.016, 0, 0.42, 0.2, WHITE_PAINT)]
    q += [tube([[x, 0, z], [x, 0.7, z * 0.9]], 0.018, CHROME) for x in (-1.22, 1.22) for z in (-0.2, 0.2)]
    for i, x in enumerate((-0.85, 0, 0.85)): # Card stands
        q += [b(0.26, 0.02, 0.12, x, 0.745, 0.12, DARK, r=0.008), tube([[-0.2, 0.0, 0], [-0.2, 0.33, 0]], 0.007, CHROME, x, 0.75, 0.12), tube([[0.2, 0.0, 0], [0.2, 0.33, 0]], 0.007, CHROME, x, 0.75, 0.12),
              tube([[-0.2, 0.33, 0], [0.2, 0.33, 0]], 0.007, CHROME, x, 0.75, 0.12), cyl(0.06, 0.09, x + 0.33, 0.745, -0.08, "#ffffff r0.4"), b(0.15, 0.006, 0.21, x - 0.3, 0.745, -0.1, "#f4efdf r0.9", turn=[0, 8 - i * 7, 0]),
              cyl(0.009, 0.15, x - 0.3, 0.68, -0.1, YELLOW, turn=[90, 30, 0])]
    return q


add("judges", judges(), script="gym/pool_judges")
add("chair", [slab(0.4, 0.34, 0.09, 0.03, 0, 0.5, -0.19, VINYL_BLUE), b(0.42, 0.045, 0.4, 0, 0.43, 0, VINYL_BLUE, r=0.02, solid=True)]
    + [tube([[x, 0, 0.17], [x, 0.43, 0.16]], 0.011, CHROME) for x in (-0.18, 0.18)] + [tube([[x, 0, -0.2], [x, 0.44, -0.18], [x, 0.8, -0.215]], 0.011, CHROME) for x in (-0.18, 0.18)],
    seats=[{"at": [0, 0.475, 0], "size": [0.45, 0.85, 0.45]}])


def lounger():
    """A deck chair of vinyl straps, feet toward +Z."""
    q = [hit(0.62, 0.36, 1.2, 0, 0, 0.25), hit(0.62, 0.7, 0.5, 0, 0, -0.55)]
    for x in (-0.31, 0.31):
        q += [tube([[0, 0.34, 0.86], [0, 0.32, -0.28], [0, 0.82, -0.84]], 0.017, CHROME, x), tube([[0, 0.33, 0.62], [0, 0.0, 0.70]], 0.015, CHROME, x), tube([[0, 0.32, -0.2], [0, 0.0, -0.3]], 0.015, CHROME, x),
              tube([[0, 0.56, -0.56], [0, 0.0, -0.66]], 0.013, CHROME, x), tube([[0, 0.34, -0.26], [0, 0.54, -0.2], [0, 0.55, 0.16], [0, 0.33, 0.2]], 0.014, CHROME, x * 1.06)]
    q += [tube([[-0.31, 0, 0], [0.31, 0, 0]], 0.016, CHROME, 0, y, z) for y, z in ((0.34, 0.86), (0.82, -0.84))]
    for i in range(13):
        q += [b(0.66, 0.012, 0.062, 0, 0.326 + 0.016 * i / 13, 0.80 - i * 0.084, COBALT if i % 4 == 1 else WHITE_PAINT, r=0.005)]
    for i in range(8):
        f = (i + 0.5) / 8
        q += [b(0.66, 0.062, 0.012, 0, 0.30 + 0.5 * f, -0.265 - 0.56 * f, COBALT if i % 4 == 1 else WHITE_PAINT, r=0.005, turn=[-48, 0, 0])]
    return q


add("lounger", lounger(), script="gym/pool_lounger", seats=[{"at": [0, 0.36, -0.12], "size": [0.7, 0.75, 1.7]}])


def bench(long, top=OAK):
    q = [hit(long, 0.45, 0.42, 0, 0, 0)] + [b(long, 0.035, 0.125, 0, 0.415, z, top, r=0.012) for z in (-0.145, 0, 0.145)]
    for x in (-long / 2 + 0.25, long / 2 - 0.25):
        q += [tube([[0, 0.40, -0.19], [0, 0.05, -0.19], [0, 0.015, -0.155], [0, 0.015, 0.155], [0, 0.05, 0.19], [0, 0.40, 0.19]], 0.018, CHROME, x), b(0.05, 0.015, 0.42, x, 0.40, 0, CHROME)]
    return q


def places(long, count, y=0.45):
    step = long / count
    return [{"at": [rn(-long / 2 + step * (i + 0.5)), y, 0], "size": [rn(step - 0.04), 0.7, 0.45]} for i in range(count)]


add("bench", bench(3.0), seats=places(3.0, 3))
add("bench_long", bench(4.4), seats=places(4.4, 4))


def gallery_bench():
    long = 2.3
    q = [b(long, 0.32, 0.4, 0, 0.0, 0, "gym_tile_cobalt", solid=True), b(long + 0.06, 0.09, 0.5, 0, 0.36, 0, VINYL_BLUE, r=0.04, solid=True), b(long - 0.02, 0.04, 0.42, 0, 0.32, 0, CHROME)]
    return q + [cyl(0.02, 0.006, x, 0.447, 0, CHROME) for x in (-0.76, 0, 0.76)]


add("gallery_bench", gallery_bench(), seats=places(2.3, 3, 0.46))


def rack():
    """Kickboards on edge above, pull buoys below, a net of balls at one end. Faces +Z."""
    q = [hit(1.7, 1.25, 0.46, 0, 0, 0)]
    for x in (-0.83, 0.83):
        q += [tube([[0, 0, -0.2], [0, 1.22, -0.2]], 0.016, CHROME, x), tube([[0, 0, 0.2], [0, 1.02, 0.2]], 0.016, CHROME, x), tube([[0, 1.0, 0.2], [0, 1.22, -0.2]], 0.012, CHROME, x)]
    for y in (0.12, 0.62):
        q += [tube([[-0.83, 0, z], [0.83, 0, z]], 0.012, CHROME, 0, y, 0) for z in (-0.2, -0.07, 0.07, 0.2)]
    q += [tube([[-0.83, 0, 0.2], [0.83, 0, 0.2]], 0.012, CHROME, 0, y, 0) for y in (0.28, 0.8)]
    return q + [b(1.6, 0.1, 0.014, 0, 1.12, -0.19, COBALT, r=0.005)]


add("rack", rack(), script="gym/pool_rack")


def caps():
    """Shelf with goggles, and pegs with caps. Hangs on a wall, faces +Z."""
    return [slab(1.5, 0.86, 0.09, 0.02, 0, 0, 0.012, WHITE_PAINT), slab(1.56, 0.92, 0.12, 0.012, 0, -0.03, 0.006, COBALT), b(1.3, 0.025, 0.17, 0, 0.12, 0.1, WHITE_PAINT, r=0.01), b(1.3, 0.04, 0.01, 0, 0.13, 0.18, CHROME)] \
        + [tube([[0, 0.02, 0.02], [0, 0, 0.09], [0, 0.025, 0.11]], 0.007, CHROME, -0.5 + i * 0.25, 0.62, 0) for i in range(5)]


add("caps", caps(), script="gym/pool_caps")


def towels():
    q = [hit(1.1, 1.5, 0.4, 0, 0, 0)]
    for x in (-0.54, 0.54):
        q += [b(0.025, 1.5, 0.4, x, 0, 0, WHITE_PAINT, r=0.01)]
    q += [b(1.06, 0.025, 0.4, 0, y, 0, WHITE_PAINT) for y in (0.08, 0.52, 0.96, 1.44)] + [b(1.06, 1.42, 0.012, 0, 0.06, -0.19, COBALT)]
    dice = __import__("random").Random(4)
    for shelf, y in enumerate((0.105, 0.545)):
        for i in range(3):
            for j in range(4 if shelf == 0 else 3):
                q += [b(0.3, 0.072, 0.31, -0.34 + i * 0.34 + dice.uniform(-0.01, 0.01), y + j * 0.074, 0.01 + dice.uniform(-0.01, 0.01), dice.choice(["#f6f3ea r0.98", "#f6f3ea r0.98", "#2a62be r0.98"]), r=0.03)]
    return q


add("towels", towels(), script="gym/pool_towels")


def reel():
    """Where the lane ropes wind up. The crank is at +Z's right."""
    q = [hit(1.3, 1.0, 0.7, 0, 0, 0)]
    for x in (-0.62, 0.62):
        q += [tube([[x, 0.06, -0.33], [x, 0.62, 0]], 0.022, WHITE_PAINT), tube([[x, 0.06, 0.33], [x, 0.62, 0]], 0.022, WHITE_PAINT), tube([[x, 0.07, -0.33], [x, 0.07, 0.33]], 0.022, WHITE_PAINT)]
        q += [cyl(0.11, 0.03, x, 0.045, z, RUBBER, turn=[0, 0, 90]) for z in (-0.33, 0.33)]
    return q + [tube([[-0.62, 0.07, z], [0.62, 0.07, z]], 0.018, WHITE_PAINT) for z in (-0.33, 0.33)]


add("reel", reel(), script="gym/pool_ropes")


def pace_clock():
    """A clock for swimmers, on wheels. One turn is a minute."""
    q = [hit(0.75, 1.0, 0.5, 0, 0, 0)]
    for x in (-0.36, 0.36):
        q += [tube([[x, 0.05, 0.26], [x * 0.75, 0.88, 0]], 0.02, CHROME), tube([[x, 0.05, -0.26], [x * 0.75, 0.88, 0]], 0.02, CHROME), cyl(0.09, 0.03, x, 0.0, 0.26, RUBBER, turn=[0, 0, 90]), cyl(0.09, 0.03, x, 0.0, -0.26, RUBBER, turn=[0, 0, 90])]
    return q + [tube([[-0.36, 0.05, 0.26], [0.36, 0.05, 0.26]], 0.014, CHROME), cyl(1.0, 0.1, 0, 1.28, 0, WHITE_PAINT, turn=[90, 0, 0]), cyl(1.04, 0.06, 0, 1.30, -0.005, COBALT, turn=[90, 0, 0])]


add("pace_clock", pace_clock(), script="gym/pool_pace_clock")


def board():
    """The counter: three lanes of light bulbs. Hangs under the track, faces +Z. Its origin is its bottom edge."""
    q = [slab(4.0, 1.42, 0.12, 0.14, 0, 0, 0, WHITE_PAINT), slab(3.86, 1.28, 0.08, 0.02, 0, 0.07, 0.07, INK)]
    return q + [tube([[x, 1.4, 0], [x, 1.62, 0]], 0.02, CHROME) for x in (-1.5, 1.5)] + [cyl(0.12, 0.012, x, 1.538, 0, CHROME) for x in (-1.5, 1.5)]


add("board", board(), script="gym/pool_board")
add("ladder", [tube([[x, -1.7, 0.09], [x, 0.0, 0.09], [x, 0.62, 0.09], [x, 0.76, -0.02], [x, 0.78, -0.2], [x, 0.7, -0.36], [x, 0.0, -0.40]], 0.021, CHROME) for x in (-0.25, 0.25)]
    + [b(0.48, 0.03, 0.08, 0, y, 0.09, WHITE_PAINT, r=0.012) for y in (-0.45, -0.8, -1.15, -1.5)] + [cyl(0.08, 0.012, x, 0, -0.40, CHROME) for x in (-0.25, 0.25)], script="gym/pool_ladder")
add("ring_buoy", [slab(0.9, 0.95, 0.12, 0.02, 0, 0, 0.012, COBALT), tube([[0, 0.02, 0.02], [0, 0, 0.12], [0, 0.03, 0.14]], 0.01, CHROME, 0, 0.66)], script="gym/pool_rescue")
add("switches", [slab(0.44, 0.34, 0.04, 0.03, 0, 0, 0.016, WHITE_PAINT), slab(0.48, 0.38, 0.05, 0.016, 0, -0.02, 0.008, COBALT)], script="gym/pool_switches")


def lectern():
    q = [cyl(0.42, 0.02, 0, 0, 0, CHROME), cyl(0.05, 0.98, 0, 0.02, 0, CHROME), hit(0.4, 1.1, 0.35, 0, 0, 0)]
    return q + [b(0.5, 0.02, 0.4, 0, 1.03, 0, OAK, r=0.008, turn=[22, 0, 0]), b(0.5, 0.03, 0.018, 0, 0.965, 0.19, OAK, r=0.006, turn=[22, 0, 0])]


add("log", lectern(), script="gym/pool_log")
add("marks", [], script="gym/pool_marks")
add("bucket", [lathe([[0.12, 0], [0.15, 0.24], [0.158, 0.25], [0.15, 0.255], [0.142, 0.24], [0.112, 0.012], [0, 0.012]], 0, 0, 0, COBALT, sides=24), tube([[-0.15, 0.24, 0], [-0.13, 0.36, 0.04], [0, 0.4, 0.05], [0.13, 0.36, 0.04], [0.15, 0.24, 0]], 0.005, CHROME)], script="gym/pool_rings")
add("drum", [lathe([[0, 0], [0.25, 0], [0.27, 0.02], [0.27, 0.15], [0.26, 0.16], [0, 0.16]], 0, 0, 0, "#fff6e4 r0.5 g1.5"), cyl(0.56, 0.02, 0, 0.15, 0, CHROME)])
add("gift", [], script="gym/pool_gift")

# Gallery

add("shimmer", [], script="gym/pool_shimmer")


def hydrophone():
    """A listening post on the wall between two windows. Faces +Z."""
    return [slab(0.3, 0.62, 0.05, 0.06, 0, 0, 0.03, WHITE_PAINT), slab(0.26, 0.2, 0.03, 0.01, 0, 0.36, 0.062, DARK), cyl(0.075, 0.02, 0, 0.12, 0.062, CHROME, turn=[90, 0, 0]),
            b(0.14, 0.02, 0.05, 0, 0.27, 0.08, CHROME, r=0.008)]


add("hydrophone", hydrophone(), script="gym/pool_hydrophone")

# Pump room and passage

def filters():
    """Three sand tanks in a row, joined by pipes. The valves are at +Z."""
    q = []
    for x in (-1.5, 0, 1.5):
        q += [hit(1.0, 1.75, 1.0, x, 0, 0), lathe([[0.36, 0], [0.4, 0.02], [0.4, 0.08], [0.5, 0.2], [0.52, 0.3], [0.52, 1.15], [0.48, 1.36], [0.36, 1.52], [0.16, 1.6], [0.16, 1.66], [0, 1.66]], x, 0, 0, COBALT, sides=32),
              lathe([[0.525, 0], [0.53, 0.01], [0.53, 0.07], [0.525, 0.08]], x, 0.7, 0, WHITE_PAINT, sides=32), cyl(0.36, 0.05, x, 1.64, 0, STEEL)]
        q += [cyl(0.03, 0.05, x + 0.13 * math.cos(i * math.pi / 4), 1.68, 0.13 * math.sin(i * math.pi / 4), DARK) for i in range(8)]
        q += [tube([[0, 1.3, 0.4], [0, 1.36, 0.62], [0, 1.3, 0.70], [0, 0.3, 0.70], [0, 0.24, 0.62], [0, 0.24, 0.42]], 0.05, WHITE_PAINT, x), b(0.18, 0.2, 0.18, x, 0.78, 0.70, DARK, r=0.03), cyl(0.15, 0.03, x, 1.05, 0.70, STEEL), cyl(0.15, 0.03, x, 0.62, 0.70, STEEL)]
    return q + [tube([[-2.1, 0.12, 0.70], [2.1, 0.12, 0.70]], 0.06, GREEN, 0), tube([[-1.5, 1.42, 0.86], [1.5, 1.42, 0.86]], 0.0, WHITE_PAINT)][:1]


add("filters", filters(), script="gym/pool_filters")


def lining():
    """Dark tile on the dry side of the gallery, in the floor's own coordinates. Doors stay clear."""
    q = []
    for a, c in ((-14.85, -7.93), (-6.87, 4.1)):
        q += [b(0.02, 3.72, c - a, 8.11, 0.02, (a + c) / 2, "gym_tile_cobalt")]
    q += [b(0.02, 1.57, 1.06, 8.11, 2.17, -7.4, "gym_tile_cobalt")]
    q += [b(0.55, 3.72, 0.02, 8.39, 0.02, 4.09, "gym_tile_cobalt"), b(0.65, 3.72, 0.02, 10.06, 0.02, 4.09, "gym_tile_cobalt"), b(1.07, 1.57, 0.02, 9.2, 2.17, 4.09, "gym_tile_cobalt")]
    for a, c in ((-14.8, -8.1), (-6.7, 4.0)): # A white line to walk along in the dark
        q += [b(0.012, 0.07, c - a, 8.125, 1.0, (a + c) / 2, WHITE_PAINT)]
    return q


add("lining", lining())


def spares():
    """Coils of lane rope on hooks, and a crate of old kickboards. Leans on a wall, faces +Z."""
    q = [b(1.7, 0.08, 0.02, 0, 1.82, 0.01, WHITE_PAINT)]
    for k, x in enumerate((-0.6, 0.0, 0.6)):
        q += [tube([[0, 0.05, 0.02], [0, 0, 0.12], [0, 0.05, 0.15]], 0.01, CHROME, x, 1.8)]
        for loop in range(2):
            for i in range(22):
                a = math.tau * i / 22
                r = 0.19 + 0.02 * loop
                q += [cyl(0.085, 0.052, x + math.sin(a) * r, 1.58 + math.cos(a) * r * 1.45 - 0.026, 0.05 + loop * 0.075, COBALT if (i // 3 + k) % 2 else WHITE_PAINT, turn=[0, 0, math.degrees(math.atan2(-math.cos(a), -1.45 * math.sin(a)))])]
    q += [b(0.62, 0.03, 0.34, 0.5, 0, 0.2, OAK), hit(0.62, 0.4, 0.34, 0.5, 0, 0.2)] + [b(0.62, 0.09, 0.015, 0.5, y, z, OAK) for y in (0.04, 0.18) for z in (0.035, 0.365)] + [b(0.015, 0.09, 0.34, x, y, 0.2, OAK) for y in (0.04, 0.18) for x in (0.195, 0.805)]
    for i in range(7):
        q += [b(0.035, 0.42, 0.27, 0.26 + i * 0.075, 0.03, 0.2, (COBALT, WHITE_PAINT, SKY)[i % 3], r=0.015, turn=[0, 0, (i % 3 - 1) * 3])]
    q += [b(0.5, 0.75, 0.03, -0.45, 0.0, 0.09, YELLOW, r=0.012, turn=[-7, 0, 0]), b(0.42, 0.3, 0.008, -0.45, 0.34, 0.112, INK, turn=[-7, 0, 0])]
    return q


add("spares", spares())


def diagram():
    """How the water goes round, painted on a board. Faces +Z."""
    q = [slab(2.7, 1.3, 0.1, 0.03, 0, 0, 0.015, WHITE_PAINT), slab(2.78, 1.38, 0.13, 0.02, 0, -0.04, 0.01, COBALT)]
    q += [prism([[-1.15, 0.55], [-0.35, 0.55], [0.1, 0.33], [0.1, 0.32]][:3] + [[0.1, 0.0], [0.1, 0.55]], 0.004, 0, 0.6, 0.032, SKY)]
    q[-1] = prism([[-1.15, 0.56], [-1.15, 0.0], [-0.55, 0.0], [-0.05, 0.36], [0.75, 0.36], [0.75, 0.56]], 0.006, 0, 0.56, 0.031, SKY)
    for w, h, x, y, c in ((0.5, 0.02, 0.98, 0.94, GREEN), (0.02, 0.62, 1.22, 0.34, GREEN), (0.5, 0.02, 0.98, 0.34, GREEN), (0.92, 0.02, 0.26, 0.24, WHITE_PAINT.replace("f1ece0", "8a8f94")), (0.3, 0.02, -0.64, 0.24, "#c96a3a r0.4"), (0.02, 0.33, -0.79, 0.24, "#c96a3a r0.4")):
        q += [b(w, h, 0.005, x, y, 0.031, c)]
    q += [cyl(0.17, 0.02, 0.76, 0.265, 0.04, GREEN, turn=[90, 0, 0])] + [slab(0.13, 0.24, 0.06, 0.02, x, 0.17, 0.04, COBALT) for x in (0.12, 0.29, 0.46)] + [b(0.3, 0.17, 0.02, -0.34, 0.165, 0.04, GREEN, r=0.008)]
    return q


add("diagram", diagram(), script="gym/pool_diagram")


def pump():
    q = [b(0.75, 0.14, 1.35, 0, 0, 0, CONCRETE, solid=True), hit(0.6, 0.75, 1.2, 0, 0, 0), b(0.5, 0.05, 1.15, 0, 0.14, 0, DARK, r=0.01)]
    q += [cyl(0.40, 0.55, 0, 0.17, -0.22, GREEN, turn=[90, 0, 0]), cyl(0.42, 0.05, 0, 0.42, 0.06, STEEL, turn=[90, 0, 0]), cyl(0.36, 0.1, 0, 0.395, -0.55, DARK, turn=[90, 0, 0]), b(0.2, 0.13, 0.22, 0, 0.62, -0.2, DARK, r=0.02)]
    q += [b(0.02, 0.05, 0.5, 0.2 * math.cos(a), 0.42 + 0.2 * math.sin(a), -0.22, GREEN) for a in [i * math.pi / 5 for i in range(10)]]
    q += [lathe([[0.2, 0], [0.24, 0.05], [0.24, 0.2], [0.18, 0.26], [0.07, 0.28]], 0, 0.31, 0.42, COBALT, turn=[90, 0, 0], sides=24), cyl(0.06, 0.2, 0, 0.35, 0.18, CHROME, turn=[90, 0, 0])]
    q += [tube([[0, 0.60, 0.42], [0, 1.0, 0.42], [0, 1.06, 0.42]], 0.055, WHITE_PAINT), cyl(0.17, 0.03, 0, 0.72, 0.42, STEEL)]
    return q


add("pump", pump(), script="gym/pool_pump")


def boiler():
    """An oil-green boiler lying on its cradle. The burner is at +Z's left end."""
    q = [hit(2.1, 1.35, 0.95, 0, 0, 0), cyl(0.95, 1.9, 0, -0.28, 0, GREEN, turn=[0, 0, 90])]
    q[-1]["at"][1] = rn(0.72 - 0.95)
    q += [cyl(0.97, 0.05, x, 0.72 - 0.025, 0, STEEL, turn=[0, 0, 90]) for x in (-0.95, -0.3, 0.35, 0.95)]
    q += [b(0.12, 0.3, 0.8, x, 0, 0, DARK) for x in (-0.65, 0.65)]
    q += [cyl(0.30, 0.04, -0.55, 0.57, 0.47, DARK, turn=[90, 0, 0]), b(0.62, 0.36, 0.05, 0.42, 0.62, 0.47, WHITE_PAINT, r=0.02), tube([[-0.6, 1.15, 0], [-0.6, 1.95, 0], [-0.6, 2.95, 0]], 0.10, STEEL)]
    q += [tube([[0.5, 1.15, 0], [0.5, 1.5, 0], [0.56, 1.56, 0], [1.2, 1.56, 0]], 0.045, "#c96a3a r0.4"), lathe([[0.03, 0], [0.03, 0.05], [0.06, 0.07], [0.06, 0.09], [0.0, 0.14]], 0.0, 1.19, 0, "#c33a2c r0.4", sides=12)]
    return q


add("boiler", boiler(), script="gym/pool_boiler")
add("waves", [slab(0.62, 0.86, 0.05, 0.07, 0, 0, 0.035, WHITE_PAINT), slab(0.5, 0.40, 0.03, 0.01, 0, 0.12, 0.072, INK), b(0.05, 0.3, 0.02, 0, 0.17, 0.076, BLACK)], script="gym/pool_waves")
add("air", [tube([[0, 0, 0.12], [0, 2.3, 0.12]], 0.04, SKY), cyl(0.14, 0.03, 0, 1.25, 0.12, STEEL), cyl(0.14, 0.03, 0, 1.02, 0.12, STEEL), b(0.13, 0.16, 0.13, 0, 1.07, 0.12, DARK, r=0.02), cyl(0.025, 0.1, 0, 1.10, 0.2, CHROME, turn=[90, 0, 0])], script="gym/pool_air")


def test_bench():
    q = [b(1.5, 0.04, 0.6, 0, 0.86, 0, STEEL, r=0.01, solid=True), hit(1.5, 0.85, 0.5, 0, 0, -0.03), b(1.4, 0.03, 0.5, 0, 0.3, 0, STEEL), b(1.5, 0.3, 0.02, 0, 0.9, -0.29, "gym_tile")]
    q += [tube([[x, 0, z], [x, 0.86, z]], 0.02, STEEL) for x in (-0.7, 0.7) for z in (-0.25, 0.25)]
    for i, (x, c) in enumerate(((-0.5, WHITE_PAINT), (-0.15, COBALT), (0.22, WHITE_PAINT))):
        q += [lathe([[0.1, 0], [0.105, 0.02], [0.105, 0.2], [0.05, 0.27], [0.05, 0.3], [0, 0.3]], x, 0.33, 0, c, sides=16), cyl(0.09, 0.03, x, 0.61, 0, INK)]
    q += [b(0.42, 0.02, 0.26, 0.28, 0.9, 0.0, "#2a62be r0.5", r=0.01), b(0.42, 0.2, 0.016, 0.28, 0.91, -0.13, "#2a62be r0.5", r=0.006, turn=[-12, 0, 0]), b(0.36, 0.012, 0.2, 0.28, 0.914, 0.0, "#e9e6dc r0.8")]
    return q


add("test_bench", test_bench(), script="gym/pool_test_kit")
add("salt", [lathe([[0.26, 0], [0.28, 0.02], [0.28, 0.78], [0.29, 0.8], [0.28, 0.82], [0, 0.84]], 0, 0, 0, WHITE_PAINT, sides=28, solid=True), lathe([[0.281, 0], [0.284, 0.005], [0.284, 0.1], [0.281, 0.105]], 0, 0.42, 0, COBALT, sides=28), cyl(0.5, 0.03, 0, 0.82, 0, INK)])


def pipes():
    """Pipes in the floor's own coordinates: from the pumps to the filters and up to the basin."""
    q = []
    # Along the passage, on brackets.
    for i, (y, r, c) in enumerate(((3.15, 0.075, WHITE_PAINT), (2.92, 0.06, GREEN), (2.72, 0.045, "#c96a3a r0.4"), (2.56, 0.03, SKY))):
        q += [tube([[19.74, y, -12.4], [19.74, y, 4.1]], r, c), tube([[19.74, y, 4.3], [19.74, y, 13.4 - i * 0.2], [19.62, y, 13.6 - i * 0.2], [19.0, y, 13.62 - i * 0.2]], r, c)]
        q += [cyl(r * 2 + 0.06, 0.03, 19.74, y - 0.015, z, STEEL, turn=[90, 0, 0]) for z in (-8.2, -4.1, 0.0, 8.4)]
    q += [b(0.05, 0.9, 0.04, 19.82, 2.42, z, DARK) for z in (-10.2, -6.2, -2.1, 2.0, 6.4, 10.6)]
    for z in (-10.0, -5.0, 0.0): # Through the wall to the lamps
        q += [tube([[18.3, 2.5, z], [18.46, 2.5, z], [18.5, 2.54, z], [18.5, 3.7, z]], 0.018, CHROME), b(0.08, 0.12, 0.12, 18.34, 2.44, z, STEEL, r=0.02)]
    # Under the shallow end: from each pump up into the basin, and round to the filters.
    for x in (12.2, 14.9):
        q += [tube([[x, 1.05, 10.82], [x, 1.55, 10.82], [x, 1.65, 10.72], [x, 1.65, 8.6], [x, 1.6, 8.5], [x, 0.2, 8.42]], 0.055, WHITE_PAINT), cyl(0.17, 0.03, x, 1.3, 10.82, STEEL)]
        q += [tube([[x, 0.42, 11.05], [x, 0.42, 11.6], [x, 0.5, 11.68], [x, 2.4, 11.68]], 0.055, GREEN), cyl(0.2, 0.02, x, 2.38, 11.68, STEEL)]
    q += [b(0.012, 0.22, 10.6, 8.106, 1.32, 9.5, COBALT), b(0.012, 0.07, 10.6, 8.106, 1.6, 9.5, SKY), b(0.012, 0.22, 10.6, 19.844, 1.32, 9.5, COBALT), b(0.012, 0.07, 10.6, 19.844, 1.6, 9.5, SKY)]
    q += [b(0.012, h, 16.6, x, y, -4.25, c) for x in (18.306, 19.844) for h, y, c in ((0.22, 1.12, COBALT), (0.07, 1.4, SKY))]
    q += [tube([[10.6, 2.2, 5.0], [18.1, 2.2, 5.0]], 0.05, SKY)] + [tube([[x, 2.2, 5.0], [x, 2.41, 5.0]], 0.03, SKY) for x in (11.4, 13.0, 14.6, 16.2, 17.6)]
    return q


add("pipes", pipes())
add("stool", [cyl(0.34, 0.05, 0, 0.6, 0, VINYL_BLUE, solid=False), cyl(0.36, 0.02, 0, 0.585, 0, CHROME), hit(0.32, 0.6, 0.32, 0, 0, 0)] + [tube([[0.1 * math.cos(a), 0.59, 0.1 * math.sin(a)], [0.2 * math.cos(a), 0, 0.2 * math.sin(a)]], 0.012, CHROME) for a in (0.8, 2.4, 3.9, 5.5)]
    + [tube([[0.165 * math.cos(math.tau * i / 16), 0, 0.165 * math.sin(math.tau * i / 16)] for i in range(17)], 0.008, CHROME, 0, 0.22)], seats=[{"at": [0, 0.66, 0], "size": [0.4, 0.75, 0.4]}])


def cleaning():
    """The long pole with the brush, the leaf net, and a mop in its bucket. Leans on a wall behind it."""
    q = [b(0.36, 0.26, 0.28, 0.35, 0.05, 0.1, YELLOW, r=0.04, solid=True), cyl(0.05, 0.03, 0.22, 0.01, 0.2, RUBBER), cyl(0.05, 0.03, 0.48, 0.01, 0.2, RUBBER), tube([[0.35, 0.2, 0.1], [0.4, 1.5, -0.18]], 0.012, OAK), sph(0.2, 0.16, 0.2, 0.35, 0.16, 0.1, "#d8d2c2 r1")]
    q += [tube([[-0.35, 0.06, 0.05], [-0.42, 2.6, -0.2]], 0.014, CHROME), b(0.42, 0.05, 0.09, -0.35, 0.02, 0.05, COBALT, r=0.01), b(0.4, 0.03, 0.07, -0.35, 0.0, 0.05, "#f4f0e6 r1")]
    q += [tube([[-0.05, 0.0, 0.02], [-0.1, 2.1, -0.2]], 0.012, CHROME)]
    hoop = [[-0.1 + 0.18 * math.cos(math.tau * i / 16), 2.3 + 0.2 * math.sin(math.tau * i / 16), -0.2] for i in range(17)]
    return q + [tube(hoop, 0.01, SKY)]


add("cleaning", cleaning())


def paper(id, text, x, z, yaw, y, **more):
    return P(id, "document", x, z, yaw, y, text="gym_pool/" + text, **more)


PROPS = [P("pool_basin", "gym_pool_basin", 0, 0)] + up(1,
    *[P(f"pool_block_{i + 1}", "gym_pool_block", x, -12.92, 180, lane=i) for i, x in enumerate(LANES)],
    P("pool_springboard", "gym_pool_springboard", 13.1, -13.0, 180),
    P("pool_judges", "gym_pool_judges", 19.0, -9.0, 270), P("pool_judge_chair", "gym_pool_chair", 19.62, -9.85, 270, rep=(1, 3, 0, 0.85)),
    P("pool_lifeguard", "gym_pool_lifeguard", 19.3, -1.0, 270),
    P("pool_lounger", "gym_pool_lounger", 12.9, 14.0, 180, rep=(4, 1, 1.35, 0)),
    P("pool_bench_core", "gym_pool_bench_long", 8.42, -2.2, 90), P("pool_bench_front", "gym_pool_bench", 8.42, 9.7, 90), P("pool_bench_east", "gym_pool_bench", 19.55, 4.0, 270),
    P("pool_rack", "gym_pool_rack", 19.5, 9.6, 270), P("pool_reel", "gym_pool_reel", 19.35, 12.3, 270), P("pool_pace_clock", "gym_pool_pace_clock", 18.95, 14.2, 218),
    P("pool_caps", "gym_pool_caps", 8.105, -5.76, 90, 1.02), P("pool_towels", "gym_pool_towels", 8.32, -10.0, 90), P("pool_log", "gym_pool_log", 8.45, -11.3, 90),
    P("pool_rescue", "gym_pool_ring_buoy", 8.105, -12.6, 90, 1.05), P("pool_switches", "gym_pool_switches", 8.105, -9.05, 90, 1.25),
    P("pool_board", "gym_pool_board", 10.6, -13.38, 0, 2.12), P("pool_marks", "gym_pool_marks", 0, 0), P("pool_bucket", "gym_pool_bucket", 8.45, 1.0, 20),
    P("pool_ladder_west", "gym_pool_ladder", 10.6, 2.35, 90), P("pool_ladder_east", "gym_pool_ladder", 18.1, -7.4, 270), P("pool_ladder_east_shallow", "gym_pool_ladder", 18.1, 7.2, 270),
    P("pool_gift", "gym_pool_gift", 14.35, -12.92, 180),
    P("pool_drum_east", "gym_pool_drum", 19.1, -12.4, 0, 3.58, rep=(1, 7, 0, 4.1)), P("pool_drum_south", "gym_pool_drum", 10.0, 14.1, 0, 3.58, rep=(3, 1, 4.1, 0)), P("pool_drum_north", "gym_pool_drum", 10.0, -14.1, 0, 3.58, rep=(3, 1, 4.1, 0)),
    paper("pool_note_nadia", "nadia", 19.0, -9.85, 262, 0.75),
) + up(2, P("pool_platform", "gym_pool_platform", 14.35, -13.2, 180)) + [
    P("pool_gallery_bench_north", "gym_pool_gallery_bench", 8.45, -10.0, 90), P("pool_gallery_bench_south", "gym_pool_gallery_bench", 8.45, -4.0, 90), P("pool_gallery_bench_end", "gym_pool_gallery_bench", 14.35, -14.55, 0),
    P("pool_hydrophone", "gym_pool_hydrophone", 10.4, -5.5, 270, 1.15), P("pool_shimmer", "gym_pool_shimmer", 0, 0), P("pool_pipes", "gym_pool_pipes", 0, 0), P("pool_lining", "gym_pool_lining", 0, 0),
    P("pool_spares_north", "gym_pool_spares", 19.85, -8.2, 270), P("pool_spares_south", "gym_pool_spares", 19.85, 0.9, 270), P("pool_diagram", "gym_pool_diagram", 13.4, 14.85, 180, 1.0),
    P("pool_filters", "gym_pool_filters", 13.5, 7.0, 180), P("pool_pump_1", "gym_pool_pump", 12.2, 10.4), P("pool_pump_2", "gym_pool_pump", 14.9, 10.4, on=False),
    P("pool_boiler", "gym_pool_boiler", 16.4, 14.35, 180), P("pool_waves", "gym_pool_waves", 8.105, 6.6, 90, 0.95), P("pool_air", "gym_pool_air", 8.12, 8.1, 90),
    P("pool_test_bench", "gym_pool_test_bench", 8.42, 10.9, 90), P("pool_stool", "gym_pool_stool", 9.25, 10.9), P("pool_salt", "gym_pool_salt", 8.5, 12.6, rep=(1, 2, 0.0, 0.66)), P("pool_salt_low", "gym_pool_salt", 9.15, 14.3),
    P("pool_cleaning", "gym_pool_cleaning", 19.5, 14.72, 180), P("pool_chair_pump", "gym_pool_chair", 11.6, 14.4, 180),
    paper("pool_note_abel", "abel", 11.0, 14.55, 185, 1.5, standing=True), paper("pool_note_pumps", "pumps", 8.105, 5.55, 90, 1.5, standing=True),
]
LIGHTS = up(2,
    Lt("pool_long", 10.6, -11.0, 3.72, (0.3, 3.1), 1.15, 11.5, rep=(3, 6, 2.5, 4.4)),
) + up(1,
    Lt("pool_east_drum", 19.1, -12.4, 3.45, (0.5, 0.5), 0.55, 6, panel=False, rep=(1, 7, 0, 4.1)),
    Lt("pool_south_drum", 10.0, 14.1, 3.45, (0.5, 0.5), 0.55, 6, panel=False, rep=(3, 1, 4.1, 0)),
    Lt("pool_north_drum", 10.0, -14.1, 3.45, (0.5, 0.5), 0.55, 6, panel=False, rep=(3, 1, 4.1, 0)),
) + [
    Lt("pool_gallery", 9.2, -13.0, 3.7, (0.16, 0.16), 0.3, 5, c="#8fbcff", rep=(1, 5, 0, 4.0)),
    Lt("pool_end", 12.45, -13.85, 3.7, (0.16, 0.16), 0.28, 5, c="#8fbcff", rep=(2, 1, 3.8, 0)),
    Lt("pool_passage", 19.15, -10.5, 3.7, (0.2, 0.9), 0.4, 5, rep=(1, 4, 0, 4.3)),
    Lt("pool_pump_west", 9.2, 6.2, 3.7, (0.3, 1.3), 0.75, 7, rep=(1, 3, 0, 3.6)),
    Lt("pool_pump_south", 13.0, 13.9, 3.7, (1.3, 0.3), 0.75, 7, rep=(2, 1, 4.0, 0)),
    Lt("pool_pump_east", 19.2, 7.0, 3.7, (0.3, 1.3), 0.6, 7, rep=(1, 2, 0, 4.0)),
    Lt("pool_pump_low", 12.6, 6.2, 2.36, (0.9, 0.2), 0.45, 5, rep=(2, 2, 3.8, 4.2)),
]


def look(name, level, x, z, yaw, pitch=-5, y=1.67, **more):
    return {"name": "gym_pool_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


VIEWS = [
    look("deck", 19, 9.0, 13.4, -22, -12), look("over", 20, 16, 13.9, 12, -30), look("under", 19, 14.8, -9.5, 200, 3, -1.6),
    look("up", 19, 14, -7, 90, 65, -2.4), look("board", 19, 11.5, -10.2, 20, 10), look("lane_two", 18, 9.3, -4.2, -62, 14), look("glass", 18, 9.0, -8.6, -75, 2),
    look("north", 19, 10.6, -9.6, 25, 0), look("boards", 19, 17.3, -6.5, 38, 6), look("south", 19, 13.0, 4.0, 205, -8, 1.9), look("west_wall", 19, 13.2, -7.5, 78, 0), look("east_wall", 19, 12.6, -4.0, 262, 0),
    look("platform", 20, 14.35, -14.6, 180, -18), look("gallery", 18, 9.4, 2.6, 8, 2), look("filters", 18, 13.6, 13.2, 10, 3, 1.6), look("boiler", 18, 14.0, 12.7, 215, -5), look("bench", 18, 10.2, 12.6, 65, -10),
    look("passage", 18, 19.2, 3.4, 5),
]

wprops("gym_pool", kinds)
