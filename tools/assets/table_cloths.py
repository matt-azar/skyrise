#!/usr/bin/env python3
"""Shapes the cloths of the restaurant's round tables: one to the floor and a square one over it.

  tools/assets/table_cloths.py      Makes art/models/table_cloth_90 and table_cloth_120

The top is at 0.76, and nothing reaches further out than half the table's width and 3 cm.
"""
from food_models import *

TOP = 0.76


def folds(a, count, seed):
    """How far a fold stands out at the angle `a`, from 0 to 1. No two are quite alike."""
    bent = a + 0.09 * math.sin(3 * a + seed) + 0.05 * math.sin(7 * a + 2 * seed)
    return (0.5 + 0.5 * math.cos(count * bent)) ** 1.4 * (0.72 + 0.28 * math.sin(5 * a + seed * 3))


def cloths(width):
    r = width / 2 - 0.03
    count = round(width * 15)
    columns = count * 7
    rows = (0.0, 0.012, 0.05, 0.14, 0.3, 0.5, 0.68, 0.735)

    def under(j, i): # From the edge of the top to the floor.
        a, down = -math.tau * i, rows[round(j * (len(rows) - 1))]
        out = 0.052 * folds(a, count, width) * min(1, down / 0.45) ** 0.8 - 0.012 * min(1, down / 0.1)
        return ((r + out) * math.sin(a), TOP - 0.006 - down, (r + out) * math.cos(a))
    tint(skin(len(rows) - 1, columns, under), "#e9e2d2", 0.95)

    half = width * 0.565 # The square cloth hangs lowest at its four corners.
    steps = (0.0, 0.25, 0.5, 0.75, 0.94, 1.0)

    def over(j, i):
        a = -math.tau * i
        hang = half / max(abs(math.sin(a)), abs(math.cos(a)))
        long = min(hang, half * 1.36) - r
        q = steps[round(j * 5)]
        down = long * q
        corner = abs(math.sin(2 * a)) ** 3
        out = 0.011 + 0.02 * q * folds(a, count, width) + 0.03 * q * corner * (0.5 + 0.5 * math.cos(16 * a))
        curve = 0.011 * min(1, down / 0.012)
        return ((r + min(out, 0.004 + curve + out * q)) * math.sin(a), TOP - (0 if q == 0 else 0.004) - down, (r + min(out, 0.004 + curve + out * q)) * math.cos(a))
    tint(skin(5, columns, over), "#f6f1e6", 0.95)

    def top(j, i):
        a = math.tau * i
        return ((r + 0.004) * j * math.sin(a), TOP, (r + 0.004) * j * math.cos(a))
    flat = skin(1, columns, lambda j, i: top(1 - j, i))
    tint(flat, "#f6f1e6", 0.95)


if __name__ == "__main__":
    for size in (90, 120):
        start(size)
        cloths(size / 100)
        save(f"table_cloth_{size}", f"A round table's two linen cloths, {size / 100:.1f} m across", made_by="tools/assets/table_cloths.py")
