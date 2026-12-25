#!/usr/bin/env python3
"""Inferno, B10 to B18: nine circles, each lower and colder than the one before.

  tools/floors/inferno.py [LEVEL ...] && scripts/generate

Each level has a file beside this one, such as inferno_b11.py, with a `build()`.
A level without one is a bare room.
"""
from finale_kit import *

PLAIN = "#3c3a39 r0.95", "#4a4745 r0.95", "#1c1b1b r1.0", "#ff9a5c"

if __name__ == "__main__":
    build_set("inferno", range(-10, -19, -1), PLAIN)
