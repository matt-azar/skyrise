#!/usr/bin/env python3
"""Makes the sounds in art/sounds that are not recordings.

  tools/audio/sounds.py           Make whatever is missing
  tools/audio/sounds.py gumball   Make these again

Needs numpy, scipy, soundfile and ffmpeg. Each function's name is its file's
name. Names that start with loop_ repeat without a seam.
"""
import sys

from office80_wire import over_wire, typed_key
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


def loop_escalator():
    t = times(4)
    x = band(noise(4), 60, 420) * 0.8 + sine(98, 4) * 0.12 + sine(147, 4) * 0.06
    return seamless(x * (0.8 + 0.2 * np.sin(2 * np.pi * 1.5 * t)), 0.4)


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


# Aquarium: soft

def loop_aquarium_jelly():
    """A wet finger on a glass rim, D4. The columns play it at seven speeds."""
    seconds, f = 7.0, 293.66
    t = times(seconds)
    out = silence(seconds)
    # Whole numbers of turns, so that it repeats without a seam.
    for ratio, loud in [(0.5, 0.16), (1, 1), (2, 0.3), (3, 0.13), (4.02, 0.05), (6.01, 0.02)]:
        for side in (-1, 1):
            turns = round(f * ratio * seconds) + side * (1 if ratio < 3 else 2)
            breath = 1 + 0.22 * np.sin(2 * np.pi * round(3 * ratio ** 0.3) * t / seconds + ratio * 2 + side)
            out += np.sin(2 * np.pi * turns * t / seconds + dice.uniform(0, 6)) * loud * breath * 0.5
    air = seamless(band(noise(seconds + 1), 280, 900), 1.0)[: len(out)]
    air = np.pad(air, (0, len(out) - len(air)))
    return out + air * 0.012


def aquarium_jelly_touch():
    f, t = 293.66, times(2.6)
    x = sum(np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) * a for r, a, d in [(1, 1, 2.0), (2, 0.5, 2.8), (3.98, 0.2, 5), (6.1, 0.06, 9)])
    return room(shape(x, 0.03, 0.5), 1.6, 0.35, 3000)


def aquarium_jar_twist():
    x = band(noise(0.7), 700, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * times(0.7) + 3 * np.sin(9 * times(0.7)))) ** 3
    return room(band(shape(x, 0.15, 0.25), 200, 1800), 0.5, 0.4, 1500)


def aquarium_jar_pop():
    t = times(0.3)
    return room(decay(np.sin(2 * np.pi * (180 * t + 380 * t ** 2)), 0.12) + decay(band(noise(0.3), 300, 1500), 0.05) * 0.4, 0.6, 0.4, 1800)


def aquarium_suckers():
    """One after another letting go of the glass."""
    def pop(pitch):
        t = times(0.06)
        return decay(np.sin(2 * np.pi * pitch * (t + 6 * t ** 2)), 0.03, 0.004)
    return mix(1.1, *[(0.04 + 0.055 * i + dice.uniform(0, 0.03), pop(dice.uniform(420, 900)), dice.uniform(0.3, 1)) for i in range(14)])


# Aquarium: well

def under(x, high=900, seconds=2.2, wet=0.9):
    """As heard through a lot of water."""
    return band(room(band(x, high=high), seconds, wet, high), 25)


def loop_aquarium_well_winch():
    t = times(4)
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((48, 1), (96, 0.6), (144, 0.35), (192, 0.12))) * (0.85 + 0.15 * np.sin(2 * np.pi * 3 * t))
    teeth = play(lambda n, s, l: ring(n, METAL, 0.12, 0.05) * l, [(i * 0.5, 620 + 40 * (i % 3), 0.2, 0.16 + 0.06 * (i % 4 == 0)) for i in range(32)], 240, 16)[: len(t)]
    return hum * 0.45 + teeth + seamless(band(noise(5), 200, 900), 1.0)[: len(t)] * 0.12


def loop_aquarium_well_deep():
    t = times(16)
    x = sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * k * t / 16)) * a for f, a, k in ((36, 1, 1), (54.5, 0.5, 2), (72.25, 0.25, 3), (108.5, 0.08, 1)))
    x *= 0.7 + 0.3 * np.sin(2 * np.pi * 2 * t / 16)
    wash = seamless(band(noise(18), 60, 420), 2.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * t / 16 + 1))
    return x * 0.4 + wash * 0.9


def aquarium_well_creak():
    n = 2.6
    pitch = slide(92, 61, n, 0.6) * (1 + 0.05 * band(noise(n), high=6) * 30)
    x = sum(sine(pitch * k, n) / k for k in (1, 2.03, 3.1, 4.4)) * (0.35 + 0.65 * np.abs(band(noise(n), high=9)) * 40).clip(0, 1.4)
    return under(shape(x, 0.5, 1.2), 700)


def aquarium_well_knock():
    one = mix(1.2, (0, decay(sine(slide(95, 58, 0.5, 0.4), 0.5), 0.35), 1), (0, decay(band(noise(0.08), 100, 700), 0.05), 0.5), (0.01, ring(148, METAL, 0.8), 0.18))
    return under(mix(4.6, (0, one, 0.9), (1.25, one, 1), (2.6, one, 0.8)), 800)


def aquarium_well_tap():
    return under(mix(0.7, (0, ring(410, GLASS, 0.3), 0.6), (0, decay(band(noise(0.05), 300, 1200), 0.03), 0.6)), 1500, 1.0, 0.5)


def aquarium_well_splash():
    x = decay(band(noise(1.6), 250, 2600), 0.9, 0.03) * (0.6 + 6 * np.abs(band(noise(1.6), high=18)))
    drops = [(0.3 + 1.1 * dice.random(), decay(sine(slide(500 + 500 * dice.random(), 1100, 0.06), 0.06), 0.04), 0.25) for _ in range(12)]
    return room(mix(2.0, (0, x, 0.8), (0, decay(sine(slide(170, 60, 0.4), 0.4), 0.3), 0.7), *drops), 1.4, 0.35)


def aquarium_well_drip():
    drop = lambda f: decay(sine(slide(f, f * 1.9, 0.09), 0.09), 0.06)
    return room(mix(1.6, (0, drop(520), 0.8), (0.42, drop(640), 0.6), (0.7, drop(480), 0.7), (1.2, drop(560), 0.4)), 1.4, 0.5)


def aquarium_well_song():
    """Something long, going by. It bends down, and then almost answers itself."""
    n = 8.0
    t = times(n)
    pitch = 58 + 22 * np.exp(-((t - 1.6) / 1.1) ** 2) - 9 * np.clip((t - 4.2) / 3, 0, 1) + 0.8 * np.sin(2 * np.pi * 3.1 * t)
    x = sum(sine(pitch * k, n) * a for k, a in ((1, 1), (2, 0.5), (3, 0.28), (4.01, 0.12), (6.02, 0.05)))
    swell = np.exp(-((t - 2.0) / 1.3) ** 2) + 0.75 * np.exp(-((t - 5.4) / 1.2) ** 2)
    return under(x * swell, 600, 3.0, 1.2)


def aquarium_well_stop():
    return under(mix(1.6, (0, decay(sine(slide(120, 42, 0.5, 0.5), 0.5), 0.45), 1), (0, ring(230, METAL, 1.0), 0.4), (0.18, ring(180, METAL, 0.9), 0.25)), 1200, 1.6, 0.5)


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


def aquarium_helmet_knock():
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


# Aquarium: pool

def _sway(seconds, turns, low=0.0, phase=0.0):
    """Swells between `low` and 1, whole turns only, so it loops."""
    t = times(seconds)
    return low + (1 - low) * (0.5 - 0.5 * np.cos(2 * np.pi * turns * t / seconds + phase))


def _wrap(length, *placed):
    """Like mix, but what runs past the end comes back at the start."""
    n = int(length * RATE)
    out = np.zeros(n)
    for start, x, loud in placed:
        np.add.at(out, (int(start * RATE) + np.arange(len(x))) % n, x * loud)
    return out


def _blip(pitch, seconds, rise=1.35):
    """One bubble or drop: a note that bends upward as it closes."""
    return decay(sine(slide(pitch, pitch * rise, seconds, 0.7), seconds), seconds * 0.7, 0.003)


def _far(x, seconds=3.0, bright=1800, wet=0.6):
    """The sea's own echo, wrapped round for a loop."""
    return echo_loop(x, seconds, wet, bright)


def aquarium_dip():
    parts = [(0.01 + dice.random() * 0.22, _blip(dice.uniform(420, 1100), 0.09), dice.uniform(0.2, 0.6)) for _ in range(9)]
    return mix(0.6, (0, decay(band(noise(0.3), 300, 1800), 0.16, 0.01), 0.7), *parts)


def aquarium_pool_drip():
    return mix(0.5, (0, _blip(980, 0.09, 1.5), 1), (0.07, _blip(1500, 0.05, 1.4), 0.35), (0.0, decay(band(noise(0.02), 2000, 6000), 0.006), 0.3))


def aquarium_tape():
    return mix(0.7, (0, decay(band(noise(0.06), 300, 2500), 0.03), 1), (0.05, ring(210, WOOD, 0.2), 0.7), (0.08, decay(sine(slide(20, 95, 0.5), 0.5), 0.5, 0.1), 0.3))


def aquarium_pool_ratchet():
    return mix(0.2, (0, ring(1900, METAL, 0.12), 0.3), (0, decay(band(noise(0.04), 900, 4500), 0.012), 1))


def loop_aquarium_lap():
    x = seamless(band(noise(7), 180, 900), 1.0) * _sway(6, 5, 0.12) * _sway(6, 2, 0.4)
    drops = [(dice.random() * 6, _blip(dice.uniform(380, 900), 0.1), dice.uniform(0.02, 0.09)) for _ in range(26)]
    return x * 0.5 + _wrap(6, *drops)


def loop_aquarium_filter():
    t = times(5)
    hum = sum(np.sin(2 * np.pi * f * t + f) * a for f, a in ((60, 1), (120, 0.55), (180, 0.16), (240, 0.12), (59.8, 0.3)))
    return hum * 0.45 + seamless(band(noise(6), 90, 420), 1.0) * 0.5 + seamless(band(noise(6), 700, 1800), 1.0) * 0.06


def loop_aquarium_bubbles():
    parts = []
    for _ in range(17): # They come in strings.
        start, pitch = dice.random() * 7, dice.uniform(260, 620)
        for k in range(dice.integers(2, 8)):
            parts.append((start + k * dice.uniform(0.05, 0.13), _blip(pitch * dice.uniform(0.85, 1.3), 0.12), dice.uniform(0.2, 0.8)))
    return band(_wrap(7, *parts), high=1700) + seamless(band(noise(8), 150, 500), 1.0) * 0.05


def loop_aquarium_drips():
    parts = [(at, _blip(p, 0.08, 1.5), a) for at, p, a in ((0.4, 900, 0.8), (2.1, 1240, 0.4), (3.7, 760, 0.7), (4.0, 1500, 0.25), (6.2, 980, 0.6), (7.9, 640, 0.9), (8.2, 1320, 0.2))]
    return _far(_wrap(9, *parts), 2.6, 3200, 0.9)


def loop_aquarium_deep():
    t = times(10)
    x = sum(np.sin(2 * np.pi * f * t + f) * a * _sway(10, k, 0.35, f) for f, a, k in ((41, 1, 1), (54.9, 0.7, 2), (61.5, 0.5, 1), (82.1, 0.4, 3), (110.2, 0.18, 2)))
    groan = shape(sine(slide(96, 71, 3.2), 3.2) + 0.4 * sine(slide(192, 142, 3.2), 3.2), 1.2, 1.6)
    return x + _far(_wrap(10, (4.5, groan, 0.35)), 3, 500) + seamless(band(noise(11), 30, 160), 1.0) * 1.2


def loop_aquarium_sea():
    x = seamless(band(noise(7), 120, 5000, 1), 1.0) * _sway(6, 1, 0.75)
    return band(x, high=2600, order=1)


def loop_aquarium_whale():
    def moan(notes, seconds, wobble=0.0):
        pitch = np.interp(np.linspace(0, 1, int(seconds * RATE)), np.linspace(0, 1, len(notes)), notes)
        pitch = pitch * (1 + wobble * np.sin(2 * np.pi * 7 * times(seconds)))
        x = sum(sine(pitch * k, seconds) / k ** 1.4 for k in (1, 2, 3, 4))
        return shape(x, 0.25, 0.4)
    song = [(0.2, moan([180, 210, 340, 520, 480], 1.9), 0.8), (2.6, moan([420, 380, 260, 150], 2.2, 0.01), 0.9), (5.3, moan([620, 760, 690, 900], 0.9), 0.5),
            (6.5, moan([610, 740, 700, 930], 0.9), 0.5), (7.8, moan([240, 170, 130, 115], 2.4, 0.03), 1.0)]
    return _far(_wrap(11, *song), 3.5, 1500, 0.8)


def loop_aquarium_shrimp():
    snaps = [(dice.random() * 4, decay(band(noise(0.012), 2500, 14000), 0.002, 0.0002), dice.random() ** 3 + 0.05) for _ in range(620)]
    return _wrap(4, *snaps)


def loop_aquarium_ferry():
    t = times(8)
    beat = np.maximum(np.sin(2 * np.pi * 4.5 * t), 0) ** 2
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((36, 0.8), (72, 1), (108, 0.7), (144, 0.6), (216, 0.35), (288, 0.2)))
    wash = seamless(band(noise(9), 90, 900), 1.0) * (0.35 + 0.9 * beat)
    horn = shape(sum(sine(147 * k, 1.7) / k for k in (1, 2, 3, 4, 5)) + sum(sine(185 * k, 1.7) / k for k in (1, 2, 3)), 0.12, 0.4)
    return x * (0.45 + 0.25 * beat) * 0.6 + wash * 0.9 + _far(_wrap(8, (4.4, horn, 0.2)), 3, 900, 0.9)


def loop_aquarium_rain():
    drops = [(dice.random() * 5, _blip(dice.uniform(1800, 5200), 0.02, 1.1), dice.random() ** 2 * 0.7) for _ in range(420)]
    return seamless(band(noise(6), 1500, 9000), 1.0) * 0.3 + band(_wrap(5, *drops), high=8000)


def loop_aquarium_dolphins():
    parts = []
    for start, count, slow, fast in ((0.1, 34, 0.05, 0.012), (2.4, 60, 0.03, 0.006), (4.9, 26, 0.06, 0.02)):
        at = start
        for k in range(count):
            parts.append((at, decay(band(noise(0.006), 5000, 15000), 0.0015, 0.0001), 1.6 * (0.4 + 0.6 * k / count)))
            at += slow + (fast - slow) * k / count
    for start, a, b, c in ((1.5, 6200, 10500, 7400), (3.9, 9800, 6800, 11800), (6.0, 7000, 12500, 9000)):
        n = 0.75
        pitch = np.interp(np.linspace(0, 1, int(n * RATE)), [0, 0.55, 1], [a, b, c])
        parts.append((start, shape(sine(pitch, n), 0.12, 0.2), 0.32))
    return _far(_wrap(7, *parts), 1.2, 9000, 0.35)


def loop_aquarium_ice():
    parts = []
    for start, high, low, long, loud in ((0.3, 3200, 380, 0.5, 0.8), (1.9, 2600, 300, 0.7, 0.5), (4.4, 4200, 420, 0.45, 0.9), (4.9, 3600, 400, 0.5, 0.5), (7.6, 2900, 340, 0.8, 0.7)):
        parts.append((start, decay(sine(low + (high - low) * np.exp(-times(long) * 11), long), long, 0.004), loud)) # High notes arrive first.
    creak = np.repeat(dice.uniform(150, 260, 40), int(0.05 * RATE))
    groan = shape(sine(band(creak, high=8) + 60, 2.0) + 0.5 * sine(band(creak, high=8) * 2 + 130, 2.0), 0.4, 0.8)
    return _far(_wrap(9, *parts, (2.6, groan, 0.35), (5.8, groan[::-1], 0.3)), 3.5, 3000, 0.7)


def loop_aquarium_lift():
    """The building's own elevator, as the harbor hears it."""
    pitch = np.interp(times(10), [0, 1.2, 2.6, 6.6, 8.0, 10], [46, 46, 118, 118, 46, 46])
    level = np.interp(times(10), [0, 1.1, 1.8, 6.8, 8.0, 10], [0, 0, 1, 1, 0, 0])
    x = sum(sine(pitch * k, 10) * a for k, a in ((1, 1), (2, 0.6), (3, 0.35), (5, 0.15))) * level
    ticks = [(1.9 + i * 0.36, ring(420, WOOD, 0.1), 0.35) for i in range(14)]
    bell = ring(1046, [(1, 1, 1.2), (2.4, 0.3, 0.5)], 1.6)
    knocks = [(0.9, ring(140, WOOD, 0.2), 0.9), (8.1, ring(120, WOOD, 0.25), 1.0), (9.3, ring(95, WOOD, 0.3), 0.8)]
    return band(_far(_wrap(10, (0, x, 0.5), *ticks, *knocks, (8.5, bell, 0.3)), 2, 900, 0.6), high=1500)


def loop_aquarium_heart():
    """Very slow, very large."""
    def beat(low, loud):
        n = 0.5
        x = sum(sine(slide(low * k * 1.4, low * k, n, 0.4), n) * a for k, a in ((1, 1), (2, 0.6), (3, 0.25)))
        return decay(x, 0.36, 0.02) * loud
    x = _wrap(9.6, *[(s + t, beat(p, a), 1) for s in (0.3, 3.5, 6.7) for t, p, a in ((0, 34, 1), (0.46, 41, 0.7))])
    # An echo from the far side of something.
    return x + band(np.roll(x, int(0.21 * RATE)), high=70) * 0.35 + band(np.roll(x, int(0.9 * RATE)), high=50) * 0.2 + seamless(band(noise(10.6), 20, 90), 1.0) * 0.1


def loop_aquarium_piano():
    """Slow and wet, from a room with nobody in it."""
    tune = [(0, 69, 2, 0.6), (0, 45, 4, 0.5), (2, 72, 1, 0.5), (3, 71, 1, 0.45), (4, 64, 3, 0.55), (4, 40, 4, 0.45), (7, 62, 1, 0.35), (8, 65, 2, 0.55), (8, 41, 4, 0.5),
            (10, 64, 1, 0.4), (11, 60, 1, 0.4), (12, 59, 3, 0.5), (12, 40, 4, 0.45), (15, 64, 0.8, 0.3)]
    x = play(piano, tune, 76, 16)
    t, span = np.arange(len(x)) / RATE, len(x) / RATE
    x = np.interp((t + 0.004 * np.sin(2 * np.pi * 5 * t / span)) % span, t, x)
    return band(_far(x, 3.0, 1200, 0.8), 90, 1300)


def loop_aquarium_counting():
    """Somebody counts to five. There is no reason they stop there."""
    said = [
        [(0.00, 290, 700, 2200, 0.5, 0, 0), (0.09, 420, 900, 2300, 0.9, 0, 0), (0.2, 640, 1190, 2390, 1, 0, 0), (0.32, 500, 1400, 2450, 0.7, 0, 0), (0.42, 280, 1600, 2600, 0.35, 0, 0), (0.55, 280, 1600, 2600, 0, 0, 0)],
        [(0.00, 300, 1700, 2600, 0, 0.9, 3500), (0.05, 310, 1500, 2400, 0.3, 0.3, 3000), (0.12, 310, 1000, 2240, 1, 0, 0), (0.3, 300, 870, 2240, 0.9, 0, 0), (0.48, 300, 870, 2240, 0, 0, 0)],
        [(0.00, 300, 1200, 2400, 0, 0.35, 5000), (0.1, 310, 1060, 1400, 0.4, 0.2, 5000), (0.18, 320, 1200, 1700, 0.9, 0, 0), (0.28, 270, 2200, 2950, 1, 0, 0), (0.45, 270, 2290, 3010, 0.8, 0, 0), (0.6, 270, 2290, 3010, 0, 0, 0)],
        [(0.00, 400, 900, 2300, 0, 0.3, 4000), (0.1, 500, 850, 2350, 0.5, 0.15, 4000), (0.2, 570, 840, 2410, 1, 0, 0), (0.36, 500, 1200, 1750, 0.8, 0, 0), (0.55, 480, 1300, 1700, 0, 0, 0)],
        [(0.00, 500, 1000, 2300, 0, 0.3, 4000), (0.1, 650, 1050, 2400, 0.6, 0.1, 4000), (0.2, 740, 1090, 2440, 1, 0, 0), (0.36, 420, 1950, 2600, 0.8, 0, 0), (0.46, 300, 1300, 2300, 0.35, 0.12, 4000), (0.6, 300, 1200, 2300, 0, 0, 0)],
    ]
    placed = []
    for number, word in enumerate(said):
        long = word[-1][0] * 1.25
        t = times(long)
        f1, f2, f3, loud, hiss, high = (np.interp(t, [k[0] * 1.25 for k in word], [k[c] for k in word]) for c in range(1, 7))
        base = 118 * (1.04 - 0.14 * t / long) * (1 + 0.006 * np.sin(2 * np.pi * 4.7 * t))
        x = 0
        for k in range(1, 30):
            f = base * k
            x = x + sine(f, long) * sum(a / (1 + ((f - m) / w) ** 2) for m, w, a in ((f1, 70, 1), (f2, 95, 0.55), (f3, 140, 0.25))) / k ** 0.35
        breath = band(noise(long), max(high.max() * 0.7, 500), min(max(high.max() * 1.6, 900), 12000)) * hiss * 0.5
        placed.append((0.4 + number * 1.45, x[: len(t)] * loud + breath[: len(t)], 1))
    return band(_far(_wrap(9.5, *placed), 2.2, 1600, 0.45), 180, 2600)
# Office 1986: computer

def office80_term_key():
    return mix(0.11, (0, decay(band(noise(0.04), 1800, 7500), 0.009), 1), (0.004, decay(sine(420, 0.05), 0.02), 0.5),
               (0.055, decay(band(noise(0.04), 900, 4200), 0.012), 0.35))


def office80_term_return():
    return mix(0.2, (0, decay(band(noise(0.06), 900, 5000), 0.018), 1), (0.004, decay(sine(230, 0.08), 0.035), 0.8),
               (0.09, decay(band(noise(0.05), 700, 3200), 0.018), 0.5))


def office80_term_beep():
    return shape(sine(780, 0.16) + 0.25 * sine(1560, 0.16), 0.004, 0.03)


def office80_toggle():
    return mix(0.14, (0, decay(band(noise(0.03), 2200, 9000), 0.006), 1), (0.012, ring(1900, METAL, 0.1), 0.5), (0.012, decay(sine(300, 0.05), 0.02), 0.6))


def office80_panel_button():
    return mix(0.2, (0, decay(band(noise(0.04), 500, 3000), 0.012), 1), (0.01, decay(sine(190, 0.06), 0.03), 0.8), (0.1, decay(band(noise(0.03), 900, 4000), 0.008), 0.4))


def office80_cabinet_latch():
    return room(mix(0.35, (0, decay(band(noise(0.06), 300, 2600), 0.03), 1), (0.03, ring(410, METAL, 0.3), 0.35), (0.11, decay(sine(95, 0.12), 0.07), 0.9)), 0.3, 0.1)


def office80_tape_load():
    """A pump starts, and two columns swallow a loop of tape each."""
    air = band(noise(2.2), 300, 4500) * np.interp(times(2.2), [0, 0.3, 0.9, 1.6, 2.2], [0, 0.5, 1, 0.45, 0])
    pump = sine(slide(60, 118, 2.2, 0.4), 2.2) * np.interp(times(2.2), [0, 0.2, 1.8, 2.2], [0, 0.6, 0.5, 0])
    return mix(2.3, (0, air, 0.5), (0, pump, 0.4), (0.75, decay(band(noise(0.15), 120, 900), 0.08), 1.2), (1.05, decay(band(noise(0.15), 120, 900), 0.08), 1.1), (1.7, office80_panel_button(), 0.6))


def loop_office80_tape_run():
    """Vacuum, and reels that start and stop in jerks."""
    length = 8.0
    air = seamless(band(noise(length + 1), 500, 3800), 1.0) * 0.22
    t = times(length)
    hum = (np.sin(2 * np.pi * 60 * t) + 0.5 * np.sin(2 * np.pi * 120 * t)) * 0.1
    jerks, at = [], 0.1
    while at < length - 0.5:
        long = dice.uniform(0.07, 0.3)
        whir = shape(sine(slide(dice.uniform(170, 230), dice.uniform(320, 460), long), long) + 0.8 * band(noise(long), 700, 3000), 0.015, 0.03)
        jerks += [(at, whir, 0.22), (at, decay(sine(110, 0.06), 0.03), 0.5), (at + long, decay(band(noise(0.05), 300, 1800), 0.02), 0.55)]
        at += long + dice.choice([0.05, 0.09, 0.16, 0.42])
    return air + hum + mix(length, *jerks)


def loop_office80_tape_rewind():
    t = times(3)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((420, .5), (840, .3), (1261, .12), (120, .4)))
    return x * (1 + 0.2 * np.sin(2 * np.pi * 14 * t)) * 0.4 + seamless(band(noise(3.5), 600, 5000), 0.5) * 0.5


def loop_office80_tape_music():
    """Hold music: a small electric organ, a long way down a telephone."""
    tune = [(0, 67, 1.5), (1.5, 69, .5), (2, 71, 1), (3, 74, 2), (6, 72, 1), (7, 71, 1), (8, 69, 2), (10, 67, 1), (11, 64, 3), (15, 66, 1),
            (16, 67, 1.5), (17.5, 69, .5), (18, 71, 1), (19, 76, 2), (22, 74, 1), (23, 71, 1), (24, 72, 2), (26, 69, 1), (27, 67, 4)]
    chords = [(55, (59, 62)), (55, (59, 62)), (57, (60, 64)), (52, (55, 59)), (55, (59, 62)), (52, (55, 59)), (50, (54, 60)), (55, (59, 62)),
              (55, (59, 62)), (55, (59, 62))]
    notes = [(b, n, l * .95, .6) for b, n, l in tune]
    back = []
    for bar, (root, upper) in enumerate(chords[:10]):
        back += [(bar * 3, root - 12, .9, .6)] + [(bar * 3 + k, n, .35, .3) for k in (1, 2) for n in upper]
    x = play(organ, notes, 116, 33) + play(organ, [n for n in back if n[0] < 30], 116, 33)
    t = np.arange(len(x)) / RATE
    x = np.interp((t + 0.0016 * np.sin(2 * np.pi * 11 * t / t[-1])) % t[-1], t, x)
    return band(np.tanh(x * 1.5), 350, 2800, 3)


def loop_office80_tape_voices():
    """A man dictating, through a wall, with the words worn off."""
    length = 9.0
    t = times(length)
    out, at = silence(length), 0.3
    while at < length - 1.6:
        for _ in range(int(dice.integers(3, 8))):
            long = dice.uniform(0.09, 0.24)
            if at + long > length - 0.6:
                break
            pitch = dice.uniform(92, 128)
            buzz = sum(sine(slide(pitch * k, pitch * k * dice.uniform(0.9, 1.05), long), long) / k for k in range(1, 12))
            vowel = dice.uniform(320, 720)
            out = out + mix(length, (at, shape(band(buzz, vowel * 0.8, vowel * 1.3) + 0.5 * band(buzz, 1000, 1500), 0.02, 0.04), dice.uniform(.6, 1)))
            at += long + dice.uniform(0.01, 0.05)
        at += dice.uniform(0.35, 1.0)
    return band(out, 180, 1300) + 0.02 * band(noise(length), 400, 3000)


def loop_office80_mainframe():
    """Fans and transformers. Long enough not to be caught repeating."""
    t = times(10)
    x = sum(np.sin(2 * np.pi * f * t + f) * a for f, a in ((60, .8), (120, 1), (180, .35), (240, .4), (360, .2), (590.5, .05), (591.2, .05)))
    x = x * (1 + 0.06 * np.sin(2 * np.pi * 0.3 * t))
    return x * 0.3 + seamless(band(noise(11), 150, 2200), 1.0) * 0.55


def loop_office80_printer():
    """Eight lines a second: a hammer bank, then a step of the paper."""
    parts = []
    for i in range(16):
        at = i / 8
        long = dice.uniform(0.05, 0.085)
        bank = band(noise(long), 900, 6500) * (0.55 + 0.45 * np.sign(sine(620, long)))
        parts += [(at, shape(bank, 0.002, 0.012), dice.uniform(0.7, 1.0)), (at + 0.09, decay(sine(150, 0.03), 0.02), 0.8), (at + 0.09, decay(band(noise(0.03), 1500, 5000), 0.012), 0.5)]
    t = times(2)
    return mix(2, *parts) + 0.12 * np.sin(2 * np.pi * 120 * t)


def office80_form_feed():
    return mix(0.7, (0, shape(band(noise(0.45), 700, 5000) * (0.6 + 0.4 * np.sign(sine(46, 0.45))), 0.03, 0.05), 0.7), (0.47, decay(sine(120, 0.08), 0.04), 1), (0.47, decay(band(noise(0.08), 400, 2500), 0.03), 0.8))


def office80_tear():
    x = mix(0.4, *[(0.01 * i + dice.random() * 0.006, decay(band(noise(0.03), 1500, 9000), 0.009), 0.5 + 0.5 * dice.random()) for i in range(32)])
    return x + 0.25 * shape(band(noise(0.4), 2000, 8000), 0.02, 0.1)


def office80_disk_start():
    t = 3.5
    return shape(sine(slide(20, 118, t, 0.6), t) * 0.6 + sine(slide(60, 480, t, 0.6), t) * 0.2 + band(noise(t), 200, 2500) * np.linspace(0, 0.5, int(t * RATE)), 0.05, 0.4)


def loop_office80_disk():
    """Fourteen inch platters, and heads that cannot sit still."""
    length = 6.0
    t = times(length)
    spin = 0.4 * np.sin(2 * np.pi * 118 * t) + 0.14 * np.sin(2 * np.pi * 480 * t) + seamless(band(noise(length + 1), 200, 2500), 1.0) * 0.45
    seeks, at = [], 0.2
    while at < length - 0.4:
        for _ in range(int(dice.integers(1, 7))):
            seeks += [(at, decay(band(noise(0.05), 200, 1600), 0.018), dice.uniform(0.4, 0.9)), (at, decay(sine(dice.uniform(85, 140), 0.05), 0.03), 0.7)]
            at += dice.uniform(0.045, 0.1)
        at += dice.uniform(0.2, 0.9)
    return spin + mix(length, *[s for s in seeks if s[0] < length - 0.15])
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
# Office 1986: tubes

def office80_tube_flap():
    return mix(0.35, (0, decay(band(noise(0.05), 700, 4500), 0.02), 0.6), (0.05, ring(640, METAL, 0.25), 0.5), (0.05, decay(band(noise(0.08), 150, 1500), 0.03), 0.9))


def _air(seconds, low, high, bend=1.0):
    """Air through a pipe: noise whose pitch slides from low to high."""
    out, steps = silence(seconds), 9
    t = np.linspace(0, 1, len(out)) ** bend * (steps - 1)
    for i in range(steps):
        pitch = low * (high / low) ** (i / (steps - 1))
        out += band(noise(seconds)[: len(out)], pitch * 0.75, pitch * 1.35) * np.clip(1 - np.abs(t - i), 0, 1)
    return out


def _rattle(seconds, start=9, end=20, loud=0.5):
    """Brass and felt knocking along the inside of a tube."""
    parts, at = [], 0.02
    while at < seconds - 0.05:
        parts.append((at, ring(dice.uniform(500, 900), WOOD, 0.08) + ring(dice.uniform(1700, 2600), GLASS, 0.08) * 0.35, loud * dice.uniform(0.3, 1)))
        at += dice.uniform(0.6, 1.4) / (start + (end - start) * at / seconds)
    return mix(seconds, *parts)


def office80_tube_send():
    gulp = decay(sine(slide(75, 210, 0.22, 0.6), 0.22), 0.16) * 1.1
    air = _air(1.7, 260, 2600, 0.7) * np.interp(np.linspace(0, 1, int(1.7 * RATE)), [0, 0.12, 0.3, 1], [0, 1, 0.8, 0])
    return room(mix(1.8, (0, gulp, 1), (0.02, air, 2.2), (0.15, _rattle(1.4, 8, 26) * np.linspace(1, 0, int(1.4 * RATE)), 0.6)), 0.5, 0.15)


def office80_tube_arrive():
    n = int(0.75 * RATE)
    return mix(0.8, (0, _air(0.75, 1900, 320) * np.linspace(0, 1, n) ** 2, 2.2), (0, _rattle(0.75, 26, 14) * np.linspace(0.1, 1, n), 0.7))


def office80_tube_thud():
    return mix(0.6, (0, decay(sine(slide(130, 62, 0.2, 0.5), 0.2), 0.14), 1.1), (0, decay(band(noise(0.12), 120, 1400), 0.05), 0.8),
               (0.012, ring(1450, GLASS, 0.3), 0.14), (0.11, ring(880, METAL, 0.25), 0.12), (0.16, decay(band(noise(0.08), 200, 1800), 0.03), 0.3))


def office80_tube_bell():
    return mix(1.6, (0, ring(1560, BELL, 1.4), 0.8), (0, decay(band(noise(0.02), 2000, 6000), 0.006), 0.4))


def office80_tube_open():
    squeak = sine(slide(420, 640, 0.16) * (1 + 0.03 * np.sign(sine(52, 0.16))), 0.16) * 0.12 + band(noise(0.16), 900, 2600) * 0.35
    return mix(0.7, (0, shape(squeak, 0.03, 0.04), 0.8), (0.2, shape(squeak[::-1], 0.03, 0.04), 0.7), (0.42, decay(sine(slide(240, 520, 0.07), 0.07), 0.05), 1), (0.42, decay(band(noise(0.1), 500, 3500), 0.04), 0.5))


def office80_tube_key():
    return mix(0.22, (0, decay(band(noise(0.03), 900, 4000), 0.012), 0.8), (0.03, ring(420, WOOD, 0.12), 1), (0.045, decay(band(noise(0.03), 1500, 5000), 0.01), 0.4))


def office80_tube_tear():
    x = band(noise(0.32), 1400, 8000) * (0.4 + 0.6 * (dice.random(int(0.32 * RATE)) > 0.985))
    return shape(x * np.linspace(0.5, 1, len(x)) ** 2, 0.01, 0.04)


def office80_tube_pencil():
    return shape(band(noise(0.09), 1800, 6500) * (0.6 + 0.4 * sine(31, 0.09)), 0.02, 0.04)


def loop_office80_tube_run():
    x = band(noise(2.6), 260, 1500) * (0.8 + 0.8 * band(noise(2.6), high=7)) * 0.9 + _rattle(2.6, 15, 15, 0.45)
    return seamless(x, 0.4)


def loop_office80_mail_cart():
    t = times(3.4)
    roll = band(noise(3.4), 60, 420) * (0.7 + 0.3 * np.sin(2 * np.pi * 2.5 * t))
    bump = mix(3.4, *[(0.1 + i * 0.4, ring(230, METAL, 0.12), 0.25) for i in range(8)])
    squeal = sine(1480 + 60 * np.sin(2 * np.pi * 2.5 * t), 3.4) * np.clip(np.sin(2 * np.pi * 2.5 * t) - 0.55, 0, 1) * 0.22
    return seamless(roll * 1.2 + bump + squeal, 0.6)
# Office 1986: archive

def office80_drawer_open():
    run = band(noise(0.42), 180, 1500) * np.interp(times(0.42), [0, 0.04, 0.3, 0.42], [0, 1, 0.5, 0]) * (1 + 0.4 * np.sin(2 * np.pi * 38 * times(0.42)))
    return mix(0.6, (0, run, 0.7), (0.0, ring(2300, METAL, 0.12), 0.05), (0.36, ring(210, WOOD, 0.2), 0.5))


def office80_drawer_close():
    run = band(noise(0.3), 180, 1300) * np.interp(times(0.3), [0, 0.05, 0.3], [0, 0.6, 0.9])
    return mix(0.6, (0, run, 0.5), (0.29, ring(150, WOOD, 0.25), 1.0), (0.29, decay(band(noise(0.1), 300, 2500), 0.03), 0.5), (0.32, ring(2100, METAL, 0.12), 0.06))


def office80_card_flip():
    return mix(0.16, (0, decay(band(noise(0.06), 1500, 6500), 0.03), 0.7), (0.045, decay(band(noise(0.08), 700, 4200), 0.025), 1.0))


def office80_box_slide():
    t = times(0.55)
    return shape(band(noise(0.55), 160, 2200) * np.interp(t, [0, 0.08, 0.35, 0.55], [0.2, 1, 0.7, 0]) * (0.75 + 0.25 * band(noise(0.55), high=14) * 20), 0.01, 0.08)


def office80_box_lid():
    return mix(0.4, (0, shape(band(noise(0.2), 500, 3600), 0.05, 0.1), 0.5), (0.17, decay(band(noise(0.15), 90, 700), 0.06), 1.4), (0.18, decay(band(noise(0.1), 900, 3000), 0.02), 0.5))


def office80_tube_start():
    """A starter ticking, the tube pinging, and the ballast catching."""
    ping = ring(3100, GLASS, 0.3)
    parts = [(0.0, ring(900, METAL, 0.1), 0.5), (0.21, ping, 0.3), (0.35, ping, 0.2), (0.57, ping, 0.35), (0.78, ping, 0.25)]
    buzz = shape(band(np.sign(sine(120, 0.25)), 200, 3000), 0.01, 0.2)
    return mix(1.15, *parts, (0.0, decay(band(noise(0.05), 1500, 8000), 0.01), 0.6), (0.8, buzz, 0.1))


def office80_relay_clack():
    return mix(0.25, (0, ring(420, METAL, 0.15), 0.35), (0, decay(band(noise(0.06), 500, 5000), 0.015), 1.0), (0.035, decay(band(noise(0.06), 300, 2500), 0.02), 0.6))


def loop_office80_tube_hum():
    t = times(3)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .3), (120, 1), (240, .5), (360, .3), (480, .2), (720, .12), (1200, .05)))
    return x + seamless(band(noise(4), 3000, 7000), 1.0) * 0.06


def loop_office80_carriage_roll():
    t = times(4)
    low = seamless(band(noise(5), 45, 260), 1.0)
    grit = seamless(band(noise(5), 700, 2600), 1.0)
    return low * 2.2 * (1 + 0.25 * np.sin(2 * np.pi * 3 * t)) + grit * 0.25 * (1 + 0.6 * np.sin(2 * np.pi * 6 * t))


def office80_carriage_stop():
    return mix(0.7, (0, decay(band(noise(0.3), 50, 420), 0.18), 2.0), (0.0, ring(170, METAL, 0.5), 0.5), (0.05, ring(410, METAL, 0.3), 0.15))


def office80_ladder_step():
    return mix(0.35, (0, ring(180, WOOD, 0.25), 1.0), (0.0, decay(band(noise(0.1), 200, 1800), 0.03), 0.5), (0.11, shape(sine(slide(520, 610, 0.12), 0.12) * band(noise(0.12), high=60) * 14, 0.03, 0.05), 0.12))
# Office 1986: film

def _click(pitch=1.0, body=180):
    return mix(0.2, (0, decay(band(noise(0.06), 1500 * pitch, 7000), 0.012), 1), (0.004, decay(sine(body * pitch, 0.12), 0.04), 0.5), (0.03, decay(band(noise(0.05), 900, 4000), 0.012), 0.35))


def _whir(seconds, low, high, tooth):
    """A small motor and its gears, from one speed to another and back."""
    n = int(seconds * RATE)
    rise = np.interp(np.linspace(0, 1, n), [0, 0.15, 0.8, 1], [low, high, high, low])
    x = np.sign(sine(rise, seconds)) * 0.12 + sine(rise * 2.01, seconds) * 0.2
    return shape(band(x, 120, 2600) + band(noise(seconds), 1800, 6000) * 0.1 * (1 + np.sin(2 * np.pi * np.cumsum(rise * tooth) / RATE)), 0.06, 0.15)


_click.__module__ = _whir.__module__ = "parts"  # So main() does not take them for sounds.


def office80_reader_switch():
    return _click()


def office80_film_box():
    return mix(0.45, (0, shape(band(noise(0.16), 500, 3800), 0.03, 0.08), 0.5), (0.14, decay(band(noise(0.1), 150, 1600), 0.05), 1), (0.19, ring(900, METAL, 0.2), 0.12))


def office80_film_thread():
    flaps = [(0.95 + i * 0.05 * 0.96 ** i, decay(band(noise(0.04), 900, 5200), 0.016), 0.5 - i * 0.02) for i in range(16)]
    return mix(3.4, (0, _click(0.7, 120), 0.9), (0.28, ring(1300, METAL, 0.3), 0.25), (0.5, _click(1.2), 0.7), (0.72, shape(band(noise(0.3), 2500, 8000), 0.05, 0.1), 0.35),
               *flaps, (1.7, _click(0.9), 0.6), (1.75, _whir(1.6, 60, 190, 0.31), 0.9))


def office80_film_end():
    slaps = [(0.75 + i * 0.075 * 1.07 ** i, decay(band(noise(0.06), 600, 4200), 0.025), 0.8 * 0.88 ** i) for i in range(12)]
    return mix(2.4, (0, _whir(0.9, 120, 260, 0.31), 0.7), *slaps)


def loop_office80_film_wind():
    t = times(2)
    gear = np.sign(np.sin(2 * np.pi * 95 * t)) * 0.18 + np.sin(2 * np.pi * 190 * t) * 0.2 + np.sin(2 * np.pi * 47.5 * t) * 0.3
    tick = np.maximum(np.sin(2 * np.pi * 24 * t), 0) ** 12
    hiss = seamless(band(noise(2.5), 1500, 6500), 0.5)
    return band(gear, 80, 3000) + hiss * (0.12 + 0.5 * tick)


def loop_office80_reader_fan():
    t = times(4)
    return seamless(band(noise(5), 140, 1300), 1.0) * 0.6 + np.sin(2 * np.pi * 120 * t) * 0.09 + np.sin(2 * np.pi * 60 * t) * 0.06


def office80_film_print():
    roll = shape(band(noise(1.3), 700, 4200) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 21 * times(1.3)))), 0.05, 0.2)
    return mix(3.0, (0, _click(0.8), 1), (0.12, ring(520, METAL, 0.3), 0.3), (0.2, _whir(2.4, 50, 130, 0.2), 0.8), (0.25, shape(sine(3100, 0.5), 0.1, 0.3), 0.05),
               (0.9, roll, 0.5), (2.35, decay(band(noise(0.2), 400, 3000), 0.08), 0.5), (2.6, _click(0.6, 110), 0.6))


def office80_film_drawer_open():
    roll = band(noise(0.5), 200, 2600) * np.linspace(0.4, 1, int(0.5 * RATE)) * (0.7 + 0.3 * np.sin(2 * np.pi * 46 * times(0.5)))
    return mix(0.95, (0, _click(0.6, 140), 0.7), (0.04, shape(roll, 0.03, 0.06), 0.4), (0.46, ring(260, METAL, 0.4), 0.6), (0.47, decay(band(noise(0.1), 200, 1800), 0.05), 0.7))


def office80_film_drawer_shut():
    roll = band(noise(0.32), 200, 2600) * (0.7 + 0.3 * np.sin(2 * np.pi * 60 * times(0.32)))
    return mix(0.95, (0, shape(roll, 0.04, 0.02), 0.4), (0.31, ring(190, METAL, 0.5), 0.9), (0.31, decay(band(noise(0.15), 120, 1500), 0.07), 1), (0.36, _click(0.7), 0.3))


def office80_slide_change():
    """Down, across, and the next one drops: the sound of every meeting of 1986."""
    clunk = mix(0.3, (0, decay(band(noise(0.12), 140, 1700), 0.045), 1), (0, decay(sine(slide(170, 85, 0.15), 0.15), 0.07), 0.9), (0.01, ring(640, METAL, 0.2), 0.18))
    return mix(0.95, (0, _click(0.8), 0.5), (0.05, clunk, 0.75), (0.17, shape(band(noise(0.16), 900, 3600), 0.02, 0.05), 0.22), (0.36, clunk, 1.0), (0.42, _click(0.6, 130), 0.4))


def loop_office80_projector_fan():
    t = times(4)
    blades = 1 + 0.12 * np.sin(2 * np.pi * 29 * t)
    return seamless(band(noise(5), 180, 2400), 1.0) * blades * 0.6 + np.sin(2 * np.pi * 118 * t) * 0.12 + np.sin(2 * np.pi * 59 * t) * 0.1 + np.sin(2 * np.pi * 236 * t) * 0.03


def office80_slide_beep():
    return shape(sine(1000, 0.32), 0.008, 0.03) * 0.8


def office80_projector_switch():
    return mix(1.6, (0, _click(0.6, 110), 1), (0.05, shape(band(noise(1.4), 180, 2000), 0.9, 0.3), 0.25), (0.1, ring(2600, GLASS, 0.3), 0.08))
# Office 1986: voice

def office80_phone_ring():
    x = silence(2.6)
    for i in range(38):
        gong, part = (1420, BELL) if i % 2 else (1130, BELL)
        x += mix(2.6, (0.02 + i * 0.05, ring(gong, part, 0.7), 0.5), (0.02 + i * 0.05, decay(band(noise(0.02), 1500, 6000), 0.006), 0.15))
    return band(x, 500)


def loop_office80_dial_tone():
    return sine(350, 2.0) + sine(440, 2.0)


def office80_ringback():
    return shape(band((sine(440, 1.8) + sine(480, 1.8)) + noise(1.8) * 0.03, 300, 3000), 0.01, 0.03)


def office80_busy():
    x = shape(sine(480, 0.5) + sine(620, 0.5), 0.005, 0.01)
    return mix(4.0, *[(i, x, 1) for i in range(4)])


def office80_reorder():
    x = shape(sine(480, 0.25) + sine(620, 0.25), 0.005, 0.01)
    return mix(3.0, *[(i * 0.5, x, 1) for i in range(6)])


def office80_hook():
    return mix(0.3, (0, decay(band(noise(0.08), 500, 3500), 0.02), 1), (0.05, ring(260, WOOD, 0.2), 0.8), (0.09, decay(band(noise(0.05), 1500, 6000), 0.01), 0.5))


def office80_connect():
    return mix(0.5, (0, decay(band(noise(0.05), 300, 2600), 0.012), 1), (0.03, shape(band(noise(0.4), 500, 2600), 0.02, 0.35), 0.10), (0.06, decay(sine(190, 0.1), 0.03), 0.5))


def office80_line_key():
    return mix(0.16, (0, decay(band(noise(0.04), 900, 5000), 0.01), 1), (0.012, ring(520, WOOD, 0.12), 0.7), (0.075, decay(band(noise(0.03), 1500, 7000), 0.006), 0.4))


def office80_beep():
    return shape(sine(1000, 0.7), 0.005, 0.02)


def office80_someone():
    """The room, and somebody in it: cloth, a step, a breath let go."""
    breath = shape(band(noise(1.6), 400, 2200), 0.7, 0.8)
    step = mix(0.3, (0, decay(band(noise(0.2), 60, 400), 0.09), 1), (0.03, decay(band(noise(0.1), 800, 3000), 0.03), 0.15))
    cloth = shape(band(noise(0.7), 1200, 5000), 0.3, 0.35)
    return mix(6.5, (0, band(noise(6.5), 90, 700), 0.10), (0.9, cloth, 0.05), (1.7, step, 0.7), (2.5, step, 0.9), (3.7, breath, 0.12)) * np.minimum(np.minimum(times(6.5), 6.5 - times(6.5)) * 4, 1)


def loop_office80_static():
    crackle = band((dice.random(int(5 * RATE)) > 0.9996) * 1.0, 800, 7000) * 14
    whine = sine(2300, 5) * 0.03 * (1 + sine(0.4, 5))
    return seamless(band(noise(5), 300, 6500) * (0.7 + band(noise(5), high=3) * 6) + crackle + whine, 0.6)


def office80_chimes():
    """The numbers station's call sign: Vesper Mutual's jingle, on a music box."""
    return room(mix(5.0, *[(s, ring(hertz(n), GLASS, 1.2), 0.6) for s, n in ((0, 84), (0.5, 88), (1.0, 91), (1.5, 89), (2.25, 86), (3.0, 84))]), 0.8, 0.2)


def office80_tape_key():
    return mix(0.35, (0, decay(band(noise(0.06), 250, 2500), 0.03), 1), (0.03, ring(340, WOOD, 0.2), 0.9), (0.06, ring(900, METAL, 0.15), 0.25))


def office80_tape_stop():
    return mix(0.4, (0, ring(300, WOOD, 0.2), 1), (0.07, decay(band(noise(0.06), 400, 4000), 0.02), 0.9), (0.14, ring(210, WOOD, 0.2), 0.5))


def office80_tape_in():
    rattle = [(0.03 * i, decay(band(noise(0.03), 1500, 6000), 0.008), 0.4) for i in range(4)]
    return mix(0.8, *rattle, (0.2, ring(700, WOOD, 0.1), 0.6), (0.42, decay(band(noise(0.1), 200, 2000), 0.05), 1), (0.45, ring(240, WOOD, 0.2), 1))


def loop_office80_rewind():
    t = times(1.5)
    chatter = band(np.sign(np.sin(2 * np.pi * 46 * t)), 400, 3500) * 0.25
    return (sum(np.sin(2 * np.pi * f * t) * a for f, a in ((820, 0.5), (1640, 0.25), (412, 0.3))) * (1 + 0.2 * np.sin(2 * np.pi * 4 * t))
            + chatter + seamless(band(noise(1.9), 1200, 6000), 0.4) * 0.5)


def loop_office80_cassette_run():
    t = times(2)
    return seamless(band(noise(2.5), 1500, 8000), 0.5) * 0.35 + np.sin(2 * np.pi * 120 * t) * 0.3 + decay(band(noise(2), 300, 1500), 0.02) * 0.3


def office80_tick():
    return mix(0.12, (0, ring(2100, WOOD, 0.08), 0.7), (0.004, decay(band(noise(0.03), 2000, 8000), 0.005), 1), (0.05, ring(1500, WOOD, 0.05), 0.35))


def office80_glass_tap():
    return mix(0.4, (0, ring(1250, GLASS, 0.3), 0.5), (0, decay(band(noise(0.03), 700, 3000), 0.01), 1), (0.16, ring(1250, GLASS, 0.3), 0.4), (0.16, decay(band(noise(0.03), 700, 3000), 0.01), 0.8))


def office80_buzzer():
    x = band(np.sign(sine(118, 0.75)) * (1 + 0.3 * sine(59, 0.75)), 150, 3200)
    return shape(x, 0.005, 0.04)


def office80_room_reception():
    bells = band(office80_phone_ring(), 500, 2500)
    wrapper = [(5.2 + 0.09 * i + dice.random() * 0.05, decay(band(noise(0.08), 2500, 8000), 0.02), 0.25 + 0.3 * dice.random()) for i in range(14)]
    return over_wire(room(mix(8.0, (0.2, bells, 0.6), (3.0, bells * (times(2.6) < 0.7), 0.6), (3.8, office80_hook(), 0.8), *wrapper), 0.7, 0.3))


def office80_room_brandt():
    putt = mix(0.4, (0, ring(780, WOOD, 0.2), 1), (0, ring(1900, METAL, 0.2), 0.3))
    roll = band(noise(4.2), 120, 900) * np.linspace(1, 0.35, int(4.2 * RATE)) * (1 + 0.5 * sine(slide(17, 6, 4.2), 4.2))
    cup = [(6.0 + d, ring(620, WOOD, 0.15), 0.8 * 0.7 ** i) for i, d in enumerate((0, 0.12, 0.2, 0.26, 0.3))]
    return over_wire(room(mix(8.0, (1.2, putt, 1), (1.3, roll, 0.35), *cup), 0.4, 0.2))


def office80_room_typing():
    parts = []
    for typist, quits in enumerate((3.2, 4.4, 5.6, 6.6, 7.5)):
        at = dice.random() * 0.3
        while at < quits:
            parts.append((at, typed_key(), dice.uniform(0.35, 0.8)))
            at += dice.uniform(0.08, 0.2) if dice.random() < 0.93 else 0.5
        if typist % 2 == 0:
            parts.append((quits - 0.5, ring(2300, BELL, 0.6), 0.35))
    return over_wire(room(mix(9.5, *parts), 0.6, 0.3))


def office80_room_computer():
    hum = sum(sine(f, 9) * a for f, a in ((60, 0.3), (120, 0.5), (400, 0.12), (803, 0.08)))
    burst = shape(band(noise(0.16), 1200, 5000) + sine(1050, 0.16) * 0.4, 0.004, 0.02)
    lines = [(1.0 + i * 0.2 + (1.4 if i > 11 else 0), burst, 0.6) for i in range(20)]
    spin = shape(sine(slide(300, 620, 1.2), 1.2) + band(noise(1.2), 800, 3000) * 0.4, 0.2, 0.3)
    return over_wire(mix(9, (0, hum + band(noise(9), 200, 2500) * 0.35, 0.3), (6.6, spin, 0.3), (8.0, spin[::-1], 0.3), *lines))


def office80_room_archive():
    step = mix(0.3, (0, decay(band(noise(0.2), 70, 900), 0.07), 1), (0.02, decay(band(noise(0.1), 1500, 4000), 0.02), 0.3))
    walk = [(2.4 + i * 0.62, step, 0.12 * 1.33 ** i) for i in range(8)]
    drawer = shape(band(noise(1.0), 200, 1800) * (1 + 0.4 * sine(38, 1.0)), 0.1, 0.05)
    return over_wire(room(mix(9, (0.2, drawer, 0.35), (1.2, ring(170, METAL, 0.5), 0.6), *walk, (8.0, shape(band(noise(0.9), 500, 2400), 0.4, 0.45), 0.25)), 1.4, 0.45))


def office80_room_here():
    return over_wire(room(mix(7, (0.3, office80_buzzer(), 0.35), (2.6, mix(0.3, (0, decay(band(noise(0.2), 70, 700), 0.08), 1)), 0.6), (3.5, shape(band(noise(1.3), 500, 2200), 0.6, 0.6), 0.10)), 0.6, 0.3))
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


def office80_ratchet_tick():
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
# Office 1986: brandt

def office80_putt():
    return mix(0.25, (0, ring(1650, WOOD, 0.2), 1), (0, decay(band(noise(0.05), 1500, 7000), 0.012), 0.7), (0.002, ring(3900, METAL, 0.2), 0.15))


def office80_cup_drop():
    knocks = [(0.03 + 0.075 * i ** 0.8, ring(560 + 90 * dice.random(), WOOD, 0.2), 0.9 * 0.62 ** i) for i in range(6)]
    return room(mix(0.7, (0, decay(sine(slide(210, 120, 0.12), 0.12), 0.09), 0.8), *knocks), 0.25, 0.3, 1800)


def office80_cup_lip():
    return mix(0.3, (0, ring(880, WOOD, 0.2), 0.8), (0.03, ring(960, WOOD, 0.2), 0.5), (0.075, ring(820, WOOD, 0.2), 0.3))


def office80_ball_tock():
    return mix(0.2, (0, ring(720, WOOD, 0.18), 1), (0, decay(band(noise(0.05), 300, 2500), 0.02), 0.5))


def office80_ball_return():
    """A little motor, then the spring that throws the ball."""
    t = times(1.1)
    motor = (np.sign(sine(slide(70, 128, 1.1, 0.4), 1.1)) * 0.3 + band(noise(1.1), 400, 2600) * 0.3) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * t))
    return mix(1.6, (0, shape(band(motor, 120, 3000), 0.08, 0.06), 0.5), (1.08, decay(band(noise(0.1), 200, 2600), 0.05), 1), (1.08, ring(150, METAL, 0.5), 0.9), (1.1, ring(410, METAL, 0.4), 0.3))


def loop_office80_ball_roll():
    return seamless(band(noise(2.6), 90, 620) * (0.8 + band(noise(2.6), high=16) * 5), 0.5)


def office80_dial_tick():
    return mix(0.06, (0, decay(band(noise(0.03), 2500, 9000), 0.006), 1), (0.001, ring(3400, METAL, 0.05), 0.25))


def office80_dial_catch():
    return mix(0.16, (0, decay(band(noise(0.05), 700, 4000), 0.015), 1), (0.004, ring(1150, METAL, 0.15), 0.6))


def office80_safe_locked():
    return mix(0.35, (0, ring(230, METAL, 0.3), 0.8), (0, decay(band(noise(0.08), 200, 1800), 0.03), 1), (0.09, ring(260, METAL, 0.2), 0.4))


def office80_safe_bolts():
    slab = lambda f: mix(0.7, (0, ring(f, METAL, 0.6), 0.7), (0, decay(band(noise(0.1), 100, 1500), 0.05), 1))
    slide_in = shape(band(noise(0.28), 700, 3500), 0.05, 0.05) * 0.35
    return room(mix(1.2, (0, slide_in, 1), (0.26, slab(118), 1), (0.33, slab(96), 0.8)), 0.4, 0.2, 2500)


def office80_safe_door():
    groan = sine(slide(92, 71, 1.0), 1.0) * (0.4 + 0.6 * np.abs(band(noise(1.0), high=30)) * 5) + band(noise(1.0), 200, 900) * 0.3
    return mix(1.3, (0, shape(band(groan, 60, 1400), 0.12, 0.3), 1))


def office80_cradle():
    return mix(0.2, (0, ring(4100, METAL, 0.18), 1), (0, ring(6300, GLASS, 0.1), 0.3), (0, decay(noise(0.01), 0.004), 0.4))


def office80_desk_card_flip():
    return mix(0.14, (0, decay(band(noise(0.1), 900, 6000), 0.035), 1), (0.045, decay(band(noise(0.05), 500, 3000), 0.015), 0.9))


def office80_pull_chain():
    return mix(0.32, *[(0.012 * i, decay(band(noise(0.02), 3500, 9000), 0.006), 0.25) for i in range(6)], (0.09, ring(1900, METAL, 0.1), 0.7),
               (0.09, decay(band(noise(0.04), 900, 5000), 0.012), 1), (0.17, decay(band(noise(0.03), 1500, 6000), 0.008), 0.6))


def office80_desk_drawer_open():
    rail = shape(band(noise(0.42), 180, 1600), 0.05, 0.1) * (0.7 + 0.3 * sine(31, 0.42))
    return mix(0.65, (0, decay(band(noise(0.04), 300, 2500), 0.02), 0.5), (0.02, rail, 0.6), (0.42, ring(170, WOOD, 0.2), 1))


def office80_desk_drawer_close():
    rail = shape(band(noise(0.3), 180, 1600), 0.04, 0.05)
    return mix(0.6, (0, rail, 0.5), (0.28, ring(130, WOOD, 0.3), 1), (0.28, decay(band(noise(0.08), 100, 1400), 0.04), 0.9))


def office80_desk_pour():
    """The note climbs as the glass fills."""
    n = 1.7
    t = times(n)
    glug = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(slide(7, 10, n)) / RATE)
    x = sine(slide(430, 900, n), n) * 0.25 * band(noise(n), high=25) * 8 + band(noise(n), 700, 4500) * 0.5
    return shape(x * glug, 0.06, 0.18)


def office80_glass():
    return mix(0.7, (0, ring(2300, GLASS, 0.6), 1), (0.012, ring(2920, GLASS, 0.4), 0.3))


def office80_tongs_ice():
    return mix(0.8, (0, ring(3100, METAL, 0.12), 0.25), (0.3, ring(2500, GLASS, 0.4), 1), (0.37, ring(3050, GLASS, 0.3), 0.6), (0.46, ring(2700, GLASS, 0.3), 0.35))


def office80_siphon():
    return shape(band(noise(1.0), 1600, 9000) * (0.8 + 0.2 * band(noise(1.0), high=30) * 6), 0.02, 0.25)


def office80_club_swing():
    rush = noise(0.5)
    bell = np.exp(-((times(0.5) - 0.24) / 0.085) ** 2)
    return band(rush, 350, 1500) * bell + band(noise(0.5), 1500, 4000) * bell ** 3 * 0.7


def office80_clock_tick():
    return room(mix(0.2, (0, ring(980, WOOD, 0.12), 1), (0, decay(band(noise(0.03), 1200, 5000), 0.007), 0.7), (0.012, ring(210, WOOD, 0.15), 0.8)), 0.2, 0.25, 1600)


def office80_clock_wind():
    return mix(1.5, *[(0.065 * i + (0.2 if i > 9 else 0), decay(band(noise(0.03), 800, 5000), 0.01) + ring(620, METAL, 0.03) * 0.4, 0.6 + 0.3 * dice.random()) for i in range(19)])


def office80_clock_stop():
    return room(mix(1.8, (0, shape(band(noise(0.5), 300, 1500), 0.2, 0.1), 0.2), (0.5, ring(196, BELL, 1.3), 0.7)), 0.7, 0.3)


def office80_desk_glass_tap():
    return mix(0.2, (0, ring(1350, GLASS, 0.08), 0.7), (0, decay(band(noise(0.03), 400, 3000), 0.012), 1), (0.13, ring(1300, GLASS, 0.06), 0.5))


def office80_crumple():
    return shape(mix(0.75, *[(0.6 * dice.random(), decay(band(noise(0.05), 1200 + 1500 * dice.random(), 9000), 0.006 + 0.02 * dice.random()), 0.2 + 0.8 * dice.random()) for _ in range(75)]), 0.03, 0.1)


def office80_paper_hit():
    return mix(0.18, (0, decay(band(noise(0.1), 500, 5000), 0.02), 1), (0.02, decay(band(noise(0.1), 1500, 7000), 0.03), 0.5))


def office80_paper_in():
    return mix(0.5, (0, decay(band(noise(0.1), 500, 5000), 0.03), 0.7), (0.0, ring(420, METAL, 0.4), 0.6), (0.07, ring(390, METAL, 0.3), 0.3))


def loop_office80_steel_roll():
    return seamless(band(noise(2.4), 380, 2400) * (0.75 + band(noise(2.4), high=22) * 5) + band(noise(2.4), 90, 240) * 0.7, 0.4)


def office80_steel_tick():
    return mix(0.08, (0, ring(2100, WOOD, 0.06), 1), (0, ring(5200, METAL, 0.05), 0.2))


def office80_maze_drop():
    return mix(0.7, (0, ring(800, WOOD, 0.1), 0.6), (0.11, ring(330, WOOD, 0.2), 1), (0.24, ring(350, WOOD, 0.2), 0.5), (0.3, shape(band(noise(0.35), 250, 1100), 0.02, 0.25), 0.3))


def office80_slosh():
    return mix(0.6, (0, shape(band(noise(0.22), 250, 1300), 0.08, 0.1), 1), (0.24, shape(band(noise(0.25), 250, 1100), 0.08, 0.12), 0.9), (0.3, decay(sine(slide(240, 480, 0.1), 0.1), 0.08), 0.25))


def loop_office80_globe():
    return seamless(band(noise(2.6), 250, 900) * 0.4 + band(sine(38, 2.6) * noise(2.6), 100, 700) * 0.5, 0.6)


def office80_chalk():
    return mix(0.22, (0, decay(band(noise(0.05), 900, 5000), 0.012), 0.8), (0.015, shape(band(noise(0.15), 2500, 8000), 0.02, 0.05), 0.35))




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


# Aquarium: keepers

def aquarium_plop():
    drop = sine(slide(260, 720, 0.09, 0.6), 0.09)
    return room(mix(0.9, (0, decay(band(noise(0.25), 300, 2600), 0.14), 0.5), (0.03, decay(drop, 0.08), 0.9), (0.16, decay(sine(slide(380, 900, 0.07), 0.07), 0.06), 0.5),
                    (0.27, decay(sine(slide(300, 640, 0.06), 0.06), 0.05), 0.3)), 0.7, 0.3, 2500)


def aquarium_hatch():
    return mix(0.7, (0, ring(410, METAL, 0.5), 0.5), (0.0, decay(band(noise(0.08), 300, 3000), 0.04), 0.7), (0.09, ring(560, METAL, 0.4), 0.35))


def aquarium_chop():
    return mix(0.3, (0, decay(band(noise(0.05), 1500, 7000), 0.015), 0.5), (0.012, ring(230, WOOD, 0.2), 1), (0.012, decay(band(noise(0.1), 200, 1500), 0.04), 0.5))


def loop_aquarium_squeak():
    t = times(2.4)
    wander = 1 + 0.05 * np.sin(2 * np.pi * t * 5 / 1.6) + 0.02 * np.sin(2 * np.pi * t * 15 / 1.6)
    x = sine(1450 * wander, 2.4) * 0.5 + sine(2900 * wander, 2.4) * 0.2 + sine(4350 * wander, 2.4) * 0.1
    return seamless(x * (0.55 + 0.45 * sine(31.25, 2.4)) + band(noise(2.4), 1200, 6000) * 0.35, 0.8)


def loop_aquarium_pump():
    """One slow stroke every two seconds, with the motor under it."""
    t = times(4)
    x = np.sin(2 * np.pi * 50 * t) * 0.4 + np.sin(2 * np.pi * 100 * t) * 0.22 + np.sin(2 * np.pi * 150 * t) * 0.08
    swish = seamless(band(noise(5), 250, 1400), 1.0)
    x += swish * (0.35 + 0.35 * np.sin(2 * np.pi * 0.5 * t) ** 3)
    for i in range(4):
        x += mix(4, (i + 0.1, decay(band(noise(0.2), 60, 420), 0.13), 0.9 if i % 2 else 0.5), (i + 0.16, ring(190, METAL, 0.3), 0.06))
    return x


def loop_aquarium_hum():
    """A water main on one note, 110 hertz, so three of them can make a chord."""
    t = times(4)
    x = sum(np.sin(2 * np.pi * 110 * n * t) * a for n, a in ((1, 1), (2, .5), (3, .28), (4, .12), (5, .08)))
    x *= 1 + 0.12 * np.sin(2 * np.pi * 0.5 * t)
    return x * 0.4 + seamless(band(noise(5), 180, 700), 1.0) * 0.12


def aquarium_chord():
    notes = [(0, 45, 1), (0.12, 57, .8), (0.24, 61, .7), (0.36, 64, .7), (0.5, 69, .5), (0.62, 73, .35)]
    x = mix(3.2, *[(s, ring(hertz(n), [(1, 1, 2.4), (2, .35, 1.4), (3, .12, .8), (4.1, .05, .4)], 2.6), l) for s, n, l in notes])
    return room(x, 1.6, 0.4, 3000)


def aquarium_thunder():
    x = band(noise(4.5), 25, 240) * np.interp(times(4.5), [0, .15, .5, 1.1, 1.5, 2.2, 4.5], [0, 1, .5, .85, .4, .5, 0])
    return room(x * 1.0, 1.5, 0.4, 600)


def aquarium_knock():
    one = ring(145, [(1, 1, 0.5), (2.3, .6, .35), (3.9, .4, .25), (6.1, .2, .12)], 0.8)
    return room(mix(1.5, (0, one, 1), (0.28, one, 0.8)), 1.2, 0.35, 1600)


def aquarium_valve():
    x = sine(slide(310, 420, 0.45), 0.45) * 0.3 + sine(slide(640, 830, 0.45), 0.45) * 0.2
    return shape(x * (0.5 + 0.5 * sine(43, 0.45)) + band(noise(0.45), 500, 2600) * 0.3, 0.04, 0.2)


def aquarium_dial():
    ticks = [(0.12 + i * 0.075, decay(band(noise(0.03), 1200, 5000), 0.012), 0.7) for i in range(9)]
    return mix(1.0, (0, decay(band(noise(0.1), 700, 3000), 0.08), 0.5), *ticks, (0.84, ring(900, METAL, 0.12), 0.4))


def aquarium_ringing():
    """What the caller hears: two rings, far away."""
    one = shape((sine(440, 0.8) + sine(480, 0.8)) * 0.4, 0.02, 0.05)
    return band(mix(3.4, (0, one, 1), (1.9, one, 1)), 300, 2800)


def aquarium_phone_bell():
    hits = [(i * 0.05, ring(1250 if i % 2 else 1570, METAL, 0.35), 0.35) for i in range(24)]
    return room(mix(1.8, *hits), 0.8, 0.25)


def aquarium_shutter():
    return mix(0.2, (0, decay(band(noise(0.06), 700, 3500), 0.02), 1), (0.05, ring(700, METAL, 0.12), 0.35))


SHORT = 0.7
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4, "aquarium_suckers": 0.35, "aquarium_jar_twist": 0.35,
         "loop_aquarium_jelly": 0.5, "loop_aquarium_hum": 0.4, "loop_aquarium_squeak": 0.4,
         "loop_greenhouse_rake": 0.45, "loop_greenhouse_tiny_rain": 0.3, "loop_greenhouse_whistle": 0.35, "greenhouse_phone": 0.5,
         "loop_office80_mainframe": 0.45, "loop_office80_tape_voices": 0.5, "loop_office80_tape_music": 0.5, "loop_office80_disk": 0.5}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name not in ("main", "under") and not name.startswith("_")]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, SHORT), 0 if name.startswith("loop_aquarium_") else 2)
            print("made", name)


if __name__ == "__main__":
    main()
