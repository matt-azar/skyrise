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


# Aquarium: shop

def aquarium_stamp():
    return mix(0.35, (0, decay(band(noise(0.12), 90, 900), 0.05), 1.2), (0.01, ring(170, WOOD, 0.2), 0.8), (0.13, decay(band(noise(0.06), 800, 4000), 0.015), 0.35))


def aquarium_token():
    return mix(0.9, (0, ring(2900, METAL, 0.5), 0.8), (0.11, ring(3150, METAL, 0.4), 0.5), (0.19, ring(3000, METAL, 0.35), 0.35), (0.25, ring(3080, METAL, 0.3), 0.25))


def aquarium_till():
    parts = [(0, decay(band(noise(0.08), 300, 3000), 0.03), 0.9), (0.09, decay(band(noise(0.08), 200, 2500), 0.04), 0.8), (0.17, ring(2350, BELL, 1.2), 0.9)]
    return mix(1.6, *parts, (0.24, shape(band(noise(0.22), 200, 1800), 0.02, 0.1), 0.35), (0.44, decay(band(noise(0.1), 80, 900), 0.04), 0.9))


def aquarium_ratchet():
    return mix(0.5, *[(i * 0.055, mix(0.1, (0, decay(band(noise(0.05), 900, 5000), 0.008), 1), (0, ring(620 + 30 * i, METAL, 0.08), 0.4)), 0.6 + 0.08 * i) for i in range(5)],
               (0.31, ring(210, METAL, 0.18), 0.9), (0.31, decay(band(noise(0.1), 100, 1200), 0.04), 1))


def aquarium_tear():
    x = band(noise(0.32), 1400, 7500) * (0.35 + np.abs(band(noise(0.32), high=70)) * 14)
    return shape(x, 0.01, 0.06)


def aquarium_squeak():
    up = sine(slide(1150, 1750, 0.13, 0.6), 0.13) + 0.4 * sine(slide(2300, 3500, 0.13, 0.6), 0.13)
    down = sine(slide(1500, 900, 0.22, 0.7), 0.22) + 0.4 * sine(slide(3000, 1800, 0.22, 0.7), 0.22)
    return mix(0.55, (0, shape(up + band(noise(0.13), 1500, 5000) * 0.5, 0.015, 0.03), 1), (0.24, shape(down + band(noise(0.22), 1200, 4000) * 0.4, 0.02, 0.08), 0.6))


def aquarium_ship_bell():
    return room(mix(4.2, (0, ring(830, BELL, 3.8), 1.0), (0, decay(band(noise(0.03), 1500, 6000), 0.008), 0.6)), 1.2, 0.2)


def aquarium_knock():
    """Knuckles on a copper helmet."""
    one = mix(0.6, (0, ring(310, METAL, 0.5), 0.9), (0, ring(505, METAL, 0.32), 0.5), (0, decay(band(noise(0.04), 200, 2000), 0.012), 0.8))
    return room(mix(1.2, (0, one, 1.0), (0.24, one, 0.85), (0.47, one, 0.9)), 0.6, 0.15)


def aquarium_shell():
    """What people hear in a shell, with something on the end of it."""
    x = band(noise(5.0), 250, 1500) * (0.5 + 0.5 * np.sin(2 * np.pi * times(5.0) / 2.6 - 1.2)) ** 1.5
    far = band(room(mix(1.2, (0, decay(band(noise(0.2), 60, 400), 0.07), 1), (0.5, ring(180, WOOD, 0.3), 0.7)), 1.0, 0.6), 80, 700)
    return shape(mix(5.0, (0, x, 1.0), (3.5, far, 0.22)), 0.5, 0.9)


def aquarium_drip():
    return mix(0.35, (0, decay(sine(slide(700, 1500, 0.07, 1.6), 0.07), 0.025), 1), (0.09, decay(sine(slide(900, 1300, 0.05), 0.05), 0.015), 0.3))


def aquarium_flap():
    """A row of split flaps settling."""
    return mix(1.5, *[(1.25 * (i / 34) ** 1.15 + dice.random() * 0.02, decay(band(noise(0.04), 700, 4500), 0.007), 0.4 + dice.random() * 0.5) for i in range(35)])


def aquarium_crank():
    """One tooth of a heavy gear."""
    return mix(0.25, (0, ring(240, METAL, 0.12), 0.7), (0, decay(band(noise(0.08), 150, 1500), 0.02), 1), (0.05, decay(band(noise(0.05), 700, 3000), 0.01), 0.4))


def aquarium_wind():
    return mix(0.5, *[(i * 0.04, decay(band(noise(0.04), 1800, 7000), 0.006), 0.5 + 0.04 * i) for i in range(11)])


def aquarium_drawer():
    slid = shape(band(noise(0.4), 120, 1100) * (0.6 + 0.4 * band(noise(0.4), high=30) * 8), 0.05, 0.1)
    return mix(0.6, (0, slid, 0.7), (0.38, decay(band(noise(0.1), 90, 700), 0.04), 1))


def aquarium_chime():
    """Three soft notes before an announcement, from a small horn."""
    x = mix(2.6, *[(i * 0.42, ring(hertz(n), BELL, 1.5), 0.8) for i, n in enumerate((76, 72, 67))])
    return band(room(x, 1.0, 0.3), 380, 3200)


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
