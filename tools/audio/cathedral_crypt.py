#!/usr/bin/env python3
"""Makes the crypt's sounds: candles, oil, water, the font's chain, stone and small metal things.

  python3 tools/audio/cathedral_crypt.py [NAME...]
"""
import sys

from synth import *

SOUNDS = {}


def sound(make):
    SOUNDS[make.__name__] = make
    return make


def out(name, x, peak=0.6, wet=0.22, seconds=1.4):
    save("cathedral_crypt_" + name, room(x, seconds, wet, 3200) if wet else x, peak)


def babble(seconds, count, low, high, long=(0.02, 0.07)):
    x = silence(seconds)
    for _ in range(count):
        n = dice.uniform(*long)
        f = dice.uniform(low, high)
        x = mix(seconds, (0, x, 1), (dice.uniform(0, seconds - n), decay(sine(slide(f, f * dice.uniform(1.2, 1.8), n), n), n * 0.8, 0.004), dice.uniform(0.1, 1) ** 2))
    return x


@sound
def pour():
    x = babble(1.7, 90, 380, 1300, (0.03, 0.08)) * np.linspace(1, 0.5, int(1.7 * RATE)) + shape(band(noise(1.7), 700, 3000), 0.1, 0.5) * 0.06
    out("pour", x, 0.45, 0.25, 1.2)


@sound
def match():
    x = mix(1.0, (0, shape(band(noise(0.2), 2000, 7000), 0.02, 0.1) * (0.5 + 0.5 * np.sign(np.sin(np.linspace(0, 260, int(0.2 * RATE))))), 0.5), (0.16, decay(band(noise(0.7), 300, 2600), 0.5, 0.05), 0.8))
    out("light", x, 0.35, 0.12, 0.8)


@sound
def oil():
    x = babble(1.5, 34, 170, 420, (0.06, 0.13)) + shape(band(noise(1.5), 150, 500), 0.2, 0.5) * 0.1
    out("oil", x, 0.4, 0.12, 0.8)


def grind(seconds, low=90, high=900):
    x = band(noise(seconds), low, high)
    grains = np.interp(times(seconds), np.linspace(0, seconds, int(seconds * 70)), dice.uniform(0.1, 1, int(seconds * 70)) ** 2)
    return shape(x * grains, 0.03, 0.12)


STONE = [(1, 1, 0.09), (1.7, 0.6, 0.06), (2.9, 0.35, 0.04), (4.4, 0.2, 0.025)]


@sound
def stone(): # Set down in its place
    out("stone", mix(0.9, (0, grind(0.35), 0.8), (0.32, ring(118, STONE, 0.35), 1), (0.32, decay(band(noise(0.2), 80, 1400), 0.1), 0.8)), 0.65, 0.3, 1.6)


@sound
def lift():
    out("lift", mix(0.5, (0, grind(0.32, 150, 1500), 0.7), (0.0, ring(190, STONE, 0.2), 0.3)), 0.4, 0.25, 1.2)


@sound
def rock(): # A stone that does not fit
    out("rock", mix(1.0, *[(at, ring(p, STONE, 0.3), v) for at, p, v in ((0.0, 150, 1), (0.21, 128, 0.7), (0.38, 150, 0.45), (0.5, 128, 0.25), (0.59, 150, 0.12))]), 0.5, 0.25, 1.2)


@sound
def crate():
    creaks = [(at, decay(sine(slide(p, p * 0.8, 0.12) + 20 * np.sin(np.linspace(0, 70, int(0.12 * RATE))), 0.12), 0.1, 0.02), 0.5) for at, p in ((0.02, 420), (0.17, 360), (0.3, 480))]
    out("crate", mix(0.9, *creaks, (0.46, ring(170, WOOD, 0.25), 1), (0.46, decay(band(noise(0.2), 150, 1500), 0.08), 0.5)), 0.5, 0.2, 1.0)


@sound
def snuff(): # A candle pinched out
    x = band(noise(0.4), 1200, 6000) * np.interp(times(0.4), np.linspace(0, 0.4, 24), dice.uniform(0, 1, 24) ** 3)
    out("out", shape(x, 0.02, 0.2), 0.22, 0.2, 1.0)


@sound
def silver():
    out("silver", ring(1180, [(1, 1, 0.9), (2.76, 0.5, 0.5), (5.4, 0.2, 0.2)], 1.2), 0.3, 0.3, 1.6)


@sound
def chain(): # An iron chain runs over a wheel, and oak comes to rest
    links = [(0.05 + 0.115 * i + dice.uniform(-0.02, 0.02), ring(dice.uniform(900, 1500), METAL, 0.12), dice.uniform(0.15, 0.4)) for i in range(18)]
    out("chain", mix(2.6, *links, (0, grind(2.2, 120, 900), 0.15), (2.2, ring(150, WOOD, 0.3), 0.7)), 0.4, 0.3, 1.6)


if __name__ == "__main__":
    for name, make in SOUNDS.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            make()
            print(name)
