#!/usr/bin/env python3
"""The sounds of the drive-in's booth and speaker posts, all made here.

  tools/audio/diner_show.py                       Make whatever is missing
  tools/audio/diner_show.py diner_show_hook       Make these again
"""
import sys

from synth import *


def clank(pitch, long, loud=1.0):
    return ring(pitch, [(1, 1, 0.16), (2.76, 0.6, 0.1), (5.4, 0.35, 0.06), (8.9, 0.2, 0.03)], long, 0.01) * loud


def diner_show_hook():
    """Cast metal over glass, and the cord behind it."""
    cord = decay(band(noise(0.3), 1200, 5200), 0.12) * np.abs(sine(38, 0.3))
    return room(mix(0.7, (0, cord, 0.25), (0.12, clank(430, 0.4), 0.6), (0.12, decay(band(noise(0.1), 300, 2500), 0.03), 0.8), (0.2, clank(610, 0.3), 0.25)), 0.4, 0.08)


def diner_show_twang():
    spring = decay(sine(slide(90, 260, 0.9, 0.3), 0.9) * (0.6 + 0.4 * sine(23, 0.9)), 0.5)
    return room(mix(1.5, (0, spring, 0.6), (0.02, decay(band(noise(0.2), 800, 5000), 0.05), 0.7), (0.34, clank(380, 0.6), 0.8), (0.52, clank(410, 0.5), 0.35), (0.63, clank(395, 0.4), 0.2)), 0.5, 0.1)


def diner_show_change():
    """Two steel shutters: one falls, one opens."""
    leaf = lambda pitch: mix(0.25, (0, decay(band(noise(0.08), 500, 6000), 0.02), 1), (0.002, clank(pitch, 0.2), 0.6), (0, decay(sine(130, 0.15), 0.05), 0.7))
    return room(mix(0.5, (0, leaf(720), 1), (0.055, leaf(560), 0.8)), 0.4, 0.14)


def diner_show_strike():
    """Carbons touch, spit and catch."""
    spit = band(noise(1.4), 1500, 9000) * (np.random.default_rng(4).uniform(0, 1, int(1.4 * RATE)) > 0.9994).astype(float)
    crackle = band(np.convolve(spit, np.exp(-np.arange(400) / 60.0))[:len(spit)], 900, 8000)
    hiss = shape(band(noise(1.4), 2500, 9000), 0.1, 0.9) * 0.25
    return mix(1.5, (0, decay(band(noise(0.1), 400, 5000), 0.03), 0.9), (0.05, crackle / (np.max(np.abs(crackle)) + 1e-9), 0.6), (0.05, hiss, 1), (0.04, shape(sine(120, 1.4), 0.02, 0.9), 0.18))


def diner_show_trim():
    turn = silence(0.6)
    for i in range(6):
        turn += mix(0.6, (0.02 + i * 0.07, clank(1500 + 60 * (i % 2), 0.08), 0.5))
    return mix(0.7, (0, turn, 1), (0.1, shape(band(noise(0.45), 3000, 9000), 0.05, 0.3), 0.12))


def diner_show_slide():
    run = shape(band(noise(0.22), 900, 4200), 0.03, 0.04) * slide(0.4, 1, 0.22)
    return room(mix(0.45, (0, run, 0.5), (0.21, decay(band(noise(0.06), 400, 5000), 0.02), 1), (0.21, clank(950, 0.15), 0.4)), 0.3, 0.1)


def loop_diner_show_arc():
    hiss = band(noise(5.0), 2200, 8500) * (0.8 + 0.2 * band(noise(5.0), high=6) * 12)
    hum = sine(120, 5.0) * 0.3 + sine(240, 5.0) * 0.12
    return seamless(hiss * 0.5 + hum, 0.8)


def loop_diner_show_interval():
    """Something for the intermission: an electric organ and brushes in no hurry, our own tune."""
    tempo, beats = 104, 32
    chords = [(48, (64, 67, 72)), (45, (64, 67, 72)), (50, (65, 69, 72)), (43, (65, 71, 74)), (48, (64, 67, 76)), (53, (65, 69, 72)), (50, (62, 65, 72)), (43, (62, 65, 71))]
    tune = [(0, 76, 1.5), (1.5, 79, .5), (2, 84, 2), (4, 83, 1), (5, 79, 1), (6, 76, 2), (8, 77, 1.5), (9.5, 81, .5), (10, 86, 2), (12, 84, 1), (13, 83, 1), (14, 79, 2),
            (16, 76, 1), (17, 79, 1), (18, 84, 1), (19, 88, 1), (20, 86, 1.5), (21.5, 84, .5), (22, 81, 2), (24, 83, 1), (25, 81, 1), (26, 77, 1), (27, 74, 1), (28, 79, 3)]
    pads, low = [], []
    for i, (root, notes) in enumerate(chords):
        for beat in (1, 3):
            pads += [(i * 4 + beat, note, 0.6, 0.35) for note in notes]
        low += [(i * 4, root, 1.2, 0.9), (i * 4 + 2, root + 7 if root < 50 else root - 5, 1.2, 0.8)]
    beat = 60 / tempo
    drums = silence(beats * beat)
    for i in range(beats):
        drums += mix(beats * beat, (i * beat, brush(0.1, 0.25 if i % 2 else 0.12), 1), ((i + 0.66) * beat, brush(0.05, 0.1), 1))
    parts = [play(organ, [(at, note, long, 0.8) for at, note, long in tune], tempo, beats), play(organ, pads, tempo, beats), play(bass, low, tempo, beats)]
    n = min(len(p) for p in parts + [drums])
    x = parts[0][:n] * 0.5 + parts[1][:n] * 0.4 + parts[2][:n] * 0.6 + drums[:n] * 0.7
    return echo_loop(x, 0.6, 0.12, 3500)


NAMES = ["diner_show_hook", "diner_show_twang", "diner_show_change", "diner_show_strike", "diner_show_trim", "diner_show_slide", "loop_diner_show_arc", "loop_diner_show_interval"]
if __name__ == "__main__":
    for name in NAMES:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.7)
            print(name)
