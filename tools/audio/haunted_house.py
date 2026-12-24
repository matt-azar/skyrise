#!/usr/bin/env python3
"""Makes the sounds every room of the Merrow House shares: gas, a lantern's
shutter and a spirit coming to rest. Run it once; name sounds to make only those again.
"""
import sys

from synth import *


def haunted_shutter():
    return mix(0.3, (0, decay(band(noise(0.09), 1800, 7000), 0.05), 0.5), (0.05, ring(1900, METAL, 0.2), 0.3), (0.09, ring(640, WOOD, 0.1), 0.5))


def haunted_gas_on():
    return mix(1.1, (0, ring(1500, METAL, 0.1), 0.25), (0.12, shape(band(noise(0.9), 900, 6000), 0.02, 0.6), 0.25), (0.3, decay(band(noise(0.35), 90, 600), 0.2, 0.02), 1.2))


def haunted_gas_off():
    return mix(0.6, (0, shape(band(noise(0.25), 700, 4000), 0.01, 0.2), 0.3), (0.18, ring(1300, METAL, 0.12), 0.3))


def haunted_rested():
    """A long breath out, and one bell a long way off."""
    breath = shape(band(noise(3.0), 300, 1400), 0.9, 1.9) * 0.35
    return room(mix(5.0, (0, breath, 1), (1.2, ring(392, BELL, 3.6), 0.5), (1.26, ring(588, BELL, 3.0), 0.2)), 0.8, 0.4)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_" in name and (not wanted or name in wanted):
            save(name, made(), 0.7)
            print("made", name)


if __name__ == "__main__":
    main()
