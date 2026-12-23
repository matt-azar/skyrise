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


SHORT = 0.7
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4}


def pop():
    return room(decay(band(noise(0.3), 400, 9000), 0.02), 0.4, 0.25)


def flush():
    x = band(noise(5.0), 150, 2600)
    t = np.linspace(0, 5, len(x))
    return room(x * np.minimum(t * 4, 1) * (np.exp(-((t - 1.0) / 1.1) ** 2) + 0.25 * (t > 1) * np.exp(-(t - 1) / 1.6)), 0.5, 0.2)


def loop_dryer():
    t = np.arange(int(3.0 * RATE)) / RATE
    return seamless(band(noise(3.0), 200, 3500) + 0.25 * np.sin(2 * np.pi * 240 * t) + 0.12 * np.sin(2 * np.pi * 480 * t), 0.4)


# Lobby

def desk_bell():
    """A struck brass dome: two near pitches beat slowly as they fade."""
    partials = [(1, 1, 3.2), (1.0016, 0.55, 3.2), (2.41, 0.4, 1.5), (2.417, 0.2, 1.4), (4.05, 0.2, 0.7), (5.9, 0.1, 0.3)]
    return room(mix(3.4, (0, ring(2349, partials, 3.4), 1), (0, decay(band(noise(0.03), 2500, 9000), 0.008), 0.5)), 1.2, 0.12, 7000)


def mailbox_open():
    squeak = sine(slide(900, 1350, 0.18), 0.18) * (0.6 + 0.4 * sine(61, 0.18))
    return mix(0.6, (0, ring(1900, METAL, 0.12), 0.5), (0.03, decay(band(noise(0.05), 1500, 7000), 0.015), 0.8), (0.09, shape(squeak, 0.03, 0.08), 0.05), (0.27, ring(640, METAL, 0.3), 0.18))


def mailbox_shut():
    return mix(0.5, (0, ring(520, METAL, 0.35), 0.7), (0, decay(band(noise(0.08), 300, 4000), 0.03), 1), (0.05, ring(2100, METAL, 0.1), 0.25))


def mailbox_locked():
    return mix(0.45, *[(i * 0.075, mix(0.12, (0, decay(band(noise(0.05), 700, 5000), 0.018), 1), (0, ring(700, METAL, 0.1), 0.35)), 1 - i * 0.18) for i in range(4)])


def rubber_stamp():
    return mix(0.35, (0, decay(sine(slide(170, 70, 0.2), 0.2), 0.09), 1), (0, decay(band(noise(0.1), 200, 1800), 0.035), 0.7), (0.012, ring(420, WOOD, 0.15), 0.4))


def stamp_dial():
    return mix(0.25, *[(i * 0.045, decay(band(noise(0.03), 1800, 7000), 0.006), 1 - i * 0.15) for i in range(4)])


def scale_drop():
    wobble = ring(310, METAL, 0.5) * (0.7 + 0.3 * sine(13, 0.5))
    return mix(0.7, (0, decay(band(noise(0.1), 150, 1500), 0.04), 1), (0.01, wobble, 0.35), (0.12, ring(1250, METAL, 0.2), 0.08))


def clock_tick():
    return mix(0.09, (0, decay(band(noise(0.04), 2200, 8000), 0.005), 1), (0.001, ring(2600, WOOD, 0.06), 0.5))


def alarm_lever():
    return mix(0.4, (0, decay(band(noise(0.06), 500, 5000), 0.02), 1), (0.05, ring(880, METAL, 0.3), 0.6), (0.05, decay(band(noise(0.05), 300, 2500), 0.03), 0.8))


def loop_fire_bell():
    """A gong struck eleven times a second. The low top end keeps it bearable."""
    hits = 22
    one = ring(740, [(1, 1, 0.9), (2.1, 0.8, 0.7), (2.96, 0.55, 0.5), (4.3, 0.3, 0.25), (5.6, 0.15, 0.12)], 1.2)
    loud = [0.85 + 0.15 * dice.random() for _ in range(hits)]
    long = band(mix(6, *[(i / 11, one, loud[i % hits]) for i in range(66)]), 300, 5200)
    return long[2 * RATE: 4 * RATE]


def doors_rattle():
    parts = []
    for i, at in enumerate((0.0, 0.11, 0.2, 0.42, 0.52, 0.62)):
        loud = 1 - i * 0.1
        parts += [(at, decay(band(noise(0.12), 90, 900), 0.05), loud), (at + 0.008, ring(230, METAL, 0.3), 0.4 * loud), (at + 0.015, ring(1450, GLASS, 0.15), 0.12 * loud)]
    return mix(1.3, *parts)


def loop_polisher():
    t = times(5)
    hum = sum(np.sin(2 * np.pi * f * t + p) * a for f, a, p in ((58, 1, 0), (116, .8, 1), (174, .4, 2), (232, .35, 0), (464, .15, 1)))
    hum *= 0.85 + 0.15 * np.sin(2 * np.pi * 4 * t)
    brush_noise = seamless(band(noise(6), 500, 3200), 1.0) * (0.75 + 0.25 * np.sin(2 * np.pi * 8 * t))
    return hum * 0.35 + brush_noise * 1.1


def mop_swish():
    x = band(noise(0.75), 300, 2600) * np.sin(np.linspace(0, np.pi, int(0.75 * RATE))) ** 1.5
    return x + band(noise(0.75), 2500, 7000) * 0.15 * np.sin(np.linspace(0, np.pi, int(0.75 * RATE)))


def mop_dip():
    drops = [(0.2 + i * 0.07, decay(sine(slide(500 + 300 * dice.random(), 900 + 500 * dice.random(), 0.06), 0.06), 0.04), 0.35 * dice.random()) for i in range(10)]
    return mix(1.0, (0, decay(band(noise(0.5), 200, 1600), 0.25, 0.03), 1), *drops)


def carton_open():
    rip = band(noise(0.32), 900, 6000) * (0.5 + 0.5 * np.abs(sine(slide(45, 90, 0.32), 0.32)))
    return mix(0.8, (0, shape(rip, 0.02, 0.05), 0.7), (0.36, decay(band(noise(0.15), 150, 1500), 0.06), 0.8), (0.5, decay(band(noise(0.15), 150, 1200), 0.06), 0.6))


def pen_scratch():
    strokes = [(0.02, 0.12), (0.17, 0.09), (0.29, 0.16), (0.49, 0.08), (0.6, 0.2)]
    return mix(0.9, *[(at, shape(band(noise(long), 1800, 6500) * (0.6 + 0.4 * sine(34, long)), 0.02, 0.03), 0.6 + 0.4 * dice.random()) for at, long in strokes])


def rack_spin():
    return mix(1.2, *[(1.1 * (i / 14) ** 1.6, decay(band(noise(0.03), 1500, 6000), 0.008), 0.9 - i * 0.05) for i in range(14)],
               (0, sine(slide(330, 180, 1.1), 1.1) * np.linspace(0.05, 0, int(1.1 * RATE)), 1))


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
