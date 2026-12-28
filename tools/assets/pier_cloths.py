#!/usr/bin/env python3
"""Shapes the short cloths of the pier's two little tea tables, hanging in folds with two red bands.

  tools/assets/pier_cloths.py      Makes art/models/pier_cloth_36 and pier_cloth_30
"""
from food_models import *
from table_cloths import folds

TABLES = {36: (0.36, 0.74, 1.0), 30: (0.3, 0.56, 0.78)} # Radius, height and size of the table.


def cloth(r, h, small):
    count = round(r * 30)
    columns = count * 8
    drop = 0.24 * small
    downs = (0.0, 0.006, 0.02, 0.06, 0.12, 0.18, 0.21, 0.24)

    def side(down, a, lift=0.0):
        d = down * small
        out = 0.008 + 0.028 * min(1, d / (drop * 0.7)) + 0.045 * folds(a, count, r) * min(1, d / drop) ** 0.7 - 0.008 * max(0, 1 - d / 0.012)
        dip = 0.03 * folds(a, count, r) * small * (down / 0.24) ** 2
        return ((r + out + lift) * math.sin(a), h - d - dip, (r + out + lift) * math.cos(a))

    def under(j, i):
        return side(downs[round(j * (len(downs) - 1))], -math.tau * i)
    tint(skin(len(downs) - 1, columns, under), "#c9bda0", 0.98)
    for top, bottom in ((0.196, 0.214), (0.174, 0.181)):
        tint(skin(1, columns, lambda j, i: side(top + (bottom - top) * j, -math.tau * i, 0.0015)), "#9c5a4c", 0.98)

    def flat(j, i):
        a = math.tau * i
        d = (r + 0.004) * (1 - j)
        return (d * math.sin(a), h, d * math.cos(a))
    tint(skin(1, columns, flat), "#c9bda0", 0.98)


if __name__ == "__main__":
    for size, (r, h, small) in TABLES.items():
        start(size)
        cloth(r, h, small)
        save(f"pier_cloth_{size}", f"A little tea table's cloth, {size * 2} cm across, hanging in folds", made_by="tools/assets/pier_cloths.py")
