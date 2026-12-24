#!/usr/bin/env python3
"""Makes the sounds of the restaurant's private salon and winter garden.

  tools/audio/restaurant_salon.py                          Make whatever is missing
  tools/audio/restaurant_salon.py restaurant_salon_draw    Make these again
"""
import sys

from synth import *


def loop_restaurant_salon_glass():
    """A wet finger on the rim of a glass, at A4 (440 Hz) so that others can be tuned from it."""
    n = 5.0
    t = times(n)
    swell = 1 + 0.13 * np.sin(2 * np.pi * 3 * t) + 0.06 * np.sin(2 * np.pi * 5 * t + 1)
    x = np.sin(2 * np.pi * 440 * t) * swell + 0.35 * np.sin(2 * np.pi * 440.4 * t) + 0.09 * np.sin(2 * np.pi * 880 * t) * (1 + 0.4 * np.sin(2 * np.pi * 2 * t))
    x += 0.05 * np.sin(2 * np.pi * 1021 * t + 0.4) + 0.02 * np.sin(2 * np.pi * 1870 * t)
    rub = band(noise(n + 1), 900, 4200) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * times(n + 1)))
    return x + seamless(rub, 1.0)[:len(x)] * 0.035


def loop_restaurant_salon_scratch():
    """A diamond on glass: a thin squeal that catches and slips."""
    n = 4.0
    wander = 3300 + 260 * band(noise(n), high=7) * 40 + 60 * np.sin(2 * np.pi * 31 * times(n))
    thin = sine(np.clip(wander, 2500, 4300), n) * (0.5 + 0.5 * np.clip(band(noise(n), high=25) * 30, -1, 1))
    grit = band(noise(n), 2400, 9500) * (0.6 + 0.7 * np.abs(band(noise(n), high=60) * 9))
    return seamless(thin * 0.4 + grit * 0.55, 0.5)


def loop_restaurant_salon_boil():
    """Water boiling in a small glass globe over a spirit lamp."""
    n = 6.0
    x = band(noise(n), 90, 500) * 0.35
    for _ in range(170):
        pitch = dice.uniform(320, 980)
        x += mix(n, (dice.uniform(0, n - 0.12), decay(sine(slide(pitch, pitch * 1.7, 0.07), 0.07), 0.05, 0.006), dice.uniform(0.1, 0.55)))
    return seamless(x, 0.6)


def restaurant_salon_draw():
    """Coffee drawn back through its cloth as the globe below cools: a long gurgle that ends in a sigh of foam."""
    n = 4.4
    t = times(n)
    x = band(noise(n), 250, 1700) * (0.25 + 0.75 * np.linspace(0.2, 1, len(t))) * (0.6 + 0.4 * np.sin(2 * np.pi * (6 + 2.2 * t) * t)) * 0.7
    for i in range(80):
        at = 4.0 * (i / 80) ** 0.75
        pitch = 260 + 420 * i / 80 + dice.uniform(-60, 60)
        x += mix(n, (at, decay(sine(slide(pitch, pitch * 1.5, 0.08), 0.08), 0.06, 0.006), dice.uniform(0.2, 0.6)))
    foam = decay(band(noise(1.6), 2500, 9000), 1.3, 0.05)
    return room(mix(6.0, (0, shape(x, 0.3, 0.2), 1.0), (4.1, foam, 0.5)), 0.4, 0.12)


def restaurant_salon_nightingale():
    """A mechanical bird with a bellows and a sliding whistle. It has one song, of seven phrases."""
    parts, at = [], 0.3

    def note(start, end, seconds, loud, trill=0.0, rate=24.0):
        t = times(seconds)
        pitch = np.linspace(start, end, len(t)) * (1 + trill * np.sin(2 * np.pi * rate * t))
        breath = band(noise(seconds), 1800, 7000)[:len(t)] * 0.1
        return shape(sine(pitch, seconds) + 0.12 * sine(pitch * 2, seconds) + breath, 0.012, min(0.03, seconds / 3)) * loud

    for phrase in (
            [(1900, 1900, .32, .5, 0, 0, .1)] * 4 + [(2900, 2500, .1, .8, 0, 0, .03)] * 7,
            [(2400, 3300, .16, .8, 0, 0, .07)] * 4 + [(3500, 3400, .8, .8, .05, 21, .4)],
            [(3800, 2300, .07, .8, 0, 0, .025)] * 12 + [(2100, 2100, .5, .6, 0, 0, .4)],
            [(1700, 1750, .42, .35, 0, 0, .12), (1700, 1750, .42, .5, 0, 0, .12), (1700, 1750, .42, .7, 0, 0, .12), (1700, 1800, .42, .9, 0, 0, .06)] + [(3100, 3600, .06, .9, 0, 0, .03)] * 10,
            [(2600, 2600, .9, .7, .09, 14, .3), (3000, 2000, .3, .8, 0, 0, .4)],
            [(3300, 2700, .09, .8, 0, 0, .05)] * 6 + [(2200, 3700, .5, .9, 0, 0, .3)],
            [(1900, 1900, .32, .5, 0, 0, .14)] * 3 + [(1880, 1300, .8, .4, .02, 9, .1)]): # The spring gives out.
        for start, end, seconds, loud, trill, rate, gap in phrase:
            parts.append((at, note(start, end, seconds, loud, trill, rate), 1.0))
            at += seconds + gap
        at += 0.35
    total = at + 0.4
    works = [(i * 0.121, ring(2700 if i % 2 else 2350, METAL, 0.05), 0.05) for i in range(int(total / 0.121) - 1)]
    return room(mix(total, *parts, *works), 0.9, 0.3, 6000)


def restaurant_salon_mist():
    puff = shape(band(noise(0.42), 1800, 11000), 0.02, 0.25)
    bulb = decay(band(noise(0.2), 150, 900), 0.08)
    return mix(0.75, (0, bulb, 0.7), (0.05, puff, 0.7), (0.45, decay(band(noise(0.25), 300, 1500), 0.2, 0.05), 0.3))


def restaurant_salon_fan():
    """An ivory fan flicked open and beaten twice."""
    sticks = [(0.012 * i, ring(dice.uniform(1900, 2600), WOOD, 0.05), 0.5) for i in range(16)]
    air = [(0.3 + 0.28 * i, shape(band(noise(0.24), 150, 1300), 0.09, 0.13), 0.55) for i in range(3)]
    return mix(1.3, *sticks, *air)


def restaurant_salon_cat():
    """Heavy lacquered wood set down on a floor."""
    return room(mix(0.5, (0, ring(150, WOOD, 0.3), 1.0), (0, ring(410, WOOD, 0.2), 0.5), (0.05, ring(170, WOOD, 0.2), 0.45), (0, decay(band(noise(0.05), 200, 2200), 0.02), 0.5)), 0.4, 0.2, 2500)


def restaurant_salon_slot():
    """A small brass shutter, slid by somebody else."""
    slip = shape(band(noise(0.32), 900, 5200), 0.04, 0.08) * np.linspace(0.3, 1, int(0.32 * RATE))
    return room(mix(0.8, (0, slip, 0.5), (0.31, ring(1450, METAL, 0.2), 0.6), (0.31, ring(260, WOOD, 0.1), 0.7)), 0.5, 0.25, 3000)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("restaurant_salon_", "loop_restaurant_salon_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make())
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
