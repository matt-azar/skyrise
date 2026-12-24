#!/usr/bin/env python3
"""Sounds of the magic shop, the security office and the grotto."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def mall_magic_whoopee():
    s = 0.9
    flap = 0.5 + 0.5 * np.sign(sine(slide(92, 46, s, 1.6) * (1 + 0.12 * band(noise(s), None, 9) * 8), s))
    return shape(band(flap * (0.7 + 0.5 * noise(s)), 70, 1400), 0.01, 0.25) * np.linspace(1, 0.5, len(times(s)))


def mall_magic_buzz():
    s = 0.7
    return shape(band(np.sign(sine(118, s)) * (0.8 + 0.2 * sine(23, s)) + 0.4 * noise(s), 90, 3800), 0.01, 0.06)


def mall_magic_sparkle():
    return room(mix(1.4, *[(i * 0.045 + 0.02 * dice.random(), ring(hertz(84 + [0, 4, 7, 11, 12, 16, 19, 23, 24][i % 9]), GLASS, 0.8), 0.5 - i * 0.022) for i in range(16)]), 1.0, 0.4, 9000)


def mall_magic_fizzle():
    return mix(0.9, (0, shape(band(noise(0.7), 1500, 6000), 0.01, 0.6) * np.linspace(1, 0, len(times(0.7))), 0.5), (0.15, shape(sine(slide(700, 180, 0.5), 0.5), 0.02, 0.2), 0.5))


def mall_magic_rings():
    return room(mix(1.8, (0, ring(1240, BELL, 1.4), 0.7), (0.07, ring(1530, BELL, 1.5), 0.6), (0.16, ring(1110, BELL, 1.5), 0.4)), 0.8, 0.2)


def mall_magic_sproing():
    s = 0.8
    t = times(s)
    return mix(1.0, (0, decay(sine(240 + 160 * np.sin(2 * np.pi * 17 * t) * np.exp(-t * 3) + 260 * t, s), 0.6), 0.8), (0, decay(band(noise(0.1), 500, 5000), 0.05), 0.9))


def loop_mall_magic_teeth():
    return mix(1.0, *[(i / 12, decay(band(noise(0.05), 1200, 5200), 0.022) + ring(1900 + 200 * (i % 2), WOOD, 0.05), 0.7) for i in range(12)])


def mall_magic_saw():
    s = 2.4
    x = silence(s)
    for i in range(6):
        stroke = band(noise(0.34), 500 + 250 * (i % 2), 3600) * (0.6 + 0.4 * np.sign(sine(85, 0.34)))
        x += mix(s, (i * 0.39, shape(stroke, 0.06, 0.1), 0.9))
    return x


def mall_magic_applause():
    """A dozen people at most, clapping in a small room."""
    s = 4.2
    x = silence(s)
    for person in range(13):
        at, gap, pitch = dice.uniform(0, 0.5), dice.uniform(0.17, 0.27), dice.uniform(800, 1700)
        until = dice.uniform(2.4, 3.8)
        while at < until:
            clap = decay(band(noise(0.06), pitch * 0.6, pitch * 2.4), 0.022)
            x += mix(s, (at, clap, dice.uniform(0.3, 0.8) * min(1, (until - at) + 0.2)))
            at += gap * dice.uniform(0.9, 1.1)
    return room(x, 0.9, 0.35)


def mall_magic_cup():
    return mix(0.3, (0, ring(620, METAL, 0.2), 0.5), (0, decay(band(noise(0.06), 200, 1600), 0.03), 0.9))


def mall_magic_slide():
    return shape(band(noise(0.22), 700, 3600), 0.06, 0.12)


def mall_magic_card():
    return mix(0.16, (0, shape(band(noise(0.09), 1600, 8000), 0.01, 0.06), 0.6), (0.07, decay(band(noise(0.05), 600, 3000), 0.02), 0.9))


def mall_magic_drumroll():
    s = 1.6
    return mix(2.3, *[(i * 0.038, snare(0.18 + 0.5 * (i / 42) ** 2), 0.9) for i in range(42)], (s + 0.04, decay(band(noise(0.6), 3000, 12000), 0.6), 0.6), (s + 0.04, kick(0.9), 1))


def mall_magic_tada():
    chord = lambda t, d: sum(muted_trumpet(n, d, 0.5) for n in t)
    a, b = chord((60, 64, 67, 72), 0.16), chord((60, 64, 67, 72, 76), 1.0)
    return room(mix(1.7, (0, a, 0.8), (0.22, b, 1.0), (0.22, decay(band(noise(1.0), 4000, 12000), 0.9), 0.5)), 0.9, 0.3)


def mall_magic_poof():
    return shape(band(noise(0.8), 90, 2600) * np.exp(-times(0.8) * 6), 0.004, 0.2)


def mall_magic_squeak():
    s = 0.42
    p = np.concatenate([slide(700, 1500, 0.16), slide(1400, 820, s - 0.16)])
    return shape(sine(p, s) * 0.6 + sine(p * 2.01, s) * 0.3 + sine(p * 3.02, s) * 0.2, 0.02, 0.1)


def mall_magic_wind():
    return mix(1.0, *[(i * 0.085, ring(1700 + 90 * (i % 3), WOOD, 0.05) + decay(band(noise(0.05), 2000, 7000), 0.012), 0.6) for i in range(10)])


def mall_magic_fortune():
    notes = [76, 75, 76, 71, 74, 72, 69, 60, 64, 69, 71]
    return room(mix(3.2, *[(i * 0.2, vibes(n + 12, 0.4, 0.6), 0.6) for i, n in enumerate(notes)]), 1.2, 0.4)


def mall_magic_alarm():
    return mix(1.6, *[(i * 0.05, ring(2350 if i % 2 else 2100, BELL, 0.25), 0.4) for i in range(28)])


def loop_mall_magic_show():
    """Eight bars to saw somebody in half to."""
    low, chop, tune = [], [], []
    roots = [(45, (57, 60, 64)), (45, (57, 60, 64)), (50, (57, 62, 65)), (45, (57, 60, 64)), (40, (56, 59, 64)), (45, (57, 60, 64)), (40, (56, 59, 62)), (45, (57, 60, 64))]
    for bar, (root, chord) in enumerate(roots):
        for half in (0, 2):
            low.append((bar * 4 + half, root if half == 0 else root + (7 if root != 40 else -5), 0.8, 0.8))
            chop += [(bar * 4 + half + 1, n, 0.4, 0.4) for n in chord]
    line = [(0, 76, 1), (1, 75, 0.5), (1.5, 76, 0.5), (2, 72, 1), (3, 69, 1), (4, 71, 0.5), (4.5, 72, 0.5), (5, 71, 0.5), (5.5, 69, 0.5), (6, 68, 1), (7, 64, 1),
            (8, 74, 1), (9, 73, 0.5), (9.5, 74, 0.5), (10, 77, 1), (11, 74, 1), (12, 76, 2), (14.5, 72, 0.5), (15, 69, 1),
            (16, 71, 0.5), (16.5, 72, 0.5), (17, 74, 0.5), (17.5, 71, 0.5), (18, 68, 1), (19, 71, 1), (20, 72, 0.5), (20.5, 74, 0.5), (21, 76, 0.5), (21.5, 72, 0.5), (22, 69, 2),
            (24, 80, 1), (25, 77, 0.5), (25.5, 74, 0.5), (26, 71, 1), (27, 68, 1), (28, 69, 1.5), (30, 81, 0.5), (31, 69, 0.5)]
    tune = [(b, n, d, 0.7) for b, n, d in line]
    x = play(bass, low, 126, 32) * 0.9 + play(organ, chop, 126, 32) * 0.5 + play(clarinet, tune, 126, 32) * 0.75
    beat = 60 / 126
    x += mix(len(x) / RATE, *[(b * beat, brush(0.09, 0.5), 0.5) for b in range(1, 32, 2)])[: len(x)]
    return echo_loop(x, 0.8, 0.2)


# The office.

def mall_magic_chime():
    return room(mix(2.6, *[(i * 0.42, vibes(n, 1.0, 0.8), 0.9) for i, n in enumerate((79, 76, 72, 67))]), 1.4, 0.4)


def loop_mall_magic_phone():
    s = 1.2
    x = sum(np.sin(2 * np.pi * p * times(s)) * v for p, v in ((440, 0.4), (880, 0.3), (1320, 0.5), (2210, 0.4)))
    return np.concatenate([shape(x * (0.55 + 0.45 * np.sign(sine(22, s))), 0.01, 0.12), silence(1.6)])


def mall_magic_keys():
    return mix(0.6, *[(i * 0.05 + 0.03 * dice.random(), ring(dice.uniform(3000, 5600), METAL, 0.18), 0.5 - 0.04 * i) for i in range(8)])


def mall_magic_coffee():
    s = 3.4
    x = band(noise(s), 200, 900) * 0.35 * shape(np.ones(int(s * RATE)), 0.4, 0.5)
    for i in range(70):
        at = 0.4 + 2.6 * dice.random()
        p = dice.uniform(400, 1100)
        x += mix(s, (at, decay(sine(slide(p, p * 1.5, 0.05), 0.05), 0.03), 0.3))
    return x


def mall_magic_static():
    s = 1.0
    return shape(band(noise(s), 400, 4200) * (0.6 + 0.4 * np.sign(band(noise(s), None, 12))), 0.01, 0.2)


# The grotto. The four players share one tune and one clock.

BAND_TEMPO, BAND_BEATS = 144, 48
CHORDS = [(48, 64, 67), (48, 64, 67), (43, 62, 65), (43, 62, 65), (43, 59, 65), (43, 59, 65), (48, 64, 67), (48, 64, 67),
          (41, 60, 65), (41, 60, 65), (48, 64, 67), (45, 60, 64), (50, 60, 66), (43, 59, 65), (48, 64, 67), (48, 64, 67)]


def loop_mall_magic_band_chimes():
    tune = [(0, 79, 1), (1, 76, 1), (2, 79, 1), (3, 84, 2), (5, 79, 1), (6, 77, 1), (7, 74, 1), (8, 77, 1), (9, 81, 3),
            (12, 79, 1), (13, 77, 1), (14, 74, 1), (15, 83, 2), (17, 81, 1), (18, 79, 1), (19, 76, 1), (20, 74, 1), (21, 76, 3),
            (24, 81, 1), (25, 77, 1), (26, 81, 1), (27, 86, 2), (29, 84, 1), (30, 84, 1), (31, 79, 1), (32, 76, 1), (33, 81, 2), (35, 79, 1),
            (36, 78, 1), (37, 81, 1), (38, 78, 1), (39, 77, 1), (40, 79, 1), (41, 83, 1), (42, 84, 3), (45, 84, 0.5), (45.5, 86, 0.5), (46, 88, 1), (47, 84, 1)]
    return echo_loop(play(vibes, [(b, n + 12, d, 0.7) for b, n, d in tune], BAND_TEMPO, BAND_BEATS), 0.9, 0.2, 8000)


def loop_mall_magic_band_tuba():
    low = [(bar * 3, c[0], 0.9, 0.9) for bar, c in enumerate(CHORDS)]
    pah = [(bar * 3 + b, n, 0.35, 0.45) for bar, c in enumerate(CHORDS) for b in (1, 2) for n in c[1:]]
    return play(bass, [(b, n - 12 if n > 47 else n, d, v) for b, n, d, v in low], BAND_TEMPO, BAND_BEATS) + play(clarinet, pah, BAND_TEMPO, BAND_BEATS) * 0.6


def loop_mall_magic_band_drum():
    beat = 60 / BAND_TEMPO
    placed = []
    for b in range(BAND_BEATS):
        placed.append((b * beat, kick(0.8) if b % 3 == 0 else snare(0.35), 1))
        if b % 12 == 11:
            placed += [((b + q / 4) * beat, snare(0.22), 1) for q in (1, 2, 3)]
    return mix(BAND_BEATS * beat, *placed)


def loop_mall_magic_band_bells():
    beat = 60 / BAND_TEMPO
    def jingle(loud):
        return sum(decay(band(noise(0.22), p, p * 1.12), 0.12) for p in (4200, 5600, 7100, 8800)) * loud
    return mix(BAND_BEATS * beat, *[(b * beat, jingle(1.0 if b % 3 == 0 else 0.55), 1) for b in range(BAND_BEATS)], *[((b + 0.5) * beat, jingle(0.3), 1) for b in range(BAND_BEATS)])


def mall_magic_beep():
    return shape(sine(1480, 0.09), 0.004, 0.03)


def mall_magic_bulbs():
    return room(mix(1.8, *[(i * 0.06, ring(hertz(72 + [0, 4, 7, 12, 16, 19, 24, 28][i]), GLASS, 1.2), 0.6) for i in range(8)]), 1.2, 0.4, 8000)


def loop_mall_magic_snow():
    s = 3.0
    return seamless(band(noise(s), 150, 1100) * (0.9 + 0.1 * sine(2, s)) + 0.15 * sine(120, s), 0.8)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("mall_magic", "loop_mall_magic")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            x = make()
            save(name, x)
            print(name, round(len(x) / RATE, 2))
