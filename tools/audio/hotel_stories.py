#!/usr/bin/env python3
"""Makes the sounds of the guests' rooms at the Evenholm. Same style as sounds.py.

  tools/audio/hotel_stories.py        Make whatever is missing
  tools/audio/hotel_stories.py tock   Make those with "tock" in their name again
"""
import sys

from synth import *

CHIME = [(1, 1, 1.1), (2.0, 0.35, 0.6), (2.76, 0.3, 0.4), (5.4, 0.12, 0.15)]


# Mr. Pell's eight doorbells

def hotel_bell_1():  # Ding dong
    return room(mix(2.2, (0, ring(784, CHIME, 1.3), 1), (0.55, ring(622, CHIME, 1.6), 1)), 0.5, 0.15)


def hotel_bell_2():  # Four long tubes
    notes = [68, 64, 66, 59]
    return room(mix(4.2, *[(i * 0.62, ring(hertz(n), BELL, 2.0), 0.9) for i, n in enumerate(notes)]), 0.8, 0.2)


def hotel_bell_3():  # Buzzer
    x = np.sign(sine(97, 0.7)) * 0.5 + band(noise(0.7), 300, 2400) * 0.5
    return shape(band(x, 120, 3000), 0.01, 0.04)


def hotel_bell_4():  # Turn the key: a clapper on a saucer
    return mix(1.4, *[(i * 0.042, ring(2350 + 60 * (i % 2), METAL, 0.3), 1 - i * 0.025) for i in range(24)])


def hotel_bell_5():  # A bird in a box
    parts = []
    for i, start in enumerate([0, 0.16, 0.32, 0.62, 0.74, 0.86, 0.98, 1.3]):
        rise = slide(2600, 3900 - 120 * i, 0.12, 0.6) if i % 3 else slide(3900, 2900, 0.12)
        parts.append((start, shape(sine(rise, 0.12), 0.01, 0.04), 0.8))
    return room(mix(1.7, *parts), 0.4, 0.2)


def hotel_bell_6():  # Gong
    x = sum(decay(sine(110 * k * (1 + 0.002 * i), 3.6, i), 3.2 / (1 + 0.3 * i), 0.03) / (1 + 0.3 * i) for i, k in enumerate([1, 1.52, 2.03, 2.71, 3.4, 4.6]))
    return room(x, 1.0, 0.2)


def hotel_bell_7():  # Music box
    tune = [(0, 88), (1, 84), (2, 79), (3, 84), (4, 86), (5, 91), (7, 86), (8, 84)]
    return room(mix(3.2, *[(b * 0.21, ring(hertz(n), GLASS, 1.0), 0.8) for b, n in tune]), 0.5, 0.2)


def hotel_bell_8():  # A small cough, for quiet houses
    a = decay(band(noise(0.16), 350, 1700), 0.1, 0.012) + decay(sine(slide(190, 130, 0.16), 0.16), 0.1, 0.01) * 0.6
    return mix(0.8, (0, a, 0.8), (0.27, a, 1.0))


def hotel_bell_far():  # The ninth, wherever that is
    x = mix(2.2, (0, ring(740, CHIME, 1.3), 1), (0.6, ring(587, CHIME, 1.6), 1))
    return room(band(x, 200, 1500), 2.6, 1.2, 1800)


def hotel_knock():
    one = decay(band(noise(0.12), 90, 900), 0.06) + ring(170, WOOD, 0.12)
    return room(mix(1.1, (0, one, 0.8), (0.24, one, 0.7), (0.5, one, 0.9)), 0.5, 0.2)


# Mr. Oriel's clocks

def loop_hotel_clocks():
    n = int(8 * RATE)
    out = np.zeros(n)
    for clock in range(26):
        beats = int(dice.choice([8, 16, 16, 20, 24, 32, 40]))
        pitch, loud, late = dice.uniform(900, 3600), dice.uniform(0.12, 0.5), dice.random() * 8 / beats
        for k in range(beats):
            tick = decay(band(noise(0.05), pitch * 0.7, min(pitch * 1.6, 9000)), 0.02) + ring(pitch * (1 if k % 2 else 0.86), WOOD, 0.05)
            at = np.arange(len(tick)) + int((late + k * 8 / beats) * RATE)
            np.add.at(out, at % n, tick * loud)
    return echo_loop(out, 0.4, 0.12)


def hotel_tock():  # The clock for the building
    return room(mix(0.8, (0, ring(120, WOOD, 0.4), 1), (0, decay(band(noise(0.1), 80, 700), 0.05), 0.8), (0.03, ring(76, [(1, 1, 0.4)], 0.6), 0.7)), 1.0, 0.3, 1500)


def hotel_wind():
    return mix(1.5, *[(i * 0.062 + (0.25 if i > 9 else 0), decay(band(noise(0.04), 1200, 6000), 0.018) + ring(1900 + 40 * i, WOOD, 0.04), 0.7) for i in range(20)])


# Papers, cloth and water

def hotel_shutter():
    return mix(0.35, (0, decay(band(noise(0.05), 1500, 9000), 0.02), 1), (0.05, ring(1300, METAL, 0.1), 0.25), (0.13, decay(band(noise(0.07), 900, 6000), 0.03), 0.8))


def hotel_slosh():
    x = band(noise(0.9), 250, 1500) * (0.5 + 0.5 * sine(slide(3, 7, 0.9), 0.9)) + mix(0.9, *[(dice.random() * 0.7, decay(sine(slide(500 + 700 * dice.random(), 1500, 0.07), 0.07), 0.05), 0.3) for _ in range(7)])
    return shape(x, 0.15, 0.4)


def hotel_sheet():
    x = band(noise(1.3), 300, 5000) * np.interp(times(1.3), [0, 0.12, 0.35, 0.6, 1.3], [0, 0.7, 1, 0.35, 0])
    return x * (0.75 + 0.25 * sine(13, 1.3)) + band(noise(1.3), 60, 220) * np.interp(times(1.3), [0, 0.6, 0.7, 1.0, 1.3], [0, 0, 1.5, 0.2, 0])


def hotel_cards():
    return mix(0.9, *[(0.02 + i * 0.024, decay(band(noise(0.03), 1500, 8000), 0.014), 0.5 + 0.02 * i) for i in range(26)], (0.72, decay(band(noise(0.1), 300, 3000), 0.04), 0.9))


def hotel_rings():
    return room(mix(1.3, (0, ring(1450, METAL, 0.9), 1), (0.09, ring(1690, METAL, 0.9), 0.7)), 0.5, 0.2)


def hotel_flourish():
    return room(mix(1.8, *[(i * 0.055, ring(hertz(n), GLASS, 0.7), 0.35 + i * 0.03) for i, n in enumerate([72, 76, 79, 83, 84, 88, 91, 95, 96])]), 0.8, 0.3)


def hotel_scribble():
    return shape(band(noise(1.1), 1800, 7000) * (0.25 + 0.75 * np.abs(sine(slide(5, 9, 1.1), 1.1))), 0.02, 0.1)


def hotel_applause():  # A small house, a long way back
    x = silence(3.4)
    for hands in range(16):
        at, gap, pitch = dice.uniform(0, 0.5), dice.uniform(0.17, 0.27), dice.uniform(700, 1500)
        while at < dice.uniform(2.0, 3.1):
            clap = decay(band(noise(0.05), pitch, pitch * 2.4), 0.02) * dice.uniform(0.4, 1)
            i = int(at * RATE)
            x[i:i + len(clap)] += clap[:len(x) - i]
            at += gap * dice.uniform(0.9, 1.1)
    return room(band(x, 200, 3500), 1.4, 0.6, 2500)


# Dr. Quill and Mrs. Strand

def loop_hotel_wire():
    t = times(5)
    hum = np.sin(2 * np.pi * 60 * t) * 0.35 + np.sin(2 * np.pi * 120 * t) * 0.2
    breath = band(noise(5), 250, 900) * np.maximum(np.sin(2 * np.pi * t / 4.0), 0) ** 2 * 1.3
    return seamless(hum + band(noise(5), 1500, 6000) * 0.25 + breath, 1.0)


def loop_hotel_purr():
    t = times(5)
    beat = np.maximum(np.sin(2 * np.pi * 24 * t), 0) ** 2
    slow = 0.65 + 0.35 * np.sin(2 * np.pi * t / 2.0)
    return seamless((band(noise(5), 50, 420) * beat * 2 + np.sin(2 * np.pi * 48 * t) * beat * 0.4) * slow, 1.0)


def hotel_cat_bell():
    return mix(0.9, *[(d, ring(3700 + 200 * i, METAL, 0.3), 0.5) for i, d in enumerate([0, 0.09, 0.24, 0.31, 0.5])])


def hotel_crunch():
    return mix(1.6, *[(0.1 + i * 0.27 + dice.random() * 0.05, decay(band(noise(0.1), 900, 5200), 0.045), 0.7) for i in range(5)])


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("hotel_", "loop_hotel_")) and callable(make):
            if any(w in name for w in wanted) if wanted else not (OUT / f"{name}.ogg").exists():
                save(name, make())
                print(name)
