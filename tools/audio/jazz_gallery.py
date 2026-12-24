#!/usr/bin/env python3
"""Sounds of the gallery, the telephone booths and the washrooms at the Lull.

  tools/audio/jazz_gallery.py [NAME ...]      makes the missing ones, or those named

"The Lull" is the club's own tune (tools/audio/jazz_club_tunes.py).
"""
import sys

from synth import *

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
TUNE = "G4:3 Bb4 D5:4 | C5:3 Bb4 Ab4:2 F4:2 | Bb4:3 D5 F5:4 | E5:3 D5 Db5:2 Bb4:2 | C5:3 Ab4 F4:4 | B4:3 Ab4 F4:4 | G4:2 C5:2 Bb4:2 F4:2 | Eb4:6 r:2"
# Bass note and chord for each half bar.
CHORDS = [("Eb2", "G3 Bb3 D4"), ("Bb2", "G3 Bb3 D4"), ("F2", "Ab3 C4 Eb4"), ("Bb2", "Ab3 C4 D4"), ("G2", "F3 Bb3 D4"), ("D2", "F3 Bb3 D4"), ("C2", "E3 Bb3 Db4"), ("G2", "E3 Bb3 Db4"),
          ("F2", "Ab3 C4 Eb4"), ("C3", "Ab3 C4 Eb4"), ("Ab2", "Ab3 B3 F4"), ("Eb2", "Ab3 B3 F4"), ("Eb2", "G3 Bb3 C4"), ("C2", "G3 Bb3 E4"), ("F2", "Ab3 C4 Eb4"), ("Bb2", "Ab3 B3 D4")]


def midi(name):
    return 12 * int(name[-1]) + 12 + STEPS[name[0]] + (name[1:-1].count("#") - name[1:-1].count("b"))


def tune(up=0):
    notes, at = [], 0.0
    for word in TUNE.replace("|", " ").split():
        name, _, long = word.partition(":")
        beats = int(long or 1) / 2
        if name != "r":
            notes.append((at, midi(name) + up, beats, 0.8))
        at += beats
    return notes


def hum(note, seconds, loud):
    """Somebody humming with their mouth shut."""
    t = times(seconds + 0.12)
    drift = np.cumsum(dice.normal(0, 1, len(t)))
    drift = band(drift, 0.5, 6, 1) if len(t) > RATE // 2 else drift * 0
    drift /= np.max(np.abs(drift)) + 1e-9
    f = hertz(note) * (1 + 0.007 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / 0.5, 1) + 0.004 * drift - 0.05 * np.exp(-t * 16))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(np.sin(k * phase) * w for k, w in ((1, 1), (2, 0.42), (3, 0.16), (4, 0.09), (5, 0.03)))
    breath = band(noise(len(t) / RATE + 0.01)[: len(t)], 400, 1800) * 0.03
    return shape((x + breath) * loud, 0.07, 0.11)


def jazz_gallery_hum():
    x = play(hum, tune(-5), 76, 32)
    x = band(np.tanh(x * 1.4), 320, 2900, 3) + band(noise(len(x) / RATE), 500, 3000)[: len(x)] * 0.012
    return shape(np.concatenate([x, silence(0.4)]), 0.3, 0.6)


def loop_jazz_gallery_vent():
    beats, tempo = 32, 84
    comp = [(i * 2 + 0.5 * (i % 3 == 1), midi(n), 1.5, 0.3) for i, (_, chord) in enumerate(CHORDS) for n in chord.split()]
    low = [(i * 2 + d, midi(root) + (7 if d else 0) * (i % 2), 0.95, 0.6) for i, (root, _) in enumerate(CHORDS) for d in (0, 1)]
    keys, bottom, lead = play(piano, comp, tempo, beats, 0.12), play(bass, low, tempo, beats), play(clarinet, tune(), tempo, beats)
    swish = play(lambda n, s, l: brush(0.3 if n else 0.12, l), [(b, 1, 1, 0.13) for b in range(beats)] + [(b + 0.66, 0, 1, 0.09) for b in range(1, beats, 2)], tempo, beats)
    x = keys * 0.8 + bottom * 0.9 + lead * 0.35 + swish
    n = len(x)
    # The length of a duct: a tinny ring, and all the top gone.
    x = np.tile(x, 2)
    wet = sum(np.roll(x, int(d * RATE)) * g for d, g in ((0.011, 0.6), (0.023, 0.45), (0.041, 0.3), (0.07, 0.2)))
    x = band(x * 0.6 + wet, 140, 1500, 2)
    return x[n:]


def loop_jazz_gallery_fan():
    x = band(noise(4), 120, 900) * 0.5 + sine(60, 4) * 0.12 + sine(120, 4) * 0.09
    t = times(4)
    return seamless(x * (1 + 0.22 * np.sin(2 * np.pi * 9 * t)) + decay(band(noise(4), 2000, 5000), 0.01) * 0, 0.8)


def loop_jazz_gallery_tone():
    t = times(3)
    return band(sine(120, 3) * 0.5 + sine(400, 3) * 0.5 + sine(240, 3) * 0.3 + np.sin(2 * np.pi * 600 * t) * 0.2 + noise(3) * 0.02, 250, 3000)


def jazz_gallery_fold():
    run = band(noise(0.6), 180, 1500) * np.sin(np.linspace(0, np.pi, int(0.6 * RATE))) ** 0.7 * 0.25
    ticks = [(0.05 + i * 0.075 + dice.uniform(0, 0.02), decay(band(noise(0.05), 700, 3500), 0.02), 0.25) for i in range(7)]
    clack = decay(band(noise(0.2), 150, 1600), 0.07) + decay(sine(140, 0.2), 0.08) * 0.8
    return room(mix(0.95, (0, run, 1), *ticks, (0.6, clack, 0.9)), 0.3, 0.12)


def jazz_gallery_catch():
    snap = decay(band(noise(0.08), 1200, 6000), 0.02)
    clunk = decay(sine(slide(170, 90, 0.25), 0.25), 0.12) + decay(band(noise(0.25), 200, 1200), 0.07)
    return room(mix(0.7, (0, snap, 0.7), (0.09, snap, 0.5), (0.13, clunk, 1)), 0.4, 0.2)


def jazz_gallery_knock():
    return room(ring(410, METAL, 0.5) + decay(band(noise(0.5), 800, 3000), 0.02)[: int(0.5 * RATE)] * 0.4, 0.7, 0.3)


def jazz_gallery_shade():
    flap = [(0.05 * i ** 0.85, decay(band(noise(0.06), 500, 4000), 0.025), 0.25 + 0.03 * i) for i in range(10)]
    whirr = band(noise(0.5), 900, 5000) * np.linspace(0.05, 0.4, int(0.5 * RATE))
    return room(mix(0.9, (0, whirr, 0.7), *flap, (0.5, decay(band(noise(0.15), 200, 2500), 0.05), 0.9)), 0.3, 0.12)


def jazz_gallery_atomizer():
    puff = shape(band(noise(0.22), 2500, 11000), 0.02, 0.16)
    wheeze = shape(band(noise(0.16), 500, 1800), 0.03, 0.1) * 0.25
    return mix(0.6, (0, puff, 0.8), (0.28, wheeze, 0.8))


def jazz_gallery_mint():
    bites = [(at, decay(band(noise(0.07), 900, 7500), 0.03), g) for at, g in ((0, 1), (0.03, 0.5), (0.3, 0.7), (0.34, 0.4), (0.6, 0.45), (0.88, 0.3))]
    return mix(1.1, *bites)


MADE = [f for name, f in list(globals().items()) if name.startswith(("jazz_gallery_", "loop_jazz_gallery_"))]
wanted = sys.argv[1:]
for f in MADE:
    if f.__name__ in wanted or (not wanted and not (OUT / f"{f.__name__}.ogg").exists()):
        save(f.__name__, f(), 0.7)
        print(f.__name__)
