#!/usr/bin/env python3
"""Purgatorio, 80 to 86: seven terraces in the open air.

  tools/floors/purgatorio.py && scripts/generate
"""
from finale_kit import *

PLAIN = "#a59a88 r0.95", "#b8ad9a r0.95", "#7f93ab r1.0", "#ffe3c4"

LEVELS = {}

if __name__ == "__main__":
    for number in range(80, 87):
        if number in LEVELS:
            LEVELS[number]()
        else:
            plain(number, *PLAIN)
