#!/usr/bin/env python3
"""Purgatorio, 80 to 86: seven terraces in the open air.

  tools/floors/purgatorio.py [LEVEL ...] && scripts/generate

Each level has a file beside this one, such as purgatorio_80.py, with a `build()`.
A level without one is a bare room.
"""
from finale_kit import *

PLAIN = "#a59a88 r0.95", "#b8ad9a r0.95", "#7f93ab r1.0", "#ffe3c4"

if __name__ == "__main__":
    build_set("purgatorio", range(80, 87, 1), PLAIN)
