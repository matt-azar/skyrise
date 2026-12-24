#!/usr/bin/env python3
"""Makes the sounds for Vesper Television's tape library, master control and
producer's office. Works like sounds.py.

  tools/audio/tv_tapes.py            Make whatever is missing
  tools/audio/tv_tapes.py tv_anthem  Make these again
"""
import sys

from synth import *


def loop_tv_tape():
    t = times(4)
    x = band(noise(5), 1500, 7000) * 0.25 + band(noise(5), 80, 400) * 0.5
    return seamless(x, 1.0) + 0.12 * np.sin(2 * np.pi * 60 * t) * (1 + 0.3 * np.sin(2 * np.pi * 2 * t)) + 0.05 * np.sin(2 * np.pi * 480 * t)


def loop_tv_snow():
    return seamless(band(noise(4), 600, 9000) * (0.9 + 0.6 * band(noise(4), high=6)), 1.0)


def loop_tv_servo():
    t = times(2)
    x = np.sin(2 * np.pi * 110 * t + 2.2 * np.sin(2 * np.pi * 220 * t)) * 0.4 + np.sin(2 * np.pi * 440 * t + np.sin(2 * np.pi * 55 * t)) * 0.15
    return band(x + 0.12 * band(noise(2), 800, 3000), 90, 3000)


def loop_tv_hum():
    t = times(5)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .7), (120, 1), (180, .4), (240, .5), (360, .22))) * (1 + 0.05 * np.sin(2 * np.pi * 0.4 * t))


def loop_tv_roll():
    x = band(noise(3), 70, 700) * (1 + 0.5 * band(noise(3), high=10) * 5)
    return seamless(x, 0.8)


def tv_thread():
    x = mix(1.7, (0, decay(band(noise(0.1), 300, 3000), 0.05), 0.9), (1.45, ring(420, METAL, 0.2), 0.6), (1.45, decay(band(noise(0.1), 200, 2500), 0.05), 0.8))
    for i in range(16):
        x += mix(1.7, (0.2 + i * 0.07, decay(band(noise(0.04), 1500, 7000), 0.02), 0.2 + 0.012 * i))
    return x


def tv_clunk():
    return mix(0.3, (0, decay(band(noise(0.08), 150, 1800), 0.04), 1), (0.012, ring(230, WOOD, 0.15), 0.7), (0.05, ring(900, METAL, 0.08), 0.12))


def tv_plug():
    return mix(0.2, (0, decay(band(noise(0.05), 800, 5000), 0.015), 0.8), (0.03, ring(640, METAL, 0.1), 0.35), (0.03, decay(band(noise(0.05), 200, 1200), 0.03), 0.8))


def tv_knife():
    zap = band(noise(0.3), 1800, 9000) * np.sign(sine(120, 0.3))
    return mix(0.9, (0, ring(310, METAL, 0.7), 0.6), (0, decay(band(noise(0.2), 200, 3000), 0.06), 1), (0.01, decay(zap, 0.14), 0.7))


def tv_drawer():
    x = band(noise(0.45), 150, 1500) * np.linspace(1, 0.4, int(0.45 * RATE))
    return mix(0.6, (0, shape(x, 0.03, 0.1), 0.6), (0.38, ring(210, WOOD, 0.15), 0.9))


def tv_putt():
    return mix(0.25, (0, ring(1500, WOOD, 0.12), 0.8), (0, decay(band(noise(0.04), 900, 5000), 0.01), 0.6))


def tv_cup():
    return mix(0.8, *[(0.0 + 0.09 * i * (0.9 ** i), ring(420 + 40 * i, WOOD, 0.14), 0.9 * 0.68 ** i) for i in range(7)])


def tv_pour():
    n = 1.3
    x = band(noise(n), 500, 4500) * 0.4
    bubble = sine(slide(420, 900, n) * (1 + 0.12 * band(noise(n), high=18) * 8), n) * 0.35 * (0.5 + 0.5 * np.abs(band(noise(n), high=16) * 9))
    return shape(x + bubble, 0.05, 0.2)


def tv_wind():
    return mix(1.0, *[(i * 0.06, ring(900 + 30 * (i % 3), METAL, 0.05), 0.25 + 0.02 * i) for i in range(10)], (0.62, ring(1760, GLASS, 0.35), 0.3), (0.74, ring(2217, GLASS, 0.3), 0.25))


def tv_anthem():
    """Vesper's own: a slow climb that settles a step below where it should."""
    tempo, beats = 72, 30
    tune = [(0, 67, 1.5, .8), (1.5, 72, .5, .7), (2, 76, 2, .9), (4, 74, 1, .7), (5, 72, 1, .7), (6, 69, 2, .8),
            (8, 69, 1.5, .8), (9.5, 74, .5, .7), (10, 77, 2, .9), (12, 76, 1, .7), (13, 74, 1, .7), (14, 71, 2, .8),
            (16, 67, 1, .8), (17, 72, 1, .8), (18, 76, 1, .9), (19, 79, 1, 1), (20, 81, 2, 1), (22, 79, 1, .8), (23, 77, 1, .8), (24, 74, 5, .9)]
    chords = [(0, [48, 55, 64], 4), (4, [45, 57, 60], 4), (8, [50, 57, 65], 4), (12, [43, 55, 62], 4), (16, [48, 55, 64], 2), (18, [52, 60, 64], 2),
              (20, [53, 60, 69], 2), (22, [50, 57, 65], 2), (24, [43, 55, 60, 65], 5)]
    pads = [(s, n, l, .5) for s, notes, l in chords for n in notes]
    low = [(s, notes[0] - 12, l, .7) for s, notes, l in chords]
    x = play(strings, pads, tempo, beats) * 0.55 + play(strings, tune, tempo, beats) * 0.7 + play(vibes, tune, tempo, beats) * 0.35 + play(bass, low, tempo, beats) * 0.5
    x = np.concatenate([x, silence(0.8)])
    t = np.arange(len(x)) / RATE
    x = np.interp(t + 0.0011 * np.sin(2 * np.pi * 0.9 * t), t, x) # Worn film.
    return shape(room(band(x, 110, 5200), 1.8, 0.35, tail=False), 0.05, 1.2)


QUIET = {"loop_tv_tape": 0.4, "loop_tv_hum": 0.4, "loop_tv_servo": 0.4, "loop_tv_snow": 0.4, "loop_tv_roll": 0.5}

if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("tv_", "loop_tv_")) and callable(make) and (name in sys.argv[1:] or not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), QUIET.get(name, 0.7), quality=1)
            print("made", name)
