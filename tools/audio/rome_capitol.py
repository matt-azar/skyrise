#!/usr/bin/env python3
"""Makes the sounds of the Capitol in art/sounds.

  tools/audio/rome_capitol.py          Make whatever is missing
  tools/audio/rome_capitol.py NAME     Make these again
"""
import math
import sys

from synth import *


def click(pitch, long=0.05, bright=6000):
    return decay(band(noise(long), pitch * 0.7, bright), long * 0.25) + 0.6 * decay(sine(pitch, long), long * 0.3)


def struck(pitch, partials, seconds):
    """ring(), with higher parts fading sooner."""
    return ring(pitch, [(k, loud, seconds * 0.32 / k ** 0.7) for k, loud in partials], seconds)


def rome_capitol_pebble():
    """A pebble into a bronze urn: a tick, a ring, a smaller tick."""
    bell = struck(1240, [(1, 1), (2.31, 0.5), (3.9, 0.3)], 0.7)
    return mix(0.9, (0, click(2600), 0.8), (0.005, bell, 0.25), (0.11, click(2900), 0.4), (0.17, click(3100), 0.2))


def rome_capitol_pour():
    """The urn tipped out on a tray."""
    parts = [(float(t), click(dice.uniform(1800, 3400), 0.05), dice.uniform(0.2, 0.8)) for t in np.sort(dice.beta(1.6, 3, 70)) * 1.5]
    return room(mix(1.8, *parts), 0.8, 0.2)


def rome_capitol_cloth():
    x = band(noise(0.9), 300, 3500) * np.interp(times(0.9), [0, 0.12, 0.3, 0.45, 0.9], [0, 0.8, 0.3, 0.6, 0])
    return x


def rome_capitol_pen():
    """A reed pen, writing a line."""
    out = silence(1.6)
    at = 0.05
    while at < 1.4:
        long = dice.uniform(0.05, 0.16)
        stroke = shape(band(noise(long), 2200, 7500), 0.01, long * 0.6)
        out = mix(1.6, (0, out, 1), (at, stroke, dice.uniform(0.3, 0.9)))
        at += long + dice.uniform(0.01, 0.09)
    return out


def rome_capitol_scrub():
    x = silence(0.8)
    for start in (0.0, 0.2, 0.42):
        x = mix(0.8, (0, x, 1), (start, shape(band(noise(0.26), 500, 3000), 0.08, 0.14), 0.8))
    return x


def rome_capitol_wring():
    drops = [(float(t), decay(slide(900 + 700 * dice.random(), 1900, 0.06), 0.03), dice.uniform(0.2, 0.6)) for t in np.sort(dice.uniform(0.1, 1.2, 16))]
    return room(mix(1.6, (0, shape(band(noise(0.8), 600, 4000), 0.1, 0.5), 0.35), *drops), 0.6, 0.2)


def rome_capitol_strike():
    """The clock's bell."""
    return room(struck(392, [(0.5, 0.5), (1, 1), (1.19, 0.5), (1.5, 0.35), (2, 0.45), (2.74, 0.25), (3.8, 0.12)], 2.6), 1.4, 0.3)


def rome_capitol_wheel():
    return mix(0.6, *[(i * 0.09, click(700 + 40 * i, 0.06, 3000), 0.6) for i in range(5)])


def rome_capitol_hatch():
    """Chain over a pulley, and two bronze leaves swinging down."""
    links = [(i * 0.075 + dice.uniform(0, 0.02), click(dice.uniform(1500, 2600), 0.05), dice.uniform(0.3, 0.7)) for i in range(26)]
    groan = band(noise(2.0), 120, 420) * np.interp(times(2.0), [0, 0.3, 1.2, 1.8, 2.0], [0, 0.6, 1, 0.5, 0])
    clang = struck(210, [(1, 1), (1.52, 0.6), (2.67, 0.5), (4.1, 0.2)], 1.6)
    return room(mix(3.8, *links, (0.2, groan, 1.3), (2.05, clang, 0.5)), 1.4, 0.3)


def rome_capitol_door():
    """A bronze door that nobody has opened for a while."""
    t = times(1.8)
    pitch = 95 + 40 * np.sin(t * 2.2) + 14 * np.sin(t * 9)
    groan = np.sign(np.sin(np.cumsum(pitch) / RATE * math.tau)) * np.interp(t, [0, 0.2, 1.3, 1.8], [0, 1, 0.6, 0])
    return room(band(groan, 160, 1900) + 0.3 * band(noise(1.8), 200, 900) * np.interp(t, [0, 0.3, 1.8], [0, 1, 0]), 1.6, 0.35)


def rome_capitol_dagger():
    return mix(0.9, (0, click(2100, 0.06), 0.6), (0.01, struck(2380, [(1, 1), (1.7, 0.6), (2.9, 0.4)], 0.8), 0.35))


def rome_capitol_clap():
    """Thunder in the room itself, for the end of the session."""
    crack = decay(band(noise(1.4), 200, 6000), 0.28)
    boom = decay(band(noise(4.5), 24, 120), 1.5, 0.01)
    return room(mix(5.5, (0, crack, 0.9), (0.03, decay(band(noise(0.5), 800, 8000), 0.05), 0.8), (0.02, boom, 4.0), (0.5, decay(band(noise(3), 40, 260), 0.9, 0.2), 1.6)), 2.6, 0.45, 1200)


def loop_rome_capitol_murmur():
    """A senate that isn't there: many low voices with no words in them."""
    out = silence(14)
    for _ in range(9):
        pitch = dice.uniform(88, 150)
        t = times(14)
        wobble = pitch * (1 + 0.06 * np.interp(t, np.arange(0, 14.5, 0.35), dice.normal(0, 1, 42)[: len(np.arange(0, 14.5, 0.35))]))
        phase = np.cumsum(wobble) / RATE * math.tau
        voice = sum(np.sin(phase * k) / k for k in range(1, 9))
        words = np.interp(t, np.arange(0, 14.2, 0.13), dice.uniform(0, 1, len(np.arange(0, 14.2, 0.13))) ** 2)
        phrase = np.interp(t, np.arange(0, 15, 1.7), dice.uniform(0, 1, len(np.arange(0, 15, 1.7))) ** 2)
        low = dice.uniform(320, 620)
        out += band(voice * words * phrase, low * 0.6, low * 2.1)
    return seamless(room(out, 1.8, 0.6, 1400, tail=False), 1.5)


def loop_rome_capitol_rain():
    """A little rain through a hole in a roof, onto marble."""
    x = band(noise(9), 1200, 7000) * 0.12
    drops = [(float(t), decay(band(noise(0.05), dice.uniform(900, 2500), 8000), 0.012), dice.uniform(0.2, 1)) for t in dice.uniform(0, 8.8, 260)]
    return seamless(mix(9, (0, x, 1), *drops), 1.0)


def loop_rome_capitol_water():
    """The clock's trickle."""
    parts = [(float(t), decay(slide(f := dice.uniform(700, 1500), f * 1.7, 0.07), 0.03), dice.uniform(0.2, 0.8)) for t in np.sort(dice.uniform(0, 6.8, 60))]
    return seamless(mix(7, (0, band(noise(7), 900, 3000) * 0.05, 1), *parts), 0.8)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_capitol", "loop_rome_capitol"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
