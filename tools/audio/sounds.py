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

# Greenhouse: furniture and tools

def greenhouse_creak():
    """A chain and an iron hook taking weight."""
    x = silence(0.9)
    at = 0.0
    while at < 0.55:
        x += mix(0.9, (at, ring(dice.uniform(560, 640), [(1, 1, 0.02), (2.3, 0.6, 0.015), (4.1, 0.3, 0.01)], 0.05), 0.5 * np.sin(np.pi * (at + 0.05) / 0.62)))
        at += dice.uniform(0.012, 0.03)
    return room(band(x, 350, 5000), 0.5, 0.2)


def greenhouse_purr():
    seconds = 4.5
    t = times(seconds)
    breath = 0.5 - 0.5 * np.cos(2 * np.pi * t / 1.5)
    pulse = np.clip(np.sin(2 * np.pi * 25 * t), 0, 1) ** 3
    x = band(noise(seconds), 60, 420) * pulse * (0.35 + 0.65 * breath) + band(noise(seconds), 400, 1600) * pulse * 0.12 * breath
    return shape(x, 0.5, 1.0)


def greenhouse_type():
    return mix(0.2, (0, decay(band(noise(0.03), 1800, 7000), 0.008), 1.0), (0.004, ring(420, METAL, 0.12), 0.35), (0.012, decay(band(noise(0.06), 150, 900), 0.02), 0.9), (0.07, decay(band(noise(0.03), 1200, 4000), 0.006), 0.25))


def greenhouse_type_return():
    ratchet = [(0.35 + i * 0.022, decay(band(noise(0.02), 1500, 5000), 0.005), 0.35) for i in range(16)]
    return mix(1.5, (0, ring(2350, BELL, 1.2), 0.45), *ratchet, (0.72, decay(band(noise(0.08), 200, 1500), 0.03), 0.9))


def greenhouse_words_drawer():
    slide_ = shape(band(noise(0.4), 250, 2200), 0.08, 0.15) * 0.5
    return mix(0.65, (0, slide_, 0.8), (0.36, ring(180, WOOD, 0.2), 0.8), (0.37, decay(band(noise(0.05), 300, 2500), 0.02), 0.4))


def greenhouse_chest():
    return mix(1.0, (0, ring(900, METAL, 0.1), 0.2), (0.05, shape(band(noise(0.5), 200, 900) * (0.6 + 0.4 * np.sign(sine(31, 0.5))), 0.1, 0.2), 0.4), (0.58, ring(130, WOOD, 0.3), 1.0))


def greenhouse_vault_open():
    hiss = band(noise(1.3), 2500, 9000) * np.exp(-times(1.3) * 3.2)
    return mix(1.6, (0, ring(700, METAL, 0.15), 0.5), (0.03, decay(band(noise(0.08), 150, 900), 0.03), 0.9), (0.05, shape(hiss, 0.02, 0.4), 0.5), (0.3, ring(1870, GLASS, 0.8), 0.12))


def greenhouse_vault_close():
    return mix(0.6, (0, decay(band(noise(0.1), 120, 900), 0.04), 1.0), (0.02, ring(520, METAL, 0.2), 0.4))


def greenhouse_match():
    strike = decay(band(noise(0.5), 1500, 8000), 0.12, 0.02)
    return mix(1.1, (0, strike, 0.9), (0.18, shape(band(noise(0.8), 200, 1400), 0.05, 0.6), 0.35))


def greenhouse_blow_out():
    return shape(band(noise(0.45), 300, 2400), 0.06, 0.3) * 0.7


def greenhouse_clap():
    return room(mix(0.25, (0, decay(band(noise(0.1), 250, 2400), 0.02), 1.0), (0.006, decay(band(noise(0.08), 120, 700), 0.03), 0.8)), 0.4, 0.2)


def greenhouse_dig():
    grit = [(0.02 + 0.3 * dice.random(), decay(band(noise(0.03), 1500, 6000), 0.008), 0.25) for _ in range(14)]
    return mix(0.8, (0, shape(band(noise(0.22), 300, 3500), 0.01, 0.12), 0.8), (0.42, shape(band(noise(0.2), 120, 1100), 0.01, 0.15), 1.0), *grit)


def greenhouse_clink():
    return mix(0.6, (0, ring(1250, METAL, 0.5), 0.6), (0, decay(band(noise(0.04), 800, 5000), 0.01), 0.6))


def greenhouse_words_plink():
    t = times(0.35)
    drop = np.sin(2 * np.pi * (900 * t + 1400 * t * t)) * np.exp(-t * 18)
    return room(mix(0.5, (0.0, decay(band(noise(0.02), 2000, 8000), 0.004), 0.3), (0.012, drop, 0.9)), 0.9, 0.3)


def loop_greenhouse_hose():
    x = band(noise(2.6), 900, 8500) * (0.8 + 0.2 * band(noise(2.6), high=9) * 6)
    return seamless(x + band(noise(2.6), 200, 700) * 0.4, 0.5)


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
# Greenhouse: study tables

def greenhouse_slide():
    slither = shape(band(noise(0.16), 2500, 9000), 0.05, 0.08) * 0.12
    return mix(0.7, (0, slither, 1), (0.13, ring(3900, GLASS, 0.4), 0.5), (0.2, ring(4300, GLASS, 0.3), 0.3), (0.13, decay(band(noise(0.05), 300, 2500), 0.03), 0.6))


def greenhouse_lens():
    return mix(0.4, *[(i * 0.03, decay(band(noise(0.02), 1500, 6000), 0.008), 0.25) for i in range(4)],
               (0.14, ring(1650, METAL, 0.25), 0.35), (0.14, decay(band(noise(0.05), 400, 3000), 0.03), 0.9))


def loop_greenhouse_rake():
    x = band(noise(3.0), 900, 6500) * (0.7 + 0.3 * band(noise(3.0), high=9) * 9)
    grit = np.zeros_like(x)
    for _ in range(420):
        i = dice.integers(0, len(x) - 600)
        grit[i:i + 500] += decay(band(noise(0.0114), 2500, 9000)[:500], 0.006) * dice.random()
    return seamless(x * 0.5 + grit * 0.7 + band(noise(3.0), 150, 500) * 0.35, 0.5)


def greenhouse_sand_smooth():
    x = band(noise(1.5), 500, 4200) * np.sin(np.linspace(0, np.pi, int(1.5 * RATE))) ** 0.6
    return shape(x * (0.8 + 2.5 * band(noise(1.5), high=7)), 0.1, 0.3)


def greenhouse_study_snip():
    blade = shape(band(noise(0.07), 3500, 12000), 0.045, 0.01) * 0.45
    return mix(0.35, (0, blade, 1), (0.065, ring(4700, METAL, 0.2), 0.22), (0.065, decay(band(noise(0.04), 1500, 8000), 0.012), 1.0), (0.075, decay(band(noise(0.05), 300, 1500), 0.03), 0.5))


def greenhouse_study_leaves():
    return mix(0.9, *[(0.02 + 0.6 * dice.random() ** 1.3, decay(band(noise(0.05), 1800, 7500), dice.uniform(0.01, 0.03)), dice.uniform(0.15, 0.6)) for _ in range(26)])


def greenhouse_crank():
    parts = []
    for i in range(9):
        parts += [(i * 0.085, ring(2300 + 90 * (i % 3), METAL, 0.12), 0.22), (i * 0.085, decay(band(noise(0.03), 900, 5000), 0.012), 0.7)]
    return mix(1.0, *parts, (0.76, ring(3100, BELL, 0.24), 0.25))


def loop_greenhouse_tiny_rain():
    x = band(noise(3.0), 3500, 11000) * 0.16
    for _ in range(260):
        i = dice.integers(0, len(x) - 4000)
        drop = ring(dice.uniform(2600, 6200), GLASS, 0.05) * dice.uniform(0.1, 0.5)
        x[i:i + len(drop)] += drop
    return seamless(x, 0.5)


def greenhouse_press():
    creak = sine(slide(210, 150, 1.3) * (1 + 0.05 * np.sign(sine(23, 1.3))), 1.3) * (0.4 + 0.6 * np.abs(sine(11.5, 1.3)))
    wood = band(creak + 0.8 * noise(1.3) * np.abs(creak), 180, 2600)
    return mix(1.9, (0, shape(wood, 0.08, 0.2), 0.7), (1.35, decay(band(noise(0.2), 70, 700), 0.12), 1.0), (1.35, ring(170, WOOD, 0.3), 0.7))


# Greenhouse: habit

def greenhouse_bell():
    """One bell-shaped flower on C4: a breath, a round tone and a slow shimmer."""
    t = times(4.2)
    f = hertz(60)
    x = 0
    for ratio, loud, fade, beat in ((0.5, .22, 2.6, .5), (1, 1, 2.4, .7), (2, .34, 1.7, 1.1), (2.997, .16, 1.0, 1.7), (4.07, .1, .55, 0), (5.43, .045, .3, 0)):
        x = x + loud * np.exp(-t / fade * 2.6) * (np.sin(2 * np.pi * f * ratio * t) + 0.35 * np.sin(2 * np.pi * (f * ratio + beat) * t))
    x *= np.minimum(t / 0.012, 1)
    puff = decay(band(noise(0.12), 300, 1800), 0.07, 0.01) * 0.12
    x[: len(puff)] += puff
    return shape(room(x, 1.6, 0.22, 3000, tail=False), 0.001, 0.8)


def greenhouse_rustle():
    parts = [(0.02 + 0.5 * dice.random() ** 1.6, decay(band(noise(0.06), 1800, 8000), dice.uniform(0.012, 0.04)), dice.uniform(0.2, 0.8)) for _ in range(34)]
    return shape(mix(0.8, *parts, (0, shape(band(noise(0.6), 900, 4000), 0.12, 0.4), 0.12)), 0.01, 0.2)


def greenhouse_trap():
    return mix(0.4, (0, decay(band(noise(0.1), 500, 3500), 0.03), 0.9), (0.012, decay(sine(slide(260, 120, 0.15, 0.5), 0.15), 0.06), 0.9),
               (0.05, decay(band(noise(0.2), 200, 900), 0.12), 0.3))


def greenhouse_hollow():
    """A knuckle on something large, thick and not quite empty."""
    knock = decay(band(noise(0.05), 200, 1200), 0.02)
    x = mix(1.3, (0, knock, 0.35), (0, decay(sine(slide(92, 74, 1.1, 0.4), 1.1), 0.75, 0.004), 1), (0, decay(sine(148, 0.6), 0.25), 0.35),
            (0.21, decay(sine(slide(80, 66, 0.9, 0.4), 0.9), 0.5, 0.02), 0.22))
    return room(x, 0.7, 0.3, 700)


def greenhouse_phone():
    """An old desk phone, ringing twice, a long way inside something."""
    strike = 0
    t = times(1.7)
    hammer = np.abs(np.sin(2 * np.pi * 10 * t)) ** 3
    for f in (1180, 1490):
        strike = strike + np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.41 * t)
    one = shape(strike * (0.25 + hammer), 0.01, 0.25)
    x = mix(5.2, (0, one, 1), (3.1, one, 0.8))
    return band(room(band(x, 180, 1300), 0.5, 0.5, 900, tail=False), 180, 900, 3)


def greenhouse_queen_bloom():
    """A flower deciding to open: soft breath with a chord inside it."""
    t = times(7)
    x = band(noise(7), 500, 2400) * 0.05
    for i, note in enumerate((64, 71, 76, 78, 83)):
        x += np.sin(2 * np.pi * hertz(note) * t + i) * np.clip((t - i * 0.55) / 1.8, 0, 1) * 0.16 * (1 + 0.25 * np.sin(2 * np.pi * (0.3 + i * 0.09) * t))
    return room(shape(x, 1.2, 3.0), 1.8, 0.35, 3000)


def greenhouse_pick():
    return mix(0.45, (0, decay(band(noise(0.05), 1400, 6000), 0.02), 0.9), (0.08, decay(band(noise(0.25), 1500, 7000), 0.12, 0.02), 0.4),
               (0.2, decay(band(noise(0.05), 1600, 6000), 0.018), 0.6))


def greenhouse_tea_match():
    strike = shape(band(noise(0.35), 1500, 8000) * (0.4 + 0.6 * np.abs(band(noise(0.35), high=40) * 8)), 0.01, 0.12)
    return mix(1.4, (0, strike, 0.6), (0.22, decay(band(noise(1.0), 200, 2600), 0.6, 0.06), 0.8), (0.24, decay(band(noise(0.2), 60, 300), 0.12), 0.7))


def greenhouse_tea_pour():
    """Water into a small vessel, which sounds higher as it fills."""
    n = 2.4
    x = band(noise(n), 900, 6000) * 0.22
    for _ in range(170):
        at = dice.uniform(0.05, n - 0.12)
        f = 420 + 900 * (at / n) ** 1.4 + dice.uniform(-120, 260)
        x += mix(n, (at, decay(sine(slide(f, f * 1.25, 0.06), 0.06), 0.045, 0.004), dice.uniform(0.15, 0.55)))
    return room(shape(x, 0.12, 0.3), 0.4, 0.15)


def greenhouse_tea_clink():
    return mix(0.6, (0, ring(2650, GLASS, 0.4), 0.6), (0.045, ring(3150, GLASS, 0.3), 0.3), (0, decay(band(noise(0.04), 400, 2500), 0.015), 0.4))


def greenhouse_sip():
    x = shape(band(noise(0.42), 1400, 6000), 0.15, 0.08) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * times(0.42)))
    return mix(1.0, (0, x, 0.45), (0.56, decay(sine(slide(240, 130, 0.12), 0.12), 0.07, 0.01), 0.5), (0.7, shape(band(noise(0.28), 500, 2200), 0.08, 0.18), 0.12))


def loop_greenhouse_kettle():
    """Water boiling in copper."""
    x = band(noise(4), 120, 900) * (0.7 + 2.5 * band(noise(4), high=7))
    for _ in range(150):
        f = dice.uniform(240, 700)
        x += mix(4, (dice.uniform(0, 3.9), decay(sine(slide(f, f * 1.6, 0.05), 0.05), 0.035, 0.005), dice.uniform(0.1, 0.5)))
    return seamless(x, 0.5)


def loop_greenhouse_whistle():
    """The kettle's whistle, two reeds a little apart."""
    t = times(4)
    wobble = 7 * np.sin(2 * np.pi * 5.5 * t) + 4 * np.sin(2 * np.pi * 1 * t)
    x = sum(np.sin(2 * np.pi * f * t + wobble * d) * w for f, w, d in ((1568, 1, .05), (1975, .55, .06), (3136, .16, .1)))
    return x * (0.9 + 0.1 * np.sin(2 * np.pi * 3 * t)) + seamless(band(noise(5), 1500, 7000), 1.0) * 0.35


def greenhouse_chime_glass():
    return shape(ring(1318.5, [(1, 1, 1.8), (2.76, .35, .8), (5.4, .14, .3), (0.999, .4, 1.6)], 2.0), 0.001, 0.4)


def greenhouse_chime_bamboo():
    knock = ring(523, [(1, 1, .16), (2.1, .3, .07), (3.9, .15, .03)], 0.35)
    return room(mix(0.4, (0, knock, 1), (0, decay(band(noise(0.04), 400, 2400), 0.012), 0.4)), 0.3, 0.12)


SHORT = 0.7
QUIET = {"loop_greenhouse_rake": 0.45, "loop_greenhouse_tiny_rain": 0.3, "loop_muzak": 0.5, "loop_freezer": 0.4, "loop_greenhouse_whistle": 0.35, "greenhouse_phone": 0.5}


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
