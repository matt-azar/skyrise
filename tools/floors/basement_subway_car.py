"""The subway car of 1904: a wooden body on two trucks, used for the train that runs and the one that doesn't.

The origin is on the track bed under the car's middle, and +X is east. The floor is 1.1 m
up, level with the platforms, which are all on the north side (-Z).
"""
from basement_subway_kit import *

LONG, HALF, FLOOR = 7.8, 1.35, 1.1
DOORS = [(-6.3, 1.0), (0.0, 1.2), (6.3, 1.0)]           # Middle and width.
SILL, HEAD, EAVE = 1.98, 2.92, 3.2                       # Windows, and where the roof starts.
RED, TRIM, GOLD, INSIDE, CEILING = "#5e1713 r0.32", "#2d0f0c r0.4", "#c79a45 r0.35 m0.7", "subway_varnish", "#d5c39c r0.6"
WINDOWS = [(side * (0.6 + 0.12 + 0.5 + i * 0.996), 0.82) for side in (-1, 1) for i in range(5)]


def side_wall(z, out):
    """One long wall. `out` is -1 for the north side and 1 for the south."""
    parts = []
    edges = [-LONG]
    for x, w in DOORS:
        edges += [x - w / 2, x + w / 2]
    edges.append(LONG)
    inner = z - out * 0.05
    for i in range(0, len(edges), 2):
        x0, x1 = edges[i], edges[i + 1]
        mid, wide = (x0 + x1) / 2, x1 - x0
        parts += [b(wide, SILL - 0.98, 0.04, mid, 0.98, z - out * 0.02, RED), b(wide, SILL - FLOOR, 0.03, mid, FLOOR, inner - out * 0.005, INSIDE),
                  hit(wide, 2.1, 0.08, mid, FLOOR, z - out * 0.04), b(wide, 0.05, 0.03, mid, SILL - 0.05, z + out * 0.012, TRIM)]
        n = int(wide / 0.075) # Upright siding.
        for k in range(n):
            parts.append(b(0.012, SILL - 1.06, 0.008, x0 + (k + 0.5) * wide / n, 1.02, z + out * 0.002, TRIM))
        # Posts between the windows.
        stops = [x0] + [v for x, w in sorted(WINDOWS) if x0 < x < x1 for v in (x - w / 2, x + w / 2)] + [x1]
        for k in range(0, len(stops), 2):
            a, c = stops[k], stops[k + 1]
            if c - a > 0.01:
                parts += [b(c - a, HEAD - SILL, 0.04, (a + c) / 2, SILL, z - out * 0.02, RED), b(c - a, HEAD - SILL, 0.03, (a + c) / 2, SILL, inner - out * 0.005, INSIDE)]
        for x, w in WINDOWS:
            if x0 < x < x1: # The sash, with its two brass catches.
                parts += [b(w, 0.035, 0.03, x, SILL + 0.44, z - out * 0.035, INSIDE), b(w, 0.03, 0.05, x, SILL, z - out * 0.045, INSIDE)]
                parts += [b(0.03, 0.02, 0.02, x + dx, SILL + 0.46, inner - out * 0.02, GOLD) for dx in (-0.2, 0.2)]
    parts += [b(2 * LONG, EAVE - HEAD, 0.04, 0, HEAD, z - out * 0.02, RED), b(2 * LONG, EAVE - HEAD, 0.03, 0, HEAD, inner - out * 0.005, INSIDE),
              b(2 * LONG, 0.02, 0.012, 0, HEAD + 0.03, z + out * 0.004, GOLD), b(2 * LONG, 0.02, 0.012, 0, 1.06, z + out * 0.004, GOLD),
              b(2 * LONG, 0.05, 0.08, 0, EAVE - 0.03, z + out * 0.03, TRIM)]
    for x, w in DOORS: # Frames.
        for e in (-1, 1):
            parts.append(b(0.05, HEAD - FLOOR + 0.02, 0.1, x + e * (w / 2 - 0.01), FLOOR, z - out * 0.045, INSIDE))
        parts.append(b(w, 0.04, 0.14, x, FLOOR - 0.035, z - out * 0.06, GOLD))
    return parts


def door_leaf(w, z=0.0):
    """A sliding door with its origin at the foot of its middle."""
    return [b(w, 0.95, 0.03, 0, 0, z, RED), b(w, 0.12, 0.03, 0, 1.72, z, RED), *[b(0.11, 0.8, 0.03, e * (w / 2 - 0.055), 0.94, z, RED) for e in (-1, 1)],
            b(w - 0.24, 0.5, 0.036, 0, 0.18, z, TRIM), b(w - 0.3, 0.44, 0.04, 0, 0.21, z, RED), b(0.03, 0.14, 0.07, w / 2 - 0.07, 0.96, z, GOLD)]


def end_wall(e):
    x = e * (LONG - 0.02)
    parts = [hit(0.08, 2.1, 2 * HALF, e * (LONG - 0.04), FLOOR, 0), b(0.04, 1.0, 2 * HALF, x, 0.98, 0, RED), b(0.04, EAVE - HEAD + 0.02, 2 * HALF, x, HEAD, 0, RED), b(0.05, 0.05, 2 * HALF, x + e * 0.02, SILL - 0.05, 0, TRIM)]
    for z0, z1 in ((-HALF, -1.2), (-0.5, -0.36), (0.36, 0.5), (1.2, HALF)):
        parts.append(b(0.04, HEAD - SILL, z1 - z0, x, SILL, (z0 + z1) / 2, RED))
    inside = x - e * 0.035
    parts += [b(0.03, SILL - FLOOR, 2 * HALF - 0.1, inside, FLOOR, 0, INSIDE), b(0.03, EAVE - HEAD, 2 * HALF - 0.1, inside, HEAD, 0, INSIDE)]
    parts += [b(0.05, 1.86, 0.04, x + e * 0.02, 1.05, z, TRIM) for z in (-0.38, 0.38)] # The end door, which is bolted.
    # Coupler, buffer beam, steps and headlamps.
    parts += [b(0.35, 0.22, 2.3, e * (LONG - 0.1), 0.74, 0, IRON), b(0.5, 0.14, 0.2, e * (LONG + 0.2), 0.62, 0, STEEL), sph(0.24, 0.2, 0.26, e * (LONG + 0.46), 0.6, 0, STEEL, sides=10),
              tube([[0, 0, 0], [e * 0.16, -0.16, 0.0], [e * 0.1, -0.36, 0.02]], 0.03, "#14110f r0.8", x=e * LONG, y=0.4, z=0.55)]
    for z in (-1.02, 1.02):
        parts += [cyl(0.2, 0.12, e * (LONG + 0.05), EAVE + 0.0, z, BRASS, turn=[0, 0, 90])]
    return parts


def cab(e):
    """The motorman's corner, on the right of whoever looks out. Its doorway faces the car's middle."""
    side = e # South at the east end, north at the west end.
    x = e * 6.93
    parts = [s(0.9, 2.02, 0.04, e * 7.36, FLOOR, side * 0.12, INSIDE), b(0.04, 0.12, 1.16, x, FLOOR + 1.94, side * 0.7, INSIDE), s(0.05, 2.06, 0.06, x, FLOOR, side * 0.12, INSIDE), s(0.05, 2.06, 0.3, x, FLOOR, side * 1.14, INSIDE),
             b(0.9, 0.03, 0.03, e * 7.36, FLOOR + 1.35, side * 0.12, GOLD)]
    # The controller stand, the brake valve and its pipe, the gauge.
    parts += [s(0.3, 0.92, 0.34, e * 7.58, FLOOR, side * 0.42, "#1d2a24 r0.4 m0.2"), cyl(0.3, 0.05, e * 7.55, FLOOR + 0.92, side * 0.42, BRASS),
              cyl(0.1, 0.98, e * 7.6, FLOOR, side * 0.98, IRON), cyl(0.14, 0.06, e * 7.6, FLOOR + 0.98, side * 0.98, BRASS),
              cyl(0.18, 0.05, e * 7.7, FLOOR + 1.2, side * 0.7, BRASS, turn=[0, 0, 90]), b(0.02, 0.3, 0.02, e * 7.7, FLOOR + 0.9, side * 0.7, BRASS)]
    return parts


def seat(x0, x1, out):
    mid, wide = (x0 + x1) / 2, x1 - x0
    z = out * 1.04
    parts = [s(wide, 0.36, 0.46, mid, FLOOR, z, INSIDE), b(wide - 0.04, 0.1, 0.5, mid, FLOOR + 0.36, z - out * 0.02, "subway_rattan", r=0.04),
             b(wide - 0.04, 0.44, 0.08, mid, FLOOR + 0.44, out * 1.235, "subway_rattan", r=0.035, turn=[out * 6, 0, 0]), b(wide, 0.03, 0.05, mid, FLOOR + 0.87, out * 1.25, INSIDE),
             b(wide, 0.02, 0.012, mid, FLOOR + 0.36, z - out * 0.235, GOLD)]
    for x in (x0, x1): # Scrolled arms and a brass pole.
        parts += [s(0.05, 0.62, 0.52, x, FLOOR, z - out * 0.02, INSIDE), cyl(0.09, 0.54, x, FLOOR + 0.35, z - out * 0.03, INSIDE, turn=[90, 0, 0]), cyl(0.032, 2.0, x, FLOOR, z - out * 0.3, BRASS)]
    return parts


def roof():
    lower = [[-1.42, 0], [-1.36, 0.1], [-1.1, 0.2], [-0.72, 0.26], [-0.72, 0.5], [-0.6, 0.58], [-0.3, 0.63], [0, 0.645]]
    outer = lower + [[-x, y] for x, y in reversed(lower[:-1])]
    under = [[0.64, 0.5], [0.3, 0.56], [-0.3, 0.56], [-0.64, 0.5], [-0.66, 0.2], [-1.3, 0.0]]
    shell = outer + [[1.3, 0.0], [0.66, 0.2]] + under
    lining = [[1.3, 0.0], [0.66, 0.2], [0.64, 0.5], [0.3, 0.56], [-0.3, 0.56], [-0.64, 0.5], [-0.66, 0.2], [-1.3, 0.0],
              [-1.3, -0.02], [-0.645, 0.18], [-0.62, 0.48], [-0.3, 0.54], [0.3, 0.54], [0.62, 0.48], [0.645, 0.18], [1.3, -0.02]]
    long = 2 * LONG + 0.16
    parts = [prism(shell, long, 0, EAVE, 0, "#2b2622 r0.85", turn=[0, 90, 0]), prism([[x, y + 0.02] for x, y in lining], long - 0.3, 0, EAVE - 0.02, 0, CEILING, turn=[0, 90, 0]),
             hit(2 * LONG, 0.3, 2.2, 0, EAVE + 0.1, 0)]
    parts += [b(0.03, 0.6, 2.6, e * (LONG - 0.09), EAVE, 0, RED) if False else b(0.05, 0.5, 1.36, e * (LONG + 0.05), EAVE + 0.06, 0, "#2b2622 r0.85") for e in (-1, 1)]
    parts += [b(0.05, 0.2, 2.5, e * (LONG - 0.05), EAVE - 0.02, 0, RED) for e in (-1, 1)]
    for i in range(13): # Little panes in the clerestory, amber from outside and in.
        x = -7.2 + 1.2 * i
        for z in (-1, 1):
            parts += [b(0.8, 0.16, 0.02, x, EAVE + 0.29, z * 0.725, "#a8763a r0.2"), b(0.8, 0.16, 0.02, x, EAVE + 0.27, z * 0.632, "#d99b4c r0.25")]
    for i in range(6): # Ribs across the ceiling.
        parts.append(b(0.05, 0.03, 1.2, -6.5 + 2.6 * i, EAVE + 0.515, 0, INSIDE))
    for z in (-0.74, 0.74): # The rails the straps hang from.
        parts += [b(4.7, 0.028, 0.028, side * 3.15, 3.02, z, BRASS) for side in (-1, 1)]
        parts += [b(0.02, 0.32, 0.02, side * x, 3.02, z, BRASS) for side in (-1, 1) for x in (0.85, 3.15, 5.45)]
    return parts


def trucks():
    parts = [b(2 * LONG - 0.3, 0.24, 0.16, 0, 0.74, z, "#241c18 r0.8") for z in (-1.15, 1.15)] + [b(2 * LONG - 0.3, 0.12, 2.5, 0, 0.88, 0, "#241c18 r0.8")]
    parts += [b(1.6, 0.4, 0.5, 1.4, 0.42, -0.75, IRON), b(1.0, 0.36, 0.5, -1.6, 0.46, 0.75, IRON), cyl(0.36, 1.6, -0.2, -0.24, 0.7, IRON, turn=[0, 0, 90]), b(3.4, 0.04, 0.04, 0, 0.62, 0.3, STEEL)]
    for e in (-1, 1):
        x = e * 5.0
        for z in (-1.02, 1.02):
            parts += [b(2.5, 0.16, 0.09, x, 0.5, z, IRON), b(0.34, 0.34, 0.16, x - 0.95, 0.32, z, IRON, r=0.03), b(0.34, 0.34, 0.16, x + 0.95, 0.32, z, IRON, r=0.03),
                      *[cyl(0.16, 0.26, x + dx, 0.36, z, STEEL) for dx in (-0.2, 0.2)], b(1.2, 0.1, 0.1, x, 0.28, z, IRON)]
            parts += [b(0.4, 0.05, 0.3, x, 0.27, z * 1.2, "#8a5a34 r0.5 m0.5")] if z > 0 else []
        parts += [b(0.4, 0.3, 2.0, x, 0.45, 0, IRON), b(0.7, 0.5, 0.8, x + 0.5, 0.25, 0, "#1d1916 r0.7")]
    return parts


def wheels():
    parts = []
    for e in (-1, 1):
        for d in (-0.95, 0.95):
            x = e * 5.0 + d
            parts.append(cyl(0.12, 1.7, x, 0.62 - 0.85, 0, STEEL, turn=[90, 0, 0]))
            for z in (-0.75, 0.75):
                parts += [cyl(0.74, 0.1, x, 0.655 - 0.05, z, STEEL, turn=[90, 0, 0]), cyl(0.82, 0.03, x, 0.655 - 0.015, z * 0.92, STEEL, turn=[90, 0, 0]), cyl(0.5, 0.112, x, 0.655 - 0.056, z, "#2a211c r0.8", turn=[90, 0, 0])]
    return parts


def shell(dead=False):
    parts = [s(2 * LONG, 0.16, 2 * HALF - 0.1, 0, FLOOR - 0.16, 0, "subway_slats"), hit(2 * LONG, 0.3, 2 * HALF - 0.1, 0, FLOOR - 0.46, 0)]
    parts += side_wall(-HALF, -1) + side_wall(HALF, 1)
    for x, w in DOORS: # The south doors stay shut.
        parts += [{**q, "at": [rn(q["at"][0] + x), rn(q["at"][1] + FLOOR), rn(q["at"][2] + HALF - 0.045)]} for q in door_leaf(w)]
        parts.append(hit(w, 2.0, 0.08, x, FLOOR, HALF - 0.05))
    for e in (-1, 1):
        parts += end_wall(e) + cab(e)
        for out in (-1, 1):
            parts += seat(*sorted((e * 0.72, e * 5.68)), out)
    for x in (-6.3, 0, 6.3):
        parts.append(s(0.036, 2.1, 0.036, x, FLOOR, 0.0, BRASS))
    return parts + roof() + trucks() + wheels()


KINDS = {
    "subway_car_shell": prop(shell(), merge=True, seats=[{"at": [rn(e * (1.05 + 0.605 * i)), FLOOR + 0.46, z], "yaw": yaw, "size": [0.56, 2.0, 0.5]}
                                                         for z, yaw in ((-1.0, 0), (1.0, 180)) for e in (-1, 1) for i in range(8)]),
    "subway_car_door": prop(door_leaf(1.0), merge=True),
    "subway_car_door_wide": prop(door_leaf(1.2), merge=True),
}
