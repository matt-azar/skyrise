#!/usr/bin/env python3
"""Makes the laboratory's sounds: drops, glass, a singing centrifuge and a guinea pig.

  python3 tools/audio/hospital_lab.py         All of them
  python3 tools/audio/hospital_lab.py song    Only those with "song" in their name
"""
import sys

from synth import *

only = sys.argv[1] if len(sys.argv) > 1 else ""


def keep(name, make, peak=0.7, quality=2):
    full = name.replace("loop_", "loop_hospital_lab_") if name.startswith("loop_") else "hospital_lab_" + name
    if only in full:
        save(full, make(), peak, quality)
        print(full)


def blip(low, high, seconds):
    """One bubble or drop: a small rising note."""
    return shape(decay(sine(slide(low, high, seconds, 1.6), seconds), seconds * 0.9), 0.003, 0.01)


def drop():
    return room(mix(0.35, (0, decay(band(noise(0.02), 2000, 8000), 0.008), 0.25), (0.012, blip(620, 1500, 0.07), 1), (0.09, blip(900, 1900, 0.04), 0.3)), 0.35, 0.2)


def hush():
    """A breath over the plate: everything in it agreeing to be quiet."""
    chord = sum(sine(f, 2.4) * a for f, a in ((392, .5), (587, .35), (880, .2), (1174, .1)))
    air = band(noise(2.4), 700, 3000) * .35
    swell = np.sin(np.linspace(0, np.pi, len(air))) ** 1.6
    return room((chord + air) * swell, 1.6, 0.5)


def beat():
    thump = lambda f, n: decay(sine(slide(f * 1.6, f, n), n), n * .8, 0.006)
    return mix(0.5, (0, thump(58, 0.2), 1), (0.17, thump(74, 0.14), 0.6), (0, decay(band(noise(0.03), 900, 3000), 0.01), 0.05))


def heart():
    return mix(1.8, (0.05, beat(), 1), (0.95, beat(), 1))


def cuff():
    """A leather strap drawn through a buckle, and the tongue going home."""
    pull = band(noise(0.45), 500, 3200) * np.sin(np.linspace(0, np.pi, int(0.45 * RATE))) * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * times(0.45)))
    return room(mix(0.8, (0, pull, 0.5), (0.45, ring(2100, METAL, 0.2, 0.01), 0.5), (0.53, decay(band(noise(0.08), 200, 1500), 0.04), 0.9)), 0.3, 0.15)


def shutter():
    click = lambda f: mix(0.12, (0, decay(band(noise(0.05), 1200, 7000), 0.015), 1), (0, ring(f, METAL, 0.12), 0.35))
    whirr = band(noise(0.2), 1500, 4000) * (np.sin(2 * np.pi * 55 * times(0.2)) > 0) * 0.15
    return room(mix(0.6, (0, click(900), 1), (0.05, whirr, 1), (0.25, click(640), 0.9)), 0.3, 0.15)


def glass():
    """A glass struck with a spoon, on the note C. Everything else tunes it."""
    return room(mix(1.8, (0, ring(523.25 * 2, [(1, 1, 1.3), (2.32, 0.3, 0.5), (4.25, 0.14, 0.2), (6.6, 0.06, 0.08)], 1.8), 1), (0, decay(band(noise(0.02), 3000, 9000), 0.006), 0.25)), 1.0, 0.25, 7000)


def please():
    """A small lamp warming: two soft notes, rising."""
    return room(mix(1.0, (0, vibes(76, 0.3, 0.5), 1), (0.16, vibes(83, 0.5, 0.45), 1)), 0.9, 0.3)


def sung(notes, tempo, beats, vibrato=0.006):
    """A motor singing: it slides up to every note and never quite stops humming."""
    beat_long = 60 / tempo
    count = int(beats * beat_long * RATE)
    pitch, loud = np.full(count, hertz(notes[0][1])), np.zeros(count)
    for start, note, long, volume in notes:
        a, z = int(start * beat_long * RATE), min(int((start + long) * beat_long * RATE), count)
        pitch[a:] = hertz(note)
        loud[a:z] = volume * np.minimum(1, np.minimum(np.linspace(0, (z - a) / RATE / 0.06, z - a), np.linspace((z - a) / RATE / 0.12, 0, z - a) + 0.25))
    ease = lambda x, s: lfilter([1 - np.exp(-1 / (s * RATE))], [1, -np.exp(-1 / (s * RATE))], x, zi=[x[0] * np.exp(-1 / (s * RATE))])[0]
    pitch, loud = ease(pitch, 0.035), ease(loud, 0.03)
    t = np.arange(count) / RATE
    pitch = pitch * (1 + vibrato * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t, 1))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    tone = sum(np.sin(phase * k + k) * a for k, a in ((1, 1), (2, .42), (3, .3), (4, .1), (5, .12), (7, .05)))
    whine = np.sin(phase * 8.02) * 0.02
    return (tone * 0.6 + whine + band(noise(count / RATE)[:count], 800, 2500)[:count] * 0.06) * loud


# The tune is ours: up, round and home, with the little turn at the end.
SONG = [(0, 60, 1, .8), (1, 64, .5, .7), (1.5, 67, 1.5, .9), (3, 69, .5, .8), (3.5, 67, .5, .7), (4, 64, 1, .8), (5, 65, .5, .7), (5.5, 69, 1.5, .9), (7, 71, .5, .7), (7.5, 69, .5, .7),
        (8, 67, 1, .9), (9, 72, 1, .9), (10, 71, .5, .8), (10.5, 69, .5, .7), (11, 67, .5, .8), (11.5, 65, .5, .7), (12, 64, .33, .8), (12.33, 65, .33, .7), (12.66, 62, .34, .7), (13, 60, 2.5, .9)]


def song():
    under = [(s, n - 12 if n < 67 else n - 9, l, v * .5) for s, n, l, v in SONG]
    return room(sung(SONG, 132, 16) + sung(under, 132, 16) * 0.5, 1.2, 0.3)


def scale():
    """What it does if you only order it about."""
    return room(sung([(i * .9, 55 + n, .8, .7) for i, n in enumerate((0, 2, 4, 5, 7, 5, 4, 2, 0))], 132, 9, 0.001), 0.8, 0.2)


def wheek():
    """Two whistles, each sliding up: I heard the icebox."""
    def one(low, high, n):
        p = slide(low, high, n, 1.8)
        x = sine(p, n) + sine(p * 2, n) * 0.35 + sine(p * 3, n) * 0.1 + band(noise(n), 1500, 6000) * 0.05
        return shape(x, 0.03, 0.05)
    return room(mix(1.05, (0, one(700, 1900, 0.3), 0.7), (0.38, one(800, 2500, 0.42), 1)), 0.4, 0.15)


def munch():
    return mix(0.9, *[(0.02 + i * 0.14 + dice.uniform(0, 0.02), decay(band(noise(0.09), 1400, 6500), 0.03) * dice.uniform(0.6, 1), 1) for i in range(6)])


def wipe():
    n = 0.9
    strokes = np.abs(np.sin(2 * np.pi * 1.7 * times(n))) ** 0.7
    return room(shape(band(noise(n), 350, 2600) * strokes, 0.02, 0.1), 0.3, 0.12)


def pen():
    """A nib on moving paper, and the clockwork under it."""
    n = 5.0
    scratch = band(noise(n), 2500, 7000) * (0.35 + 0.25 * band(noise(n), None, 7) / 0.02 * 0.2)
    ticks = mix(n, *[(i / 8, ring(1500 + 200 * (i % 2), WOOD, 0.05) * 0.5, 0.5) for i in range(int(n * 8))])
    return seamless(scratch * 0.3 + ticks + band(noise(n), 100, 260) * 0.35, 1.0)


def boil():
    n = 9.0
    out = band(noise(n), 200, 700) * 0.05
    for _ in range(150):
        f = dice.uniform(260, 900)
        out = mix(n, (0, out, 1), (dice.uniform(0, n - 0.2), blip(f, f * dice.uniform(1.4, 2.1), dice.uniform(0.03, 0.09)), dice.uniform(0.15, 0.7)))
    return seamless(out, 1.0)


def still():
    n = 12.0
    out = band(noise(n), 1500, 4000) * 0.012 + band(noise(n), 120, 400) * 0.03
    for i in range(20):
        at = i * 0.55 + dice.uniform(0, 0.25)
        f = dice.choice([523, 587, 659, 784, 880])
        out = mix(n, (0, out, 1), (at, blip(f, f * 1.7, 0.06), 0.6), (at + 0.02, ring(f * 2, GLASS, 0.5), 0.06))
    return seamless(room(out, 0.7, 0.25, tail=False), 1.0)


def hum():
    """Warm, small voices holding one chord."""
    n = 9.0
    t = times(n)
    out = silence(n)
    for f, a in ((110, .8), (165, .5), (220, .5), (277.2, .3), (330, .3), (440, .12)):
        out += np.sin(2 * np.pi * f * t + 0.5 * np.sin(2 * np.pi * dice.integers(2, 6) / 8 * t)) * a * (0.7 + 0.3 * np.sin(2 * np.pi * t * dice.integers(1, 4) / 8))
    return seamless(out, 1.0)


def spin():
    n = 5.0
    t = times(n)
    return seamless(sum(np.sin(2 * np.pi * f * t) * a for f, a in ((98, 1), (196, .5), (294, .2), (588, .1), (1176, .04))) * (0.9 + 0.1 * np.sin(2 * np.pi * 7 * t)) + band(noise(n), 300, 1800) * 0.5, 1.0)


def pig():
    """A small quick heart, under a purr."""
    n = 5.0
    t = times(n)
    purr = band(noise(n), 90, 420) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t))
    hearts = mix(n, *[(i * 0.25, decay(sine(slide(130, 80, 0.09), 0.09), 0.07), 0.45) for i in range(int(n / 0.25))])
    return seamless(purr + hearts, 1.0)


for name, make, peak in (("drop", drop, .6), ("hush", hush, .5), ("beat", beat, .7), ("cuff", cuff, .6), ("shutter", shutter, .6), ("glass", glass, .6), ("please", please, .5), ("song", song, .6), ("scale", scale, .5), ("wheek", wheek, .5), ("munch", munch, .5), ("wipe", wipe, .5),
                         ("loop_heart", heart, .7), ("loop_pen", pen, .4), ("loop_boil", boil, .5), ("loop_still", still, .45), ("loop_hum", hum, .4), ("loop_spin", spin, .5), ("loop_pig", pig, .5)):
    keep(name, make, peak)
