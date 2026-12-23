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


# Greenhouse: tree

def loop_greenhouse_tree():
    """What the great tree sounds like with an ear to it: a slow double beat under settling wood."""
    length = 9.0
    def thump(low, loud):
        x = sine(slide(low * 1.5, low, 1.3, 0.5), 1.3) + 0.45 * sine(slide(low * 3, low * 2, 1.3, 0.5), 1.3) + 0.2 * sine(low * 3, 1.3)
        return band(decay(x, 1.1, 0.05), 28, 240) * loud
    x = mix(length, (0.4, thump(41, 1.0), 1), (1.15, thump(36, 0.7), 1), (4.9, thump(41, 0.95), 1), (5.62, thump(36, 0.65), 1))
    hush = seamless(band(noise(length + 1), 60, 220) * 0.5 + band(noise(length + 1), 300, 900) * 0.05, 1.0)
    drips = mix(length, *[(0.3 + dice.random() * 8, decay(sine(slide(420, 700, 0.08), 0.08), 0.05), 0.012 + 0.02 * dice.random()) for _ in range(11)])
    groan = shape(band(np.sign(sine(slide(23, 17, 2.2), 2.2)) * noise(2.2), 90, 520) * np.hanning(int(2.2 * RATE)), 0.2, 0.4)
    return x + hush[: len(x)] * 0.8 + drips + mix(length, (6.6, groan, 0.35))


def greenhouse_tree_bark():
    """A hand on dry bark."""
    x = band(noise(0.6), 500, 4200) * np.hanning(int(0.6 * RATE)) * (0.5 + 3 * np.abs(band(noise(0.6), high=30)))
    return mix(0.8, (0, x, 0.6), *[(0.08 + dice.random() * 0.45, decay(band(noise(0.04), 900, 6000), 0.015), 0.3 + 0.5 * dice.random()) for _ in range(12)])


def greenhouse_tree_seed():
    """A loose kernel in a dry pod."""
    return mix(0.9, *[(i * 0.11 + dice.random() * 0.03, ring(1500 + 500 * dice.random(), WOOD, 0.12), 0.9 - 0.08 * i) for i in range(7)],
               *[(i * 0.11 + 0.05, decay(band(noise(0.05), 2000, 7000), 0.02), 0.25) for i in range(7)])


def greenhouse_tree_bird():
    """A tin bird: a few clicks of the key, then four thin notes."""
    clicks = [(i * 0.07, decay(band(noise(0.03), 2500, 8000), 0.008), 0.35) for i in range(6)]
    notes = [(0.6 + i * 0.34, shape(sine(slide(a, b, 0.24, 0.6), 0.24) + 0.2 * sine(slide(a * 2, b * 2, 0.24, 0.6), 0.24), 0.02, 0.1), 0.35)
             for i, (a, b) in enumerate(((2300, 2700), (2700, 2450), (2050, 2300), (2300, 1800)))]
    return room(mix(2.1, *clicks, *notes), 0.5, 0.15)


def greenhouse_tree_leaves():
    """Leaves stirring over each other, close by."""
    x = band(noise(1.1), 1800, 8000) * np.hanning(int(1.1 * RATE)) * (0.3 + 4 * np.abs(band(noise(1.1), high=16)))
    return mix(1.2, (0, x, 0.6), *[(0.15 + dice.random() * 0.7, decay(band(noise(0.04), 2500, 9000), 0.012), 0.25) for _ in range(9)])
# Greenhouse: plants

def greenhouse_plant_drops():
    """Water on leaves, then into soil."""
    rng = np.random.default_rng(58)
    x = silence(1.7)
    for i in range(46):
        at = 1.25 * rng.random() ** 1.25
        pitch = rng.uniform(700, 2300)
        n = int(0.05 * RATE)
        t = np.arange(n) / RATE
        plip = np.sin(2 * np.pi * (pitch * t + pitch * 3.0 * t * t)) * np.exp(-t * rng.uniform(70, 150))
        tick = band(rng.standard_normal(n), 1500, 7000) * np.exp(-t * 260) * 0.5
        start = int(at * RATE)
        x[start:start + n] += (plip * 0.6 + tick) * rng.uniform(0.15, 1.0) * (1 - 0.5 * at)
    wash = band(noise(1.7), 900, 5200) * np.interp(np.arange(len(x)) / RATE, [0, 0.12, 0.7, 1.5, 1.7], [0, 0.1, 0.07, 0, 0])
    return room(x + wash, 0.5, 0.15, 5000)


def greenhouse_plant_creak():
    """An iron hook turning in its ring."""
    t = times(0.9)
    sway = np.sin(np.pi * t / 0.9) ** 0.7
    pitch = 520 + 90 * np.sin(2 * np.pi * 1.1 * t) + 25 * np.interp(t * 23, np.arange(40), np.random.default_rng(3).standard_normal(40))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    x = (np.sin(phase) + 0.5 * np.sin(2.01 * phase) + 0.35 * np.sin(3.9 * phase)) * sway * (0.55 + 0.45 * np.sin(2 * np.pi * 31 * t))
    return room(band(x, 350, 5000) * 0.5 + band(noise(0.9), 1500, 5000) * sway * 0.05, 0.5, 0.2)
# Greenhouse: growing

def greenhouse_pour():
    """A fine rose of water on leaves and soil."""
    fall = band(noise(1.7), 1400, 8000) * 0.35 * (0.8 + 1.4 * np.abs(band(noise(1.7), high=11)))
    drops = [(0.15 + 1.35 * dice.random(), decay(band(noise(0.05), 500, 3200), 0.018), dice.uniform(0.15, 0.6)) for _ in range(90)]
    plinks = [(0.3 + 1.2 * dice.random(), decay(sine(slide(dice.uniform(500, 900), dice.uniform(1100, 1700), 0.05), 0.05), 0.03), 0.12) for _ in range(9)]
    return shape(mix(1.7, (0, fall, 1), *drops, *plinks), 0.25, 0.45)


def greenhouse_snip():
    slip = shape(band(noise(0.07), 2500, 9000), 0.03, 0.02) * 0.4
    return mix(0.35, (0, slip, 1), (0.065, decay(band(noise(0.05), 1500, 8000), 0.012), 1), (0.068, ring(2600, METAL, 0.16), 0.3),
               (0.085, decay(band(noise(0.06), 600, 2500), 0.02), 0.6))


def greenhouse_soil():
    grains = [(0.5 * dice.random() ** 1.4, decay(band(noise(0.05), 250, 2200), dice.uniform(0.008, 0.03)), dice.uniform(0.2, 0.8)) for _ in range(60)]
    return mix(0.8, (0, shape(band(noise(0.45), 180, 1300), 0.05, 0.3), 0.6), *grains)


def greenhouse_sow():
    ticks = [(0.05 + 0.4 * dice.random(), decay(band(noise(0.03), 1800, 6000), 0.006), dice.uniform(0.2, 0.7)) for _ in range(14)]
    return mix(0.8, *ticks, (0.45, shape(band(noise(0.25), 200, 1100), 0.05, 0.15), 0.4))


def greenhouse_leaves():
    brushes = [(0.4 * dice.random(), shape(band(noise(0.14), 1600, 7000), 0.04, 0.08), dice.uniform(0.2, 0.7)) for _ in range(9)]
    return mix(0.7, *brushes)


def greenhouse_drawer():
    slide_noise = shape(band(noise(0.4), 180, 1500) * (0.6 + 1.5 * np.abs(band(noise(0.4), high=30))), 0.05, 0.12)
    return mix(0.7, (0, slide_noise, 0.8), (0.36, ring(210, WOOD, 0.16), 0.7), (0.36, decay(band(noise(0.06), 200, 1800), 0.02), 0.6), (0.02, ring(1900, METAL, 0.1), 0.06))


def greenhouse_dial():
    return mix(0.4, (0, decay(band(noise(0.05), 500, 3500), 0.012), 0.8), (0.004, ring(420, METAL, 0.14), 0.5), (0.05, decay(sine(slide(160, 90, 0.08), 0.08), 0.04), 0.7))


def greenhouse_tool():
    return mix(0.6, (0, ring(780, METAL, 0.35), 0.4), (0.0, decay(band(noise(0.05), 300, 2600), 0.02), 0.8), (0.07, ring(1010, METAL, 0.2), 0.15))


def greenhouse_lid():
    creak = band(np.sign(sine(slide(90, 150, 0.35), 0.35)) * np.abs(band(noise(0.35), high=40)) * 4, 300, 1800)
    return mix(0.9, (0, shape(creak, 0.08, 0.1), 0.35), (0.38, ring(150, WOOD, 0.25), 0.9), (0.38, decay(band(noise(0.1), 120, 1200), 0.04), 0.7))


def loop_greenhouse_lamps():
    t = times(4)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, 1), (240, .5), (360, .3), (600, .12))) * (1 + 0.08 * np.sin(2 * np.pi * 0.5 * t)) + seamless(band(noise(4.5), 3000, 7000), 0.5)[:len(t)] * 0.1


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
