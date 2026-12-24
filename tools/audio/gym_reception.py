#!/usr/bin/env python3
"""Makes the sounds and the two lounge tunes of the athletic club's lobby. All our own.

  tools/audio/gym_reception.py                       Make whatever is missing
  tools/audio/gym_reception.py gym_reception_bell    Make these again
"""
import sys

from synth import *


def _tick(low=1200, high=6000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade, 0.0005)


def _thud(low=90, seconds=0.16, bright=700):
    return mix(seconds + 0.05, (0, decay(band(noise(seconds), 60, bright), seconds * 0.6), 1), (0, decay(sine(slide(low * 1.6, low, seconds), seconds), seconds), 0.9))


def gym_reception_flaps():
    """A few hundred split flaps, falling thinner as each finds its letter."""
    out = silence(2.0)
    for _ in range(420):
        start = 1.55 * dice.random() ** 1.35
        i = int(start * RATE)
        flap = _tick(900 + 900 * dice.random(), 5200, 0.007 + 0.006 * dice.random()) * dice.uniform(0.25, 1.0)
        out[i:i + len(flap)] += flap
    return room(out, 0.4, 0.2)


def gym_reception_flap():
    return mix(0.3, *[(i * 0.045, _tick(1100, 5200, 0.009), 0.9 - i * 0.1) for i in range(5)])


def gym_reception_bell():
    return room(mix(1.9, (0, ring(2510, BELL, 1.8), 1), (0, _tick(2000, 8000), 0.5)), 0.5, 0.15)


def gym_reception_cup():
    """A knuckle on a silver cup."""
    return room(mix(2.2, (0, ring(980, [(1, 1, 1.9), (2.71, 0.45, 1.1), (5.15, 0.2, 0.5), (1.006, 0.6, 1.9)], 2.1), 1), (0, _tick(600, 3000), 0.3)), 0.5, 0.15)


def gym_reception_ratchet():
    return mix(0.6, *[(i * 0.055, mix(0.08, (0, _tick(500, 3600, 0.014), 1), (0, ring(410, METAL, 0.07), 0.2)), 0.6 + 0.05 * i) for i in range(6)], (0.36, _thud(120, 0.12, 1500), 1))


def gym_reception_emboss():
    """Four digits pressed into plastic, then the card drops."""
    hit = mix(0.24, (0, _thud(95, 0.14, 1600), 1), (0.012, ring(330, METAL, 0.18), 0.25))
    return room(mix(1.9, *[(i * 0.3, hit, 1) for i in range(4)], (1.3, shape(band(noise(0.3), 400, 2600) * (0.6 + 0.4 * sine(46, 0.3)), 0.03, 0.1), 0.4), (1.62, _tick(700, 3500, 0.03), 0.9)), 0.3, 0.12)


def loop_gym_reception_blender():
    t = times(3.0)
    f = 178 + 5 * np.sin(2 * np.pi * t * 2)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    whirr = sum(np.sin(phase * k) / k ** 0.8 for k in (1, 2, 3, 5, 8, 13))
    return seamless(whirr * 0.16 + band(noise(3.0), 300, 3200) * 0.34 * (0.8 + 0.2 * np.sin(2 * np.pi * 11 * t)), 0.6)


def gym_reception_press():
    creak = shape(sine(slide(210, 150, 0.5), 0.5) * (0.4 + 0.6 * np.abs(sine(37, 0.5))), 0.05, 0.1)
    return mix(1.0, (0, creak, 0.16), (0.2, shape(band(noise(0.55), 500, 4200), 0.12, 0.25), 0.4), (0.72, _thud(140, 0.1, 1300), 0.6))


def gym_reception_plop():
    return mix(0.24, (0, decay(sine(slide(240, 520, 0.1), 0.1), 0.09), 0.8), (0, _thud(150, 0.12, 900), 0.6))


def gym_reception_chute():
    rush = shape(band(noise(1.5), 180, 1500) * slide(1.0, 0.15, 1.5), 0.12, 0.8)
    return room(mix(2.4, (0, _tick(400, 2200, 0.03), 0.8), (0.05, rush, 0.55), (1.75, _thud(62, 0.24, 320), 0.6)), 0.9, 0.35, 1600)


def loop_gym_reception_brush():
    t = times(2.4)
    return seamless(band(noise(2.4), 700, 5200) * (0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 7 * t))) * 0.6 + np.sin(2 * np.pi * 98 * t) * 0.12, 0.5)


def gym_reception_whistle():
    f = 2350 + 170 * np.sign(sine(38, 0.75)) * 0.5 + 60 * sine(76, 0.75)
    return room(shape(np.sin(2 * np.pi * np.cumsum(f) / RATE) * 0.8 + band(noise(0.75), 1800, 5200) * 0.25, 0.02, 0.08), 1.1, 0.35, 5000)


def gym_reception_chime():
    """Three notes that ask for attention, as in 1974."""
    return room(mix(2.4, (0, vibes(67, 0.8, 0.8), 0.8), (0.36, vibes(71, 0.8, 0.8), 0.8), (0.72, vibes(76, 1.1, 0.8), 0.9)), 0.9, 0.3, 3200)


def gym_reception_mic():
    """A finger on the microphone, heard everywhere."""
    thump = band(_thud(110, 0.2, 700), 180, 2400)
    return room(mix(1.3, (0, thump, 1), (0.32, thump, 0.8), (0.5, shape(sine(1230, 0.5), 0.2, 0.25), 0.05)), 0.9, 0.35, 2600)


def gym_reception_keys():
    return mix(0.5, *[(start, ring(pitch, METAL, 0.2), loud) for start, pitch, loud in ((0, 2900, 0.8), (0.05, 3700, 0.6), (0.12, 3150, 0.7), (0.21, 4300, 0.3), (0.27, 3400, 0.3))])


def gym_reception_umbrella():
    return mix(0.6, (0, shape(band(noise(0.18), 300, 2500), 0.03, 0.05), 0.4), (0.15, _thud(105, 0.16, 1600), 1), (0.17, shape(band(noise(0.25), 200, 1400), 0.01, 0.2), 0.5))


def gym_reception_pedal():
    """The grip of the strength machine, squeezed once."""
    return mix(0.28, (0, _tick(500, 2400, 0.02), 0.8), (0.04, ring(240, METAL, 0.2), 0.35), (0.05, _thud(130, 0.1, 900), 0.5))


# Two tunes for the lounge: electric piano, vibraphone, bass and a soft brush.

def _bossa(tune, chords, basses, tempo):
    beats = len(chords) * 4
    comp, low = [], []
    for bar, (chord, root) in enumerate(zip(chords, basses)):
        for at, long in ((0, 1.2), (1.5, 0.8), (3, 0.9)):
            comp += [(bar * 4 + at, n, long, 0.34) for n in chord]
        low += [(bar * 4, root, 1.4, 0.7), (bar * 4 + 1.5, root + 7, 0.5, 0.5), (bar * 4 + 2, root + 7, 1.4, 0.6), (bar * 4 + 3.5, root, 0.5, 0.5)]
    x = play(electric_piano, comp, tempo, beats) * 0.5 + play(vibes, tune, tempo, beats) * 0.75 + play(bass, low, tempo, beats) * 0.8
    beat = 60 / tempo
    drums = np.zeros(len(x) + RATE)
    for bar in range(len(chords)):
        for i in range(8):
            y = brush(0.1, 0.16 if i % 2 else 0.24)
            at = int((bar * 4 + i * 0.5) * beat * RATE)
            drums[at:at + len(y)] += y
        for at_beat in (0, 1.5, 3) if bar % 2 == 0 else (1, 2.5): # A rim click
            y = decay(ring(1700, WOOD, 0.06), 0.04) * 0.22
            at = int((bar * 4 + at_beat) * beat * RATE)
            drums[at:at + len(y)] += y
    return echo_loop(x + drums[:len(x)], 0.9, 0.2, 3500)


def loop_gym_reception_tune_1():
    """Lengths."""
    F, G, E, A = [53, 57, 60, 64], [55, 58, 62, 65], [52, 55, 59, 62], [55, 61, 64, 67]
    chords = [F, F, G, G, E, A, [50, 57, 60, 65], [58, 62, 65, 68]] * 2
    basses = [41, 41, 43, 43, 40, 45, 38, 46] * 2
    a = [(0, 72, 1.5, 0.6), (1.5, 76, 0.5, 0.5), (2, 77, 2, 0.6), (4.5, 76, 0.5, 0.45), (5, 72, 1, 0.5), (6.5, 69, 1.5, 0.5), (8, 70, 1.5, 0.55), (9.5, 74, 0.5, 0.5), (10, 77, 2, 0.6), (13, 74, 0.5, 0.45), (13.5, 72, 2, 0.5),
         (16, 71, 1.5, 0.55), (17.5, 74, 2, 0.5), (20, 73, 1.5, 0.55), (21.5, 76, 2, 0.5), (24, 77, 1, 0.55), (25, 74, 1, 0.5), (26, 69, 2, 0.5), (28.5, 70, 0.5, 0.45), (29, 72, 0.5, 0.5), (29.5, 74, 2, 0.5)]
    b = [(n[0] + 32, n[1] + (12 if 8 <= n[0] < 14 else 0), n[2], n[3] * 0.9) for n in a if n[0] < 24] + [(56, 77, 1.5, 0.5), (57.5, 76, 1.5, 0.45), (60, 72, 3, 0.5)]
    return _bossa(a + b, chords, basses, 112)


def loop_gym_reception_tune_2():
    """The Shallow End."""
    chords = [[50, 57, 60, 64], [55, 59, 62, 65], [48, 55, 59, 64], [57, 60, 64, 67], [50, 53, 57, 60], [52, 56, 59, 62], [57, 60, 64, 67], [55, 58, 61, 64]] * 2
    basses = [38, 43, 36, 45, 38, 40, 45, 43] * 2
    tune = []
    for turn in range(2):
        o = turn * 32
        tune += [(o, 77, 1, 0.5), (o + 1.5, 76, 1.5, 0.5), (o + 3.5, 74, 2.5, 0.5), (o + 7, 71, 1, 0.45), (o + 8, 72, 1.5, 0.55), (o + 10, 76, 1, 0.5), (o + 11.5, 79, 2.5, 0.55), (o + 16, 77, 1, 0.5), (o + 17.5, 74, 1.5, 0.5),
                 (o + 20, 74 if turn else 71, 1.5, 0.5), (o + 22, 68, 1.5, 0.45), (o + 24, 69, 3, 0.55), (o + 28.5, 73, 0.5, 0.4), (o + 29, 76, 2, 0.5)]
    return _bossa(tune, chords, basses, 96)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if not name.startswith(("gym_reception_", "loop_")) or getattr(made, "__module__", "") != "__main__":
            continue
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)


main()
