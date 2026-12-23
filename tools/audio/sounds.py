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


# Office 1986: breaks

def office80_coin():
    rolls = [(0.16 + i * 0.05 * 0.93 ** i, ring(dice.uniform(2600, 3400), METAL, 0.12), 0.35 - i * 0.03) for i in range(8)]
    return mix(0.95, (0, ring(3900, GLASS, 0.3), 0.7), *rolls, (0.62, decay(band(noise(0.1), 300, 2200), 0.05), 0.9), (0.64, ring(1300, METAL, 0.25), 0.3))


def office80_coin_return():
    return mix(1.0, (0, decay(band(noise(0.08), 300, 2500), 0.03), 0.8),
               *[(0.16 + i * 0.09 + dice.random() * 0.03, ring(dice.uniform(3000, 4800), GLASS, 0.3), 0.7 - i * 0.12) for i in range(5)])


def office80_spiral():
    n = 1.9
    motor = band(np.sign(sine(slide(52, 58, n, 0.2), n)), 60, 900) * 0.4 + band(noise(n), 500, 2600) * (0.25 + 0.25 * np.sign(sine(23, n)))
    squeaks = [(0.3 + i * 0.37, shape(sine(slide(1500 + 200 * i, 1900 + 150 * i, 0.12), 0.12), 0.03, 0.05), 0.1) for i in range(4)]
    return mix(2.0, (0, shape(motor, 0.05, 0.08), 1), *squeaks, (1.86, decay(band(noise(0.06), 400, 3000), 0.03), 0.8))


def office80_thump():
    return room(mix(0.5, (0, decay(sine(slide(130, 60, 0.3), 0.3), 0.16), 1), (0, decay(band(noise(0.2), 200, 1800), 0.07), 0.8),
                    (0.05, decay(band(noise(0.25), 2500, 8000), 0.12), 0.3), (0.13, decay(band(noise(0.1), 200, 1500), 0.05), 0.35)), 0.25, 0.3)


def office80_bump():
    rattle = [(0.05 + dice.random() * 0.5, ring(dice.uniform(900, 2600), METAL, 0.15), 0.16) for _ in range(16)]
    return room(mix(1.0, (0, decay(sine(slide(95, 48, 0.4), 0.4), 0.28), 1), (0, decay(band(noise(0.2), 120, 900), 0.1), 0.9),
                    (0.01, ring(210, METAL, 0.6), 0.35), *rattle), 0.4, 0.3)


def office80_wrapper():
    x = band((dice.random(int(0.8 * RATE)) > 0.996) * dice.uniform(-1, 1, int(0.8 * RATE)), 2200, 9000) * 6 + band(noise(0.8), 4000, 9000) * 0.25
    return shape(x * (0.35 + np.abs(band(noise(0.8), high=9)) * 14), 0.02, 0.2)


def office80_chew():
    return mix(0.95, *[(i * 0.24 + j * 0.03, decay(band(noise(0.08), 700, 4200 - i * 700), 0.04), 0.8 - i * 0.18) for i in range(4) for j in range(4)])


def office80_pour():
    n = 1.7
    glug = [(dice.random() * 1.45, decay(sine(slide(400 + 500 * dice.random(), 900 + 500 * dice.random(), 0.05), 0.05), 0.04), 0.25) for _ in range(34)]
    return mix(n, (0, shape(band(noise(n), 500, 3800) * (0.7 + 1.6 * band(noise(n), high=12)), 0.08, 0.25), 0.5), *glug)


def loop_office80_brew():
    n = 6
    gurgle = [(dice.random() * 5.6, decay(sine(slide(110 + 120 * dice.random(), 260 + 190 * dice.random(), 0.14), 0.14), 0.09, 0.02), 0.5) for _ in range(38)]
    drips = [(dice.random() * 5.7, decay(sine(slide(900 + 600 * dice.random(), 1700, 0.04), 0.04), 0.03), 0.35) for _ in range(46)]
    return seamless(mix(n, (0, band(noise(n), 1800, 6500) * (0.3 + np.abs(band(noise(n), high=3)) * 9), 0.3), *gurgle, *drips), 0.5)


def office80_scoop():
    x = band(noise(0.45), 1200, 6000) * np.hanning(int(0.45 * RATE))
    return mix(1.0, (0, x, 0.7), (0.42, x, 1), (0.8, ring(1900, METAL, 0.15), 0.35))


def office80_glug():
    parts = []
    for i in range(5):
        start = 0.1 + i * 0.22 + dice.random() * 0.05
        parts += [(start, decay(sine(slide(95 + 20 * i, 260 + 30 * i, 0.2, 2), 0.2), 0.15, 0.02), 1 - i * 0.12),
                  (start + 0.05, decay(band(noise(0.15), 200, 900), 0.1), 0.35)]
    return room(mix(1.5, *parts), 0.2, 0.2, 1500, False)


def office80_ceramic():
    return mix(0.4, (0, ring(1750, GLASS, 0.3), 0.7), (0, decay(band(noise(0.05), 500, 3500), 0.02), 0.6), (0.06, ring(2100, GLASS, 0.2), 0.25))


def office80_punch():
    return room(mix(0.8, (0, decay(band(noise(0.05), 1500, 6000), 0.02), 0.4), (0.12, decay(sine(slide(170, 70, 0.3), 0.3), 0.14), 1),
                    (0.12, decay(band(noise(0.12), 250, 4200), 0.05), 1), (0.125, ring(480, METAL, 0.4), 0.45),
                    (0.3, decay(band(noise(0.05), 800, 5000), 0.02), 0.5), (0.31, ring(1250, BELL, 0.4), 0.12)), 0.3, 0.2)


def office80_tick():
    return mix(0.09, (0, decay(band(noise(0.04), 1800, 7000), 0.008), 0.7), (0.012, ring(2300, WOOD, 0.06), 0.4))


def _slats(count, length, loud=1.0):
    return [(dice.random() ** 0.9 * length, ring(dice.uniform(2300, 4600), [(1, 1, 0.05), (1.61, 0.6, 0.035), (2.7, 0.4, 0.02)], 0.08), loud * dice.uniform(0.2, 0.8))
            for _ in range(count)]


def loop_office80_blinds():
    return seamless(mix(1.9, (0, band(noise(1.9), 2500, 8000) * (0.4 + 0.4 * np.abs(sine(13, 1.9))), 0.45), *_slats(120, 1.8)), 0.4)


def office80_blinds_stop():
    return mix(0.6, *_slats(30, 0.28), (0.02, decay(band(noise(0.1), 600, 3500), 0.05), 0.9))


def office80_slats():
    return mix(0.75, (0, shape(band(noise(0.5), 1500, 5000), 0.1, 0.2), 0.2), *_slats(42, 0.5, 0.8))


def office80_scale():
    n = 3.2
    ticks = [(0.75 + i * 0.045 * (1 + i * 0.03), ring(1500, WOOD, 0.05), 0.4) for i in range(26)]
    spring = shape(sine(300 + 30 * np.sin(2 * np.pi * 7 * times(0.9)) * np.exp(-times(0.9) * 4), 0.9), 0.01, 0.6)
    return mix(n, (0.0, decay(band(noise(0.1), 200, 1500), 0.06), 1), (0.05, spring, 0.18), *ticks,
               (2.3, shape(band(noise(0.4), 900, 4000), 0.05, 0.1), 0.45), (2.72, decay(band(noise(0.08), 300, 3000), 0.04), 1), (2.75, ring(1760, BELL, 0.45), 0.4))


def office80_toaster_down():
    return mix(0.5, (0, shape(band(noise(0.2), 600, 3500), 0.05, 0.05), 0.4), (0.18, decay(band(noise(0.08), 300, 4000), 0.04), 1), (0.185, ring(620, METAL, 0.3), 0.5))


def loop_office80_toaster():
    t = times(3)
    return (np.sin(2 * np.pi * 120 * t) + 0.5 * np.sin(2 * np.pi * 240 * t) + 0.3 * np.sin(2 * np.pi * 360 * t)) * 0.25 + \
        mix(3, *[(i * 0.25 + 0.02, ring(2600 if i % 2 else 2300, WOOD, 0.05), 0.8) for i in range(12)])


def office80_toaster_pop():
    return mix(1.1, (0, decay(band(noise(0.1), 300, 4500), 0.05), 1), (0.005, ring(540, METAL, 0.4), 0.6), (0.03, ring(1900, BELL, 0.9), 0.35), (0.1, decay(band(noise(0.1), 300, 2000), 0.05), 0.4))


def loop_office80_fan():
    n = 4
    t = times(n)
    hum = np.sin(2 * np.pi * 60 * t) * 0.25 + np.sin(2 * np.pi * 120 * t) * 0.2
    air = seamless(band(noise(n + 1), 120, 1700), 1.0) * (0.75 + 0.25 * np.sin(2 * np.pi * 21 * t))
    return hum + air * 0.9 + mix(n, *[(i * 0.5 + 0.1, decay(band(noise(0.03), 1500, 4000), 0.01), 0.12) for i in range(8)])


def office80_button():
    return mix(0.25, (0, decay(band(noise(0.06), 500, 3500), 0.025), 1), (0.05, ring(900, WOOD, 0.12), 0.6))


def office80_can():
    return mix(0.9, (0, ring(2700, METAL, 0.15), 0.6), (0.06, decay(band(noise(0.08), 1500, 7000), 0.03), 1), (0.08, decay(band(noise(0.7), 3500, 9500), 0.5), 0.5))


SHORT = 0.7
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name != "main" and not name.startswith("_")]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, SHORT))
            print("made", name)


if __name__ == "__main__":
    main()
