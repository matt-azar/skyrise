#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's upstairs corridor.

  tools/audio/haunted_corridor.py            Make them all
  tools/audio/haunted_corridor.py NAME...    Only these
"""
import math
import sys

import numpy as np

from synth import *


def haunted_corridor_bell():
    """A sprung bell on its coil, shaken and left to settle."""
    knocks = [(t, ring(p, BELL, 1.4), a) for t, p, a in ((0, 1180, 1), (.11, 1205, .7), (.2, 1172, .8), (.31, 1198, .5), (.42, 1180, .45), (.56, 1190, .28), (.72, 1183, .16), (.9, 1187, .09))]
    return room(mix(3.4, *knocks, (0, decay(band(noise(.2), 500, 3000), .05), .3)), 1.4, .35)


def haunted_corridor_backward():
    """Thirty clocks run back: ratchets that speed up and slow down under a reversed chime."""
    n = 7.0
    ticks, t = [], .1
    while t < n - .3:
        gap = .012 + .11 * abs(t / n * 2 - 1) ** 2.2
        ticks.append((t, decay(band(noise(.03), 1400 + 900 * dice.random(), 7000), .008), .25 + .3 * dice.random()))
        t += gap * dice.uniform(.8, 1.2)
    chime = (ring(294, BELL, 4.5) + ring(440, BELL, 4.5) * .6 + ring(523, BELL, 4.5) * .4)[::-1]
    return room(mix(n, *ticks, (.8, chime, .5), (0, shape(band(noise(n), 120, 900), 3, 3), .12)), 1.6, .4)


def haunted_corridor_turn():
    """A whole room going over: beams, a low groan and small things sliding."""
    n = 5.5
    groan = sine(slide(52, 74, n), n) * np.interp(times(n), [0, 1.2, 3.2, n], [0, .9, 1, 0])
    creaks = [(dice.uniform(.8, 4.4), decay(sine(slide(dice.uniform(260, 420), dice.uniform(120, 240), .5), .5) * (1 + band(noise(.5), 20, 90) * 6), .18, .05), dice.uniform(.15, .4)) for _ in range(9)]
    slides = [(dice.uniform(1.6, 4.2), ring(dice.uniform(1800, 3600), WOOD, .1), dice.uniform(.05, .2)) for _ in range(16)]
    return room(mix(n, (0, groan, .55), (0, shape(band(noise(n), 60, 420), 1.4, 1.6), .5), *creaks, *slides, (4.6, decay(band(noise(.6), 40, 200), .25), 1.2)), 1.0, .3)


def loop_haunted_corridor_hush():
    """The air of a corridor with no end: gas, a far low note, and almost a word now and then."""
    n = 14.0
    t = times(n)
    low = (sine(49, n) * .5 + sine(73.4, n) * .22 * (1 + .5 * np.sin(math.tau * t / 7)) + sine(98.6, n) * .1)
    gas = band(noise(n), 2200, 7000) * .035
    breath = band(noise(n), 260, 900) * (.5 + .5 * np.sin(math.tau * t / 4.6)) ** 3 * .22
    words = [(dice.uniform(1, n - 2), shape(band(noise(dice.uniform(.12, .3)), dice.choice([500, 900, 1500]), dice.choice([2400, 3200])), .04, .1), .12) for _ in range(16)]
    return seamless(room(low * .5 + gas + breath + mix(n, *words), 1.8, .4, tail=False)[: len(t)], 2.0)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_" in name and (not wanted or name in wanted):
            save(name, made(), 0.7)
            print("made", name)


if __name__ == "__main__":
    main()
