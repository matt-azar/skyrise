"""Everything done on the Pequod's deck: try-works, windlass, doubloon and the rest.

The scripts in game/props/moby/works_*.gd make whatever moves. Their places are counted from the
same origins, so change both together. Pictures come from tools/assets/moby_works_coin.py, sounds from
tools/audio/moby_works.py. The deck itself and its masts belong to moby_ship.py.
"""
from moby_kit import *

S = "moby/works_"
BRICK, TARPAULIN = "moby_works_brick", "moby_works_tarpaulin" # Smaller than the town's brick, and tarred
COPPER, COPPER_IN, SOOT = "#9a5729 r0.4 m0.45", "#b06a34 r0.33 m0.5", "#100d0b r1"
SEAM = "#2b2018 r0.95"
WORN = "#6d573d r0.7"
STRAP = "#232425 r0.6 m0.55"


def pot(x, z):
    """A great iron try-pot in its hole, shining inside "like silver punch-bowls"."""
    out = [(0, 0.52), (0.22, 0.53), (0.36, 0.62), (0.43, 0.78), (0.45, 1.02), (0.47, 1.08), (0.545, 1.105), (0.55, 1.13), (0.535, 1.145), (0.47, 1.13), (0.45, 1.10)]
    inside = [(0.45, 1.10), (0.435, 1.0), (0.415, 0.8), (0.345, 0.65), (0.21, 0.565), (0, 0.555)]
    return [lathe(out, x, 0, z, "#1d1e1f r0.6 m0.5", 30), lathe(inside, x, 0, z, "#77797a r0.33 m0.75", 30)]


def seams(side, x=0, y=0, z=0, count=16, down=None):
    """Dark lines between a cask's staves. `side` is its outline, and `down` lays it along Z."""
    out = []
    for i in range(count):
        a = 2 * math.pi * (i + 0.5) / count
        pts = [[math.sin(a) * r, h, math.cos(a) * r] for r, h in side]
        if down is not None:
            pts = [[p[0], -p[2], p[1] - down / 2] for p in pts]
        out.append(tube(pts, 0.0028, SEAM, x, y, z, sides=3))
    return out


def try_works():
    q = [b(2.1, 0.07, 2.32, 0, 0, 0, BEAM)] # The shallow reservoir's planking, under it all
    q += [b(0.48, 1.03, 2.16, -0.76, 0.07, 0, BRICK), b(0.94, 1.03, 0.13, -0.05, 0.07, -1.015, BRICK), b(0.94, 1.03, 0.13, -0.05, 0.07, 1.015, BRICK), b(0.94, 1.03, 0.06, -0.05, 0.07, 0, BRICK)]
    # The front, with two mouths
    q += [b(0.58, 0.14, 2.16, 0.71, 0.07, 0, BRICK), b(0.58, 0.49, 2.16, 0.71, 0.61, 0, BRICK)]
    q += [b(0.58, 0.4, 0.36, 0.71, 0.21, z, BRICK) for z in (-0.9, 0.9)] + [b(0.58, 0.4, 0.56, 0.71, 0.21, 0, BRICK)]
    for z in (-0.5, 0.5):
        q += [b(0.05, 0.05, 0.56, 1.0, 0.61, z, STRAP), b(0.05, 0.035, 0.56, 1.0, 0.175, z, STRAP), b(0.05, 0.44, 0.04, 1.0, 0.19, z - 0.25, STRAP), b(0.05, 0.44, 0.04, 1.0, 0.19, z + 0.25, STRAP)]
        q += [b(0.02, 0.5, 0.9, -0.5, 0.2, z, SOOT)]
        # The brickwork's corners round each pot
        for sx in (-1, 1):
            for sz in (-1, 1):
                q.append(b(0.34, 0.1, 0.34, -0.05 + sx * 0.47, 0.995, z + sz * 0.47, BRICK, turn=[0, 45, 0]))
        q += pot(-0.05, z)
        # Flues open "direct from the rear wall"
        q += [b(0.3, 0.5, 0.34, -0.8, 1.1, z, BRICK), b(0.36, 0.05, 0.4, -0.8, 1.58, z, STRAP), b(0.22, 0.01, 0.26, -0.8, 1.625, z, SOOT)]
        q += [b(0.34, 0.03, 0.38, -0.8, 1.2, z, STRAP)]
    # Cased with wood on the flanks, held with iron
    for side in (-1, 1):
        for i in range(6):
            q.append(b(0.325, 1.02, 0.035, -0.83 + i * 0.332, 0.07, side * 1.1, TIMBER))
        q += [b(2.02, 0.06, 0.02, 0, y, side * 1.125, STRAP) for y in (0.25, 0.85)]
        q += [cyl(0.03, 0.02, x, y + 0.02, side * 1.14, "#38393a r0.5 m0.6", turn=[90, 0, 0]) for y in (0.25, 0.85) for x in (-0.9, -0.3, 0.3, 0.9)]
        # Ponderous knees
        for x in (-0.95, 0.95):
            q += [prism([[0, 0], [0.26, 0], [0.26, 0.05], [0.09, 0.1], [0.05, 0.42], [0, 0.42]], 0.07, x, 0.07, side * 1.12, STRAP, turn=[0, -90 * side, 0])]
    q += [b(0.03, 0.05, 2.18, 1.0, 1.05, 0, STRAP), b(0.03, 0.05, 2.18, -1.0, 1.05, 0, STRAP), b(0.05, 0.06, 0.05, 1.015, 0.8, 0, STRAP)]
    q += [b(0.035, 0.028, 2.0, 1.02, 0.86, 0, WORN)] # Rail to dry mittens on
    q += [b(0.1, 0.17, 0.018, 1.045, 0.71, 0.05, "#3c4a56 r1", r=0.008), b(0.1, 0.17, 0.018, 1.045, 0.71, -0.09, "#3c4a56 r1", r=0.008)]
    q += [b(0.03, 0.05, 0.03, 0.02 + x, 0.98, 1.13, STRAP) for x in (-0.12, 0.12)]
    return q + [hit(2.05, 1.12, 2.26, 0, 0, 0), hit(0.4, 0.5, 1.5, -0.8, 1.1, 0)]


def cooler(x, z):
    """A square copper tank on trestles. The oil's height is worked by the script."""
    q = [b(0.94, 0.04, 0.52, x, 0.64, z, COPPER)]
    q += [b(0.94, 0.5, 0.02, x, 0.66, z + s_ * 0.25, COPPER) for s_ in (-1, 1)] + [b(0.02, 0.5, 0.52, x + s_ * 0.46, 0.66, z, COPPER) for s_ in (-1, 1)]
    q += [b(0.97, 0.035, 0.035, x, 1.145, z + s_ * 0.255, COPPER_IN, r=0.01) for s_ in (-1, 1)] + [b(0.035, 0.035, 0.55, x + s_ * 0.465, 1.145, z, COPPER_IN, r=0.01) for s_ in (-1, 1)]
    q += [b(0.9, 0.004, 0.48, x, 0.682, z, COPPER_IN)]
    q += [cyl(0.018, 0.01, x - 0.42 + i * 0.12, y, z + 0.262, "#9a6242 r0.4 m0.8", turn=[90, 0, 0]) for y in (0.7, 1.1) for i in range(8)]
    for sx in (-1, 1):
        q += [b(0.08, 0.6, 0.07, x + sx * 0.36, 0, z - 0.2, BEAM, turn=[-4, 0, 0]), b(0.08, 0.6, 0.07, x + sx * 0.36, 0, z + 0.2, BEAM, turn=[4, 0, 0]), b(0.09, 0.07, 0.54, x + sx * 0.36, 0.57, z, BEAM), b(0.05, 0.06, 0.36, x + sx * 0.36, 0.2, z, WORN)]
    # The cock, over the cask's bung-hole
    q += [cyl(0.03, 0.3, x + 0.58, 0.68, z, COPPER, turn=[0, 0, 90]), cyl(0.04, 0.05, x + 0.9 - 0.16, 0.80, z, BRASS), b(0.09, 0.012, 0.014, x + 0.74, 0.855, z, BRASS), cyl(0.026, 0.05, x + 0.9 - 0.18, 0.775, z, COPPER)]
    return q + [hit(0.98, 1.15, 0.56, x, 0, z)]


def stave(r, h):
    return [(r * 0.8, 0), (r * 0.9, h * 0.15), (r, h * 0.42), (r, h * 0.58), (r * 0.9, h * 0.85), (r * 0.8, h)]


def barrel(r, h, mat=WORN, count=16):
    """An upright cask with its hoops."""
    side = stave(r, h) + [(r * 0.74, h), (r * 0.74, h - 0.03), (0, h - 0.03)]
    q = [lathe(side, 0, 0, 0, mat, 22)] + seams(stave(r, h), count=count)
    for y, k in ((0.03, 0.835), (0.2, 0.935), (0.8, 0.935), (0.97, 0.835)):
        q.append(lathe([[r * k + 0.002, h * y - 0.022], [r * k + 0.009, h * y - 0.02], [r * k + 0.009, h * y + 0.02], [r * k + 0.002, h * y + 0.022]], 0, 0, 0, STRAP, 22))
    return q


def lying(parts, x, y, z):
    """A cask on its side, along Z, with its middle at a height."""
    out = []
    for q in parts:
        h = max(p[1] for p in q["points"])
        rest = max(p[1] for p in parts[0]["points"])
        low = min(p[1] for p in q["points"])
        # `turn` goes round the shape's middle, so put that where it belongs.
        pts = [[p[0], p[1]] for p in q["points"]]
        out.append({**q, "at": [rn(x), rn(y - h / 2), rn(z - rest / 2 + h / 2)], "turn": [90, 0, 0], "points": pts})
    return out


def side_things():
    cx, cz = 0.42, 1.55
    q = cooler(-0.6, 1.55)
    q += lying(barrel(0.29, 0.66, count=0), cx, 0.38, cz) + seams(stave(0.29, 0.66), cx, 0.38, cz, 14, down=0.66)
    q += [b(0.7, 0.09, 0.08, cx, 0, cz + s_ * 0.2, BEAM) for s_ in (-1, 1)]
    q += [prism([[-0.13, 0], [0.13, 0], [0.13, 0.05], [0.06, 0.12], [-0.13, 0.04]], 0.07, cx + sx * 0.24, 0.09, cz + s_ * 0.2, BEAM, turn=[0, 90 - 90 * sx, 0]) for s_ in (-1, 1) for sx in (-1, 1)]
    q += [cyl(0.085, 0.006, cx, 0.665, cz, SOOT), hit(0.62, 0.68, 0.66, cx, 0, cz)]
    # The bin for scraps, shavings and cordwood
    bx, bz = 1.35, 1.55
    for i in range(3):
        for s_ in (-1, 1):
            q += [b(0.72, 0.12, 0.022, bx, 0.04 + i * 0.13, bz + s_ * 0.29, BOARD), b(0.022, 0.12, 0.56, bx + s_ * 0.35, 0.04 + i * 0.13, bz, BOARD)]
    q += [b(0.05, 0.46, 0.05, bx + sx * 0.33, 0, bz + s_ * 0.27, BEAM) for sx in (-1, 1) for s_ in (-1, 1)]
    q += [b(0.68, 0.3, 0.54, bx, 0.02, bz, "#33261a r1")]
    q += [cyl(0.06 + 0.012 * (i % 3), 0.5, bx - 0.24 + (i % 4) * 0.075, 0.1 + 0.07 * (i // 4), bz - 0.02, BEAM if i % 2 else "#5a4631 r0.95", turn=[90, 0, 4 * (i % 3) - 4]) for i in range(8)]
    for i in range(14):
        a = i * 2.4
        q.append(tube([[0.028 * math.cos(k * 1.1), 0.03 + 0.028 * math.sin(k * 1.1), k * 0.009 - 0.03] for k in range(7)], 0.006, "#b39a70 r0.85", bx + 0.18 + 0.1 * math.sin(a), 0.32 + 0.02 * (i % 3), bz - 0.05 + 0.16 * math.cos(a), sides=4))
    q += [hit(0.74, 0.46, 0.6, bx, 0, bz)]
    # A pronged pole and a bailer stand by
    return q


def horse():
    """Beam on splayed legs, end on to the bulwark, and a capacious tub beneath."""
    q = [b(0.3, 0.13, 1.06, 0, 0.73, 0, BEAM, r=0.02), b(0.24, 0.012, 0.98, 0, 0.857, 0, "#3f3022 r0.5")]
    for z in (-0.42, 0.42):
        for s_ in (-1, 1):
            q.append(b(0.075, 0.8, 0.075, s_ * 0.24, 0, z, WORN, turn=[0, 0, s_ * 14], r=0.012))
        q.append(b(0.5, 0.05, 0.05, 0, 0.42, z, WORN))
    q += [b(0.36, 0.2, 0.04, 0, 0.72, -0.53, BEAM), cyl(0.025, 0.09, 0.1, 0.86, 0.42, IRON), cyl(0.025, 0.09, -0.1, 0.86, 0.42, IRON)]
    # The tub, open
    t = [(0.27, 0.0), (0.31, 0.34), (0.29, 0.34), (0.255, 0.05), (0, 0.05)]
    q += [lathe(t, 0, 0.0, 0.06, WORN, 24)] + [lathe([[r, y], [r + 0.007, y], [r + 0.009, y + 0.03], [r + 0.002, y + 0.03]], 0, 0, 0.06, STRAP, 24) for r, y in ((0.277, 0.05), (0.304, 0.27))]
    q += seams([(0.27, 0.0), (0.31, 0.34)], 0, 0, 0.06)
    return q + [hit(0.42, 0.26, 1.1, 0, 0.64, 0), hit(0.62, 0.8, 0.1, 0, 0, -0.42), hit(0.62, 0.8, 0.1, 0, 0, 0.42), hit(0.62, 0.36, 0.62, 0, 0, 0.06)]


def windlass():
    q = []
    for s_ in (-1, 1): # Carrick bitts, with their knees forward
        q += [b(0.34, 1.0, 0.2, 0, 0, s_ * 1.09, BEAM, r=0.02), b(0.4, 0.07, 0.26, 0, 1.0, s_ * 1.09, WORN, r=0.02), prism([[0, 0], [0.62, 0], [0.62, 0.12], [0.3, 0.2], [0.1, 0.62], [0, 0.66]], 0.14, 0.15, 0, s_ * 1.09, BEAM)]
        q += [cyl(0.34, 0.03, 0, 0.485, s_ * 0.985, IRON, turn=[90, 0, 0])]
        q += [cyl(0.035, 0.02, -0.18, y, s_ * 1.09, IRON, turn=[0, 0, 90]) for y in (0.2, 0.8)]
    # Pawl-bitt before the barrel, with the pawl on it
    q += [b(0.22, 1.28, 0.24, 0.44, 0, 0, BEAM, r=0.02), b(0.27, 0.06, 0.29, 0.44, 1.28, 0, WORN, r=0.015), b(0.24, 0.05, 0.07, 0.24, 0.66, 0, IRON, turn=[0, 0, 22]), cyl(0.05, 0.1, 0.33, 0.7, 0, IRON, turn=[90, 0, 0])]
    q += [cyl(0.2, 0.03, -0.45, 0.0, -0.3, IRON), cyl(0.13, 0.034, -0.45, 0.0, -0.3, SOOT)] # Chain-pipe
    # Spare handspikes in a rack on the port bitt, and a coil on the starboard one
    q += [cyl(0.05, 1.3, 0.24 + i * 0.07, 0.02, -1.22, "#7c6242 r0.55", turn=[4, 0, 0]) for i in range(2)]
    q += coil_hung(-0.18, 0.86, 1.09, -90)
    return q + [hit(0.36, 1.07, 0.26, 0, 0, s_ * 1.09) for s_ in (-1, 1)] + [hit(0.24, 1.34, 0.26, 0.44, 0, 0), hit(0.5, 0.74, 1.98, 0, 0, 0)]


def coil_hung(x, y, z, yaw, r=0.11, mat=ROPE):
    """A coil on a pin, against something."""
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    out = []
    for i in range(4):
        pts = []
        for k in range(15):
            a = 2 * math.pi * k / 14
            u, v, w = math.sin(a) * (r - 0.008 * i), 0.4 + math.cos(a) * (0.2 - 0.012 * i) - 0.22, 0.03 + 0.017 * i
            pts.append([u * c + w * s_, v, w * c - u * s_])
        out.append(tube(pts, 0.0105, mat, x, y - 0.4, z, sides=5))
    return out + [cyl(0.026, 0.18, x + 0.03 * s_, y - 0.09, z + 0.03 * c, WORN)]


def bench():
    q = [b(2.16, 0.07, 0.46, 0, 0.81, 0, WORN, r=0.008), b(2.1, 0.12, 0.05, 0, 0.7, 0.2, BEAM), b(2.0, 0.035, 0.38, 0, 0.24, 0, BOARD)]
    for x in (-0.95, 0.95):
        q += [b(0.1, 0.81, 0.1, x, 0, z, BEAM) for z in (-0.15, 0.15)]
    q += [b(2.12, 0.1, 0.02, 0, 0.88, -0.22, BOARD)]
    # The big wooden vice at one end: fixed cheek, moving cheek
    q += [b(0.36, 0.5, 0.055, -0.72, 0.38, 0.26, BEAM, r=0.012), b(0.32, 0.44, 0.05, -0.72, 0.41, 0.335, WORN, r=0.012)]
    # Ivory joist for a leg, and what came off it
    q += [cyl(0.075, 0.46, -0.55, 0.895, -0.05, BONE, turn=[0, 8, 90]), cyl(0.05, 0.05, -0.29, 0.92, -0.085, "#a99a78 r0.6", turn=[0, 8, 90])]
    q += [b(0.02, 0.003, 0.012, -0.6 + 0.09 * math.sin(i * 2.4), 0.881, 0.1 + 0.05 * math.cos(i * 2.4), BONE, turn=[0, i * 50, 0]) for i in range(12)]
    # A pin-rail in for repair, one hole empty
    q += [b(0.44, 0.045, 0.085, 0.16, 0.882, 0.06, OAK)] + [lathe([[0, 0], [0.012, 0], [0.0145, 0.09], [0.024, 0.1], [0.02, 0.18], [0.025, 0.24], [0, 0.27]], 0.02 + i * 0.09, 0.885, 0.06, "#5a4329 r0.6", 10) for i in (0, 1, 2)]
    q += [cyl(0.034, 0.002, 0.3, 0.927, 0.06, SOOT)]
    # A cage for a land-bird: rods of right-whale bone, cross-beams of ivory
    x, z = 0.5, -0.09
    q += [b(0.2, 0.012, 0.2, x, 0.882, z, WORN)]
    for y, w in ((1.08, 0.2), (1.17, 0.13)):
        q += [b(w, 0.008, 0.008, x, y, z + s_ * w / 2, BONE) for s_ in (-1, 1)] + [b(0.008, 0.008, w, x + s_ * w / 2, y, z, BONE) for s_ in (-1, 1)]
        q += [prism([[-w * 0.72, 0], [w * 0.72, 0], [w * 0.3, 0.05], [0, 0.065], [-w * 0.3, 0.05]], w * 1.2, x, y + 0.008, z, "#4b3a2a r0.6")]
    for i in range(6):
        for s_ in (-1, 1):
            q += [cyl(0.004, 0.19, x - 0.09 + i * 0.036, 0.892, z + s_ * 0.095, "#2f2b26 r0.4"), cyl(0.004, 0.19, x + s_ * 0.095, 0.892, z - 0.09 + i * 0.036, "#2f2b26 r0.4")]
    # Pots of vermilion and a brush: Stubb's stars
    q += [cyl(0.07, 0.07, 0.98, 0.88, -0.13, "#8b8678 r0.6"), cyl(0.058, 0.002, 0.98, 0.95, -0.13, "#8d2f20 r0.4"), cyl(0.008, 0.2, 0.99, 0.93, -0.13, WORN, turn=[0, 0, -35])]
    q += [cyl(0.03, 0.9, -0.5 + i * 0.05, 0.275 + 0.03 * (i % 2), -0.02, PINE, turn=[90, 88, 0]) for i in range(5)]
    q += [b(0.26, 0.16, 0.26, 0.6, 0.275, 0.0, BOARD), b(0.3, 0.02, 0.3, 0.6, 0.435, 0.0, BEAM)]
    # Lashings to the brickwork
    q += [tube([[0, 0, 0], [0, 0.02, -0.2]], 0.012, ROPE, x_, 0.76, -0.2, sides=5) for x_ in (-0.9, 0.9)]
    return q + [hit(2.16, 0.88, 0.46, 0, 0, 0)]


def bench_models():
    return [model("bench_vice_01", 0.82, 0.88, 0.05, scale=0.9), model("hand_plane_no4", -0.12, 0.88, -0.1, yaw=12, scale=0.9), model("handsaw_wood", 0.12, 0.905, -0.17, yaw=78, turn=[0, 78, 90], scale=0.8),
            model("cross_pein_hammer", -0.95, 0.9, 0.06, turn=[90, 20, 0]), model("wooden_lantern_01", -0.93, 0.88, -0.11, yaw=20, scale=0.85)]


def main_hatch():
    q = [b(1.5, 0.3, 0.1, 0, 0, z, BEAM) for z in (-0.7, 0.7)] + [b(0.1, 0.3, 1.5, x, 0, 0, BEAM) for x in (-0.7, 0.7)]
    # Tarpaulin over the covers, a little hollow between them, tucked under the battens
    q += [b(1.36, 0.12, 1.36, 0, 0.29, 0, TARPAULIN, r=0.035), b(1.5, 0.09, 1.5, 0, 0.26, 0, TARPAULIN, r=0.03)]
    q += [b(1.44, 0.028, 0.1, 0, 0.408, z, WORN) for z in (-0.42, 0, 0.42)]
    q += [b(1.42, 0.06, 0.02, 0, 0.27, s_ * 0.757, STRAP) for s_ in (-1, 1)] + [b(0.02, 0.06, 1.42, s_ * 0.757, 0.27, 0, STRAP) for s_ in (-1, 1)]
    for s_ in (-1, 1):
        q += [prism([[-0.045, 0], [0.045, 0], [0.045, 0.1], [-0.045, 0.1]], 0.02, x, 0.25, s_ * 0.8, STRAP) for x in ((-0.4, 0.05, 0.45) if s_ > 0 else (0.42, 0.0, -0.42))]
    q += [tube([[math.cos(a / 10 * 6.283) * 0.06, 0.012 + 0.0, math.sin(a / 10 * 6.283) * 0.06] for a in range(11)], 0.01, IRON, x, 0.42, z, sides=6) for x, z in ((-0.5, 0.21), (0.5, -0.21))]
    return q + [hit(1.5, 0.42, 1.5, 0, 0, 0)]


def weapon_rack(slots, drop, wide=1.5):
    """Two uprights with a fork for each weapon."""
    q = []
    top = 0.95 + 0.14
    for x in (-wide / 2, wide / 2):
        q += [b(0.09, top, 0.07, x, 0, -0.03, BEAM, r=0.01), b(0.12, 0.06, 0.34, x, 0, 0, BEAM, r=0.01)]
        for i in range(slots):
            y = 0.95 - drop * i
            q += [b(0.05, 0.03, 0.13, x, y - 0.05, 0.05, WORN), b(0.05, 0.07, 0.022, x, y - 0.045, 0.115, WORN)]
    q += [b(wide, 0.06, 0.03, 0, top - 0.09, -0.04, WORN), b(wide, 0.06, 0.03, 0, 0.12, -0.04, WORN)]
    return q + [hit(wide + 0.16, top, 0.2, 0, 0, 0)]


def musket_rack():
    q = [b(0.62, 0.1, 0.05, 0, 1.02, -0.05, BEAM, r=0.01), b(0.62, 0.09, 0.16, 0, 0.06, 0, BEAM, r=0.01), b(0.07, 1.12, 0.05, -0.27, 0, -0.07, BEAM), b(0.07, 1.12, 0.05, 0.27, 0, -0.07, BEAM)]
    q += [b(0.02, 0.05, 0.1, x + e, 1.045, 0.0, WORN) for x in (-0.13, 0.13) for e in (-0.035, 0.035)]
    return q + [hit(0.64, 1.1, 0.16, 0, 0, -0.02)]


def grindstone():
    q = []
    for z in (-0.13, 0.13): # A frame with splayed legs
        q += [b(0.92, 0.08, 0.06, 0, 0.62, z, BEAM, r=0.01)]
        q += [b(0.07, 0.66, 0.06, s_ * 0.38, 0, z, BEAM, turn=[0, 0, s_ * 9], r=0.01) for s_ in (-1, 1)]
        q += [b(0.1, 0.07, 0.07, 0, 0.7, z, STRAP)]
    q += [b(0.06, 0.05, 0.26, s_ * 0.42, 0.63, 0, WORN) for s_ in (-1, 1)] + [b(0.05, 0.05, 0.26, s_ * 0.44, 0.2, 0, WORN) for s_ in (-1, 1)]
    # Trough of water, and a can to drip on the stone
    q += [prism([[-0.3, 0.12], [-0.22, 0], [0.22, 0], [0.3, 0.12], [0.27, 0.12], [0.2, 0.03], [-0.2, 0.03], [-0.27, 0.12]], 0.14, 0, 0.4, 0, WORN), b(0.42, 0.004, 0.13, 0, 0.47, 0, "#0f1918 r0.08")]
    q += [b(0.03, 0.5, 0.03, -0.42, 0.68, -0.13, WORN), b(0.42, 0.03, 0.03, -0.22, 1.16, -0.13, WORN), lathe([[0.03, 0], [0.05, 0.1], [0.046, 0.1], [0.026, 0.01]], -0.03, 1.06, -0.1, PEWTER, 14)]
    q += [b(0.05, 0.02, 0.12, 0.2, 0.7, 0.15, WORN)]
    return q + [hit(0.95, 0.98, 0.34, 0, 0, 0)]


def scuttlebutt():
    r, h = 0.37, 1.0
    side = [(r * 0.8, 0.06), (r * 0.92, 0.2), (r, 0.45), (r, 0.6), (r * 0.92, 0.86), (r * 0.82, h), (r * 0.76, h), (r * 0.76, h - 0.05)]
    q = [lathe(side, 0, 0, 0, WORN, 26), *seams(side[:6], count=18), lathe([[r * 0.76, 0.95], [r * 0.78, 0.6], [r * 0.7, 0.5]], 0, 0, 0, "#241c14 r0.8", 26)]
    for y, k in ((0.09, 0.835), (0.24, 0.94), (0.8, 0.945), (0.95, 0.86)):
        q.append(lathe([[r * k + 0.002, y - 0.022], [r * k + 0.01, y - 0.02], [r * k + 0.01, y + 0.02], [r * k + 0.002, y + 0.022]], 0, 0, 0, STRAP, 26))
    # The head, with a square hole left in it
    q += [lathe([[0.284, 0], [0.284, 0.025], [0.234, 0.025], [0.234, 0]], 0, 0.95, 0, WORN, 26)]
    q += [b(0.33, 0.024, 0.065, 0, 0.95, s_ * 0.2, WORN) for s_ in (-1, 1)] + [b(0.065, 0.024, 0.33, s_ * 0.2, 0.95, 0, WORN) for s_ in (-1, 1)]
    q += [b(0.37, 0.022, 0.025, 0, 0.972, s_ * 0.172, OAK) for s_ in (-1, 1)] + [b(0.025, 0.022, 0.37, s_ * 0.172, 0.972, 0, OAK) for s_ in (-1, 1)]
    q += [b(0.8, 0.06, 0.1, 0, 0, z, BEAM) for z in (-0.18, 0.18)]
    q += [tube([[0.27, 0.982, 0], [0.46, 0.982, 0], [0.472, 1.01, 0]], 0.007, IRON, sides=6)] # A hook for the dipper
    return q + [hit(0.72, 1.0, 0.72, 0, 0, 0)]


def coop():
    w, d, h = 1.15, 0.46, 0.62
    q = [b(w, 0.03, d, 0, 0.07, 0, BOARD), b(w + 0.08, 0.035, d + 0.1, 0, h, 0, BOARD, turn=[-3, 0, 0]), b(w, h - 0.1, 0.02, 0, 0.1, -d / 2, BOARD)]
    q += [b(0.02, h - 0.1, d, s_ * w / 2, 0.1, 0, BOARD) for s_ in (-1, 1)]
    q += [b(0.06, h, 0.06, sx * (w / 2 - 0.02), 0, sz * (d / 2 - 0.02), BEAM) for sx in (-1, 1) for sz in (-1, 1)]
    q += [b(w, 0.045, 0.03, 0, y, d / 2, WORN) for y in (0.09, h - 0.05)]
    q += [cyl(0.016, h - 0.17, -0.5 + i * 0.077, 0.13, d / 2, WORN) for i in range(12)]
    q += [b(1.05, 0.012, 0.4, 0, 0.1, 0, "#9c8148 r1")]
    q += [tube([[0, 0, 0], [0.05, 0.012, 0.03], [0.1, 0.002, -0.01]], 0.003, "#b89a58 r1", -0.5 + (i * 0.37) % 0.95, 0.112, -0.17 + (i * 0.23) % 0.34, sides=3) for i in range(26)]
    q += [lathe([[0.1, 0], [0.13, 0.05], [0.1, 0.045], [0, 0.03]], 0.42, 0.105, 0.1, "#a88a4c r1", 14)]
    # Corn in a tin, and somebody's cap, on top
    q += [cyl(0.12, 0.1, -0.4, 0.645, 0.02, PEWTER), cyl(0.108, 0.004, -0.4, 0.742, 0.02, "#b98f35 r0.9"), lathe([[0.078, 0], [0.082, 0.02], [0.094, 0.042], [0.08, 0.058], [0, 0.066]], 0.28, 0.653, 0, "#2f3d4a r1", 18), b(0.1, 0.009, 0.075, 0.318, 0.662, 0.08, "#1c1a18 r0.6", r=0.004, turn=[0, 25, 0])]
    return q + [hit(w + 0.06, h + 0.04, d + 0.06, 0, 0, 0)]


def line_tub():
    side = [(0.36, 0), (0.41, 0.5), (0.39, 0.5), (0.345, 0.04)]
    q = [lathe(side, 0, 0, 0, WORN, 30), *seams(side[:2], count=22), cyl(0.74, 0.02, 0, 0.27, 0, "#4a3a28 r0.95")]
    q += [lathe([[r, y], [r + 0.007, y], [r + 0.01, y + 0.035], [r + 0.003, y + 0.035]], 0, 0, 0, STRAP, 30) for r, y in ((0.3655, 0.06), (0.3975, 0.38))]
    q += [cyl(0.03, 0.02, 0, 0.29, 0, SOOT)]
    # Two beckets
    q += [tube([[-0.07, 0, 0], [-0.05, 0.05, s_ * 0.05], [0.05, 0.05, s_ * 0.05], [0.07, 0, 0]], 0.011, ROPE, 0, 0.36, s_ * 0.4, sides=6) for s_ in (-1, 1)]
    q += [b(0.05, 0.03, 0.78, x, -0.0, 0, BEAM) for x in (-0.18, 0.18)]
    return q + [hit(0.82, 0.5, 0.82, 0, 0, 0)]


def flemish(r=0.36, mat=ROPE):
    """A line laid down flat, in rings."""
    pts = []
    turns = 9
    n = turns * 14
    for i in range(n + 1):
        a, out = 2 * math.pi * i / 14, r - (r - 0.03) * i / n
        pts.append([out * math.cos(a), 0.016, out * math.sin(a)])
    return [tube([[r + 0.5, 0.016, 0.42], [r + 0.2, 0.016, 0.2], [r + 0.03, 0.016, 0.06]] + pts, 0.0165, mat, sides=5)]


def bucket(x, y, z, water=True):
    q = [lathe([(0.105, 0), (0.14, 0.27), (0.128, 0.27), (0.096, 0.02), (0, 0.02)], x, y, z, WORN, 18)] + seams([(0.105, 0), (0.14, 0.27)], x, y, z, 10)
    q += [lathe([[r, h], [r + 0.006, h], [r + 0.007, h + 0.022], [r + 0.001, h + 0.022]], x, y, z, STRAP, 18) for r, h in ((0.111, 0.04), (0.132, 0.2))]
    q += [tube([[-0.135, 0.25, 0], [-0.1, 0.33, 0.04], [0, 0.37, 0.05], [0.1, 0.33, 0.04], [0.135, 0.25, 0]], 0.009, ROPE, x, y, z, sides=6)]
    return q + ([cyl(0.24, 0.003, x, y + 0.2, z, "#0f1918 r0.06")] if water else [])


def fire_buckets():
    """Fire-buckets on a shelf, over a box of sand."""
    q = [b(1.1, 0.03, 0.34, 0, 0.62, 0, WORN)] + [b(0.05, 0.62, 0.3, x, 0, 0, BEAM) for x in (-0.5, 0, 0.5)]
    q += bucket(-0.35, 0.65, 0) + bucket(0.0, 0.65, 0) + bucket(0.35, 0.65, 0)
    q += [b(0.96, 0.32, 0.03, 0, 0.02, z, BOARD) for z in (-0.17, 0.19)] + [b(0.94, 0.02, 0.34, 0, 0.02, 0.01, BOARD)]
    q += [b(0.42, 0.1, 0.3, -0.24, 0.2, 0.01, "#a08f6c r1", r=0.04, turn=[0, 0, 4]), b(0.42, 0.1, 0.3, 0.24, 0.19, 0.01, "#a08f6c r1", r=0.04, turn=[0, 0, -3])]
    q += [b(0.1, 0.1, 0.05, 0.3, 0.27, 0.08, WORN, r=0.01, turn=[40, 20, 0]), cyl(0.024, 0.26, 0.3, 0.3, 0.12, WORN, turn=[40, 20, 0])]
    return q + [hit(1.1, 0.9, 0.38, 0, 0, 0)]


def swab():
    return bucket(0, 0, 0) + [cyl(0.3, 0.004, 0.08, 0.002, 0.14, "#1c1712 r0.1"), hit(0.28, 0.27, 0.28, 0, 0, 0)]


def pivot_hole():
    """"bored about half an inch or so, into the plank", and worn since."""
    return [lathe([[0.026, 0.001], [0.036, 0.003], [0.075, 0.001]], 0, 0, 0, "#8d7c62 r0.45", 24), cyl(0.056, 0.0025, 0, 0, 0, "#070605 r1")]


def chest(paint):
    """A sailor's chest, sat on for years. Its lid slopes in on every side."""
    q = [prism([[-0.44, 0], [0.44, 0], [0.4, 0.36], [-0.4, 0.36]], 0.42, 0, 0.03, 0, paint), b(0.86, 0.045, 0.46, 0, 0.39, 0, paint, r=0.012), b(0.92, 0.05, 0.47, 0, 0.0, 0, BEAM)]
    q += [b(0.08, 0.1, 0.012, 0, 0.29, 0.214, STRAP), b(0.03, 0.05, 0.02, 0, 0.27, 0.216, BRASS, r=0.005)]
    q += [b(0.06, 0.04, 0.06, s_ * 0.44, 0.23, 0, BEAM) for s_ in (-1, 1)]
    q += [tube([[0, 0, -0.08], [s_ * 0.04, -0.06 + 0.06, -0.05], [s_ * 0.045, 0, 0.05], [0, 0, 0.08]], 0.014, ROPE, s_ * 0.47, 0.2, 0, sides=6) for s_ in (-1, 1)]
    return q + [hit(0.94, 0.43, 0.46, 0, 0, 0)]


PROPS = {
    "moby_works_try_works": prop(try_works() + side_things(), script=S + "try_works"),
    "moby_works_horse": prop(horse(), script=S + "horse"),
    "moby_works_windlass": prop(windlass(), script=S + "windlass", seats=[{"at": [0, 0.735, 0.17], "yaw": -90, "size": [0.5, 0.9, 0.62]}]),
    "moby_works_doubloon": prop([], script=S + "doubloon"),
    "moby_works_pivot_hole": prop(pivot_hole(), script=S + "pivot"),
    "moby_works_harpoons": prop(weapon_rack(4, 0.21), script=S + "rack"),
    "moby_works_muskets": prop(musket_rack(), script=S + "rack"),
    "moby_works_grindstone": prop(grindstone(), script=S + "grindstone"),
    "moby_works_scuttlebutt": prop(scuttlebutt(), script=S + "scuttlebutt"),
    "moby_works_hatch": prop(main_hatch(), script=S + "hatch", seats=[{"at": [-0.3, 0.43, 0.42], "yaw": 0, "size": [0.6, 0.7, 0.5]}, {"at": [0.3, 0.43, -0.42], "yaw": 180, "size": [0.6, 0.7, 0.5]}]),
    "moby_works_bench": prop(bench(), models=bench_models(), script=S + "bench"),
    "moby_works_coop": prop(coop(), script=S + "coop"),
    "moby_works_line_tub": prop(line_tub(), script=S + "line_tub"),
    "moby_works_tambourine": prop([], script=S + "tambourine"),
    "moby_works_capstan": prop([lathe([[0.36, 0], [0.36, 0.05], [0.3, 0.1], [0, 0.1]], 0, 0, 0, BEAM, 24), lathe([[0.3, 0.09], [0.31, 0.12], [0.27, 0.13]], 0, 0, 0, IRON, 24), hit(0.62, 0.93, 0.62, 0, 0, 0), hit(0.8, 0.1, 0.8, 0, 0, 0)], script=S + "capstan"),
    "moby_works_swab": prop(swab(), script=S + "swab"),
    "moby_works_buckets": prop(fire_buckets(), script=S + "told"),
    "moby_works_chest": prop(chest("#46544a r0.7"), script=S + "told", seats=[{"at": [0, 0.435, 0], "yaw": 0, "size": [0.8, 0.8, 0.46]}]),
    "moby_works_chest_red": prop(chest("#5c2b23 r0.7"), script=S + "told", seats=[{"at": [0, 0.435, 0], "yaw": 0, "size": [0.8, 0.8, 0.46]}]),
    "moby_works_flemish": prop(flemish()),
    "moby_works_flemish_dark": prop(flemish(0.28, "#3a3024 r0.95")),
    "moby_works_cask": prop(barrel(0.31, 0.86) + [cyl(0.05, 0.02, 0.05, 0.82, 0.1, PINE), hit(0.58, 0.86, 0.58, 0, 0, 0)]),
}


def place():
    props = [
        P("works_try_works", "moby_works_try_works", 4.5, 9.4),
        P("works_bench", "moby_works_bench", 3.22, 9.4, -90),
        P("works_horse", "moby_works_horse", 4.4, 6.12),
        P("works_windlass", "moby_works_windlass", 10.1, 9.4),
        P("works_tambourine", "moby_works_tambourine", 9.9, 8.31, -90, y=0.74),
        P("works_doubloon", "moby_works_doubloon", 0.6, 9.4),
        P("works_hatch", "moby_works_hatch", 2.08, 9.4),
        P("works_pivot_north", "moby_works_pivot_hole", -10.7, 6.05), P("works_pivot_south", "moby_works_pivot_hole", -10.7, 12.75, 180),
        P("works_harpoons", "moby_works_harpoons", -3.4, 8.62, 180, holds="harpoon,harpoon,harpoon,lance", drop=0.21, length=2.3),
        P("works_muskets", "moby_works_muskets", -13.35, 5.72, holds="musket,musket", first=[-0.13, 0.76, 0.03], drop=0.26, tip=84.0, length=1.3),
        P("works_grindstone", "moby_works_grindstone", -3.5, 5.98),
        P("works_scuttlebutt", "moby_works_scuttlebutt", -13.5, 12.75, 180),
        P("works_coop", "moby_works_coop", 2.35, 5.863),
        P("works_line_tub", "moby_works_line_tub", -5.0, 12.72, 180),
        P("works_capstan", "moby_works_capstan", -8.35, 8.45),
        P("works_swab", "moby_works_swab", -12.2, 12.92, 160),
        P("works_buckets", "moby_works_buckets", -5.45, 5.78, prompt="Sift the sand", noise="moby_works_spit", size=[0.96, 0.3, 0.3], at=[0, 0.3, 0.1],
          says=["The sand is for fires and for scrubbing the deck.", "It is clean, dry sand."]),
        P("works_chest_stubb", "moby_works_chest", 2.2, 12.9, 180, prompt="Try the lock", noise="moby_works_clink", size=[0.16, 0.16, 0.1], at=[0, 0.31, 0.22],
          says=["The chest is locked. It smells of tobacco.", "The chest is locked. Something rolls about inside."]),
        P("works_chest_flask", "moby_works_chest_red", 3.45, 12.92, 177, prompt="Try the lock", noise="moby_works_clink", size=[0.16, 0.16, 0.1], at=[0, 0.31, 0.22],
          says=["The chest is locked. It rattles like ship biscuit.", "The chest is locked. The key is not here."]),
        P("works_flemish_1", "moby_works_flemish", -9.75, 12.6, 200), P("works_flemish_2", "moby_works_flemish_dark", 0.5, 12.8, 160), P("works_flemish_3", "moby_works_flemish", 5.7, 6.05, 20),
        P("works_cask_1", "moby_works_cask", 8.85, 5.98, 40), P("works_cask_2", "moby_works_cask", 8.95, 12.8, 120),
    ]
    lights = [Lt("works_bench_light", 2.9, 8.45, 1.25, (0.15, 0.15), 0.8, 4.5, OIL, panel=False), Lt("works_quarter_light", -11.0, 9.0, 1.9, (0.15, 0.15), 0.7, 5, OIL, panel=False), Lt("works_bow_light", 9.7, 10.7, 1.5, (0.15, 0.15), 0.7, 5, OIL, panel=False)]
    return {"props": on(WHARF, *props), "lights": on(WHARF, *lights)}


def V(name, x, z, yaw, pitch=-10, y=1.67, **k): return {"name": name, "level": 55, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def used(name, node): return V(name, 0, 9.4, 0, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    V("try_works", 7.4, 11.2, 48, -16), V("pots", 5.95, 9.0, 78, -42), V("bench", 2.2, 11.3, -28, -24), V("horse", 5.6, 7.6, 28, -26),
    V("windlass", 8.3, 10.6, -52, -22), V("mast", -0.62, 9.4, -90, -3), V("harpoons", -3.4, 7.3, 180, -18), V("grindstone", -2.7, 7.3, 28, -22),
    V("scuttlebutt", -12.7, 11.6, 145, -20), V("muskets", -12.7, 6.9, 40, -18), V("coop", 2.6, 7.1, 10, -30), V("line_tub", -4.45, 11.6, 152, -26),
    V("quarter", -6.4, 7.6, 85, -12), V("hatch", 1.0, 11.1, -45, -24), V("chests", 3.0, 11.5, 180, -22), V("fire", 6.7, 8.5, 74, -18, y=1.6),
    used("coin", "WorksDoubloon"), used("dip", "WorksScuttlebutt"), used("coil", "WorksLineTub"), used("heave", "WorksWindlass"), used("grind", "WorksGrindstone"),
]
