#!/usr/bin/env python3
"""Makes the sounds of the club's locker room and baths. Name sounds to make only those."""
import sys

from synth import *


def gym_baths_hiss():
    """Water thrown on hot stones."""
    t = times(4.2)
    flash = band(noise(4.2), 1800, 11000) * np.exp(-t * 1.25) * np.minimum(t / 0.03, 1)
    body = band(noise(4.2), 500, 2500) * np.exp(-t * 2.4) * 0.6
    spit = mix(4.2, *[(dice.uniform(0.05, 2.6) ** 1.2, decay(band(noise(0.05), 2000, 9000), 0.02), dice.uniform(0.2, 0.9)) for _ in range(46)])
    return room(flash + body + spit * 0.6, 0.35, 0.12)


def loop_gym_baths_jets():
    x = band(noise(6), 60, 420) * (0.8 + 1.6 * np.abs(band(noise(6), high=6))) + band(noise(6), 700, 4200) * 0.3 * (0.7 + 1.5 * np.abs(band(noise(6), high=9)))
    glugs = mix(6, *[(dice.uniform(0, 5.8), decay(sine(slide(p, p * 1.8, 0.07), 0.07), 0.05), 0.16) for p in dice.uniform(180, 700, 170)])
    hum = sine(59, 6) * 0.06 + sine(118, 6) * 0.03
    return seamless(x * 0.7 + glugs + hum, 0.8)


def loop_gym_baths_steam():
    return seamless(band(noise(5), 1500, 8000) * (0.8 + 0.7 * np.abs(band(noise(5), high=8))) + band(noise(5), 200, 700) * 0.12, 0.7)


def loop_gym_baths_dryer():
    t = times(5)
    motor = sum(np.sin(2 * np.pi * f * t + i) / (i + 1) for i, f in enumerate((172, 344, 516, 1032))) * 0.13
    return seamless(band(noise(5), 350, 5200) * 0.7 + motor, 0.6)


def gym_baths_valve():
    turn = mix(1.2, *[(i * 0.13, shape(band(noise(0.12), 500, 2600), 0.03, 0.05) * 0.5 + shape(sine(slide(640 + 60 * (i % 3), 820, 0.12), 0.12), 0.03, 0.05) * 0.16, 1) for i in range(7)])
    return room(turn + mix(1.2, (0.95, ring(330, METAL, 0.25), 0.3)), 0.4, 0.2)


def gym_baths_gasp():
    """Cold water, and a breath in."""
    t = times(0.75)
    breath = band(noise(0.75), 700, 4200) * np.sin(np.pi * np.minimum(t / 0.5, 1) ** 0.6) ** 1.5
    return room(shape(breath, 0.02, 0.2), 0.7, 0.3)


def gym_baths_drip():
    drop = decay(sine(slide(700, 1500, 0.06), 0.06), 0.05)
    second = decay(sine(slide(980, 1900, 0.05), 0.05), 0.04)
    return room(mix(0.5, (0, drop, 1), (0.21, second, 0.4)), 1.1, 0.5)


def gym_baths_duck():
    def reed(start, end, seconds):
        f = slide(start, end, seconds, 0.6) + 26 * np.sin(2 * np.pi * 31 * times(seconds))
        return shape(np.tanh(2.6 * sine(f, seconds)) + 0.5 * sine(f * 2.01, seconds), 0.012, 0.05)
    return mix(0.62, (0, reed(760, 1090, 0.19), 0.8), (0.27, reed(980, 640, 0.24), 0.5)) + mix(0.62, (0, shape(band(noise(0.5), 1500, 5000), 0.02, 0.2), 0.08))


def gym_baths_whistle():
    t = times(0.85)
    trill = 2750 + 130 * np.sign(np.sin(2 * np.pi * 34 * t))
    x = sine(trill, 0.85) * (0.75 + 0.25 * np.sin(2 * np.pi * 34 * t)) + band(noise(0.85), 2200, 3800) * 0.2
    return room(shape(x, 0.015, 0.08), 1.6, 0.5)


def gym_baths_buzz():
    """The other telephone, twice."""
    def one():
        t = times(0.6)
        return shape(np.sign(np.sin(2 * np.pi * 88 * t)) * 0.3 + sine(440, 0.6) * 0.25 * np.sign(np.sin(2 * np.pi * 22 * t)), 0.01, 0.03)
    return band(mix(2.0, (0, one(), 1), (1.0, one(), 1)), 300, 3000)


def loop_gym_baths_radio():
    """A tape labeled LAPS: a sunny little samba, a bit worn. Written for Skyrise."""
    chords = [(57, 60, 64, 67), (62, 65, 69, 72), (55, 59, 62, 65), (60, 64, 67, 71), (53, 57, 60, 64), (59, 62, 65, 69), (52, 56, 59, 62), (57, 60, 64, 67)]
    keys, low, lead = [], [], []
    for bar, chord in enumerate(chords * 2):
        b = bar * 4
        for start, long in ((0, 0.4), (0.75, 0.3), (1.5, 0.6), (2.5, 0.3), (3.25, 0.5)):
            keys += [(b + start, note, long, 0.32) for note in chord]
        root = chord[0] - 24 if chord[0] > 55 else chord[0] - 12
        low += [(b, root, 1.3, 0.8), (b + 1.5, root + 7, 0.5, 0.6), (b + 2, root + 7, 1.3, 0.75), (b + 3.5, root, 0.4, 0.6)]
    tune = [(0, 76, 1.4), (1.5, 74, 0.5), (2, 72, 1), (3, 69, 0.9), (4, 72, 1.9), (6.5, 74, 0.5), (7, 77, 0.9), (8, 74, 1.4), (9.5, 71, 0.5), (10, 67, 1.8), (12, 71, 0.9), (13, 72, 0.9), (14, 76, 1.8),
            (16, 72, 1.4), (17.5, 69, 0.5), (18, 65, 1.8), (20.5, 74, 0.5), (21, 72, 0.5), (21.5, 71, 0.5), (22, 69, 1.6), (24, 68, 0.9), (25, 71, 0.9), (26, 74, 1.2), (27.5, 76, 0.5), (28, 72, 2.8)]
    lead = [(s, n, d, 0.5) for s, n, d in tune] + [(s + 32, n + (12 if 0 <= s < 8 else 0), d, 0.45) for s, n, d in tune]
    tempo, beats = 132, 64
    x = play(electric_piano, keys, tempo, beats) * 0.45 + play(bass, low, tempo, beats) * 0.6 + play(vibes, lead, tempo, beats) * 0.5
    beat = 60 / tempo
    shaker = mix(beats * beat, *[(i * beat / 4, brush(0.05, 0.3), 0.55 if i % 4 in (0, 3) else 0.25) for i in range(beats * 4)])
    rim = mix(beats * beat, *[((bar * 4 + s) * beat, ring(900, WOOD, 0.12), 0.4) for bar in range(beats // 4) for s in (0, 1.5, 3) + ((1, 2.5) if bar % 2 else ())])
    n = min(len(x), len(shaker))
    worn = band(x[:n] + shaker[:n] * 0.5 + rim[:n] * 0.4, 160, 4800)
    return worn + band(noise(n / RATE + 0.1), 2500, 7000)[:n] * 0.012 * np.max(np.abs(worn))


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("gym_baths_", "loop_gym_baths_")) and (not wanted or name in wanted):
            save(name, make())
            print(name)
