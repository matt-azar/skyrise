#!/usr/bin/env python3
"""Drapes the empty cloaks that lie on the couches in Caesar's dining room, with the loom in statues.py.

  tools/rome/caesar_cloak.py       Into art/models/rome_caesar_cloak/

A cloak leans on its left elbow, with nobody in it: there are shoulders and no head. Its folds are
in the points' colors, and game/props/rome/caesar_guest.gd dyes it.
"""
import statues
from statues import capsule

statues.FIGURES["caesar_cloak"] = (
    [capsule((-0.09, 0.13, -0.06), (0.09, 0.13, -0.06), 0.12), capsule((0, 0.18, -0.02), (0, 0.44, 0.24), 0.13, 0.13), capsule((-0.15, 0.52, 0.3), (0.16, 0.54, 0.28), 0.075),
     capsule((-0.18, 0.5, 0.3), (-0.25, 0.1, 0.4), 0.055, 0.05), capsule((-0.25, 0.08, 0.4), (-0.02, 0.07, 0.5), 0.045, 0.035), capsule((0.18, 0.5, 0.28), (0.27, 0.26, 0.2), 0.055, 0.045), capsule((0.27, 0.26, 0.2), (0.14, 0.14, 0.38), 0.045, 0.035),
     capsule((-0.07, 0.11, -0.06), (-0.03, 0.09, -0.4), 0.09, 0.07), capsule((0.09, 0.13, -0.06), (0.1, 0.27, -0.34), 0.09, 0.075), capsule((0.1, 0.27, -0.34), (0.06, 0.06, -0.6), 0.07, 0.05)],
    ("sheet", 1.2, 1.55), (0, -0.06), (0.9, 0.9, 0.9), 2800)

if __name__ == "__main__":
    print(*statues.drape("caesar_cloak"))
