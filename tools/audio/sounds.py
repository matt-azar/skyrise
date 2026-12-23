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


# Greenhouse: water, air and light

def loop_greenhouse_trickle(seconds=7.0, many=1500, low=420, high=2600, small=0.02):
    """Running water is thousands of small bubbles, each a short rising note."""
    out = silence(seconds + 0.5)
    for _ in range(many):
        pitch = low * (high / low) ** (dice.random() ** 1.3)
        long = small * (0.5 + 2.2 * dice.random()) * (900 / pitch) ** 0.4
        one = decay(sine(slide(pitch, pitch * dice.uniform(1.02, 1.35), 0.09), 0.09), long, 0.0015)
        i = int(dice.random() * (len(out) - len(one)))
        out[i:i + len(one)] += one * dice.random() ** 3
    return seamless(out[: int((seconds + 0.5) * RATE)], 0.5)


def loop_greenhouse_fountain():
    n = 6.5
    hush = band(noise(n), 900, 7000) * (0.75 + band(noise(n), high=6) * 4) * 0.16
    return loop_greenhouse_trickle(6.0, 5200, 520, 4200, 0.013) * 0.8 + seamless(hush, 0.5)


def greenhouse_drop(pitch=900, loud=1.0):
    one = decay(sine(slide(pitch, pitch * 1.75, 0.12, 0.7), 0.12), 0.055) * loud
    return room(mix(0.4, (0, decay(band(noise(0.03), 2000, 8000), 0.008), 0.25), (0.006, one, 1.0), (0.075, one * 0.25, 1)), 0.9, 0.35, 3500)


def loop_greenhouse_drips():
    out = silence(15)
    for start in (0.4, 1.9, 2.3, 4.7, 5.2, 7.4, 8.8, 9.0, 10.9):
        one = greenhouse_drop(dice.uniform(560, 1500), dice.uniform(0.35, 1.0))
        i = int((start + dice.uniform(0, 0.3)) * RATE)
        out[i:i + len(one)] += one[: len(out) - i]
    return seamless(out, 2.0)


def loop_greenhouse_leaves():
    n = 13
    gust = np.clip(0.35 + band(noise(n), high=0.35, order=1) * 60, 0.08, 1.2)
    flutter = 0.6 + np.abs(band(noise(n), high=18)) * 9
    return seamless(band(noise(n), 1400, 6500) * gust * flutter + band(noise(n), 200, 700) * gust * 0.35, 2.0)


def loop_greenhouse_night():
    """Two or three very small somethings, singing in turn."""
    out = silence(10)
    for pitch, step, start, loud in ((4350, 0.92, 0.1, 0.5), (3820, 1.37, 0.5, 0.35), (4910, 2.1, 0.9, 0.2)):
        at = start
        while at < 9.4:
            t = times(0.34)
            chirp = np.sin(2 * np.pi * pitch * t) * np.maximum(np.sin(2 * np.pi * 26 * t), 0) ** 2
            i = int(at * RATE)
            x = shape(chirp, 0.08, 0.12) * loud * dice.uniform(0.5, 1)
            out[i:i + len(x)] += x[: len(out) - i]
            at += step * dice.uniform(0.9, 1.15)
    return seamless(room(out, 1.2, 0.5, 6000, tail=False), 1.0)


def loop_greenhouse_mist():
    x = band(noise(5), 2600, 11000) * (0.85 + band(noise(5), high=5) * 3)
    return seamless(x + band(noise(5), 500, 1500) * 0.12, 0.6)


def greenhouse_mist_stop():
    return shape(band(noise(1.1), 2200, 9000) * np.linspace(1, 0, int(1.1 * RATE)) ** 2.4, 0.01, 0.2)


def greenhouse_valve():
    """A brass wheel turning on a dry thread, then water knocking in the pipe."""
    out = silence(1.8)
    for start, pitch, long in ((0.0, 640, 0.28), (0.34, 700, 0.3), (0.72, 590, 0.26)):
        wobble = pitch * (1 + 0.05 * np.sin(2 * np.pi * 7 * times(long)) + slide(0, 0.12, long))
        note = sum(sine(wobble * k, long) / k ** 1.2 for k in (1, 2, 3, 5))
        out += mix(1.8, (start, shape(note * (0.6 + 0.4 * band(noise(long), high=90) * 8), 0.05, 0.1), 0.16),
                   (start, shape(band(noise(long), 700, 3800), 0.05, 0.1), 0.25))
    return room(out + mix(1.8, (1.05, ring(210, METAL, 0.5), 0.35), (1.2, ring(188, METAL, 0.5), 0.2)), 0.6, 0.2)


def greenhouse_ripple():
    parts = [(0.02 + 0.3 * dice.random(), decay(sine(slide(p, p * 1.6, 0.1), 0.1), 0.05), dice.uniform(0.15, 0.6))
             for p in dice.uniform(380, 1100, 9)]
    return room(mix(0.6, (0, shape(band(noise(0.3), 400, 2600), 0.03, 0.2), 0.25), *parts), 0.6, 0.2)


def greenhouse_plink():
    return room(mix(0.7, (0, ring(3150, GLASS, 0.2), 0.12), (0, decay(band(noise(0.06), 900, 5000), 0.03), 0.4),
                    (0.012, decay(sine(slide(620, 1500, 0.13, 0.6), 0.13), 0.07), 1.0),
                    (0.1, decay(sine(slide(980, 1800, 0.08), 0.08), 0.04), 0.3), (0.52, ring(1900, WOOD, 0.1), 0.05)), 1.0, 0.35)


def greenhouse_coin():
    return mix(0.5, (0, ring(4100, METAL, 0.3), 0.6), (0.055, ring(3650, METAL, 0.3), 0.4), (0.1, ring(4400, METAL, 0.25), 0.2))


def greenhouse_knife_switch():
    return room(mix(1.2, (0, ring(980, METAL, 0.2), 0.18), (0.05, shape(band(noise(0.16), 1200, 5000), 0.04, 0.05), 0.22),
                    (0.24, decay(band(noise(0.1), 200, 3000), 0.05), 1.0), (0.245, ring(165, METAL, 0.7), 0.8), (0.25, ring(520, METAL, 0.5), 0.35),
                    (0.3, shape(sine(100, 0.7) + 0.4 * sine(200, 0.7), 0.02, 0.6), 0.14)), 1.1, 0.3, 3000)


def greenhouse_bloom():
    """Many petals letting go, slowly."""
    parts = [(2.4 * dice.random(), decay(band(noise(0.05), 1800, 7000), 0.02), dice.uniform(0.1, 0.5)) for _ in range(46)]
    notes = [(0.15 * i, shape(sine(f, 2.2) * 0.5 + sine(f * 2.003, 2.2) * 0.15, 0.7, 1.3), 0.16) for i, f in enumerate((587.3, 880, 1174.7, 1318.5))]
    return room(mix(3.2, *parts, *notes), 1.6, 0.4)


def greenhouse_lantern():
    soft = [(1, 1, 1.4), (2.76, 0.35, 0.6), (5.4, 0.12, 0.25)]
    return room(mix(1.5, (0, ring(784, soft, 1.4), 0.7), (0.012, ring(786.5, soft, 1.4), 0.4), (0, decay(band(noise(0.04), 400, 2200), 0.02), 0.2)), 1.4, 0.4)


def greenhouse_chain():
    return mix(0.5, *[(i * 0.026, ring(dice.uniform(2600, 4300), METAL, 0.06), 0.25) for i in range(7)],
               (0.2, decay(band(noise(0.05), 500, 4000), 0.02), 1), (0.215, ring(420, METAL, 0.15), 0.4))


def loop_greenhouse_fan():
    t = times(4)
    sweep = 0.4 + 0.6 * np.maximum(np.sin(2 * np.pi * 2 * t), 0) ** 2
    air = seamless(band(noise(4.5), 120, 900), 0.5)[: len(t)] * sweep
    tick = mix(4, *[(i * 1.0 + 0.3, ring(610, WOOD, 0.08), 0.05) for i in range(4)])
    return air + (np.sin(2 * np.pi * 60 * t) + 0.4 * np.sin(2 * np.pi * 120 * t)) * 0.05 + tick


def loop_greenhouse_radiator():
    out = silence(13)
    for start in (0.6, 0.83, 1.2, 3.9, 4.15, 6.8, 8.1, 8.22, 8.5, 10.4):
        pitch = dice.uniform(900, 1700)
        out += mix(13, (start, ring(pitch, METAL, 0.12), dice.uniform(0.25, 0.8)), (start, ring(pitch * 0.31, WOOD, 0.1), 0.4))
    return seamless(room(out, 0.4, 0.2, tail=False) + band(noise(13), 2500, 7000) * 0.012 + band(noise(13), 80, 260) * 0.05, 1.0)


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
