#!/usr/bin/env python3
"""The Inferno, B10 to B18: nine levels under the basement.

  tools/floors/inferno.py && scripts/generate
"""
from finale_kit import *

PLAIN = "#3c3a39 r0.95", "#4a4745 r0.95", "#1c1b1b r1.0", "#ff9a5c"

LEVELS = {}

if __name__ == "__main__":
    for number in range(-10, -19, -1):
        if number in LEVELS:
            LEVELS[number]()
        else:
            plain(number, *PLAIN)
