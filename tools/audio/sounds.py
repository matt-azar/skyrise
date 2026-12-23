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


def greenhouse_drawer():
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


def greenhouse_plink():
    t = times(0.35)
    drop = np.sin(2 * np.pi * (900 * t + 1400 * t * t)) * np.exp(-t * 18)
    return room(mix(0.5, (0.0, decay(band(noise(0.02), 2000, 8000), 0.004), 0.3), (0.012, drop, 0.9)), 0.9, 0.3)


def loop_greenhouse_hose():
    x = band(noise(2.6), 900, 8500) * (0.8 + 0.2 * band(noise(2.6), high=9) * 6)
    return seamless(x + band(noise(2.6), 200, 700) * 0.4, 0.5)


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
