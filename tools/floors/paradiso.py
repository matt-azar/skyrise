#!/usr/bin/env python3
"""Paradiso, 87 to 95: nine spheres, and the Empyrean behind the last.

  tools/floors/paradiso.py [LEVEL ...] && scripts/generate

Each level has a file beside this one, such as paradiso_87.py, with a `build()`.
A level without one is a bare room.
"""
from finale_kit import *

PLAIN = "#c9d0e0 r0.5", "#24386e r0.9", "#16244d r1.0", "#fff1cf"

if __name__ == "__main__":
    build_set("paradiso", range(87, 96, 1), PLAIN)
