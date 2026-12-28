#!/usr/bin/env python3
"""Makes the sounds of B13, the casino under coins: the stream that falls, the quiet of the hall, and the great wheel.

  tools/audio/inferno_b13.py [NAME...]
"""
import sys

from synth import *


def coin(high, long, loud=1.0):
    """One gold coin that strikes others: it rings short and dull."""
    return ring(high, [(1, 1, long), (1.52, .7, long * .8), (2.31, .5, long * .55), (3.17, .25, long * .35)], long * 1.5, .02) * loud


def coins(seconds, count, low=2600, top=5200, long=(.02, .10)):
    """Many of them at once, evenly spread, wrapping round the end."""
    out = np.zeros(int(seconds * RATE))
    for _ in range(count):
        x = coin(dice.uniform(low, top), dice.uniform(*long), dice.uniform(.15, 1) ** 2)
        i = np.arange(len(x)) + dice.integers(0, len(out))
        out[i % len(out)] += x
    return out


def loop_inferno_b13_stream():
    long = 8.0
    x = coins(long, 900) * .5 + coins(long, 60, 1700, 2600, (.08, .22)) * .5
    hiss = seamless(band(noise(long + 1), 3200, 9000), 1.0)
    return x[:len(hiss)] + hiss * .10


def loop_inferno_b13_hall():
    """The room breathes. Now and then a drift settles far away."""
    long = 24.0
    t = times(long)
    air = seamless(band(noise(long + 2), 60, 240) * 1.4 + band(noise(long + 2), 240, 900) * .16, 2.0)
    air *= .8 + .2 * np.sin(2 * np.pi * t / long * 2)
    out = air * .5
    for start, count, seconds in ((3.1, 26, 1.6), (11.4, 9, .9), (17.6, 40, 2.4)):
        slip = silence(seconds + .6)
        for _ in range(count):
            slip += mix(seconds + .6, (seconds * dice.uniform(0, 1) ** 1.6, coin(dice.uniform(2200, 4400), dice.uniform(.03, .12)), dice.uniform(.1, .6)))
        slip = band(room(slip, 1.6, .7, 2600), None, 3200)[:int(4 * RATE)]
        out += mix(long, (start, slip, .22))[:len(out)]
    return out


def inferno_b13_pin():
    """A tongue of leather slips off a brass pin as thick as a wrist."""
    x = mix(1.2, (0, decay(band(noise(.05), 500, 2600), .02), .8), (.004, ring(142, [(1, 1, .16), (2.4, .5, .09), (4.1, .25, .05)], .4), .9), (.006, ring(880, [(1, .5, .35), (2.76, .25, .2)], .6), .22))
    return room(x, .9, .3, 2600)


LOUD = {"loop_inferno_b13_stream": .35, "loop_inferno_b13_hall": .4, "inferno_b13_pin": .6}
if __name__ == "__main__":
    for name in sys.argv[1:] or LOUD:
        save(name, globals()[name](), LOUD[name])
