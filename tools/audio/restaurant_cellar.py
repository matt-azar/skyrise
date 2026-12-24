#!/usr/bin/env python3
"""Makes the sounds of the restaurant's cellar and office.

  tools/audio/restaurant_cellar.py          Make whatever is missing
  tools/audio/restaurant_cellar.py NAME     Make these again
"""
import sys

from synth import *


def restaurant_cellar_saber():
    """The blade runs up the neck, the glass parts and the wine lets go."""
    run = shape(band(noise(0.16), 2500, 10000), 0.03, 0.02) * np.linspace(0.3, 1, int(0.16 * RATE))
    snap = ring(3100, GLASS, 0.5) + decay(band(noise(0.5), 1500, 12000), 0.02) * 1.5
    pop = decay(sine(slide(420, 150, 0.14, 0.5), 0.14), 0.09) * 1.6
    rush = decay(band(noise(2.2), 1800, 11000), 1.7, 0.04)
    return room(mix(2.6, (0, run, 0.5), (0.15, snap, 0.8), (0.155, pop, 1.2), (0.17, rush, 0.45)), 1.0, 0.3)


def restaurant_cellar_ting():
    return room(mix(1.2, (0, ring(2350, GLASS, 1.1), 0.9), (0.0, ring(4100, METAL, 0.6), 0.4), (0, decay(band(noise(0.03), 2000, 9000), 0.01), 0.6)), 1.0, 0.3)


def restaurant_cellar_collar():
    """A ring of glass with a cork in it, bouncing on stone."""
    parts, at, gap, loud = [], 0.0, 0.3, 1.0
    while gap > 0.018:
        parts += [(at, ring(dice.uniform(2500, 3400), GLASS, 0.3), loud), (at, decay(band(noise(0.03), 900, 6000), 0.012), loud * 0.7)]
        at, gap, loud = at + gap, gap * 0.74, loud * 0.82
    return room(mix(at + 0.6, *parts), 1.1, 0.35)


def restaurant_cellar_riddle():
    """A wave of bottles turned an eighth in a wooden rack."""
    parts = []
    for i in range(40):
        at = 0.03 + i * 0.034 + dice.random() * 0.02
        parts += [(at, ring(dice.uniform(300, 520), WOOD, 0.12), 0.5), (at + 0.008, ring(dice.uniform(1500, 2300), GLASS, 0.12), 0.18), (at, decay(band(noise(0.05), 600, 3500), 0.03), 0.35)]
    return room(mix(1.8, *parts), 0.8, 0.25)


def restaurant_cellar_swirl():
    x = band(noise(1.3), 500, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * 2.4 * times(1.3)))
    return shape(x, 0.2, 0.5) + mix(1.3, (0.4, ring(1900, GLASS, 0.4), 0.05))


def restaurant_cellar_tambour():
    """A roll-top desk: slats running over an edge."""
    parts = [(0.02 + 0.8 * (i / 34) ** 0.85, ring(dice.uniform(260, 420), WOOD, 0.08) + decay(band(noise(0.08), 400, 3000), 0.02), dice.uniform(0.4, 0.8)) for i in range(34)]
    return room(mix(1.2, *parts, (0.84, ring(150, WOOD, 0.25), 1.5)), 0.4, 0.15)


def restaurant_cellar_knock_back():
    """Two knocks from inside a barrel."""
    knock = ring(105, WOOD, 0.4) * 1.5 + decay(band(noise(0.4), 80, 700), 0.05)
    return room(band(mix(1.3, (0, knock, 1), (0.42, knock, 0.8)), high=900), 1.2, 0.5, 1200)


def loop_restaurant_cellar_foam():
    x = band(noise(4), 2500, 12000) * 0.5
    x += band((dice.random(4 * RATE) > 0.996) * 1.0, 1500, 9000) * 1.6
    return seamless(x, 0.6)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("restaurant_cellar_", "loop_restaurant_cellar_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make())
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
