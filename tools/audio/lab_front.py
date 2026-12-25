#!/usr/bin/env python3
"""Makes the sounds of the secret lab's front office, airlock and passages in art/sounds.

  tools/audio/lab_front.py          Make whatever is missing
  tools/audio/lab_front.py NAME     Make these again
"""
import sys

from synth import *

BRASS = [(1, 1, 0.5), (2.76, 0.6, 0.35), (5.4, 0.35, 0.18), (8.9, 0.2, 0.08)]


def lab_front_weight():
    """A brass weight set down on a brass pan."""
    return mix(0.7, (0, ring(1900, BRASS, 0.6), 0.5), (0.0, band(decay(noise(0.05), 0.02), 800, 6000), 0.9), (0.045, ring(1870, BRASS, 0.4), 0.18))


def lab_front_lift():
    return mix(0.4, (0, ring(2300, BRASS, 0.35), 0.3), (0, band(decay(noise(0.08), 0.05), 1500, 7000), 0.4))


def lab_front_put():
    """Something soft or odd set down on the pan."""
    return mix(0.6, (0, decay(sine(140, 0.2), 0.08), 0.8), (0, band(decay(noise(0.1), 0.05), 200, 2500), 0.7), (0.01, ring(900, BRASS, 0.5), 0.12))


def lab_front_level():
    """The beam comes to rest: one small clear note."""
    return ring(1318, [(1, 1, 1.2), (2.76, 0.25, 0.5), (5.4, 0.1, 0.2)], 1.4)


def lab_front_cabinet():
    """Steel drawers full of nothing, rolling aside on a track."""
    n = 1.7
    t = times(n)
    roll = band(noise(n), 60, 500) * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t)) * np.minimum(t / 0.15, 1) * np.clip((n - t) / 0.35, 0, 1)
    rattle = sum(mix(n, (dice.uniform(0.1, 1.3), ring(dice.uniform(300, 700), METAL, 0.2), dice.uniform(0.02, 0.07))) for _ in range(16))
    return mix(n + 0.4, (0, roll, 1.4), (0, rattle, 1), (0.0, ring(420, METAL, 0.3), 0.35), (1.42, decay(sine(70, 0.3), 0.18), 1.0), (1.42, ring(310, METAL, 0.4), 0.4))


def lab_front_measure():
    """A copper measure, tapped. Pitched by the game."""
    return ring(523, [(1, 1, 1.0), (2.0, 0.35, 0.6), (2.76, 0.35, 0.4), (5.4, 0.15, 0.15)], 1.5)


def lab_front_tick():
    return mix(0.12, (0, ring(2100, WOOD, 0.1), 0.7), (0, band(decay(noise(0.02), 0.008), 2000), 0.5))


def lab_front_button():
    return mix(0.3, (0, ring(700, WOOD, 0.12), 0.8), (0.09, ring(900, WOOD, 0.1), 0.45), (0, decay(sine(110, 0.1), 0.05), 0.5))


def lab_front_blast():
    """Valves open."""
    x = band(noise(1.3), 500, 9000)
    return mix(1.5, (0, decay(sine(90, 0.3), 0.15), 1), (0.03, shape(x * np.exp(-times(1.3) * 2.4), 0.02, 0.3), 0.8), (0, ring(240, METAL, 0.4), 0.35))


def loop_lab_front_shower():
    n = 5
    t = times(n)
    x = band(noise(n), 700, 7000) * (0.8 + 0.2 * np.sin(2 * np.pi * 1.2 * t)) + band(noise(n), 100, 350) * 0.8
    x += sum(sine(f, n) * 0.03 for f in (120, 240, 361))
    return seamless(x, 1.0)


def loop_lab_front_klaxon():
    """A test alarm that was asked to be polite."""
    one = times(0.42)
    out = silence(2.4)
    for i, f in enumerate((392, 311, 392, 311)):
        x = np.tanh(2.2 * np.sin(2 * np.pi * f * one + 0.6 * np.sin(2 * np.pi * 31 * one)))
        out[int(i * 0.6 * RATE):int(i * 0.6 * RATE) + len(one)] += shape(band(x, 250, 3200), 0.02, 0.08)
    return room(np.concatenate([out, out]), 0.9, 0.25, 3000, tail=False)[len(out):]


def lab_front_chime():
    """Three notes before an announcement."""
    return mix(2.6, *((i * 0.42, vibes(n, 1.2, 0.8), 1) for i, n in enumerate((67, 64, 72))))


def lab_front_feedback():
    t = times(1.1)
    return mix(1.4, (0, ring(600, WOOD, 0.1), 0.8), (0.15, shape(np.sin(2 * np.pi * (1480 + 30 * np.sin(2 * np.pi * 3 * t)) * t) * np.minimum(t / 0.8, 1), 0.2, 0.15), 0.35))


def loop_lab_front_music():
    """Music for corridors: vibes and brushes going nowhere in particular."""
    beat = 60 / 92
    bars = [(48, (60, 64, 67, 71)), (45, (60, 64, 67, 72)), (50, (60, 65, 69, 72)), (43, (59, 65, 67, 71)),
            (52, (62, 67, 71, 74)), (45, (61, 64, 67, 69)), (50, (60, 65, 69, 76)), (43, (59, 65, 67, 74))]
    tune = [(0, 76, 1.5), (1.5, 74, .5), (2, 71, 1), (3, 67, 1), (4, 72, 2), (6.5, 69, .5), (7, 67, 1), (8, 69, 1), (9, 72, 1), (10, 77, 1.5), (11.5, 76, .5), (12, 74, 3),
            (16, 79, 1.5), (17.5, 78, .5), (18, 74, 1), (19, 71, 1), (20, 73, 1), (21, 76, 1.5), (22.5, 79, .5), (23, 73, 1), (24, 77, 1.5), (25.5, 76, .5), (26, 72, 1), (27, 69, 1), (28, 71, 1), (29, 67, 2)]
    total = len(bars) * 4 * beat
    out = silence(total + 3)
    lay = lambda at, x, loud: out.__setitem__(slice(int(at * RATE), int(at * RATE) + len(x)), out[int(at * RATE):int(at * RATE) + len(x)] + x * loud)
    for i, (low, chord) in enumerate(bars):
        start = i * 4 * beat
        for b, n in ((0, low), (2, low + 7)):
            lay(start + b * beat, bass(n, beat * 1.7, 0.8), 0.45)
        for b in (1, 2.5):
            for n in chord:
                lay(start + b * beat, electric_piano(n, beat * 0.9, 0.35), 0.16)
        for b in range(4):
            lay(start + b * beat, shape(band(noise(0.22), 3000, 9000), 0.05, 0.12), 0.05 if b % 2 else 0.025)
    for at, n, long in tune:
        lay(at * beat, vibes(n, long * beat, 0.8), 0.4)
    size = int(total * RATE)
    out[:len(out) - size] += out[size:]
    return band(out[:size], 180, 5200)


def lab_front_count():
    """One count of a Geiger counter."""
    return mix(0.05, (0, band(decay(noise(0.02), 0.006), 1500, 9000), 1), (0, decay(sine(2600, 0.02), 0.008), 0.5))


def lab_front_punch():
    return mix(0.7, (0, ring(260, METAL, 0.3), 0.6), (0, decay(sine(85, 0.2), 0.1), 1), (0.02, band(decay(noise(0.1), 0.04), 400, 5000), 0.8), (0.28, ring(1700, BELL, 0.4), 0.18))


def lab_front_flip():
    """A number card turned over on its ring."""
    return mix(0.35, (0, band(decay(noise(0.12), 0.07), 900, 6000), 0.6), (0.13, band(decay(noise(0.05), 0.02), 500, 4500), 1), (0.13, ring(520, WOOD, 0.1), 0.4))


def lab_front_zip():
    n = 0.9
    t = times(n)
    return shape(band(noise(n), 1500, 8000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(slide(60, 170, n)) / RATE))), 0.03, 0.05)


def loop_lab_front_breath():
    """Your own breathing, inside a hood."""
    out = silence(8.4)
    for i in range(2):
        for start, long, low, high, loud in ((0.0, 1.5, 700, 2600, 0.6), (2.0, 1.9, 350, 1700, 0.9)):
            x = band(noise(long), low, high) * np.sin(np.linspace(0, np.pi, int(long * RATE))) ** 1.4
            out[int((i * 4.2 + start) * RATE):][:len(x)] += x * loud
    return room(out, 0.15, 0.5, 2500, tail=False)


def lab_front_dial():
    """A telephone dial wound round and let go."""
    out = silence(1.0)
    for i in range(9):
        out += mix(1.0, (0.28 + i * 0.065, ring(1500, WOOD, 0.05), 0.4))
    return mix(1.05, (0, out, 1), (0, band(shape(noise(0.26), 0.02, 0.05), 900, 4000), 0.25), (0.27, ring(800, WOOD, 0.08), 0.6), (0.9, ring(600, WOOD, 0.1), 0.7))


def lab_front_locker():
    return mix(0.8, (0, ring(330, METAL, 0.5), 0.5), (0, band(decay(noise(0.1), 0.05), 300, 3500), 0.8), (0.06, ring(520, METAL, 0.4), 0.3), (0.2, ring(290, METAL, 0.5), 0.15))


def lab_front_lever():
    return mix(0.6, (0, band(decay(noise(0.1), 0.04), 200, 3000), 0.8), (0, decay(sine(120, 0.2), 0.08), 0.9), (0.08, ring(480, METAL, 0.4), 0.4))


def lab_front_powder():
    """A short puff from an extinguisher."""
    return shape(band(noise(1.1), 300, 6000) * np.exp(-times(1.1) * 2.2), 0.02, 0.3)


def loop_lab_front_line():
    """An open telephone line with a machine on it."""
    t = times(4)
    return seamless(band(noise(4), 500, 2500) * 0.35 + np.sin(2 * np.pi * 120 * t) * 0.12 + np.sin(2 * np.pi * 240 * t) * 0.06, 0.8)


SOUNDS = {name: make for name, make in list(globals().items()) if name.startswith(("lab_front_", "loop_lab_front_"))}
for name in sys.argv[1:] or [n for n in SOUNDS if not (OUT / f"{n}.ogg").exists()]:
    save(name, SOUNDS[name](), 0.6)
    print("made", name)
