"""Where things are on 80. Shared by its land, its reliefs and tools/floors/purgatorio_80.py.

The terrace runs along the foot of the wall. `s` is how far along it one has come, from the south, and `out`
how far from the wall. The wall is part of a wide circle round the mountain. The same numbers are in p80_terrace.gd.
"""
import numpy as np

SEA = -0.5
HIGH = 12.0        # The terrace.
RADIUS = 95.0
WALL_X, WALL_Z = -9.0, -9.5 # The foot of the wall at s = 0.
WIDE = 5.5
LONG = 52.0
FRIEZE = (3.0, 44.0)
FLOOR = (5.4, 4.5, 8) # Where the first of the carvings under foot begins, how long each is and how many there are.
FLOOR_OUT = (0.62, 4.5) # From the wall, and how wide.
SOCKET = 45.3      # Where the stone belongs.
GATE = (-8.0, 1.6, 8.6) # Peter's gate: x and z of its threshold, and its height.
SUN = np.array([0.752, 0.208, 0.631]) / np.linalg.norm([0.752, 0.208, 0.631])
GLOW = np.array([0.93, 0.36, 0.12]) / np.linalg.norm([0.93, 0.36, 0.12])


def on(s, out=0.0):
    """x and z of a place on the terrace."""
    a = np.asarray(s) / RADIUS
    r = RADIUS + np.asarray(out)
    return WALL_X - RADIUS + r * np.cos(a), WALL_Z - r * np.sin(a)


def along(x, z):
    """s and out of a place."""
    x, z = np.asarray(x) - (WALL_X - RADIUS), WALL_Z - np.asarray(z)
    return np.arctan2(z, x) * RADIUS, np.hypot(x, z) - RADIUS


def yaw(s):
    """The turn, in degrees, of a thing that stands with its back to the wall and faces the sea."""
    return 90.0 + np.degrees(np.asarray(s) / RADIUS)


def local(way, s):
    """A direction of the world as (along, up, out) at s."""
    a = s / RADIUS
    return np.array([-way[0] * np.sin(a) - way[2] * np.cos(a), way[1], way[0] * np.cos(a) - way[2] * np.sin(a)])
