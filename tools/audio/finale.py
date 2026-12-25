#!/usr/bin/env python3
"""The sounds that all levels of the finale share. Writes art/sounds/finale_*.ogg and loop_finale_*.ogg.

  tools/audio/finale.py [NAME...]    slab veil lamp lamp_out mark inferno purgatorio paradiso

The last three are quiet beds, one for each set, to lie under a level's own sounds: earth far
below, open air over a sea, and an open fifth so still that it is hardly music. They are made on
a circle, so they repeat without a seam. A level plays one at -14 dB or less.
"""
import sys

from synth import *

LONG = 24.0 # Of the beds, in seconds.


def circle(seconds, loud_at, seed):
    """Noise whose end meets its beginning. `loud_at` gives how loud each frequency is."""
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    own = np.random.default_rng(seed)
    x = np.fft.irfft(loud_at(f) * np.exp(2j * np.pi * own.random(len(f))) * np.sqrt(-np.log(own.random(len(f)) + 1e-12)), n)
    return x / x.std()


def hill(low, high, steep=2):
    """Loud between two frequencies, less and less beyond them."""
    return lambda f: 1 / np.sqrt((1 + (low / np.maximum(f, 0.1)) ** (2 * steep)) * (1 + (f / high) ** (2 * steep)))


def swell(seconds, least, seed, waves=5):
    """A slow, uneven rise and fall that also ends as it began, from `least` to 1."""
    own, t = np.random.default_rng(seed), times(seconds)
    x = sum(np.sin(2 * np.pi * k * t / seconds + own.random() * 6.28) / k ** 0.6 for k in range(1, waves + 1))
    return least + (1 - least) * (x - x.min()) / (x.max() - x.min())


def slab():
    """A stone door sinks into the floor for 2.6 s and comes to rest."""
    own = np.random.default_rng(31)
    t = times(3.4)
    speed = np.interp(t, [0, 0.15, 1.3, 2.45, 2.6, 3.4], [0, 0.35, 1, 0.45, 0, 0])
    # Stone on stone holds and slips, faster as it moves faster.
    slips, at = np.zeros_like(t), 0.0
    while at < 2.55:
        i = int(at * RATE)
        slips[i] += own.uniform(0.3, 1)
        at += own.exponential(1 / (25 + 130 * speed[i]))
    slips = fftconvolve(slips, np.exp(-times(0.03) * 190))[: len(t)]
    grit = band(own.uniform(-1, 1, len(t)), 240, 1500) * slips * 1.0
    fine = band(own.uniform(-1, 1, len(t)), 1800, 4200) * slips * 0.16
    body = band(own.uniform(-1, 1, len(t)), 42, 150) * (0.6 + 0.4 * band(slips, None, 12)) * 2.6
    x = (grit + fine + body) * speed
    rest = decay(sine(slide(64, 41, 0.7, 0.5), 0.7), 0.45, 0.006) + decay(band(own.uniform(-1, 1, int(0.7 * RATE)), 70, 420), 0.16) * 0.8
    x += mix(3.4, (2.56, rest, 0.85))
    save("finale_slab", shape(room(x, 1.6, 0.22, 1600, tail=False), 0.03, 0.5), 0.7, 3)


def veil():
    """A held breath let go, very soft."""
    t = times(4.0)
    rise = np.sin(np.pi * np.clip(t / 4, 0, 1) ** 0.62) ** 2
    own = np.random.default_rng(12)
    dark, light = band(own.uniform(-1, 1, len(t)), 90, 340), band(own.uniform(-1, 1, len(t)), 340, 1300)
    x = dark * rise + light * rise ** 2.4 * 0.42 + np.sin(2 * np.pi * 73.4 * t) * rise ** 1.5 * 0.05
    save("finale_veil", shape(room(x, 2.2, 0.3, 1400, tail=False), 0.2, 0.9), 0.4, 3)


def flame(seconds, seed):
    own, t = np.random.default_rng(seed), times(seconds)
    flutter = 0.6 + 0.4 * np.interp(t, np.arange(0, seconds + 0.1, 0.045), own.random(len(np.arange(0, seconds + 0.1, 0.045))))
    return band(own.uniform(-1, 1, len(t)), 140, 900) * flutter


def lamp():
    """The ring of the lamp comes up against its brass, and the flame draws."""
    touch = ring(1460, [(1, 1, 0.28), (2.41, 0.5, 0.16), (3.86, 0.25, 0.09)], 0.5) * 0.4
    lift = np.interp(times(1.3), [0, 0.12, 0.4, 1.3], [0, 1, 0.45, 0])
    x = mix(1.9, (0.0, touch, 0.55), (0.13, touch, 0.28), (0.24, flame(1.3, 5) * lift, 0.7))
    save("finale_lamp", shape(room(x, 0.7, 0.2, 3200, tail=False), 0.002, 0.4), 0.4, 3)


def lamp_out():
    """The flame shrinks over some seconds and is gone. The brass ticks once as it cools."""
    t = times(5.6)
    small = np.interp(t, [0, 0.5, 3.6, 4.5, 4.62, 5.6], [0, 0.55, 0.3, 0.42, 0, 0])
    tick = ring(2350, [(1, 1, 0.05), (2.7, 0.4, 0.03)], 0.12)
    x = mix(5.6, (0, flame(5.6, 8) * small, 1.0), (5.0, tick, 0.09))
    save("finale_lamp_out", shape(room(x, 1.0, 0.25, 2600, tail=False), 0.05, 0.3), 0.35, 3)


def mark():
    """A weight goes from the hand: one low note that opens upward into its octave and fifth."""
    t = times(3.6)
    x = np.zeros_like(t)
    for pitch, loud, begin, long in ((146.8, 1.0, 0.0, 1.0), (220.2, 0.5, 0.35, 1.2), (293.9, 0.42, 0.6, 1.5), (440.4, 0.16, 0.9, 1.6)):
        s = np.maximum(t - begin, 0)
        x += np.sin(2 * np.pi * pitch * s + 0.004 * np.sin(2 * np.pi * 4 * s) * pitch / 100) * loud * np.minimum(s / 0.35, 1) ** 2 * np.exp(-s / long)
    air = band(np.random.default_rng(3).uniform(-1, 1, len(t)), 700, 2600) * np.sin(np.pi * np.clip(t / 2, 0, 1)) ** 2 * 0.1
    save("finale_mark", shape(room(x + air, 2.4, 0.3, 2400, tail=False), 0.05, 1.0), 0.4, 3)


def inferno():
    x = circle(LONG, hill(38, 75, 3), 1) * swell(LONG, 0.45, 2) + circle(LONG, hill(120, 260, 2), 3) * swell(LONG, 0.15, 4, 7) * 0.22
    save("loop_finale_inferno", x, 0.5, 1)


def purgatorio():
    sea = circle(LONG, hill(130, 380, 2), 5) * swell(LONG, 0.25, 6, 4)
    air = circle(LONG, hill(450, 1100, 2), 7) * swell(LONG, 0.1, 8, 6) * 0.25
    save("loop_finale_purgatorio", sea + air, 0.4, 1)


def paradiso():
    t, x = times(LONG), 0
    own = np.random.default_rng(9)
    for pitch, loud in ((73.42, 0.8), (110.0, 0.7), (146.83, 0.6), (220.0, 0.28), (293.66, 0.16), (440.0, 0.05)):
        for apart in (-2, 1, 3): # Whole turns in the loop, so it closes, and slow beating between them.
            turns = round(pitch * LONG) + apart
            x = x + np.sin(2 * np.pi * turns * t / LONG + own.random() * 6.28) * loud * swell(LONG, 0.3, int(pitch) + apart, 3)
    x = x / x.std() + circle(LONG, hill(300, 900, 1), 10) * swell(LONG, 0.2, 11) * 0.12
    save("loop_finale_paradiso", x, 0.4, 1)


if __name__ == "__main__":
    for make in (slab, veil, lamp, lamp_out, mark, inferno, purgatorio, paradiso):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
            print(make.__name__)
