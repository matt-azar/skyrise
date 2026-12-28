#!/usr/bin/env python3
"""Makes the sounds of B12, the dining room of the Inferno where it rains, into art/sounds: tools/audio/inferno_b12.py [TEXT]"""
import sys

from synth import *


def patter(seconds, rate, low, high, long):
    """Many drops on something: short grains of noise, no two alike."""
    out = silence(seconds + .1)
    for _ in range(int(seconds * rate)):
        n = max(int(dice.uniform(.4, 1.5) * long * RATE), 40)
        i = int(dice.uniform(0, seconds * RATE))
        grain = dice.uniform(-1, 1, n) * np.exp(-np.arange(n) / n * 5) * np.minimum(np.arange(n) / 12, 1) * dice.uniform(.05, 1) ** 2
        out[i:i + n] += grain[: len(out) - i]
    return band(out[: int(seconds * RATE)], low, high)


def plink(pitch, n=.12, rise=1.5):
    """A drop into water that stands."""
    return decay(sine(slide(pitch, pitch * rise, n, 1.7), n), n * .55, .003)


def loop_inferno_b12_rain():
    """Rain indoors: soft on cloth and wood, with a hall round it."""
    long = 16.0
    wash = band(noise(long), 700, 5200) * .10 * (1 + .25 * band(noise(long), high=.4) / .004 * .01)
    x = wash + patter(long, 420, 500, 3400, .010) * 1.6 + patter(long, 60, 180, 900, .022) * 2.0
    for _ in range(26):
        x += mix(long, (dice.uniform(0, long - .3), plink(dice.uniform(520, 1500)), dice.uniform(.03, .12)))
    return seamless(room(x, 1.6, .35, 3200, tail=False), 2)


def loop_inferno_b12_edge():
    """Water that leaves an edge in threads and falls a long way."""
    long = 11.0
    x = band(noise(long), 350, 2600) * .3 * (.8 + .3 * sine(.31, long)) + patter(long, 700, 900, 5200, .006) * 1.3
    return seamless(x, 1.5)


def loop_inferno_b12_drips():
    """Drops on silver, glass and china, one after another."""
    long = 13.0
    x = silence(long)
    for pitch, partials, every, loud in ((1180, METAL, 1.31, .22), (2060, GLASS, 1.87, .16), (1510, METAL, 2.3, .15), (690, GLASS, .93, .14), (2750, GLASS, 2.9, .1)):
        at = dice.uniform(0, every)
        while at < long - .5:
            hit = ring(pitch * dice.uniform(.995, 1.005), partials, .4) * .5 + mix(.4, (0, decay(band(noise(.03), 1500, 7000), .012), .8), (.015, plink(pitch * .6, .08), .5))
            x += mix(long, (at, hit, loud * dice.uniform(.4, 1)))
            at += every * dice.uniform(.93, 1.07)
    return seamless(room(x, .8, .25, 5000, tail=False), .6)


def inferno_b12_door():
    """A swing door that gives a little, and its spring."""
    out = mix(1.5, (0, decay(band(noise(.3), 50, 380), .12), 1), (.02, ring(92, WOOD, .3), .8))
    for i in range(5):
        out += mix(1.5, (.24 + i * .23, decay(band(noise(.12), 70, 420), .06), .5 * .55 ** i), (.12 + i * .23, shape(sine(slide(310, 270, .16), .16) * band(noise(.16), high=60) * 5, .03, .08), .10 * .6 ** i))
    return room(out, .7, .25, 2200)


def inferno_b12_bell():
    """A counter bell with a drop of water in it."""
    return ring(2140, [(1, 1, 1.1), (1.006, .6, 1.0), (2.41, .5, .5), (3.9, .22, .22), (5.6, .12, .1)], 1.6) + mix(1.6, (0, decay(band(noise(.03), 2500, 9000), .01), .4))


if __name__ == "__main__":
    for make, peak in ((loop_inferno_b12_rain, .5), (loop_inferno_b12_edge, .4), (loop_inferno_b12_drips, .5), (inferno_b12_door, .6), (inferno_b12_bell, .5)):
        if len(sys.argv) < 2 or sys.argv[1] in make.__name__:
            save(make.__name__, make(), peak)
