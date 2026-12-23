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
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4, "loop_greenhouse_whistle": 0.35, "greenhouse_phone": 0.5}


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
