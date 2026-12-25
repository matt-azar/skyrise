#!/usr/bin/env python3
"""Makes the sounds of Malebolge, B17: a far crowd, boiling pitch, flames, and lead that creaks and falls.

  tools/audio/finale_b17.py [NAME...]
"""
import sys

from synth import *


def swell(seconds, times_, depth=0.5):
    """Rises and falls that fit the length, so that it can repeat."""
    t = times(seconds)
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * times_ * t / seconds))


def moan(seconds, f):
    """A voice far off, without words."""
    t = times(seconds)
    bend = f * (1 + 0.05 * np.sin(np.pi * t / seconds) - 0.09 * (t / seconds) ** 2 + 0.006 * np.sin(2 * np.pi * 4.7 * t))
    phase = 2 * np.pi * np.cumsum(bend) / RATE
    x = sum(np.sin(phase * k) / k ** 1.1 for k in range(1, 12))
    x = band(x, 420, 760) * 1.4 + band(x, 950, 1300) * 0.6 + band(x, 80, 320) * 0.4
    return x * np.sin(np.pi * t / seconds) ** 1.5


def creak(seconds, start, end, rough_=1.0):
    """Metal bent slowly: it slips many times a second."""
    x, at = silence(seconds + 0.2), 0.0
    while at < seconds:
        share = at / seconds
        f = start + (end - start) * share
        n = 0.03
        click = decay(band(noise(n), 280, 2600), 0.012, 0.0005) + 0.7 * decay(sine(f * 6.1, n), 0.02, 0.0005) + 0.5 * decay(sine(f * 9.7, n), 0.012, 0.0005)
        i = int(at * RATE)
        x[i:i + len(click)] += click * np.sin(np.pi * share) ** 0.7 * dice.uniform(0.5, 1)
        at += 1 / f * dice.uniform(1 - 0.25 * rough_, 1 + 0.25 * rough_)
    return x


def loop_b17_pit():
    long = 24.0
    x = band(noise(long), 40, 170) * 1.8 * swell(long, 3) + band(noise(long), 250, 700) * 0.24 * swell(long, 5, 0.7)
    for _ in range(46):
        n = dice.uniform(1.4, 3.6)
        x += mix(long, (dice.uniform(0, long - n - 0.05), moan(n, dice.uniform(95, 330)), dice.uniform(0.02, 0.10)))
    for _ in range(7): # Whips, a long way off.
        x += mix(long, (dice.uniform(1, long - 1), decay(band(noise(0.3), 700, 4000), 0.05, 0.001), dice.uniform(0.05, 0.16)))
    return seamless(room(x, 4.5, 0.6, 2200, False), 2.0), 0.55


def loop_b17_pitch():
    long = 12.0
    x = band(noise(long), 30, 120) * 1.3 * swell(long, 4)
    for _ in range(64):
        n = dice.uniform(0.12, 0.4)
        low = dice.uniform(55, 130)
        x += mix(long, (dice.uniform(0, long - n - 0.05), decay(sine(slide(low, low * dice.uniform(1.6, 2.6), n), n), n * 0.8, 0.02), dice.uniform(0.15, 0.8)))
        if dice.random() < 0.5:
            x += mix(long, (dice.uniform(0, long - 0.2), decay(band(noise(0.12), 200, 1100), 0.04, 0.002), dice.uniform(0.1, 0.5)))
    return seamless(room(x, 1.6, 0.3, 1800, False), 1.0), 0.6


def loop_b17_fire():
    long = 11.0
    x = band(noise(long), 60, 300) * 1.2 * swell(long, 7, 0.6) + band(noise(long), 600, 2400) * 0.16 * swell(long, 9, 0.8)
    for _ in range(90):
        x += mix(long, (dice.uniform(0, long - 0.1), decay(band(noise(0.05), 1200, 6500), 0.012, 0.0005), dice.uniform(0.05, 0.4)))
    return seamless(room(x, 1.8, 0.3, 3500, False), 1.0), 0.5


def loop_b17_monks():
    """Lead on many shoulders, and hems that drag over stone."""
    long = 16.0
    x = band(noise(long), 180, 900) * 0.10 * swell(long, 11, 0.8)
    for _ in range(26):
        n = dice.uniform(0.5, 1.5)
        f = dice.uniform(22, 60)
        x += mix(long, (dice.uniform(0, long - n - 0.3), creak(n, f, f * dice.uniform(0.7, 1.5)), dice.uniform(0.08, 0.4)))
    for _ in range(40):
        n = dice.uniform(0.3, 0.7)
        x += mix(long, (dice.uniform(0, long - n - 0.05), shape(band(noise(n), 300, 1500), n * 0.4, n * 0.5), dice.uniform(0.04, 0.16)))
    for _ in range(6):
        n = dice.uniform(1.6, 2.8)
        x += mix(long, (dice.uniform(0, long - n - 0.05), moan(n, dice.uniform(80, 130)), dice.uniform(0.06, 0.13)))
    return seamless(room(x, 2.6, 0.4, 2600, False), 1.2), 0.55


def step(seed_low):
    long = 1.5
    thud = decay(sine(slide(82, 38, 0.3), 0.3), 0.16, 0.002) + decay(band(noise(0.3), 90, 700), 0.07, 0.002) * 0.9
    drag = shape(band(noise(0.55), 350, 1900), 0.12, 0.35)
    return room(mix(long, (0.0, creak(0.42, seed_low, seed_low * 1.7), 0.5), (0.30, thud, 1.2), (0.42, drag, 0.22), (0.5, creak(0.3, seed_low * 1.4, seed_low), 0.25)), 1.8, 0.3, 2600), 0.75


def b17_creak_a():
    return step(26)


def b17_creak_b():
    return step(34)


def b17_cloak_on():
    long = 2.6
    x = mix(long, (0.0, creak(1.1, 30, 74), 0.7), (0.9, decay(band(noise(0.6), 80, 900), 0.2, 0.004), 1.1), (0.92, decay(sine(slide(70, 34, 0.6), 0.6), 0.4, 0.003), 1.3), (1.2, creak(0.9, 58, 24), 0.5))
    return room(x, 2.4, 0.35, 2800), 0.85


def b17_crash():
    """Some hundred pounds of lead fall on stone."""
    long = 6.0
    x = mix(long, (0.0, decay(sine(slide(74, 26, 1.6), 1.6), 1.0, 0.002), 1.7), (0.0, decay(band(noise(0.5), 200, 3200), 0.10, 0.001), 1.5), (0.02, decay(band(noise(1.6), 60, 500), 0.5, 0.003), 1.4))
    for at, loud in ((0.0, 1.0), (0.13, 0.55), (0.31, 0.4), (0.44, 0.2)): # A dull ring, soon gone.
        x += mix(long, (at, ring(196, [(1, 0.5, 0.7), (1.62, 0.4, 0.5), (2.41, 0.35, 0.4), (3.87, 0.25, 0.25), (5.3, 0.15, 0.15)], 1.0), loud * 0.8))
    x += mix(long, (0.5, creak(1.6, 46, 12), 0.35), (0.45, shape(band(noise(1.3), 500, 2600), 0.1, 1.0), 0.12))
    return room(x, 5.0, 0.5, 2600), 0.97


def b17_horn():
    """An ox horn, blown too hard."""
    long = 4.4
    x = silence(long)
    for start, n, f in ((0.45, 0.7, 146.0), (1.2, 2.0, 219.0)):
        t = times(n)
        bend = f * (1 - 0.12 * np.exp(-t * 16) + 0.007 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t, 1))
        phase = 2 * np.pi * np.cumsum(bend) / RATE
        tone = sum(np.sin(phase * k + 0.3 * k) / k ** 0.75 for k in range(1, 15)) + 0.25 * band(noise(n), 300, 2600)
        x += mix(long, (start, shape(np.tanh(band(tone, 120, 2400) * 0.9), 0.05, 0.25), 0.8))
    return room(x, 4.0, 0.45, 2600), 0.85


def b17_scrape():
    n = 0.9
    x = shape(band(noise(n), 240, 1900) * (0.6 + 0.4 * np.sign(sine(31, n))), 0.1, 0.3)
    return room(x, 1.2, 0.25, 3000), 0.6


def b17_plunge():
    """Into something thick."""
    long = 2.4
    x = mix(long, (0.0, decay(sine(slide(130, 46, 0.35), 0.35), 0.25, 0.002), 1.4), (0.0, decay(band(noise(0.4), 120, 1100), 0.10, 0.002), 1.0), (0.32, decay(sine(slide(60, 170, 0.22), 0.22), 0.2, 0.03), 1.0), (0.75, decay(sine(slide(72, 160, 0.16), 0.16), 0.14, 0.02), 0.5))
    return room(x, 1.8, 0.35, 1900), 0.8


def b17_leaf():
    x = silence(1.1)
    for i in range(34):
        x += mix(1.1, (i * 0.012 + dice.uniform(0, 0.02), decay(band(noise(0.04), 2200, 8000), 0.012, 0.0005), dice.uniform(0.1, 0.8)))
    x += mix(1.1, (0.35, shape(band(noise(0.6), 2500, 9000), 0.1, 0.4), 0.06))
    return room(x, 0.8, 0.2, 7000), 0.45


def b17_flame_speaks():
    """The tip of a flame that moves like a tongue: a roar with the beat of speech in it."""
    long = 5.4
    t = times(long)
    beat = np.interp(t, np.linspace(0, long, 34), dice.uniform(0.1, 1.0, 34)) ** 1.5
    x = (band(noise(long), 90, 420) * 1.5 + band(noise(long), 420, 1100) * 0.5) * beat
    f = np.interp(t, np.linspace(0, long, 18), dice.uniform(84, 128, 18))
    x += band(sum(np.sin(2 * np.pi * np.cumsum(f) / RATE * k) / k for k in range(1, 9)), 90, 700) * beat * 0.35
    return room(shape(x, 0.3, 0.9), 2.4, 0.4, 1800), 0.7


if __name__ == "__main__":
    made = [name for name in list(globals()) if name.startswith(("b17_", "loop_b17_"))]
    for name in sys.argv[1:] or made:
        x, peak = globals()[name]()
        save(name, x, peak)
        print(name)
