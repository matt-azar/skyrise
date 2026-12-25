#!/usr/bin/env python3
"""Paradiso, 87 to 95: nine spheres, and the Empyrean behind the last.

  tools/floors/paradiso.py && scripts/generate
"""
from finale_kit import *

PLAIN = "#c9d0e0 r0.5", "#24386e r0.9", "#16244d r1.0", "#fff1cf"

LEVELS = {}

if __name__ == "__main__":
    for number in range(87, 96):
        if number in LEVELS:
            LEVELS[number]()
        else:
            plain(number, *PLAIN)
