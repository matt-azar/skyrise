#!/usr/bin/env python3
"""B11, the whirlwind: a shaft with a ledge that winds down round it. See docs/divine_comedy.md."""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

KEYS = [Key((0, 46, 0), 80, 0.16), Key((0, -14, 0), 40, 0.3)]
TURNS, DROP, START = 1.35, 7.0, np.radians(200) # The ledge: how far round and down it goes, and where it starts.
PILLARS = [100, 165, 205, 270, 310, 375] # Degrees along the ledge. Between each two the wind blows. Also in b11_wind.gd.
INNER, OUTER = 13.5, 18.0


def ledge(angle):
    """How high the ledge is, by how far round it is."""
    return -DROP * np.clip(angle / (TURNS * 2 * np.pi), 0, 1)


def place(p):
    x, y, z = p.T
    r = np.hypot(x, z)
    # It narrows upward to a hole, through which the light falls.
    open_ = np.maximum(np.minimum(OUTER + 0.6 * np.sin(y * 0.35) - np.maximum(y - 9, 0) * 0.25 - r, 27 - y), 9.5 - r)
    d = rough(p, open_, 1.5, 6.0, 3, beds=1.7)
    turn = (np.arctan2(z, x) - START) % (2 * np.pi)
    for lap in range(2):
        a = turn + lap * 2 * np.pi
        top = ledge(a)
        on = a <= TURNS * 2 * np.pi
        edge = INNER + 0.5 * np.sin(a * 7) + 0.35 * np.sin(a * 17 + 1)
        thick = 1.6 + 1.2 * np.clip((r - INNER) / 4, 0, 1)
        slab = np.maximum(np.maximum(y - top, top - thick - y), edge - r)
        slab = np.where(on, slab, 9.0)
        solid = rough(p, slab, 0.45, 2.0, 11, 3)
        d = np.minimum(d, np.where(on & (np.abs(y - top) < 0.8) & (r < OUTER - 0.7) & (r > INNER + 0.8), np.maximum(slab, y - top), solid))
    # A broken rim along the drop, and the pillars that give shelter.
    for degrees in PILLARS:
        a = START + np.radians(degrees)
        top = ledge(np.radians(degrees))
        d = np.minimum(d, rough(p, column(p, np.cos(a) * 17.1, np.sin(a) * 17.1, 1.0 + 0.25 * np.sin(y * 1.3 + degrees), top - 1, top + 4.6), 0.35, 1.2, 21, 3))
    for lap in range(2):
        a = turn + lap * 2 * np.pi
        top = ledge(a)
        rim = np.maximum(np.abs(r - INNER - 0.75) - 0.28, y - top - 0.65 - 0.4 * noise(p, 1.4, 31, 2))
        rim = np.maximum(np.maximum(rim, top - 0.6 - y), np.where(a <= TURNS * 2 * np.pi, -1.0, 9.0))
        d = np.minimum(d, rough(p, rim, 0.2, 0.8, 41, 3))
    for degrees, back in ((5, 0), (476, 180)):
        a = START + np.radians(degrees)
        d = gate_rock(p, d, (np.cos(a) * 15.25, np.sin(a) * 15.25), -(200 + degrees) + back, ledge(np.radians(degrees)), seed=degrees)
    return d


if __name__ == "__main__":
    carve("b11", place, ((-22, -16, -22), (22, 31, 22)), cell=0.33, keys=KEYS, faces=60000)
