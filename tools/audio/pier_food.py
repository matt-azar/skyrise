#!/usr/bin/env python3
"""Makes the sounds of Cloud Pier's food stands and bandstand. Name some to make only those again."""
import sys

from synth import *


def _tick(low=900, high=6000, fade=0.012):
    return decay(band(noise(0.07), low, high), fade, 0.0005)


def _grains(seconds, count, low, high, fade=0.006, ease=1.0):
    """Many small dry hits, spread over the time."""
    return mix(seconds, *[(seconds * 0.92 * dice.uniform(0, 1) ** ease, _tick(low, high, fade * dice.uniform(0.5, 1.6)), dice.uniform(0.2, 1)) for _ in range(count)])


def _wet(seconds, low, high, rate):
    """Something soft that sticks and lets go."""
    slips = np.cumsum(dice.uniform(-1, 1, int(seconds * RATE))) / 700
    pulse = np.maximum(np.sin(2 * np.pi * np.cumsum(rate * np.clip(1 + slips, 0.4, 1.8)) / RATE), 0) ** 6
    return band(noise(seconds) * pulse, low, high)


# Cotton candy

def loop_pier_food_spinner():
    """A small motor at full tilt, with a bearing that wants oil."""
    t = times(6)
    whine = np.sin(2 * np.pi * 172 * t + 0.6 * np.sin(2 * np.pi * 1.0 * t)) * 0.5 + np.sin(2 * np.pi * 344 * t) * 0.3 + np.sin(2 * np.pi * 1032 * t) * 0.06
    bearing = np.maximum(np.sin(2 * np.pi * 23 * t), 0) ** 10 * band(noise(6), 1800, 5200)
    return seamless(np.tanh(whine * 1.3) * 0.4 + bearing * 0.22 + band(noise(6), 300, 1500) * 0.3)


def pier_food_sugar():
    return shape(band(noise(0.7), 4200, 13000) * (0.6 + 0.4 * band(noise(0.7), high=40) * 12), 0.05, 0.2)


def pier_food_floss():
    """Dry fibers giving way."""
    return shape(_grains(0.4, 60, 2500, 11000, 0.003) + _wet(0.4, 900, 3000, 70) * 0.3, 0.02, 0.12)


def pier_food_switch():
    return mix(0.25, (0, _tick(500, 3800, 0.02), 1), (0.03, ring(230, WOOD, 0.2), 0.7), (0.05, _tick(1500, 7000, 0.008), 0.5))


# Popcorn

def loop_pier_food_kettle():
    """A gas flame under a copper pot."""
    t = times(6)
    return seamless(band(noise(6), 90, 700) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * t)) + band(noise(6), 2500, 7000) * 0.12 + np.sin(2 * np.pi * 111 * t) * 0.05)


def _pop(pitch):
    return room(mix(0.12, (0, _tick(500, 7000, 0.012), 1), (0.001, decay(sine(slide(pitch * 1.7, pitch, 0.08), 0.08), 0.05), 0.8), (0.006, ring(1650, METAL, 0.1), 0.12)), 0.25, 0.12)


def pier_food_pop_0():
    return _pop(330)


def pier_food_pop_1():
    return _pop(410)


def pier_food_pop_2():
    return _pop(270)


def pier_food_corn():
    """Hard corn poured into a pan."""
    return room(_grains(0.8, 130, 1800, 9000, 0.005, 0.8) + 0.3 * _grains(0.8, 50, 700, 2200, 0.02), 0.3, 0.12)


def pier_food_scoop():
    return shape(_grains(0.45, 90, 1100, 6500, 0.007) + band(noise(0.45), 1500, 5000) * 0.1, 0.03, 0.12)


def pier_food_paper():
    return shape(_grains(0.5, 45, 1500, 9000, 0.005) + band(noise(0.5), 2500, 9000) * 0.18 * (0.5 + 0.5 * sine(7, 0.5)), 0.03, 0.15)


def pier_food_squirt():
    return shape(_wet(0.5, 500, 3200, slide(95, 45, 0.5)) + band(noise(0.5), 1500, 5000) * 0.12, 0.02, 0.15)


def loop_pier_food_squirt():
    return seamless(_wet(3, 450, 2600, 60) + band(noise(3), 1200, 4000) * 0.08, 0.5)


def pier_food_munch():
    bite = lambda: _grains(0.16, 26, 700, 5200, 0.008) + 0.5 * _wet(0.16, 250, 1200, 40)
    return mix(1.0, (0, bite(), 1), (0.27, bite(), 0.75), (0.52, bite(), 0.55), (0.75, bite(), 0.35))


# Lemonade and soda

def pier_food_squeeze():
    """The press comes down, and half a lemon gives in."""
    iron = _creak_small(720, 0.45)
    juice = _wet(0.7, 500, 3800, slide(80, 30, 0.7))
    return mix(1.0, (0, iron, 0.45), (0.2, shape(juice, 0.1, 0.25), 1), (0.72, _tick(600, 3000, 0.02), 0.5))


def _creak_small(pitch, seconds):
    teeth = np.maximum(sine(slide(46, 30, seconds), seconds), 0) ** 10
    return shape(band(teeth * noise(seconds), pitch * 0.8, pitch * 1.3), 0.04, 0.15)


def pier_food_sip():
    air = band(noise(0.45), 900, 4200) * (0.4 + 0.6 * np.maximum(sine(slide(34, 52, 0.45), 0.45), 0))
    return mix(0.8, (0, shape(air, 0.06, 0.12), 0.7), (0.52, decay(sine(slide(240, 120, 0.12), 0.12), 0.08, 0.01), 0.6))


def pier_food_spit():
    """A soda tap that has to clear its throat."""
    burst = lambda s: shape(band(noise(s), 1500, 9000), 0.004, s * 0.6)
    return room(mix(1.0, (0, _tick(500, 3000, 0.02), 0.8), (0.06, burst(0.12), 0.9), (0.24, burst(0.07), 0.6), (0.36, burst(0.5), 0.45)), 0.25, 0.1)


# Apples and taffy

def loop_pier_food_candy():
    """Thick sugar at a slow boil."""
    out = silence(7)
    for _ in range(46):
        pitch = dice.uniform(130, 330)
        blip = decay(sine(slide(pitch, pitch * 1.7, 0.09), 0.09), 0.06, 0.012) * dice.uniform(0.2, 1)
        i = int(dice.uniform(0, 6.8) * RATE)
        out[i:i + len(blip)] += blip[:len(out) - i]
    return seamless(out + band(noise(7), 100, 500) * 0.12)


def pier_food_dip():
    return room(mix(0.5, (0, decay(sine(slide(300, 110, 0.2, 0.6), 0.2), 0.14, 0.01), 1), (0.03, _wet(0.35, 300, 1500, 45), 0.8)), 0.3, 0.1)


def pier_food_crack():
    """Teeth through hard candy and into an apple."""
    snap = mix(0.1, (0, _tick(1800, 12000, 0.01), 1), (0.004, ring(3100, GLASS, 0.06), 0.35), (0.02, _tick(1500, 9000, 0.012), 0.7))
    return mix(0.9, (0, snap, 1), (0.03, _grains(0.25, 50, 700, 6500, 0.007), 0.9), (0.36, _grains(0.15, 20, 900, 5000, 0.007), 0.45), (0.6, _grains(0.15, 16, 900, 5000, 0.007), 0.3))


def loop_pier_food_puller():
    """Gears and a slow motor, once round in 3.3 seconds."""
    t = times(7.6)
    teeth = np.maximum(np.sin(2 * np.pi * 6.06 * t), 0) ** 14
    hum = np.tanh(np.sin(2 * np.pi * 60 * t) * 2) * 0.22 + np.sin(2 * np.pi * 120 * t) * 0.1
    return seamless(hum + teeth * band(noise(7.6), 700, 2800) * 0.6 + band(noise(7.6), 90, 400) * 0.25)


def pier_food_stretch():
    return shape(_wet(0.9, 350, 1900, slide(30, 75, 0.9)), 0.2, 0.3)


def pier_food_chew():
    return mix(0.9, *[(0.24 * i, shape(_wet(0.2, 300, 1700, 42), 0.04, 0.08), 0.9 - 0.2 * i) for i in range(4)])


# The bandstand. The lowest note of each is a D.

def pier_food_bell():
    return room(ring(1174.7, [(1, 1, 1.3), (2.76, 0.45, 0.5), (5.4, 0.2, 0.18), (8.9, 0.1, 0.07)], 1.7), 0.9, 0.22)


def pier_food_cornet():
    f, long = 293.66, 0.62
    t = times(long)
    wobble = 0.012 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(t / 0.3, 1)
    bright = np.minimum(t / 0.05, 1) * (0.75 + 0.25 * np.exp(-t * 5))
    x = sum(np.sin(2 * np.pi * f * k * t + k * wobble * 6) * w * bright ** (k * 0.5) for k, w in zip(range(1, 12), (0.8, 1, 0.95, 0.7, 0.55, 0.4, 0.28, 0.2, 0.13, 0.09, 0.06)))
    return room(shape(x + band(noise(long), 1500, 5000) * 0.05, 0.025, 0.09), 0.9, 0.25)


def _strum(notes):
    return room(mix(2.2, *[(0.028 * i, band(pluck(n, 1.4, 0.8), 180, 7000), 1) for i, n in enumerate(notes)], (0, _tick(300, 2000, 0.02), 0.25)), 0.4, 0.12)


def pier_food_banjo_0():
    return _strum((55, 59, 62, 67))


def pier_food_banjo_1():
    return _strum((55, 60, 64, 67))


def pier_food_banjo_2():
    return _strum((57, 60, 62, 66))


def pier_food_drum():
    return room(mix(0.9, (0, decay(sine(slide(95, 52, 0.7, 0.35), 0.7), 0.5, 0.003), 1), (0, decay(band(noise(0.1), 100, 900), 0.05), 0.5)), 0.8, 0.25)


def pier_food_snare():
    hits = [(i * 0.052, snare(0.3 + 0.035 * i), 1) for i in range(14)] + [(0.78, snare(1.0), 1.2)]
    return room(mix(1.2, *hits), 0.4, 0.15)


def pier_food_cymbal():
    wash = sum(sine(dice.uniform(2300, 9500), 2.4, dice.uniform(0, 6)) for _ in range(40)) / 14
    return room(decay(wash + band(noise(2.4), 3500, 12000) * 0.8, 2.0, 0.003), 0.8, 0.2)


# Odds and ends

def pier_food_chain():
    return mix(0.35, *[(0.02 * i, _tick(2200, 9000, 0.006), 0.5) for i in range(6)], (0.16, _tick(700, 4000, 0.02), 1))


def pier_food_jar():
    scrape = band(noise(0.5), 1400, 5200) * (0.35 + 0.65 * np.maximum(sine(slide(26, 34, 0.5), 0.5), 0))
    return mix(0.8, (0, shape(scrape, 0.05, 0.1), 0.7), (0.5, ring(1900, GLASS, 0.25), 0.4), (0.5, _tick(1500, 7000, 0.01), 0.6))


def pier_food_bin():
    return room(mix(0.8, (0, _tick(300, 2500, 0.03), 0.8), (0.12, ring(175, METAL, 0.5), 0.7), (0.12, _tick(200, 1500, 0.04), 1), (0.26, ring(190, METAL, 0.3), 0.2)), 0.5, 0.2)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
