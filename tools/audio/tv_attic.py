#!/usr/bin/env python3
"""Makes the sounds of Vesper Television's puppet studio, green room and scene dock.

  tools/audio/tv_attic.py                 Make whatever is missing
  tools/audio/tv_attic.py tv_attic_pour   Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def warble(seconds, start, end, vowel, buzz=0.35, flutter=0.0, breath=0.05):
    """A syllable from a puppet's throat: a buzzy tone through two formants."""
    pitch = slide(start, end, seconds, 0.7) * (1 + flutter * np.sin(2 * np.pi * 26 * times(seconds)))
    voice = sine(pitch, seconds) + buzz * sine(pitch * 2, seconds) + buzz * 0.7 * sine(pitch * 3, seconds) + buzz * 0.4 * np.sign(sine(pitch, seconds))
    low, high = vowel
    x = voice * 0.25 + band(voice, low * 0.75, low * 1.3) + 0.6 * band(voice, high * 0.8, high * 1.25)
    return shape(x + noise(seconds) * breath, 0.018, 0.06)


def tv_attic_puppet_owl_0():
    return warble(0.2, 250, 215, (380, 900), 0.2, breath=0.09)


def tv_attic_puppet_owl_1():
    return warble(0.17, 215, 262, (450, 1100), 0.25, breath=0.09)


def tv_attic_puppet_owl_2():
    return mix(0.22, (0, shape(band(noise(0.09), 1800, 6000), 0.02, 0.04), 0.5), (0.06, warble(0.15, 240, 200, (400, 950), 0.2), 1))


def tv_attic_puppet_moth_0():
    return warble(0.18, 175, 150, (520, 1300), 0.6, 0.09, 0.14)


def tv_attic_puppet_moth_1():
    return warble(0.15, 150, 185, (640, 1500), 0.6, 0.1, 0.14)


def tv_attic_puppet_moth_2():
    return warble(0.22, 165, 140, (420, 1200), 0.6, 0.12, 0.14)


def tv_attic_puppet_pigeon_0():
    return warble(0.24, 235, 275, (420, 800), 0.3, 0.16)


def tv_attic_puppet_pigeon_1():
    return warble(0.18, 280, 230, (500, 1000), 0.3, 0.18)


def tv_attic_puppet_pigeon_2():
    return warble(0.14, 225, 225, (600, 1200), 0.45, 0.08)


def tv_attic_puppet_moon_0():
    return warble(0.15, 520, 640, (700, 2200), 0.3)


def tv_attic_puppet_moon_1():
    return warble(0.18, 660, 500, (850, 1900), 0.3)


def tv_attic_puppet_moon_2():
    return warble(0.13, 560, 600, (600, 2400), 0.3)


def tv_attic_toy_piano():
    tines = [(1, 1, 0.9), (2.77, 0.35, 0.35), (5.2, 0.3, 0.16), (8.1, 0.12, 0.08)]
    return mix(1.1, (0, ring(523.25, tines, 1.1), 1), (0, decay(band(noise(0.04), 900, 5000), 0.015), 0.5))


def tv_attic_music_note():
    return ring(1046.5, [(1, 1, 0.6), (3.0, 0.25, 0.2), (6.2, 0.12, 0.08)], 0.7)


def loop_tv_attic_music_box():
    """The show's tune: E G A G E D C, and what comes after it."""
    def comb(note, seconds, loud):
        return ring(hertz(note), [(1, 1, 1.5), (3.02, 0.22, 0.5), (6.3, 0.1, 0.12)], 2.0) * loud
    tune = [(0, 76, 0), (1, 79, 0), (2, 81, 0), (3, 79, 0), (4, 76, 0), (5, 74, 0), (6, 72, 0),
            (9, 74, 0), (10, 76, 0), (11, 77, 0), (12, 76, 0), (13, 72, 0), (14, 69, 0), (15, 67, 0),
            (18, 76, 0), (19, 79, 0), (20, 81, 0), (21, 84, 0), (22, 83, 0), (23, 79, 0), (24, 81, 0),
            (27, 77, 0), (28, 76, 0), (29, 74, 0), (30, 71, 0), (31, 74, 0), (32, 72, 0)]
    low = [(b, n, 0) for b, n in ((0, 60), (3, 57), (6, 60), (9, 55), (12, 57), (15, 60), (18, 60), (21, 64), (24, 57), (27, 53), (30, 55), (33, 60))]
    notes = [(b, n + 12, 1, 0.8) for b, n, _ in tune] + [(b, n + 12, 1, 0.35) for b, n, _ in low] + [(b + 1, n + 19, 1, 0.22) for b, n, _ in low]
    x = play(comb, notes, 104, 36)
    clicks = silence(len(x) / RATE)
    for i in range(72):
        clicks += mix(len(x) / RATE, (i * 60 / 104 / 2, decay(band(noise(0.02), 2500, 8000), 0.006), 0.02))
    return echo_loop(x + clicks[: len(x)], 0.7, 0.15, 5000)


def loop_tv_attic_motor():
    t = times(2)
    return np.sin(2 * np.pi * 60 * t) * 0.4 + np.sin(2 * np.pi * 120 * t) * 0.3 + seamless(band(noise(2.4), 200, 1600), 0.4) * (0.5 + 0.2 * np.sin(2 * np.pi * 6 * t))


def loop_tv_attic_fan():
    x = band(noise(5), 60, 900) + band(noise(5), 900, 4000) * 0.25
    x = seamless(x, 1.0)
    t = np.arange(len(x)) / RATE
    return x * (0.8 + 0.2 * np.sin(2 * np.pi * 16 * t)) + 0.15 * np.sin(2 * np.pi * 64 * t)


def tv_attic_backdrop_roll():
    rattle = mix(1.6, *[(i * 0.055 + (0.12 if i > 10 else 0), decay(band(noise(0.05), 500, 3500), 0.02), 0.3 + 0.2 * dice.random()) for i in range(26)])
    return rattle + shape(band(noise(1.6), 300, 1800), 0.1, 0.3) * 0.18 + mix(1.6, (1.48, decay(band(noise(0.1), 100, 900), 0.06), 0.9))


def tv_attic_curtain():
    x = shape(band(noise(1.0), 400, 4500), 0.15, 0.4) * 0.5
    return x + mix(1.0, *[(0.05 + i * 0.07 + 0.02 * dice.random(), ring(2600 + 700 * dice.random(), METAL, 0.1), 0.08) for i in range(11)])


def tv_attic_ratchet():
    return mix(1.4, *[(i * 0.075, ring(700 + 40 * (i % 2), WOOD, 0.08), 0.6) for i in range(17)], *[(i * 0.075, decay(band(noise(0.03), 1500, 6000), 0.01), 0.3) for i in range(17)])


def tv_attic_boing():
    t = times(1.1)
    pitch = 170 + 60 * np.sin(2 * np.pi * 9 * t) * np.exp(-t * 2.2) + 80 * np.exp(-t * 12)
    return decay(sine(pitch, 1.1) + 0.5 * sine(pitch * 2.6, 1.1) + 0.25 * sine(pitch * 5.1, 1.1), 0.9)


def tv_attic_box_shut():
    return mix(0.3, (0, decay(band(noise(0.1), 150, 1500), 0.05), 1), (0, ring(210, WOOD, 0.2), 1), (0.045, decay(band(noise(0.05), 500, 3000), 0.02), 0.4))


def tv_attic_creak():
    seconds = 0.65
    pulses = np.sign(sine(slide(38, 74, seconds, 0.8), seconds)) - np.sign(sine(slide(38, 74, seconds, 0.8), seconds, 0.5))
    return shape(band(pulses, 420, 2600) * (0.6 + 0.4 * sine(5, seconds)), 0.08, 0.2)


def tv_attic_pour():
    x = band(noise(1.9), 500, 3800) * (0.6 + 1.5 * np.abs(band(noise(1.9), high=16)))
    rise = sine(slide(330, 760, 1.9), 1.9) * (0.5 + 0.5 * np.abs(band(noise(1.9), high=25)) * 8) * 0.12
    return shape(x * 0.5 + rise, 0.08, 0.2)


def tv_attic_dial():
    return mix(0.16, (0, ring(480, WOOD, 0.12), 1), (0.012, decay(band(noise(0.06), 800, 5000), 0.015), 0.9), (0.05, decay(band(noise(0.05), 600, 3000), 0.012), 0.5))


def tv_attic_drawer():
    return mix(0.6, (0, shape(band(noise(0.42), 200, 1800), 0.06, 0.12), 0.5), (0.4, decay(band(noise(0.1), 120, 900), 0.06), 1))


def tv_attic_squawk():
    return mix(0.35, (0, decay(band(noise(0.05), 600, 3500), 0.02), 0.8), (0.03, shape(band(noise(0.25), 700, 3000), 0.01, 0.12), 0.3), (0.04, shape(sine(880, 0.16) + 0.5 * sine(1108, 0.16), 0.01, 0.05), 0.5))


def tv_attic_pen():
    return mix(0.9, *[(i * 0.09 + 0.03 * dice.random(), shape(band(noise(0.08), 2200, 7000), 0.02, 0.04), 0.4 + 0.4 * dice.random()) for i in range(9)])


def tv_attic_piece():
    return mix(0.2, (0, shape(band(noise(0.06), 700, 3000), 0.02, 0.02), 0.25), (0.06, ring(1050, WOOD, 0.13), 1), (0.062, decay(band(noise(0.03), 1500, 6000), 0.01), 0.5))


def tv_attic_foam():
    return mix(0.3, (0, decay(band(noise(0.25), 80, 700), 0.1), 1), (0.01, decay(sine(slide(170, 90, 0.2), 0.2), 0.12), 0.5), (0.05, decay(band(noise(0.15), 1200, 3500), 0.05), 0.12))


def tv_attic_smash():
    parts = [(0.02 + 0.45 * dice.random() ** 2, ring(dice.uniform(2200, 6500), GLASS, 0.25), dice.uniform(0.1, 0.45)) for _ in range(28)]
    return mix(0.9, (0, decay(band(noise(0.2), 1200, 9000), 0.08), 1), *parts)


def tv_attic_phone_ring():
    seconds = 1.9
    t = times(seconds)
    strike = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 21 * t))
    tone = sum(sine(f, seconds, i) * a for i, (f, a) in enumerate(((1180, 1), (1492, 0.8), (2430, 0.4), (3560, 0.25), (590, 0.2))))
    x = tone * np.convolve(strike, np.exp(-np.arange(1800) / 500), "same") / 500 * np.minimum(1, np.exp(-(t - 1.45) * 9))
    return shape(x, 0.004, 0.1)


def tv_attic_phone_up():
    return mix(0.3, (0, ring(420, WOOD, 0.1), 0.8), (0, decay(band(noise(0.08), 500, 3500), 0.03), 0.8), (0.09, ring(1700, METAL, 0.2), 0.12))


def tv_attic_wheels():
    x = shape(band(noise(1.4), 120, 1100) * (0.7 + 0.3 * sine(9, 1.4)), 0.2, 0.3)
    return x * 0.6 + mix(1.4, *[(0.1 + i * 0.13, ring(1900 + 200 * dice.random(), METAL, 0.12), 0.05) for i in range(9)])


def tv_attic_flat_slide():
    x = shape(band(noise(1.15), 150, 1400), 0.12, 0.2) * (0.7 + 0.3 * sine(14, 1.15)) * 0.6
    return x + mix(1.15, (1.0, decay(band(noise(0.14), 90, 800), 0.08), 1.1))


def tv_attic_brush():
    return shape(band(noise(0.32), 900, 4200) * (0.6 + 0.4 * sine(31, 0.32)), 0.05, 0.15)


def tv_attic_clatter():
    return mix(0.9, (0, decay(band(noise(0.1), 700, 5000), 0.04), 1), *[(0.06 + 0.6 * dice.random() ** 1.3, ring(dice.uniform(380, 1150), WOOD, 0.14), dice.uniform(0.4, 1)) for _ in range(15)])


def tv_attic_thunder():
    t = times(2.4)
    shake = 0.5 + 0.5 * np.sin(2 * np.pi * (7 + 3 * np.sin(t * 2)) * t)
    x = band(noise(2.4), 40, 260) + 0.35 * band(noise(2.4), 260, 1500)
    return decay(x * (0.35 + 0.65 * shake), 2.2, 0.03) + mix(2.4, *[(i * 0.14, ring(95 + 20 * dice.random(), METAL, 0.6), 0.25) for i in range(9)])


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if "tv_attic" not in name or not callable(made):
            continue
        if (name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.6 if name.startswith("loop_") else 0.7, 1)
            print("made", name)


if __name__ == "__main__":
    main()
