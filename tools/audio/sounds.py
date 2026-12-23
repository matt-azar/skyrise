#!/usr/bin/env python3
"""Makes the sounds in art/sounds that are not recordings.

  tools/audio/sounds.py           Make whatever is missing
  tools/audio/sounds.py gumball   Make these again

Needs numpy, scipy, soundfile and ffmpeg. Each function's name is its file's
name. Names that start with loop_ repeat without a seam.
"""
import sys

from synth import *


# Food court

def order_bell():
    return room(ring(2100, BELL, 1.4), 0.6, 0.2)


def loop_soda():
    x = band(noise(2.4), 500, 5200) * (0.6 + 0.4 * band(noise(2.4), high=14) * 6)
    return seamless(x + band(noise(2.4), 90, 300) * 0.8, 0.4)


def ice_drop():
    return mix(0.9, *[(0.05 + 0.5 * dice.random(), ring(dice.uniform(1800, 4200), GLASS, 0.25), 0.5) for _ in range(9)],
               *[(0.05 + 0.5 * dice.random(), decay(band(noise(0.1), 300, 2000), 0.05), 0.6) for _ in range(6)])


def slurp():
    x = band(noise(0.7), 700, 3800) * (0.5 + 0.5 * np.sign(sine(slide(24, 38, 0.7), 0.7)))
    return shape(x, 0.08, 0.15)


def bite():
    return mix(0.45, *[(i * 0.045 + dice.random() * 0.02, decay(band(noise(0.08), 900, 5000), 0.04), 0.5 + dice.random() * 0.5) for i in range(7)])


def gumball():
    parts = [(i * 0.09, decay(band(noise(0.05), 800, 4000), 0.02), 0.8) for i in range(6)]
    parts += [(0.62 + i * 0.085 * (0.93 ** i), ring(900 + 60 * dice.random(), WOOD, 0.2), 0.9 - i * 0.07) for i in range(9)]
    return mix(1.8, *parts, (1.55, ring(1500, METAL, 0.25), 0.5))


def camera_flash():
    whine = sine(slide(3000, 9000, 0.9, 0.6), 0.9) * np.linspace(0.0, 0.12, int(0.9 * RATE))
    return mix(1.2, (0, decay(noise(0.12), 0.05), 1.0), (0.02, decay(band(noise(0.3), 100, 900), 0.2), 0.8), (0.25, shape(whine, 0.1, 0.1), 1))


def printer():
    x = silence(1.8)
    for i in range(24):
        x += mix(1.8, (i * 0.07, shape(band(noise(0.05), 900, 5000) + sine(620 + 80 * (i % 3), 0.05), 0.004, 0.01), 0.5))
    return x


def loop_ride():
    t = times(4)
    x = band(np.sign(np.sin(2 * np.pi * 50 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * t)), high=420)
    tune = [(0, 72, 0.9, .5), (1, 76, .9, .5), (2, 79, .9, .5), (3, 84, .9, .5), (4, 83, .9, .5), (5, 79, .9, .5), (6, 76, .9, .5), (7, 74, .9, .5)]
    return x * 0.25 + play(lambda n, s, l: decay(np.sign(np.sin(2 * np.pi * hertz(n) * times(s))), s) * l, tune, 120, 8)[: len(t)] * 0.4


def pager_buzz():
    one = shape(np.sign(sine(155, 0.35)) * 0.5 + band(noise(0.35), 100, 900) * 0.4, 0.01, 0.03)
    return mix(1.5, (0, one, 1), (0.5, one, 1), (1.0, one, 1))


def loop_sizzle():
    return seamless(band(noise(5), 2500, 9000) * (0.7 + 2.5 * np.abs(band(noise(5), high=20))) +
                    band((dice.random(int(5 * RATE)) > 0.9993) * 1.0, 1000, 6000) * 12, 0.5)


def splat():
    return mix(0.35, (0, decay(band(noise(0.2), 150, 1200), 0.09), 1), (0.01, decay(sine(slide(240, 90, 0.15), 0.15), 0.1), 0.6))


def breaker():
    return mix(0.4, (0, decay(band(noise(0.06), 400, 3500), 0.03), 1), (0.015, ring(320, METAL, 0.3), 0.5))


def wrong():
    return shape(np.sign(sine(130, 0.35)) * 0.4, 0.01, 0.05)


def right():
    return mix(0.7, (0, ring(1318, GLASS, 0.5), 0.6), (0.1, ring(1760, GLASS, 0.6), 0.7))


def click():
    return mix(0.12, (0, decay(band(noise(0.05), 1200, 6000), 0.012), 1), (0.03, decay(band(noise(0.05), 900, 4000), 0.01), 0.5))


def loop_water_tap():
    return seamless(band(noise(3.5), 700, 6000) * (0.8 + 2 * band(noise(3.5), high=9)) + band(noise(3.5), 120, 400) * 0.6, 0.5)


def crack():
    return mix(0.3, *[(i * 0.03, decay(band(noise(0.06), 1500, 7000), 0.02), 1 - i * 0.2) for i in range(4)])


def loop_freezer():
    t = times(6)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 1), (120, .7), (180, .25), (240, .3)))
    return x * 0.5 + seamless(band(noise(7), 100, 700), 1.0) * 0.5


def loop_muzak():
    """A slow bossa for nobody, over tired ceiling speakers."""
    chords = [(48, [64, 67, 71, 74]), (45, [64, 67, 72, 76]), (50, [65, 69, 72, 76]), (43, [65, 69, 71, 76]),
              (52, [62, 67, 71, 74]), (45, [61, 67, 70, 76]), (50, [65, 69, 72, 77]), (43, [62, 65, 69, 71])] * 2
    keys, low, lead, drums = [], [], [], []
    melody = [(0, 79, 1.5), (1.5, 76, .5), (2, 74, 2), (4, 76, 1), (5, 72, 2.5), (8, 77, 1.5), (9.5, 76, .5), (10, 72, 2), (12.5, 71, .5), (13, 74, 2.5),
              (16, 74, 1.5), (17.5, 71, .5), (18, 67, 2), (20, 70, 1), (21, 73, 1), (22, 76, 1.5), (24, 77, 1), (25, 76, 1), (26, 72, 1.5), (28, 71, 3)]
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        for start in (0, 1.5, 3):
            keys += [(b + start, n, 0.9, 0.28) for n in notes]
        low += [(b, root, 1.4, .8), (b + 1.5, root + 7, .5, .6), (b + 2, root + 7, 1.4, .7), (b + 3.5, root, .5, .6)]
    lead += [(s, n, l, 0.6) for s, n, l in melody] + [(s + 32, n + (12 if s > 15 else 0), l, 0.5) for s, n, l in melody]
    beats, tempo = 64, 96
    x = play(electric_piano, keys, tempo, beats) + play(bass, low, tempo, beats) * 0.6 + play(vibes, lead, tempo, beats) * 0.7
    beat = 60 / tempo
    for i in range(beats * 2):
        loud = 0.16 if i % 2 else 0.1
        x += mix(len(x) / RATE, (i * beat / 2, brush(0.05, loud), 1.0))
    t = np.arange(len(x)) / RATE
    # A worn tape: the pitch wanders by whole cycles, so it still loops.
    span = len(x) / RATE
    wander = 0.0022 * np.sin(2 * np.pi * 9 * t / span) + 0.0006 * np.sin(2 * np.pi * 61 * t / span)
    x = np.interp((t + wander) % span, t, x)
    return band(echo_loop(x, 1.6, 0.35, 2600), 220, 4200)


# Office 1986: paper

def office80_strike():
    """A type ball hitting paper on a rubber roller, with the carrier's click after it."""
    return mix(0.16, (0, decay(band(noise(0.05), 1400, 7500), 0.011), 1.0), (0, ring(310, WOOD, 0.1), 0.9),
               (0.001, ring(2350, METAL, 0.12), 0.12), (0.045, decay(band(noise(0.04), 700, 3200), 0.012), 0.35))


def office80_space():
    return mix(0.14, (0, ring(210, WOOD, 0.1), 0.6), (0.03, decay(band(noise(0.04), 600, 2600), 0.013), 0.7))


def office80_return():
    slide_by = shape(band(noise(0.36), 350, 2400) * (0.6 + 0.4 * np.sign(sine(96, 0.36))), 0.02, 0.03)
    return mix(0.62, (0, ring(180, WOOD, 0.12), 0.7), (0.03, slide_by, 0.35), (0.4, ring(150, WOOD, 0.15), 1.0),
               (0.4, decay(band(noise(0.06), 500, 3500), 0.02), 0.7), (0.47, ring(900, METAL, 0.1), 0.15))


def office80_ratchet():
    return mix(0.2, *[(i * 0.026, decay(band(noise(0.02), 1500, 6000), 0.006), 0.8 - i * 0.07) for i in range(5)])


def office80_margin_bell():
    return ring(2480, BELL, 0.9)


def loop_office80_motor():
    t = times(2)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .7), (120, 1), (180, .3), (240, .35), (365, .12), (730, .06)))
    return x * 0.5 + seamless(band(noise(2.4), 300, 1800), 0.4)[: len(t)] * 0.25


def office80_tally():
    """One line from a printing calculator: a quick rattle and a paper step."""
    hits = [(i * 0.016, decay(band(noise(0.02), 1100, 6500), 0.007) + 0.4 * ring(1650, METAL, 0.02), 0.7 + 0.3 * (i % 3 == 0)) for i in range(11)]
    return mix(0.36, *hits, (0.23, shape(band(noise(0.08), 700, 2600), 0.005, 0.02), 0.5), (0.3, ring(240, WOOD, 0.05), 0.4))


def office80_scan():
    t = times(1.7)
    whirr = band(np.sign(sine(slide(82, 88, 1.7), 1.7)), 120, 900) * 0.45 + sine(slide(410, 440, 1.7), 1.7) * 0.12
    x = shape(whirr + band(noise(1.7), 500, 3000) * 0.18, 0.12, 0.15)
    return mix(1.9, (0, ring(130, WOOD, 0.15), 0.9), (0.03, x, 0.7), (1.68, ring(160, WOOD, 0.15), 0.8))


def office80_feed():
    x = band(noise(0.6), 900, 6000) * (0.5 + 0.5 * np.sign(sine(slide(52, 70, 0.6), 0.6)))
    return mix(0.85, (0, ring(200, WOOD, 0.1), 0.7), (0.05, shape(x, 0.08, 0.1), 0.45), (0.62, decay(band(noise(0.15), 1500, 7000), 0.07), 0.35))


def office80_jam():
    grind = band(np.sign(sine(slide(70, 38, 0.8, 0.5), 0.8)), 100, 1500) * 0.7 + band(noise(0.8), 800, 5000) * 0.5
    crumple = [(0.1 + 0.6 * dice.random(), decay(band(noise(0.05), 1500, 8000), 0.02), 0.8) for _ in range(16)]
    return mix(1.7, (0, shape(grind, 0.03, 0.1), 0.6), *crumple, (0.8, ring(120, WOOD, 0.2), 1), (1.05, shape(sine(980, 0.2), 0.005, 0.01), 0.3), (1.38, shape(sine(980, 0.2), 0.005, 0.01), 0.3))


def loop_office80_shredder():
    t = times(2)
    x = band(np.sign(np.sin(2 * np.pi * 47 * t)) + 0.6 * np.sign(np.sin(2 * np.pi * 141 * t)), 60, 1300) * 0.5
    return x + seamless(band(noise(2.4), 700, 5200) * (0.7 + 0.3 * np.sign(sine(23.5, 2.4))), 0.4)[: len(t)] * 0.45


def office80_staple():
    return mix(0.3, (0, decay(band(noise(0.05), 700, 4500), 0.015), 1), (0.004, ring(520, METAL, 0.12), 0.3),
               (0.12, decay(band(noise(0.05), 900, 5500), 0.012), 0.6), (0.12, ring(880, METAL, 0.1), 0.15))


def office80_stamp():
    return mix(0.3, (0, ring(125, WOOD, 0.2), 1.0), (0, decay(band(noise(0.08), 200, 1500), 0.03), 0.8), (0.16, decay(band(noise(0.06), 1200, 5000), 0.025), 0.15))


def office80_slide():
    return mix(0.6, (0, shape(band(noise(0.42), 180, 1700) * (0.8 + 0.2 * np.sign(sine(60, 0.42))), 0.05, 0.05), 0.5), (0.4, ring(140, WOOD, 0.18), 0.9))


SHORT = 0.7
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name != "main"]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, SHORT))
            print("made", name)


if __name__ == "__main__":
    main()
