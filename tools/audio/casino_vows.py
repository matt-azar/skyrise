#!/usr/bin/env python3
"""Makes the chapel's bell, rice and chimes, and the suite's three records. Name some to make only those again."""
import sys

from synth import *


def casino_vows_bell():
    """A small bright church bell, struck three times as it swings."""
    strike = lambda loud: ring(622, BELL, 4.0) * loud + decay(band(noise(4.0), 1500, 6000), 0.03) * 0.2 * loud
    return room(mix(5.6, (0.22, strike(1), 1), (0.86, strike(0.7), 0.8), (1.5, strike(0.45), 0.7)), 1.8, 0.3)


def casino_vows_chime():
    """You are married: a rising arpeggio of vibraphone and bells."""
    return room(mix(4.0, *[(i * 0.13, vibes(n, 0.6, 0.6), 0.7) for i, n in enumerate((60, 64, 67, 72, 76, 79, 84))], (0.95, ring(1046, BELL, 2.4), 0.4), (1.1, ring(1568, BELL, 2.2), 0.3)), 1.8, 0.35)


def casino_vows_puff():
    """A breath, enough for a candle."""
    x = band(noise(0.4), 300, 2600)
    return shape(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 1.5, 0.04, 0.15)


def casino_vows_rice():
    """A handful of rice, thrown up and coming down on carpet and shoes."""
    out = silence(2.2)
    for _ in range(420):
        t = 0.25 + abs(dice.normal(0.55, 0.3))
        grain = ring(dice.uniform(2400, 6200), WOOD, 0.05) * dice.uniform(0.05, 0.3)
        i = int(min(t, 2.1) * RATE)
        n = min(len(grain), len(out) - i)
        out[i:i + n] += grain[:n]
    return out + np.pad(decay(band(noise(0.25), 1500, 7000), 0.12) * 0.25, (0, len(out) - int(0.25 * RATE)))


def _hats(beats, gap=1.0, loud=0.12):
    out = []
    for i in range(int(beats / gap)):
        out.append((i * gap, 60, 0.1, loud * (1.0 if i % 2 else 0.6)))
    return out


def _brushes(note, seconds, loud):
    return brush(0.09, loud * 2)


def _chords(names, each, voices):
    """Long soft chords: a list of note lists."""
    return [(i * each, n, each * 0.95, 0.24) for i, chord in enumerate(names) for n in voices(chord)]


def loop_casino_vows_orbit():
    """Orbit for Two: a bossa for vibraphone, piano, bass and brushes. Sixteen bars in F."""
    bars = [(41, (57, 60, 64, 67)), (41, (57, 60, 64, 67)), (43, (58, 62, 65, 69)), (48, (58, 62, 64, 69)), (45, (55, 60, 64, 67)), (50, (54, 60, 64, 69)), (43, (58, 62, 65, 69)), (48, (58, 62, 64, 69)),
            (46, (57, 62, 65, 69)), (46, (56, 61, 65, 67)), (45, (55, 60, 64, 67)), (50, (54, 60, 64, 69)), (43, (58, 62, 65, 69)), (48, (58, 62, 64, 69)), (41, (57, 60, 64, 67)), (48, (58, 62, 64, 69))]
    low, comp, tune = [], [], []
    for i, (root, chord) in enumerate(bars):
        b = i * 4
        low += [(b, root, 1.4, 0.7), (b + 1.5, root + 7, 0.5, 0.5), (b + 2, root + 7, 1.4, 0.6), (b + 3.5, root, 0.5, 0.5)]
        for at in (0, 1.5, 3) if i % 2 == 0 else (0.5, 2, 3):
            comp += [(b + at, n, 0.4, 0.22) for n in chord]
    phrases = [[(0, 72, 1.5), (1.5, 76, 0.5), (2, 79, 2)], [(0.5, 77, 0.5), (1, 76, 1), (2, 72, 1.5)], [(0, 74, 1.5), (1.5, 77, 0.5), (2, 81, 1.5), (3.5, 79, 0.5)], [(0, 76, 3)],
               [(0.5, 79, 1), (1.5, 76, 0.5), (2, 72, 1), (3, 71, 1)], [(0, 74, 1.5), (1.5, 72, 0.5), (2, 69, 2)], [(0, 70, 1), (1, 74, 1), (2, 77, 1), (3, 81, 1)], [(0, 79, 2.5)],
               [(0, 81, 1.5), (1.5, 79, 0.5), (2, 77, 2)], [(0, 80, 1.5), (1.5, 77, 0.5), (2, 73, 2)], [(0, 79, 1.5), (1.5, 76, 0.5), (2, 72, 2)], [(0, 74, 1), (1, 72, 1), (2, 69, 2)],
               [(0.5, 70, 0.5), (1, 74, 1), (2, 77, 1.5)], [(0, 76, 1), (1, 74, 1), (2, 70, 1)], [(0, 72, 3.5)], []]
    for i, notes in enumerate(phrases):
        tune += [(i * 4 + at, n, long, 0.5) for at, n, long in notes]
    x = play(vibes, tune, 124, 64) * 0.9 + play(electric_piano, comp, 124, 64) * 0.7 + play(bass, low, 124, 64) * 0.8 + play(_brushes, _hats(64, 0.5), 124, 64)
    return echo_loop(x, 1.3, 0.22)


def loop_casino_vows_room():
    """Room 6300: a slow blues in B flat for clarinet, organ and bass."""
    roots = [46, 51, 46, 46, 51, 52, 46, 43, 48, 41, 46, 41]
    low, pad, tune = [], [], []
    for i, r in enumerate(roots):
        b = i * 4
        low += [(b + k, r + s, 0.9, 0.7) for k, s in enumerate((0, 4, 7, 9 if i % 2 else 10))]
        third = 3 if r in (48, 52) else 4
        pad += [(b, r + 12 + n, 3.8, 0.17) for n in (third, 7, 10)]
    lick = [(0.5, 70, 0.5), (1, 73, 0.5), (1.5, 74, 1.5), (3, 77, 1), (4, 75, 1.5), (5.5, 74, 0.5), (6, 70, 2), (8.5, 70, 0.5), (9, 73, 0.5), (9.5, 74, 1), (10.5, 77, 0.5), (11, 80, 2.5),
            (16, 82, 1.5), (17.5, 79, 0.5), (18, 75, 1), (19, 73, 1), (20, 76, 2), (22.5, 73, 0.5), (23, 70, 1), (24.5, 74, 0.5), (25, 77, 1), (26, 74, 1.5), (28, 71, 1.5), (29.5, 74, 0.5), (30, 77, 1.5),
            (32, 75, 1.5), (33.5, 74, 0.5), (34, 72, 1), (35, 70, 1), (36, 69, 1.5), (37.5, 72, 0.5), (38, 75, 1.5), (40, 74, 1), (41, 70, 2.5), (44.5, 65, 0.5), (45, 68, 0.5), (45.5, 69, 1.5)]
    tune = [(a, n - 0, c, 0.5) for a, n, c in lick]
    x = play(clarinet, tune, 76, 48, 0.12) * 0.6 + play(organ, pad, 76, 48) * 0.9 + play(bass, low, 76, 48) * 0.8 + play(_brushes, _hats(48, 1.0, 0.16), 76, 48)
    return echo_loop(x, 1.6, 0.26)


def loop_casino_vows_neon():
    """Slow Neon: strings and a vibraphone that is in no hurry. Eight bars, twice."""
    chords = [(38, 57, 61, 64, 69), (43, 59, 62, 66, 69), (42, 57, 61, 64, 68), (47, 57, 62, 63, 66), (40, 55, 59, 62, 66), (45, 55, 61, 62, 66), (38, 57, 61, 64, 66), (45, 55, 59, 62, 67)]
    pad, low, tune = [], [], []
    top = [[78, 81, 85, 81], [83, 81, 78, 74], [76, 80, 85, 80], [78, 75, 71, 69], [71, 74, 78, 81], [79, 78, 73, 71], [69, 73, 76, 81], [79, 74, 71, 67]]
    for turn in range(2):
        for i, (root, *rest) in enumerate(chords):
            b = (turn * 8 + i) * 4
            low.append((b, root, 3.6, 0.6))
            pad += [(b, n, 4.0, 0.3) for n in rest]
            tune += [(b + k + (0.5 if turn and k % 2 else 0), n, 1.4, 0.36 if turn else 0.42) for k, n in enumerate(top[i]) if not (turn == 0 and k == 3)]
    x = play(strings, pad, 66, 64) * 0.45 + play(vibes, tune, 66, 64) * 0.9 + play(bass, low, 66, 64) * 0.7
    return echo_loop(x, 2.2, 0.35)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
