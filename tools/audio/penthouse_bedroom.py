#!/usr/bin/env python3
"""Makes the sounds of the penthouse's bedrooms and bathroom.

  tools/audio/penthouse_bedroom.py            Make whatever is missing
  tools/audio/penthouse_bedroom.py drawer     Make those with "drawer" in their name again
"""
import sys

from synth import *


def penthouse_bedroom_drawer_open():
    rub = band(noise(0.42), 180, 1400) * np.linspace(0.5, 1, int(0.42 * RATE))
    return mix(0.6, (0, shape(rub, 0.05, 0.08), 0.5), (0.4, ring(190, WOOD, 0.15), 0.9))


def penthouse_bedroom_drawer_close():
    rub = band(noise(0.32), 180, 1200)
    return mix(0.55, (0, shape(rub, 0.04, 0.04), 0.45), (0.3, ring(150, WOOD, 0.2), 1.1))


def penthouse_bedroom_lamp_click():
    return mix(0.2, (0, decay(band(noise(0.03), 1500, 7000), 0.01), 0.7), (0.05, ring(1300, METAL, 0.12), 0.35), (0.05, decay(band(noise(0.04), 600, 4000), 0.015), 1))


def penthouse_bedroom_hangers():
    return mix(0.7, (0, shape(band(noise(0.4), 1800, 6000), 0.05, 0.2), 0.25), *[(0.03 + i * 0.07 + dice.random() * 0.03, ring(dice.uniform(1500, 2900), METAL, 0.18), 0.35) for i in range(6)])


def penthouse_bedroom_cloth():
    x = band(noise(0.55), 700, 5200) * (0.4 + 2.2 * np.abs(band(noise(0.55), high=16)))
    return shape(x, 0.09, 0.25)


def penthouse_bedroom_curtain():
    rings = [(0.08 + i * 0.075 + dice.random() * 0.02, ring(dice.uniform(1700, 2500), METAL, 0.1), 0.16) for i in range(14)]
    return mix(1.4, (0, shape(band(noise(1.2), 300, 3200) * (0.6 + band(noise(1.2), high=9) * 5), 0.15, 0.4), 0.7), *rings)


def penthouse_bedroom_clock_wind():
    return mix(0.75, *[(i * 0.045, decay(band(noise(0.03), 1200, 6000), 0.012), 0.6 + 0.3 * (i % 2)) for i in range(13)], (0.62, ring(900, METAL, 0.12), 0.4))


def loop_penthouse_bedroom_clock_tick():
    x = silence(2.0)
    for i in range(8):
        x += mix(2.0, (i * 0.25 + 0.02, ring(2300 if i % 2 else 1900, WOOD, 0.05), 0.7), (i * 0.25 + 0.02, decay(band(noise(0.02), 3000, 9000), 0.008), 0.5))
    return x


def loop_penthouse_bedroom_alarm():
    x = silence(1.0)
    for i in range(22):
        x += mix(1.0, (i / 22, ring(1870 if i % 2 else 2120, BELL, 0.3)[: int((1 - i / 22) * RATE)], 0.5))
    return x


def penthouse_bedroom_spritz():
    return mix(0.6, (0, shape(band(noise(0.22), 2500, 11000), 0.02, 0.12), 0.9), (0.24, shape(band(noise(0.3), 700, 2600), 0.08, 0.18), 0.2))


def penthouse_bedroom_hairbrush():
    stroke = shape(band(noise(0.42), 1600, 7000) * (0.7 + 0.3 * sine(60, 0.42)), 0.12, 0.2)
    return mix(1.7, (0, stroke, 0.6), (0.55, stroke, 0.7), (1.1, stroke, 0.55))


def loop_penthouse_bedroom_music_box():
    """A small waltz of our own. The comb has lost one tooth: the last note never comes."""
    def tine(note, seconds, loud):
        return ring(hertz(note), [(1, 1, 1.1), (2.0, 0.25, 0.5), (5.4, 0.18, 0.12)], 1.5) * loud
    tune = [(0, 76, 1, .8), (1, 79, 1, .55), (2, 83, 1, .6), (3, 84, 2, .8), (5, 83, 1, .5), (6, 79, 1, .7), (7, 76, 1, .5), (8, 74, 1, .5), (9, 71, 2, .8), (11, 74, 1, .5),
            (12, 76, 1, .8), (13, 79, 1, .55), (14, 83, 1, .6), (15, 88, 2, .8), (17, 86, 1, .5), (18, 83, 1, .7), (19, 81, 1, .5), (20, 78, 1, .55), (21, 79, 1.5, .8)]
    low = [(b, n, 1, .35) for bar, notes in enumerate([(52, 59, 64), (57, 60, 64), (52, 59, 64), (47, 59, 62), (52, 59, 64), (57, 60, 64), (47, 57, 62), (52, 59, 64)]) for b, n in zip((bar * 3, bar * 3 + 1, bar * 3 + 2), notes)]
    return play(tine, tune + [(b, n + 12, l, v) for b, n, l, v in low], 104, 24)


def penthouse_bedroom_bed():
    creak = sum(sine(slide(p, p * 1.25, 0.5) + 14 * sine(23, 0.5), 0.5) * w for p, w in ((210, 0.4), (430, 0.25), (640, 0.12)))
    return mix(1.1, (0, shape(band(noise(0.8), 200, 1800), 0.12, 0.5), 0.8), (0.12, shape(creak, 0.1, 0.3), 0.14))


def penthouse_bedroom_dream():
    """A slow swell to sleep by."""
    x = sum(sine(hertz(n) * d, 9, dice.uniform(0, 6)) * w * (0.75 + 0.25 * sine(0.21 + i * 0.07, 9)) for i, (n, w) in enumerate(((45, 0.9), (52, 0.6), (57, 0.5), (59, 0.35), (64, 0.3), (71, 0.16))) for d in (0.997, 1.003))
    return room(shape(x + band(noise(9), 200, 700) * 0.3, 2.5, 3.5), 2.0, 0.4, 2200, tail=False)


def water(seconds, low, high, bubbles, deep=0.5):
    x = band(noise(seconds), low, high) * (0.7 + band(noise(seconds), high=12) * 4) + band(noise(seconds), 60, 260) * deep
    for _ in range(int(bubbles * seconds)):
        f = dice.uniform(280, 900)
        drop = decay(sine(slide(f, f * 1.5, 0.07), 0.07), 0.05) * dice.uniform(0.1, 0.4)
        i = dice.integers(0, len(x) - len(drop))
        x[i:i + len(drop)] += drop
    return x


def loop_penthouse_bedroom_bath():
    return seamless(water(4.5, 250, 2600, 34, 1.0), 0.6)


def loop_penthouse_bedroom_shower():
    return seamless(water(3.6, 1200, 8000, 14, 0.3), 0.6)


def penthouse_bedroom_drain():
    x = band(noise(2.6), 120, 900) * (0.5 + 0.5 * np.sign(sine(slide(9, 19, 2.6), 2.6))) + band(noise(2.6), 300, 1800) * 0.4
    return shape(x, 0.1, 0.9)


def penthouse_bedroom_flush():
    chain = mix(5.0, *[(i * 0.03, ring(2100 + 300 * (i % 3), METAL, 0.06), 0.25) for i in range(8)], (0.28, ring(160, METAL, 0.3), 0.6))
    rush = water(4.4, 180, 3200, 20, 1.2) * np.concatenate([np.linspace(0, 1, int(0.3 * RATE)), np.ones(int(1.6 * RATE)), np.linspace(1, 0, int(4.4 * RATE) - int(0.3 * RATE) - int(1.6 * RATE)) ** 1.5])
    return mix(5.0, (0, chain, 0.6), (0.35, rush, 1))


def penthouse_bedroom_tap():
    squeak = sine(slide(1900, 2500, 0.16) + 60 * sine(44, 0.16), 0.16)
    return mix(0.35, (0, shape(squeak, 0.02, 0.06), 0.25), (0.02, shape(band(noise(0.18), 500, 2400), 0.03, 0.09), 0.5))


def penthouse_bedroom_duck():
    reed = lambda a, b, n: shape(np.sign(sine(slide(a, b, n), n)) * 0.4 + sine(slide(a, b, n), n) * 0.6, 0.015, 0.04)
    return band(mix(0.42, (0, reed(780, 1080, 0.14), 0.9), (0.2, reed(980, 620, 0.16), 0.5)), 500, 5000)


def penthouse_bedroom_wipe():
    return mix(0.7, (0, shape(band(noise(0.6), 900, 4200), 0.08, 0.2), 0.4), (0.1, shape(sine(slide(900, 1500, 0.4) + 30 * sine(31, 0.4), 0.4), 0.1, 0.15), 0.12))


def penthouse_bedroom_scale():
    return mix(0.9, (0, ring(140, METAL, 0.4), 0.7), (0, decay(band(noise(0.1), 100, 900), 0.06), 0.8), (0.1, decay(sine(38 + 8 * sine(9, 0.7), 0.7), 0.6) + decay(sine(420, 0.7), 0.4) * 0.15, 0.5))


def penthouse_bedroom_bell_near():
    return mix(0.6, (0, shape(band(noise(0.3), 500, 3000), 0.05, 0.15), 0.3), (0.12, ring(620, METAL, 0.2), 0.25), (0.14, ring(240, WOOD, 0.1), 0.7))


def penthouse_bedroom_bell_far():
    """A bell on a spring, several rooms and a stair away."""
    hits = [(0.02 + i * 0.13 * (1 + i * 0.04), ring(1480, BELL, 0.9), 0.9 * 0.82 ** i) for i in range(9)]
    return room(band(mix(2.6, *hits), 250, 1700), 1.6, 0.9, 1500)


def penthouse_bedroom_piece_up():
    return mix(0.14, (0, decay(band(noise(0.05), 1200, 6000), 0.02), 0.5), (0.03, ring(700, WOOD, 0.08), 0.3))


def penthouse_bedroom_piece_fits():
    return mix(0.25, (0, ring(480, WOOD, 0.12), 0.8), (0.035, ring(660, WOOD, 0.12), 1), (0.035, decay(band(noise(0.03), 1000, 5000), 0.012), 0.5))


def penthouse_bedroom_puzzle_done():
    return room(mix(2.2, *[(i * 0.17, ring(hertz(n), [(1, 1, 1.2), (2, 0.3, 0.6), (5.4, 0.15, 0.12)], 1.6), 0.6) for i, n in enumerate((64, 71, 76, 79, 83))]), 1.2, 0.3)


def penthouse_bedroom_card_slide():
    return mix(0.3, (0, shape(band(noise(0.16), 900, 5000), 0.03, 0.05), 0.5), (0.15, ring(560, WOOD, 0.1), 0.9), (0.15, ring(1700, METAL, 0.08), 0.3))


def penthouse_bedroom_glass():
    return mix(0.5, (0, ring(2700, GLASS, 0.4), 0.7), (0.05, ring(3150, GLASS, 0.3), 0.4))


def loop_penthouse_bedroom_belt():
    t = times(2)
    x = sum(np.sin(2 * np.pi * 40 * k * t + k) / k for k in (1, 2, 3, 5)) * (0.7 + 0.3 * np.sin(2 * np.pi * 10 * t))
    return x + np.resize(seamless(band(noise(2.31), 200, 1500), 0.3), len(t)) * (0.4 + 0.4 * np.sign(np.sin(2 * np.pi * 10 * t))) * 0.8


LOUD = {"loop_penthouse_bedroom_clock_tick": 0.4, "loop_penthouse_bedroom_music_box": 0.5, "penthouse_bedroom_dream": 0.5, "penthouse_bedroom_spritz": 0.4, "penthouse_bedroom_cloth": 0.5}


if __name__ == "__main__":
    for sound, made in list(globals().items()):
        if "penthouse_bedroom_" not in sound or not callable(made):
            continue
        if (sys.argv[1:] and sys.argv[1] in sound) or (not sys.argv[1:] and not (OUT / f"{sound}.ogg").exists()):
            save(sound, made(), LOUD.get(sound, 0.7), 1 if sound.startswith(("loop", "penthouse_bedroom_dream", "penthouse_bedroom_flush")) else 0)
            print("made", sound)
