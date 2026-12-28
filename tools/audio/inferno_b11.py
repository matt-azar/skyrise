#!/usr/bin/env python3
"""Makes the sounds of B11, the hotel floor of the Inferno, into art/sounds: tools/audio/inferno_b11.py [TEXT]"""
import sys

from scipy.signal import lfilter

from synth import *


def soft(seconds, high):
    """A slow wander from 0 to 1."""
    x = band(noise(seconds + 4), high=high)[int(4 * RATE):]
    return np.clip(.5 + x / (np.std(x) + 1e-9) * .22, 0, 1)


def reed(x, pitch, width):
    """Air over an opening: noise through one resonance whose pitch follows `pitch`."""
    out, block, state = np.zeros_like(x), 256, np.zeros(2)
    for i in range(0, len(x), block):
        w = 2 * np.pi * pitch[i] / RATE
        r = np.exp(-np.pi * width / RATE)
        out[i:i + block], state = lfilter([1 - r], [1, -2 * r * np.cos(w), r * r], x[i:i + block], zi=state)
    return out


def loop_inferno_b11_wind():
    """A steady wind in a tall hall, that moans a little and carries cloth with it."""
    long = 18.0
    gust = soft(long, .22)
    body = band(noise(long), 60, 420) * (.5 + .7 * gust)
    air = band(noise(long), 500, 2600) * (.05 + .16 * gust ** 2)
    moan = reed(noise(long), 174 + 46 * gust, 7) * (.25 + gust) * 9 + reed(noise(long), 262 + 70 * soft(long, .3), 9) * gust * 5
    cloth = band(noise(long), 300, 1900) * np.clip(np.sin(2 * np.pi * np.cumsum(1.1 + .8 * gust) / RATE), 0, 1) ** 5 * .28 * gust
    return seamless(band(body + air + moan + cloth, 45), 2.5)


def loop_inferno_b11_cloth():
    """One long curtain in the wind: soft, heavy strokes and a rustle after each."""
    long = 9.0
    out = band(noise(long), 250, 1500) * .05
    at = .3
    while at < long - 1:
        n = dice.uniform(.35, .7)
        stroke = band(noise(n), 90, 900) * np.sin(np.pi * np.linspace(0, 1, int(n * RATE))) ** 2
        rustle = band(noise(n), 900, 4200) * np.linspace(1, 0, int(n * RATE)) ** 2 * .22
        out += mix(long, (at, stroke, dice.uniform(.4, 1)), (at + n * .4, shape(rustle, .05, .1), dice.uniform(.4, 1)))
        at += dice.uniform(.45, 1.1)
    return seamless(out, .8)


def knock(loud=1.0, dull=0.0):
    x = ring(118, [(1, 1, .14), (1.9, .7, .09), (3.7, .45, .05), (6.4, .3 * (1 - dull), .02)], .35, .04) + decay(band(noise(.35), 200, 2600 - 1900 * dull), .02) * .5
    return x * loud


def inferno_b11_knock():
    return room(mix(1.0, (.0, knock(.8), 1), (.27, knock(.9), 1), (.55, knock(1), 1)), .7, .3, 2600)


def inferno_b11_answer():
    """The same three knocks, from the other side."""
    x = mix(1.7, (.0, knock(.8, 1), 1), (.42, knock(.8, 1), 1), (.86, knock(1, 1), 1))
    return room(band(x, high=520), .5, .35, 700)


if __name__ == "__main__":
    for make, peak in ((loop_inferno_b11_wind, .5), (loop_inferno_b11_cloth, .5), (inferno_b11_knock, .6), (inferno_b11_answer, .5)):
        if len(sys.argv) < 2 or sys.argv[1] in make.__name__:
            save(make.__name__, make(), peak)
