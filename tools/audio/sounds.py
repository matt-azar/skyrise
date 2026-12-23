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


SHORT = 0.7
QUIET = {"aquarium_suckers": 0.35, "aquarium_jar_twist": 0.35, "loop_aquarium_jelly": 0.5, "loop_muzak": 0.5, "loop_freezer": 0.4}


def pop():
    return room(decay(band(noise(0.3), 400, 9000), 0.02), 0.4, 0.25)


def flush():
    x = band(noise(5.0), 150, 2600)
    t = np.linspace(0, 5, len(x))
    return room(x * np.minimum(t * 4, 1) * (np.exp(-((t - 1.0) / 1.1) ** 2) + 0.25 * (t > 1) * np.exp(-(t - 1) / 1.6)), 0.5, 0.2)


def loop_dryer():
    t = np.arange(int(3.0 * RATE)) / RATE
    return seamless(band(noise(3.0), 200, 3500) + 0.25 * np.sin(2 * np.pi * 240 * t) + 0.12 * np.sin(2 * np.pi * 480 * t), 0.4)


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name not in ("main", "under")]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, SHORT))
            print("made", name)


if __name__ == "__main__":
    main()
