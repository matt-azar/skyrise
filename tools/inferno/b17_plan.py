"""Where things stand on B17, the offices ring inside ring, for its floor data, its models and its pictures. [x, z] in meters."""
import math

HIGH = 4.7
SOFFIT = 4.27 # The underside of the great beams.
RING1 = (-10.1, 4.9, 10.1, 25.2) # Partitions round the shaft.
RING2 = 13.9 # Partitions farther out, on both sides, from z to z.
RING2_Z = (4.5, 25.2)
TOP = 2.66 # Of a partition, where its cove is.
SILL, HEAD = 1.06, 2.42 # The glass in it.
WALL = .10 # From a wall's middle to where the paneling starts.
LEDGE = 3.86 # The cove along the outer walls.
GAPS_Z = (10.95, 15.0, 19.05) # Middles of the ways through the rings, on lines that lead to doors.
GAP = 1.8
GAPS_X = (-5.5, 5.5)
LOBBY = 3.3 # Half of the opening before the elevator.


def runs():
    """Stretches of partition: (x0, z0, x1, z1)."""
    found = []
    x0, z0, x1, z1 = RING1
    for x in (x0, x1):
        for a, b in _between(z0, z1, GAPS_Z):
            found.append((x, a, x, b))
    for a, b in _between(x0, x1, GAPS_X):
        found.append((a, z1, b, z1))
    found += [(x0, z0, -LOBBY, z0), (LOBBY, z0, x1, z0)]
    for x in (-RING2, RING2):
        for a, b in _between(*RING2_Z, GAPS_Z):
            found.append((x, a, x, b))
    return found + [(8.25, 1.3, 11.3, 1.3), (14.7, 1.3, 17.75, 1.3)] # Before the board room.


def _between(a, b, gaps):
    ends = [a] + [v for g in gaps for v in (g - GAP / 2, g + GAP / 2)] + [b]
    return list(zip(ends[::2], ends[1::2]))


def desks():
    """(x, z, yaw, group). The sitter is at +z of a desk, and its front touches a partition."""
    found = []
    along = (6.25, 8.75, 12.97, 17.03, 21.25, 23.75)
    for side, name in ((-1, "west"), (1, "east")):
        yaw = 90 * side # +z turns to face outward.
        found += [(side * (RING1[2] + .56), z, yaw, name + "_1") for z in along]
        found += [(side * (RING2 + .56), z, yaw, name + "_2") for z in along]
    found += [(x, RING1[3] + .56, 0, "south") for x in (-8.25, -3.0, 0, 3.0, 8.25)]
    found += [(x, RING1[1] - .56, 180, "north") for x in (-6.7, 6.7)]
    return found


LAMP = (.52, -.12) # On a desk, from its middle.


def lamps():
    out = []
    for x, z, yaw, _ in desks():
        a = math.radians(yaw)
        lx, lz = LAMP
        out.append((x + lx * math.cos(a) + lz * math.sin(a), z - lx * math.sin(a) + lz * math.cos(a)))
    return out


# Ceilings: x0, z0, x1, z1 and how many great squares each way.
CEILINGS = {"west": (-18, 1.3, -7, 29, 3, 8), "east": (7, 1.3, 18, 29, 3, 8), "south": (-7, 22, 7, 29, 4, 2), "north": (-7, 1.3, 7, 8, 4, 2), "board": (8, -5, 18, 1.3, 3, 2)}
# Bays along the walls. The line runs along x or z: (from, to, how many).
BAYS = {"west": (1.3, 29, 10), "east": (1.3, 29, 10), "south": (-18, 18, 13), "front_w": (-8, -2.46, 2), "front_e": (2.46, 8, 2), "office": (-18, -8, 4)}
OFFICE_BAY = 2 # Which door of the row by the small office is a real one.
OFFICE = (-14.6, -3.6, -9.6, 1.2)


def ceiling_at(x, z):
    """How high the gilding is at a place of the ceiling: the soffit of a beam, a molding or the field of a coffer. None is no ceiling."""
    for x0, z0, x1, z1, nx, nz in CEILINGS.values():
        if x0 <= x <= x1 and z0 <= z <= z1:
            w, d = (x1 - x0) / nx, (z1 - z0) / nz
            u, v = (x - x0) % w, (z - z0) % d
            edge = min(u, w - u, v, d - v)
            if edge < .22:
                return SOFFIT
            if edge < .34:
                return SOFFIT + .14
            middle = min(abs(u - w / 2), abs(v - d / 2))
            return SOFFIT + .21 if middle < .11 else HIGH - .02
    return None
