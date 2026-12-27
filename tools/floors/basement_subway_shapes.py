"""The shell of the abandoned subway: vaults, columns, track, tunnels, trim and lamps."""
import copy
from basement_subway_kit import *
import basement_subway_kit as kit

SPRING = 1.55
WOODEN, COVER = "#2a211a r0.9", "#6d5236 r0.85"


def arch(half, rise, top, spring_gap=0.0, n=18):
    """An outline with a hollow vault under it, from its springing line up to `top`."""
    inner = [[half * math.cos(math.pi * i / n), rise * math.sin(math.pi * i / n)] for i in range(n + 1)]
    wide = half + spring_gap
    return [[wide, 0]] + inner + [[-wide, 0], [-wide, top], [wide, top]]


def vault(span, z0, z1, rise, top, mat="subway_vault", beam=IRON):
    """One bay of ceiling: a barrel vault across the platforms, with a rib at each end of the bay."""
    long, mid = z1 - z0, (z0 + z1) / 2
    parts = [prism(arch(span / 2 - 0.16, rise, top, 0.16), long, 0, 0, mid, mat)]
    for x in (-span / 2,):
        parts += [b(0.34, 0.34, long, x, -0.3, mid, OX), b(0.42, 0.06, long, x, -0.36, mid, "#8d7448 r0.5"), b(0.38, 0.05, long, x, 0.03, mid, "#8d7448 r0.5")]
    return prop(parts, merge=True)


def column(high):
    """Cast iron: fluted, with a bell capital."""
    r = 0.13
    parts = [cyl(0.5, 0.12, 0, 0, 0, IRON), lathe([[0, 0], [0.21, 0], [0.21, 0.05], [0.16, 0.12], [0.18, 0.2], [0.15, 0.3], [0, 0.3]], 0, 0.12, 0, IRON),
             cyl(0.25, high - 0.8, 0, 0.42, 0, IRON),
             lathe([[0, 0], [0.13, 0], [0.17, 0.04], [0.14, 0.09], [0.15, 0.2], [0.27, 0.36], [0.27, 0.42], [0, 0.42]], 0, high - 0.42, 0, IRON),
             cyl(0.29, 0.05, 0, high - 0.48, 0, "#a3834a r0.4 m0.6"), cyl(0.36, 0.04, 0, 0.42, 0, "#a3834a r0.4 m0.6"), hit(0.3, high, 0.3, 0, 0, 0)]
    for i in range(12):
        a = math.tau * i / 12
        parts.append(cyl(0.035, high - 0.95, r * math.cos(a) * 0.97, 0.46, r * math.sin(a) * 0.97, IRON))
    return prop(parts, merge=True)


def track(long):
    n = round(long / 0.75)
    parts = [b(0.22, 0.12, 2.4, -long / 2 + (i + 0.5) * long / n, 0, 0, WOODEN) for i in range(n)]
    for z in (-0.75, 0.75):
        parts += [b(long + 0.02, 0.13, 0.03, 0, 0.12, z, STEEL), b(long + 0.02, 0.035, 0.075, 0, 0.25, z, STEEL), b(long + 0.02, 0.02, 0.14, 0, 0.12, z, STEEL)]
    parts += [b(long + 0.02, 0.1, 0.08, 0, 0.2, 1.27, STEEL), b(long + 0.02, 0.04, 0.3, 0, 0.4, 1.33, COVER)]
    parts += [b(0.1, 0.2, 0.1, x, 0.0, 1.27, "#8a7a60 r0.5") for x in (-long / 3, long / 3)]
    parts += [b(0.06, 0.4, 0.05, x, 0.0, 1.45, COVER) for x in (-long / 3, long / 3)]
    return prop(parts, merge=True)


def tunnel(long, steps=False, back=0.0):
    """A length of single tunnel round track 1: brick arch, and a walkway level with the car's floor.

    `back` moves the walkway's edge away from the car, which overhangs on a bend."""
    n, brick = 1.1, "subway_brick"
    ends = long + 0.02
    parts = [s(ends, 2.62, 0.3, 0, 0, -3.6, brick), s(ends, 2.62, 0.3, 0, 0, 2.2, brick),
             prism(arch(2.75, 2.75, 3.1, 0.3), ends, 0, 2.6, -0.7, brick, turn=[0, 90, 0]),
             b(ends, 0.05, 0.05, 0, 2.0, -3.36, IRON), b(ends, 0.04, 0.04, 0, 2.62, -3.42, "#14110f r0.6"), b(ends, 0.04, 0.04, 0, 2.7, -3.42, "#14110f r0.6")]
    if steps:
        parts += [s(ends, n, 1.1, 0, 0, -2.9, "subway_platform")]
        side = (ends - 2.6) / 2
        for x in (-1, 1):
            parts += [s(side, n, 0.92, x * (ends - side) / 2, 0, -1.89, "subway_platform"), b(side, 0.02, 0.12, x * (ends - side) / 2, n, -1.49, STONE)]
        for i in range(5): # Down toward the east.
            parts.append(b(0.52, n * (5 - i) / 6, 0.92, -1.04 + i * 0.52, 0, -1.89, STONE))
        angle = math.degrees(math.atan2(n, 2.6))
        parts.append(b(math.hypot(2.6, n), 0.2, 0.92, -math.sin(math.radians(angle)) * 0.1, n / 2 - 0.1 * math.cos(math.radians(angle)) - 0.1, -1.89, "none", solid=True, turn=[0, 0, -angle]))
    else:
        parts += [s(ends, n, 2.02 - back, 0, 0, -2.44 - back / 2, "subway_platform"), b(ends, 0.02, 0.12, 0, n, -1.49 - back, STONE)]
    return prop(parts, merge=True)


def lamp_base(parts):
    return prop(parts, merge=True, script="basement/subway/lamp")


ARC = RADIUS * BEND
BENDS = 10
SWING = 0.19 # How much farther the walkway keeps from the track on the bends.
KINDS = {
    "subway_bay": vault(6, 17.1, 34.9, 1.55, 1.95),
    "subway_end_bay": vault(5.75, 34.1, 47.4, 1.5, 1.95),
    "subway_column": column(SPRING - 0.36 - PLATFORM),
    "subway_column_iron": prop([s(0.22, 5.0, 0.03, 0, 0, -0.1, IRON), s(0.22, 5.0, 0.03, 0, 0, 0.1, IRON), b(0.03, 5.0, 0.2, 0, 0, 0, IRON), b(0.4, 0.05, 0.4, 0, 0, 0, IRON), b(0.4, 0.05, 0.4, 0, 4.95, 0, IRON),
                                *[sph(0.03, 0.03, 0.02, x, y, z, IRON, sides=6) for x in (-0.07, 0.07) for y in (0.2, 0.5, 4.5, 4.8) for z in (-0.116, 0.116)]]),
    "subway_track": track(6),
    "subway_track_bend": track(ARC / BENDS),
    "subway_tunnel": tunnel(4),
    "subway_tunnel_bend": tunnel(ARC / BENDS + 0.12, back=SWING),
    "subway_tunnel_after": tunnel(4, back=SWING),
    "subway_tunnel_steps": tunnel(4, True),
    "subway_buffer": prop([s(0.25, 1.1, 0.25, 0, 0, -0.75, WOODEN), s(0.25, 1.1, 0.25, 0, 0, 0.75, WOODEN), s(0.3, 0.35, 2.6, -0.1, 0.75, 0, "#7a2018 r0.6"),
                           b(1.5, 0.16, 0.16, 0.7, 0.3, -0.75, WOODEN, turn=[0, 0, -34]), b(1.5, 0.16, 0.16, 0.7, 0.3, 0.75, WOODEN, turn=[0, 0, -34]),
                           cyl(0.16, 0.05, -0.27, 0.86, 0, "#d9b04a r0.4", turn=[0, 0, 90])]),
    # Brass ring of bulbs on a rod.
    "subway_chandelier": lamp_base([cyl(0.025, 1.5, 0, 0.42, 0, BRASS), lathe([[0, 0], [0.04, 0.02], [0.1, 0.1], [0.05, 0.2], [0.09, 0.28], [0.03, 0.42], [0, 0.42]], 0, 0.05, 0, BRASS),
                                    lathe([[0.43, 0], [0.47, 0.0], [0.47, 0.07], [0.43, 0.07], [0.43, 0]], 0, 0.08, 0, BRASS, sides=32),
                                    *[tube([[0, 0.2, 0], [0.2 * math.cos(a), 0.05, 0.2 * math.sin(a)], [0.45 * math.cos(a), 0.09, 0.45 * math.sin(a)]], 0.011, BRASS, y=0, sides=6) for a in [math.tau * i / 8 for i in range(8)]],
                                    *[cyl(0.05, 0.06, 0.45 * math.cos(a), 0.02, 0.45 * math.sin(a), BRASS) for a in [math.tau * i / 8 for i in range(8)]]]),
    # A bare bulb in a wire cage on the wall, facing +Z.
    "subway_bracket": lamp_base([cyl(0.13, 0.03, 0, 0.06, 0.015, IRON, turn=[90, 0, 0]), tube([[0, 0.12, 0], [0, 0.16, 0.12], [0, 0.1, 0.2]], 0.012, IRON), cyl(0.07, 0.05, 0, 0.05, 0.2, IRON), lathe([[0.05, 0.03], [0.17, 0], [0.17, 0.008], [0.05, 0.04]], 0, 0.06, 0.2, "#23312a r0.4")]),
    # A milk glass globe on an iron or brass arm.
    "subway_globe": lamp_base([cyl(0.14, 0.03, 0, 0, 0.015, BRASS, turn=[90, 0, 0]), tube([[0, 0.07, 0], [0, 0.0, 0.14], [0, 0.05, 0.24], [0, 0.12, 0.26]], 0.014, BRASS), cyl(0.1, 0.03, 0, 0.12, 0.26, BRASS)]),
    # A green glass shade on a cord, for desks.
    "subway_shade": lamp_base([cyl(0.012, 1.4, 0, 0.16, 0, "#1b1714 r0.8"), lathe([[0.04, 0.16], [0.07, 0.13], [0.2, 0.0], [0.195, 0.0], [0.05, 0.13]], 0, 0, 0, "#1f4a36 r0.25")]),
}


def ceiling(x, z):
    """The height of what a lamp at this place hangs from."""
    for room in ROOMS:
        a = room["rect"]
        if a[0] <= x <= a[2] and a[1] <= z <= a[3]:
            vaulted = room["id"] in ("platform_north", "platform_south", "terminus")
            return SPRING + 1.55 if vaulted else room["height"]
    return 0.0


def hung(style, x, z, y):
    """The kind of prop for a hanging lamp, with a longer cord where the usual one stops short of the ceiling."""
    kind = "subway_" + style
    if style not in ("chandelier", "shade"):
        return kind
    cord = KINDS[kind]["boxes"][0]
    need = ceiling(x, z) - y - cord["at"][1] + 0.05
    if need < cord["size"][1] + 0.08:
        return kind
    longer = f"{kind}_{round(need * 100)}"
    if longer not in KINDS:
        KINDS[longer] = copy.deepcopy(KINDS[kind])
        KINDS[longer]["boxes"][0]["size"][1] = round(need, 2)
    return longer


def lamp(props, lights, id, style, x, z, y, yaw=0, on=True, e=1.0, r=6.5, c="#ffcf8f", drop=0.12, out=0.0):
    """A lamp and the baked light it gives. `y` is the true height."""
    props.append(P(id, hung(style, x, z, y), x, z, yaw, y=y - ground(x, z), style=style, **({} if on else {"dead": True})))
    if on:
        a = math.radians(yaw)
        lights.append(Lt(id, x + math.sin(a) * out, z + math.cos(a) * out, y - drop, e=e, r=r, c=c, panel=False))


def build(props, lights):
    add = props.append
    # The great hall.
    for i in range(13):
        add(P(f"bay_{i}", "subway_bay", -36 + 6 * i, 0, y=SPRING)) # Its own coordinates are the plan's.
    ends = Area("hall_ends", 0, 26)
    for x in (-40.45, 40.45):
        ends.add(b(2.9, 0.1, 17.8, x, 2.9, 26, "subway_vault"))
    ends.add(b(0.34, 0.34, 17.8, 39, SPRING - 0.3, 26, OX), b(0.42, 0.06, 17.8, 39, SPRING - 0.36, 26, "#8d7448 r0.5"))
    for i in range(14):
        x = -39 + 6 * i
        for n, z in (("n", 22.2), ("s", 30.2)):
            add(P(f"column_{n}{i}", "subway_column", x, z))
    wallwork = {k: Area("walls_" + k, x, 26) for k, x in (("west", -28), ("middle", 0), ("east", 28))}
    for i in range(14): # Pilasters under the ribs.
        x = -39 + 6 * i
        part = wallwork["west" if x < -14 else "east" if x > 14 else "middle"]
        low = 0.1 if abs(x) < 14 else PLATFORM
        for z in (17.16, 34.84):
            foot = low if z < 20 else PLATFORM
            if z > 30 and (abs(x + 9) < 1.8 or abs(x - 15) < 1.1):
                foot = -0.35
            part.add(b(0.42, SPRING - 0.36 - foot, 0.12, x, foot, z, OX))
            if foot == PLATFORM:
                part.add(b(0.5, 0.25, 0.18, x, foot, z, "#2b2320 r0.4"))
    trim(wallwork["west"], [-42, 17, -14, 35], PLATFORM, {"n": [(-22.5, 5.0)], "w": [(20, 2), (26.2, 6.4), (32, 2)]}, frieze=-0.18 + 0.2, sides="nw")
    trim(wallwork["west"], [-42, 17, -14, 35], PLATFORM, {}, frieze=0.02, sides="s")
    trim(wallwork["middle"], [-14, 17, 14, 35], PLATFORM, {"s": [(-9, 3.4)]}, frieze=0.02, sides="s")
    trim(wallwork["middle"], [-14, 17, 14, 35], PLATFORM, {}, high=1.15, sides="n")
    trim(wallwork["east"], [14, 17, 42, 35], PLATFORM, {"n": [(22.5, 5.0)], "e": [(25.2, 8.4)]}, frieze=0.02, sides="ne")
    trim(wallwork["east"], [14, 17, 42, 35], PLATFORM, {"s": [(15, 2.0)]}, frieze=0.02, sides="s")
    edge = Area("edges", 0, 26)
    for z, way in ((EDGE_N, -1), (EDGE_S, 1)): # Stone nosing, and the undercut face of each platform.
        edge.add(b(84, 0.02, 0.4, 0, PLATFORM, z + way * 0.21, STONE), b(84, 0.16, 0.05, 0, PLATFORM - 0.16, z - way * 0.02, STONE), s(83.8, 1.0, 0.16, 0, BED, z + way * 0.12, "subway_grimy"))
    edge.add(s(2.6, 2.95, 0.2, 0, PLATFORM, 17, CREAM), b(2.6, 0.06, 2.0, 0, -0.32, 17.6, IRON))
    # The bridge's iron frame.
    for x in (-1.12, 1.12):
        edge.add(b(0.08, 0.3, 17.7, x, -0.38, 25.9, IRON))
    for z in (22.2, 30.2):
        for x in (-1.12, 1.12):
            edge.add(b(0.14, 2.7, 0.14, x, PLATFORM, z, IRON, solid=True))
        edge.add(b(2.3, 0.14, 0.14, 0, -0.5, z, IRON))
    for x in (-1.12, 1.12):
        edge.add(b(0.12, 2.8, 0.12, x, PLATFORM, 32.9, IRON, solid=True))
    for i in range(14):
        add(P(f"track1_{i}", "subway_track", -39 + 6 * i, TRACK1))
        add(P(f"track2_{i}", "subway_track", -39 + 6 * i, TRACK2))
    # Into the workshop, and up to the bend.
    add(P("track1_shop", "subway_track", -45, TRACK1))
    add(P("track1_stop", "subway_buffer", -47.4, TRACK1, 180))
    for i in range(6):
        x = -45 - 6 * i
        if x > -57:
            add(P(f"track2_shop{i}", "subway_track", x, TRACK2))
    for i in range(5):
        x = 45 + 6 * i
        if x < 70:
            add(P(f"track1_east{i}", "subway_track", x, TRACK1))
        if x < 64:
            add(P(f"track2_east{i}", "subway_track", x, TRACK2))
    add(P("track1_last", "subway_track", 67, TRACK1))
    add(P("track2_stop", "subway_buffer", 65.4, TRACK2))
    jun = Area("junction", 56, 25.7)
    for x, long, edge in ((52.5, 21, EDGE_N), (66.5, 7, EDGE_N - SWING)):
        jun.add(s(long, 1.1, edge - 21.1, x, BED, (edge + 21.1) / 2, "subway_platform"), b(long, 0.02, 0.12, x, PLATFORM, edge - 0.06, STONE))
    jun.add(
            s(0.4, 7.5, 3.9, 70.2, BED, 28.45, "subway_brick"), b(28, 0.05, 0.05, 56, -2.0, 21.2, IRON),
            s(0.4, 4.1, 0.5, 70.2, -0.7, 23.75, "none"),
            prism(arch(2.75, 2.75, 4.9, 0.1), 0.4, 70.2, -1.5, TRACK1 - 0.7, "subway_brick", turn=[0, 90, 0]),
            prism([p for p in arch(2.75, 2.75, 0.01)][1:20] + [[-3.05 * math.cos(math.pi * i / 18), 3.05 * math.sin(math.pi * i / 18)] for i in range(19)], 0.12, 69.98, -1.5, TRACK1 - 0.7, OX, turn=[0, 90, 0]))
    for i in range(7):
        x = 44 + 4 * i
        jun.add(b(0.3, 0.45, 9.3, x, 2.95, 25.7, IRON))
        if x < 66 and i not in (2, 3, 4): # The crossover runs through there.
            add(P(f"junction_column_{i}", "subway_column_iron", x, (TRACK1 + TRACK2) / 2 - 0.03, y=0))
            jun.add(s(0.22, 2.5, 0.22, x, 0.8, (TRACK1 + TRACK2) / 2, IRON))
        for k in range(1):
            jun.add(b(3.7, 0.1, 9.3, x + 2, 3.2, 25.7, "subway_brick"))
    # The two bends.
    first = track_length(CURVE)
    step = ARC / BENDS
    for i in range(2 * BENDS):
        x, z, way = track_point(first + (i + 0.5) * step)
        add(P(f"bend_{i}", "subway_tunnel_bend", x, z, -math.degrees(way), y=BED - ground(x, z)))
        add(P(f"bend_track_{i}", "subway_track_bend", x, z, -math.degrees(way), y=BED - ground(x, z)))
    # Straight tunnels beyond.
    for name, x0, x1, stairs_at in (("long", STRAIGHT, 170, 2), ("last", 226, 244, 1)):
        n = math.ceil((x1 - x0) / 4 - 0.01)
        for i in range(n):
            x = min(x0 + 2 + 4 * i, x1 - 2)
            add(P(f"{name}_{i}", "subway_tunnel_steps" if i == stairs_at else "subway_tunnel_after" if name == "long" and i < 2 else "subway_tunnel", x, FAR, y=BED - ground(x, FAR)))
    n = 0
    x = STRAIGHT + 3
    while x < 290:
        add(P(f"far_track_{n}", "subway_track", min(x, 287), FAR))
        x += 6
        n += 1
    ghost = Area("ghost", 185, 42)
    trim(ghost, [170, 37, 200, 47.5], PLATFORM, {"w": [(44.7, 5.6)], "e": [(44.7, 5.6)]}, high=1.15, mat="#2c1614 r0.55", cap="#4b3e2a r0.7", sides="n")
    ghost.add(b(30, 0.02, 0.4, 185, PLATFORM, FAR_EDGE - 0.21, STONE), b(30, 0.16, 0.05, 185, PLATFORM - 0.16, FAR_EDGE + 0.02, STONE), s(30, 1.0, 0.16, 185, BED, FAR_EDGE - 0.12, GRIMY))
    for x in (170.05, 199.95): # The tunnel's mouths.
        ghost.add(prism(arch(2.75, 2.75, 3.9, 0.02), 0.3, x, -1.5, FAR - 0.7, "subway_brick", turn=[0, 90, 0]))
    for i in range(5):
        x = 173 + 6 * i
        ghost.add(b(0.3, 0.4, 10.3, x, 0.6, 42.25, IRON), prism(arch(2.85, 1.0, 1.3, 0.15), 10.3, x + 3 if i < 4 else 171.4, 1.0, 42.25, GRIMY) if i < 4 else b(3, 0.1, 10.3, 171.403, 1.8, 42.25, GRIMY))
        add(P(f"ghost_column_{i}", "subway_column", x, 43.1, scale=0.92))
    ghost.add(b(3, 0.1, 10.3, 198.597, 1.8, 42.25, GRIMY))
    # The black water.
    cross = Area("crossing", 213, 50)
    cross.add(s(26, 1.1, 2.0, 213, BED, FAR_EDGE - 1.0, "subway_platform"), b(26, 0.02, 0.12, 213, PLATFORM, FAR_EDGE - 0.06, STONE),
              s(26, 0.7, 0.35, 213, BED, 47.4, "subway_platform"), b(26, 0.05, 0.05, 213, PLATFORM + 0.9, 42.2, IRON), b(26, 0.1, 0.45, 213, BED + 0.7, 47.4, STONE))
    for i in range(6):
        x = 202 + 4.4 * i
        cross.add(b(0.5, 9.2, 0.5, x, BED - 1.2, 64.3, "subway_brick"), prism(arch(1.95, 1.9, 6.4, 0.25), 0.5, x + 2.2, -0.9, 64.3, "subway_brick") if i < 5 else b(0.1, 0.1, 0.1, x, 0, 64.3, "subway_brick"))
        cross.add(cyl(0.5, 5.2, x, BED - 1.2, 55.5, IRON), b(0.4, 0.5, 17, x, 4.3, 56, IRON))
    cross.add(b(27, 0.2, 19, 213, 4.9, 57, "subway_brick"), b(0.3, 11, 19, 200, BED - 1.2, 57, "subway_brick"), b(0.3, 11, 19, 226, BED - 1.2, 57, "subway_brick"), b(27, 11, 0.3, 213, BED - 1.2, 66, "#1c1815 r0.95"),
              s(0.3, 9.9, 3.5, 226.1, BED, 49, "subway_brick"), s(0.3, 9.9, 3.5, 199.9, BED, 49, "subway_brick"),
              b(0.4, 7.5, 5.9, 199.85, 1.803, 44.7, "subway_brick"), prism(arch(2.75, 2.75, 7.0, 0.02), 0.4, 226.1, -1.5, FAR - 0.7, "subway_brick", turn=[0, 90, 0]))
    add(P("black_water", "subway_water", 213, 57, y=-4.75))
    # The terminus.
    end = Area("terminus", 267, 40)
    trim(end, [244, 34, 290, 47.5], PLATFORM, {"n": [(267, 6)], "e": [(45.4, 2.9)]}, frieze=0.02, sides="ne")
    trim(end, [244, 34, 290, 47.5], BED, {}, high=2.25, frieze=0.02, sides="s")
    trim(end, [259, 19, 275, 34], PLATFORM, {"s": [(267, 6)]}, high=1.3, frieze=1.6)
    end.add(b(46, 0.02, 0.4, 267, PLATFORM, FAR_EDGE - 0.21, STONE), b(46, 0.16, 0.05, 267, PLATFORM - 0.16, FAR_EDGE + 0.02, STONE), s(46, 1.0, 0.16, 267, BED, FAR_EDGE - 0.12, GRIMY),
            prism(arch(2.75, 2.75, 4.9, 0.02), 0.3, 244.0, -1.5, FAR - 0.7, "subway_brick", turn=[0, 90, 0]))
    for i in range(8):
        x = 246.875 + 5.75 * i
        add(P(f"end_bay_{i}", "subway_end_bay", x, 0, y=SPRING))
        if i:
            add(P(f"end_column_{i}", "subway_column", x - 2.875, 43.1))
    end.add(b(0.34, 0.34, 13.3, 289.9, SPRING - 0.3, 40.75, OX))
    # Low ceilings where a platform room needs one.
    for id, rect, y in (("barber", [-12, 35, 0, 42], 0.35), ("lantern", [8, 35, 22, 42], 0.1)):
        a = Area("ceiling_" + id, (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2)
        a.add(b(rect[2] - rect[0] - 0.2, 0.08, rect[3] - rect[1] - 0.2, a.x, y, a.z, "#a99c80 r0.9"))
    # Upstairs.
    hall = Area("hall", 0, 8)
    trim(hall, [-14, 1.3, 14, 13], 0, {"n": [(-11, 2.4), (-4.6, 1.3), (0, 1.5), (4.6, 1.3), (11.9, 1.1)], "s": [(-8.5, 4.6), (0, 4.6), (8.5, 4.6)], "w": [(7, 3.4)], "e": [(7, 3.4)]}, frieze=3.2)
    trim(hall, [-14, 13, 14, 17], 0, {"n": [(-8.5, 4.6), (0, 4.6), (8.5, 4.6)], "w": [(15, 3)], "e": [(15, 3)]}, sides="nwe")
    for i in range(4): # Beams, then a vault between each two.
        x = -14 + 28 * (i + 0.5) / 4
        hall.add(prism(arch(3.3, 1.1, 1.3, 0.2), 11.5, x, 3.95, 7.15, "subway_vault"))
    for i in range(1, 4):
        x = -14 + 7 * i
        hall.add(b(0.4, 0.3, 11.5, x, 3.7, 7.15, OX), b(0.48, 0.05, 11.5, x, 3.65, 7.15, "#8d7448 r0.5"))
        for z in (1.45, 12.85):
            hall.add(b(0.4, 3.65, 0.14, x, 0, z, OX) if x else b(0.4, 0.5, 0.14, x, 3.2, z, OX))
    court = Area("court", 28, 0)
    trim(court, [14, -14, 42, 13], 0, {"n": [(22, 1.4), (38, 2.6)], "s": [(32, 1.1)], "w": [(-0.6, 1.1), (7, 3.4)]}, high=1.6, frieze=4.2)
    court.add(*[prism(arch(4.2, 1.7, 1.9, 0.25), 26.8, 14 + 28 * (i + 0.5) / 3, 4.7, -0.5, "subway_vault") for i in range(3)])
    waiting = Area("waiting", -24, 3.5)
    trim(waiting, [-34, -6, -14, 13], 0, {"n": [(-24, 2.4)], "s": [(-30, 1.1)], "e": [(-2.4, 1.1), (7, 3.4)]}, high=1.5, mat="subway_oak", cap=OAK, frieze=3.3)
    for i in range(5):
        waiting.add(b(19.8, 0.28, 0.3, -24, 4.5, -4 + 4 * i, OAK))
    back = Area("passages", -10, -18)
    trim(back, [-34, -20, 14, -16.5], 0, {"n": [(-30, 2.6)], "s": [(-24, 2.4), (4, 1.1)], "e": [(-18.2, 1.1)]}, frieze=2.35)
    trim(back, [-26, -16.5, -22, -6], 0, {"e": [(-11, 1.1)]}, frieze=2.35, sides="we")
    trim(back, [-34, -30, -26, -20], 0, {"n": [(-30, 1.3)], "s": [(-30, 2.6)]}, frieze=2.5)
    trim(back, [-22, -16.5, -14, -6], 0, {"w": [(-11, 1.1)]}, high=1.6, mat=GRIMY)
    trim(back, [-10, -16.5, 10, -5.5], 0, {"n": [(4, 1.1)], "s": [(9, 1.1)]}, high=1.1, mat="subway_oak", cap=OAK)
    trim(back, [-14, -5.5, -8, 1.3], 0, {"w": [(-2.4, 1.1)], "s": [(-11, 2.4)]}, high=1.0, mat="subway_oak", cap=OAK)
    trim(back, [8, -5.5, 14, 1.3], 0, {"n": [(9, 1.1)], "s": [(11.9, 1.1)], "e": [(-0.6, 1.1)]}, high=1.0, mat="subway_oak", cap=OAK)
    side = Area("side_rooms", 28, -20)
    trim(side, [33, -30, 43, -14], 0, {"n": [(38, 1.3)], "s": [(38, 2.6)]}, frieze=3.2)
    trim(side, [14, -26, 30, -14], 0, {"w": [(-18.2, 1.1)], "s": [(22, 1.4)]}, high=2.4, mat="subway_oak", cap=OAK)
    trim(side, [28, 13, 42, 17], 0, {"n": [(32, 1.1)], "e": [(15, 1.1)]}, high=1.0, mat="subway_oak", cap=OAK)
    trim(side, [42, 13, 50, 21], 0, {"w": [(15, 1.1)]}, high=0.75, mat="subway_oak", cap=OAK)
    port = Area("porters", -34, 15)
    trim(port, [-42, 13, -26, 17], 0, {"n": [(-30, 1.1)], "w": [(15, 1.1)]}, high=1.2, mat="subway_oak", cap=OAK)
    low = Area("low_rooms", 5, 38)
    trim(low, [-12, 35, 0, 42], PLATFORM, {"n": [(-9, 3.4)]}, high=1.3)
    trim(low, [8, 35, 22, 42], PLATFORM, {"n": [(15, 2)]}, high=1.0)
    trim(low, [-26, 13, -14, 17], PLATFORM, {"s": [(-22.5, 5)]}, sides="nws")
    trim(low, [14, 13, 26, 17], PLATFORM, {"s": [(22.5, 5)]}, sides="nes")
    shop = Area("shop", -60, 25)
    for i in range(6):
        x = -45 - 6 * i
        shop.add(b(0.3, 0.5, 23.8, x, 2.6, 25, IRON), b(5.7, 0.1, 23.8, x - 3 if i < 5 else -76.4, 3.0, 25, "subway_brick"))
        if i in (1, 3, 5):
            shop.add(s(0.35, 6.7, 0.35, x, BED, 22.0, IRON), s(0.35, 6.7, 0.35, x, BED, 33.0, IRON))
    for z in (27.123, 28.777): # The pit's lining, 3 mm out of the floor's edge, with the rails on its edges.
        shop.add(b(19, 1.297, 0.16, -66.5, -5.4, z, GRIMY, solid=True))
    for z in (TRACK2 - 0.75, TRACK2 + 0.75):
        shop.add(b(21, 0.16, 0.075, -67.5, BED, z, STEEL), b(21, 0.05, 0.16, -67.5, BED, z, STEEL))
    for x in (-76.077, -56.923):
        shop.add(b(0.16, 1.28, 1.5, x, -5.4, TRACK2, GRIMY, solid=False))
    shop.add(s(0.12, 0.05, 0.05, -46.2, -0.3, 15, IRON), s(0.14, 3.9, 0.14, -46.1, BED, 17.4, IRON), s(0.14, 3.9, 0.14, -42.4, BED, 17.4, IRON))
    # Lamps.
    lit = lambda *a, **k: lamp(props, lights, *a, **k)
    for i in range(13):
        x = -36 + 6 * i
        if x:
            lit(f"north_lamp_{i}", "chandelier", x, 19.6, 0.35, on=i not in (1, 5, 10), e=1.15, r=7)
        if i % 2 == 0 and x:
            lit(f"south_lamp_{i}", "chandelier", x, 31.6, 0.35, on=i not in (4,), e=1.0, r=7)
    for x in (-8.5, 0, 8.5):
        lit(f"gallery_lamp_{int(x + 9)}", "chandelier", x, 14.9, 2.35, e=0.8, r=5.5)
    for i, x in enumerate((-10.5, -3.5, 3.5, 10.5)):
        lit(f"hall_lamp_{i}", "chandelier", x, 7.2, 3.3, e=1.25, r=8, on=i != 3)
    for i, (x, z) in enumerate(((-29, 0), (-19, 0), (-29, 8), (-19, 8))):
        lit(f"waiting_lamp_{i}", "chandelier", x, z, 3.0, e=1.1, r=7.5, on=i != 2)
    for i, (x, z, yaw) in enumerate(((14.12, 3.6, 90), (14.12, 10.4, 90), (18, -13.88, 0), (28, -13.88, 0), (41.88, -6, -90), (41.88, 6, -90), (24, 12.88, 180), (37, 12.88, 180))):
        lit(f"court_lamp_{i}", "globe", x, z, 2.7, yaw, e=1.2, r=8, on=i not in (3, 6), out=0.5, drop=-0.15)
    for i, (x, z, yaw) in enumerate(((-32, -16.62, 180), (-20, -19.88, 0), (-10, -16.62, 180), (0, -19.88, 0), (10, -16.62, 180), (-25.88, -10, 90), (-33.88, -26, 90), (-26.12, -23, -90))):
        lit(f"passage_lamp_{i}", "globe", x, z, 2.0, yaw, e=0.9, r=6, on=i not in (3,), out=0.4, drop=-0.15)
    for i, (x, z, yaw) in enumerate(((33.12, -22, 90), (42.88, -26, -90), (42.88, -18, -90), (-21.88, -8, 90), (-14.12, -13.5, -90))):
        lit(f"side_lamp_{i}", "globe", x, z, 2.2, yaw, e=1.0, r=7, on=i != 2, out=0.4, drop=-0.15)
    for i, (x, z, y, r) in enumerate(((-5, -9, 2.2, 6), (5, -9, 2.2, 6), (0, -13.5, 2.2, 6), (-11, -2.5, 2.1, 5), (11, -2.5, 2.1, 5), (35, 15, 2.1, 5), (46, 16, 2.1, 5), (-31, 15, 2.1, 5), (-38, 15, 2.1, 5),
                                      (22, -17.5, 2.7, 6), (22, -22.5, 2.7, 6), (-8, 38.5, -0.8, 5.5), (-3, 38.5, -0.8, 5.5), (12, 38.5, -0.9, 5.5), (18, 38.5, -0.9, 5.5),
                                      (-51, 21, -0.6, 8), (-63, 21, -0.6, 8), (-74, 21, -0.6, 8), (-51, 33.5, -0.6, 8), (-66, 33.5, -0.6, 8), (-20, 15, 0.6, 6), (20, 15, 0.6, 6), (-62, 27.9, -4.2 + 0.0, 0))):
        if r:
            lit(f"shade_{i}", "shade", x, z, y, e=1.4 if r < 7 else 1.6, r=r, drop=0.15)
    for i, x in enumerate((46, 56, 66)):
        lit(f"junction_lamp_{i}", "bracket", x, 21.12, -1.2, e=1.0, r=7.5, out=0.4)
    s_at = track_length(CURVE) + 4
    n = 0
    while s_at < track_length(STRAIGHT + 14):
        x, z, way = track_point(s_at)
        px, pz = x + 3.3 * math.sin(way), z - 3.3 * math.cos(way)
        lit(f"tunnel_lamp_{n}", "bracket", px, pz, -1.2, -math.degrees(way), e=0.9, r=6.5, out=0.4, on=n not in (4,))
        s_at += 12
        n += 1
    lit("ghost_lamp", "bracket", 176, 37.12, -0.9, e=0.7, r=6, out=0.4)
    lit("ghost_lamp_b", "bracket", 194, 37.12, -0.9, on=False)
    for i, x in enumerate((204, 213, 222)):
        lit(f"crossing_lamp_{i}", "bracket", x, 42.12, -0.9, e=1.1, r=8, out=0.5, on=i != 1)
    lights.append(Lt("cavern", 215, 59, 0.5, e=0.7, r=12, c="#8fb7b0", panel=False))
    for i, x in enumerate((230, 240)):
        lit(f"last_lamp_{i}", "bracket", x, 42.15, -1.2, e=0.9, r=6.5, out=0.4)
    for i in range(7):
        x = 249.75 + 5.75 * i
        lit(f"terminus_lamp_{i}", "chandelier", x, 38.4, 0.35, e=1.3, r=7, c="#ffc277")
    lit("rotunda_lamp", "chandelier", 267, 26.5, 2.2, e=1.8, r=10, c="#ffc277")
