#!/usr/bin/env python3
"""Makes the sounds of Brutus' orchard and house in art/sounds.

  tools/audio/rome_brutus.py          Make whatever is missing
  tools/audio/rome_brutus.py NAME     Make these again
"""
import math
import sys

from synth import *


def rome_brutus_whizz():
    """An exhalation going over: air torn along, with a fizz of sparks behind it."""
    n = 2.2
    t = times(n)
    swell = np.exp(-((t - 0.8) / 0.42) ** 2)
    out = silence(n)
    x = noise(n)
    for low, high, start, end in ((900, 2200, 0.0, 0.8), (500, 1300, 0.5, 1.5), (250, 700, 1.0, 2.2)):
        out += band(x, low, high) * np.clip(1 - np.abs(t - (start + end) / 2) / (end - start) * 1.3, 0, 1)
    out *= swell
    out += sine(slide(1900, 620, n, 0.7), n) * swell * 0.05
    for _ in range(38):
        at = dice.uniform(0.7, 1.9)
        out = mix(n, (0, out, 1), (at, decay(band(noise(0.03), 3000, 9000), 0.012), 0.35 * (2 - at)))
    return shape(room(out, 0.9, 0.3, 5000), 0.05, 0.6)


def knock():
    x = ring(118, [(1, 1, 0.14), (1.9, 0.6, 0.08), (3.3, 0.35, 0.05)], 0.4) + decay(band(noise(0.4), 200, 2200), 0.03) * 0.7
    return x


def rome_brutus_knock():
    return room(mix(1.6, (0, knock(), 0.9), (0.34, knock(), 1.0), (0.66, knock(), 0.95)), 0.6, 0.25, 2500)


def rome_brutus_strike():
    """One stroke of a clock that Rome had no business having."""
    return mix(3.6, (0, band(noise(0.12), 700, 3000) * 0.3, 1), (0.13, decay(band(noise(0.05), 800, 6000), 0.02), 0.5), (0.13, ring(294, BELL, 3.4), 0.8))


def rome_brutus_whirr():
    """The works gathering themselves to strike."""
    out = silence(1.1)
    for i in range(26):
        out = mix(1.1, (0, out, 1), (0.02 + i * 0.04, ring(1300 + dice.uniform(-90, 90), WOOD, 0.05), 0.4))
    return out


def rome_brutus_pebble():
    """A pebble let fall in a bronze pan."""
    return mix(1.2, (0, ring(1450, METAL, 1.1), 0.7), (0.0, decay(band(noise(0.04), 2000, 8000), 0.015), 0.5), (0.13, ring(1480, METAL, 0.8), 0.3), (0.21, ring(1500, METAL, 0.6), 0.15))


def rome_brutus_sword():
    """A blade turned on stone."""
    x = band(noise(0.7), 1800, 6500) * (0.6 + 0.4 * np.sin(times(0.7) * 90))
    return shape(x * 0.5 + ring(2100, [(1, 1, 0.5), (1.51, 0.5, 0.4), (2.7, 0.3, 0.2)], 0.7) * 0.18, 0.08, 0.3)


def rome_brutus_drip():
    a = decay(sine(slide(700, 1500, 0.09, 0.6), 0.09), 0.06)
    return room(mix(0.5, (0, a, 1), (0.05, decay(band(noise(0.1), 1500, 5000), 0.03), 0.12)), 0.3, 0.2)


def rome_brutus_pluck():
    """Fruit coming off a twig, and the branch springing back through its leaves."""
    leaves = band(noise(0.8), 2500, 9000) * np.interp(times(0.8), [0, 0.03, 0.1, 0.16, 0.3, 0.8], [0, 1, 0.3, 0.6, 0.2, 0]) * (0.5 + 0.5 * dice.random(int(0.8 * RATE)))
    return leaves + mix(0.8, (0, decay(band(noise(0.05), 600, 3000), 0.02), 1.4))


def loop_rome_brutus_bees():
    n = 7
    t = times(n)
    out = silence(n)
    for i in range(14):
        pitch = dice.uniform(170, 260) * (1 + 0.02 * np.sin(t * dice.uniform(1, 4) + i))
        out += np.sign(sine(pitch, n)) * (0.5 + 0.5 * np.sin(t * dice.uniform(0.6, 2.2) + i * 2)) ** 2 * 0.1
    return seamless(band(out, 140, 1400) + band(noise(n), 100, 500) * 0.03, 1.0)


def loop_rome_brutus_night():
    """The orchard before day: leaves, and three crickets out of step."""
    n = 16
    t = times(n)
    air = band(noise(n), 300, 2600) * (0.35 + 0.3 * np.interp(t, np.linspace(0, n, 12), dice.random(12))) * 0.16
    out = air
    for pitch, beat, loud, phase in ((4200, 1.7, 0.05, 0), (4650, 2.1, 0.035, 0.6), (3900, 1.3, 0.03, 1.1)):
        chirp = np.clip(np.sin(math.tau * (t * beat + phase)) - 0.55, 0, 1) * 2 * (0.5 + 0.5 * np.sign(np.sin(math.tau * 26 * t)))
        chirp = np.convolve(chirp, np.ones(200) / 200, "same") * (np.sin(t * math.tau / n * 2 + phase * 4) > -0.5)
        out = out + sine(pitch, n) * chirp * loud
    return seamless(out, 1.5)


def voices_far(n, count, low, high):
    """A crowd too far off to have words in it."""
    out = silence(n)
    for _ in range(count):
        long = dice.uniform(0.18, 0.6)
        pitch = dice.uniform(105, 230) * np.interp(np.linspace(0, 1, int(long * RATE)), [0, 0.4, 1], [1, dice.uniform(1.05, 1.35), 0.85])
        tone = np.sign(sine(pitch, long))
        a, b = dice.uniform(400, 800), dice.uniform(1000, 1900)
        tone = band(tone, a * 0.8, a * 1.2) + band(tone, b * 0.9, b * 1.1) * 0.5
        out = mix(n, (0, out, 1), (dice.uniform(0, n - long), shape(tone, 0.05, 0.1), dice.uniform(0.15, 0.6)))
    return band(out, low, high)


def loop_rome_brutus_rumour():
    """A bustling rumour, like a fray, coming and going on the wind."""
    n = 13
    t = times(n)
    gust = 0.3 + 0.7 * np.interp(t, np.linspace(0, n, 9), [0.4, 0.9, 0.5, 1.0, 0.7, 0.25, 0.8, 1.0, 0.4])
    wind = band(noise(n), 120, 700) * gust * 0.3
    out = room(voices_far(n, 210, 250, 1500), 1.6, 0.6, 1500, tail=False) * gust * 0.9
    for _ in range(9):
        out = mix(n, (0, out, 1), (dice.uniform(0, n - 0.5), decay(band(noise(0.4), 80, 600), 0.12), 0.7))
    return seamless(out + wind, 1.2)


def loop_rome_brutus_cart():
    n = 9
    out = band(noise(n), 60, 420) * (0.5 + 0.3 * np.sin(times(n) * 7)) * 0.4
    for i in range(18):
        out = mix(n, (0, out, 1), (i * 0.5 + dice.uniform(0, 0.03), ring(260 + 30 * (i % 2), WOOD, 0.2), 0.8), (i * 0.5 + 0.22, decay(band(noise(0.1), 300, 1800), 0.04), 0.5))
        if i % 4 == 1:
            out = mix(n, (0, out, 1), (i * 0.5, shape(sine(slide(620, 760, 0.35) * (1 + 0.02 * np.sin(times(0.35) * 160)), 0.35), 0.1, 0.1), 0.16))
    return seamless(out, 0.5)


def loop_rome_brutus_doves():
    n = 10
    out = band(noise(n), 400, 1500) * 0.012
    for start in (0.4, 3.3, 4.1, 7.0):
        for at, long, a, b in ((0, 0.3, 430, 460), (0.36, 0.7, 520, 440), (1.12, 0.34, 430, 415)):
            x = sine(slide(a, b, long) * (1 + 0.012 * np.sin(times(long) * 130)), long) * (0.6 + 0.4 * np.sin(times(long) * 150))
            out = mix(n, (0, out, 1), (start + at, shape(x, 0.06, 0.12), 0.5))
    return seamless(room(out, 0.5, 0.2, 2000, tail=False), 0.4)


def loop_rome_brutus_smith():
    n = 8
    out = band(noise(n), 100, 400) * 0.03
    for i in range(12):
        loud = 1 if i % 3 == 0 else 0.45
        out = mix(n, (0, out, 1), (0.1 + i * 0.63 + (0.1 if i % 3 == 2 else 0), ring(1120, METAL, 0.9, 0.01), 0.5 * loud))
    return seamless(room(out, 0.7, 0.3, 3500, tail=False), 0.3)


def loop_rome_brutus_broom():
    """Somebody sweeping a step."""
    n = 7.2
    out = silence(n)
    for i in range(8):
        x = band(noise(0.55), 1400, 6000) * np.interp(times(0.55), [0, 0.15, 0.35, 0.55], [0, 1, 0.6, 0])
        out = mix(n, (0, out, 1), (0.05 + i * 0.88, x, 0.7 if i % 2 else 0.5))
    return seamless(out, 0.2)



MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_brutus", "loop_rome_brutus"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
