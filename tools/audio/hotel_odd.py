#!/usr/bin/env python3
"""Makes the sounds of rooms 2508 and 2513 in art/sounds.

  tools/audio/hotel_odd.py              Make whatever is missing
  tools/audio/hotel_odd.py hotel_odd_owl   Make these again
"""
import sys

from synth import *


def hum(pitch, seconds, partials=8, fall=1.1):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * pitch * k * t + k * k) / k ** fall for k in range(1, partials + 1))


def slow(seconds, speed, low=0.0, high=1.0):
    """Wandering loudness."""
    x = band(noise(seconds + 2), high=speed)[RATE * 2 - RATE:][: int(seconds * RATE)]
    x = np.concatenate([x, np.zeros(max(0, int(seconds * RATE) - len(x)))])
    x = (x - x.min()) / (x.max() - x.min() + 1e-9)
    return low + (high - low) * x


# Room 2508

def loop_hotel_odd_bed():
    t = times(4)
    beat = 0.7 + 0.3 * np.sin(2 * np.pi * 2.25 * t)
    return (hum(57, 4, 9, 0.9) * beat + band(noise(4), 300, 1400) * 0.25 * np.maximum(np.sin(2 * np.pi * 28.5 * t), 0)) * 0.5


def loop_hotel_odd_aircon():
    x = hum(60, 5.5, 5, 1.2) * 0.25 + band(noise(5.5), 120, 2400) * 0.35
    for i in range(70):
        at = i * 0.077 + dice.uniform(0, 0.012)
        x += mix(5.5, (at, ring(dice.choice([610, 820, 1130]), METAL, 0.07) + decay(band(noise(0.07), 800, 4500), 0.02), dice.uniform(0.05, 0.3) * (1.0 if i % 9 else 2.0)))
    return seamless(x, 0.5)


def loop_hotel_odd_static():
    return seamless(band(noise(3), 500, 9000) * slow(3, 6, 0.75, 1.0), 0.3)


def loop_hotel_odd_tone():
    return sine(440, 2) * 0.4 + sine(60, 2) * 0.1


def loop_hotel_odd_road():
    x = band(noise(9), 60, 420) * slow(9, 0.8, 0.5, 1.0) * 1.6
    for i in range(13):
        for step in (0, 0.13):
            x += mix(9, (0.25 + i * 0.66 + step, decay(band(noise(0.12), 60, 300), 0.08), 1.6))
    tune = [(0, 57, 3, .4), (3, 60, 1, .3), (4, 64, 4, .4), (8, 62, 3, .4), (11, 60, 1, .3), (12, 55, 4, .4)]
    music = np.resize(band(play(pluck, tune, 107, 16), 250, 3200), len(x))
    return seamless(x + music * 1.1, 0.6)


def loop_hotel_odd_murmur():
    """A voice too quiet to follow, down a telephone line."""
    out = silence(9)
    at = 0.2
    while at < 8.4:
        for _ in range(dice.integers(3, 9)):
            long = dice.uniform(0.08, 0.2)
            pitch = dice.uniform(165, 215)
            buzz = hum(pitch, long, 14, 0.7)
            f = dice.uniform(320, 800)
            said = band(buzz, f * 0.8, f * 1.25) + band(buzz, 1100, 2100 + dice.uniform(-400, 400)) * 0.6
            out += mix(9, (at, shape(said, 0.02, 0.03), dice.uniform(0.5, 1)))
            at += long + dice.uniform(0.01, 0.05)
            if at > 8.4:
                break
        at += dice.uniform(0.35, 0.8)
    return band(out, 400, 3000) + band(noise(9), 400, 3000) * 0.012


def loop_hotel_odd_morning():
    """Two or three birds and a long way of nothing."""
    x = band(noise(14), 80, 500) * slow(14, 0.5, 0.1, 0.35)
    for at, base in ((0.8, 3400), (1.5, 3400), (4.6, 4300), (5.0, 4300), (5.35, 4300), (8.2, 3400), (8.9, 3400), (11.4, 2700)):
        for i in range(3):
            chirp = shape(sine(slide(base * (1 + 0.12 * i), base * (0.86 + 0.1 * i), 0.11), 0.11), 0.02, 0.05)
            x += mix(14, (at + i * 0.14, chirp, 0.16))
    return seamless(room(x, 0.9, 0.3), 1.0)


def loop_hotel_odd_truck():
    x = hum(47, 4, 16, 0.75) * 0.5 + hum(70.5, 4, 6) * 0.2 + band(noise(5), 80, 1800)[: RATE * 4] * 0.6
    return seamless(x, 0.5)


def hotel_odd_flip():
    return mix(0.2, (0, decay(band(noise(0.05), 1500, 7000), 0.012), 0.7), (0.045, ring(900, WOOD, 0.1), 0.7), (0.045, decay(band(noise(0.05), 800, 5000), 0.015), 0.8))


def hotel_odd_coin():
    return mix(1.0, (0, ring(3900, METAL, 0.2), 0.5), (0.16, ring(3100, METAL, 0.3), 0.6), (0.3, ring(2500, METAL, 0.3), 0.5), (0.52, ring(420, METAL, 0.3), 1), (0.52, decay(band(noise(0.1), 300, 3000), 0.04), 0.8))


def hotel_odd_blinds():
    return mix(0.8, *[(0.02 + i * 0.021 + dice.random() * 0.012, ring(dice.uniform(1500, 3600), METAL, 0.06) * 0.4 + decay(band(noise(0.06), 1500, 8000), 0.02), dice.uniform(0.3, 0.9)) for i in range(28)])


def hotel_odd_thump():
    return mix(0.8, (0, decay(sine(slide(150, 70, 0.2), 0.2), 0.12), 1), (0, decay(band(noise(0.2), 200, 2500), 0.06), 0.8), (0.06, ring(480, METAL, 0.5), 0.35))


def hotel_odd_paper():
    x = band(noise(0.5), 1800, 9000) * slow(0.5, 30, 0.0, 1.0)
    return shape(x, 0.02, 0.1)


# Room 2513

def loop_hotel_odd_night():
    """Wind high in the firs, and crickets a long way off."""
    x = band(noise(17), 180, 1100) * slow(17, 0.25, 0.15, 1.0) * 0.9 + band(noise(17), 60, 220) * 0.4
    t = times(17)
    chirp = np.maximum(np.sin(2 * np.pi * 14 * t), 0) ** 2 * (np.sin(2 * np.pi * 0.62 * t) > -0.2)
    x += np.sin(2 * np.pi * 4150 * t) * chirp * 0.035 + np.sin(2 * np.pi * 4420 * t + 1) * np.roll(chirp, 9000) * 0.02
    return seamless(x, 2.0)


def loop_hotel_odd_stream():
    x = band(noise(7), 350, 2600) * slow(7, 5, 0.4, 0.9) * 0.45
    for _ in range(260):
        f = dice.uniform(420, 1500)
        x += mix(7, (dice.uniform(0, 6.8), decay(sine(slide(f, f * dice.uniform(1.1, 1.7), 0.09), 0.09), 0.05, 0.008), dice.uniform(0.1, 0.45)))
    return seamless(x, 0.8)


def loop_hotel_odd_fire():
    x = band(noise(8), 90, 700) * slow(8, 3, 0.4, 1.0) * 0.6
    for _ in range(130):
        x += mix(8, (dice.uniform(0, 7.9), decay(band(noise(0.05), dice.uniform(600, 2000), 7000), dice.uniform(0.004, 0.02), 0.0005), dice.random() ** 3 * 3.0))
    return seamless(x, 0.6)


def loop_hotel_odd_rain():
    x = band(noise(6), 900, 7000) * 0.18
    for _ in range(420):
        x += mix(6, (dice.uniform(0, 5.9), decay(band(noise(0.04), dice.uniform(250, 900), 3000), 0.02), dice.uniform(0.1, 0.9)))
    return seamless(x, 0.6)


def loop_hotel_odd_waltz():
    """A dance band on a small radio with a poor signal."""
    chords = [(48, 64, 67), (45, 60, 64), (41, 60, 65), (43, 59, 65)] * 2
    tune = [(0, 76, 2, .5), (2, 79, 1, .4), (3, 76, 2, .5), (5, 72, 1, .4), (6, 77, 2, .5), (8, 76, 1, .4), (9, 74, 3, .5),
            (12, 76, 2, .5), (14, 79, 1, .4), (15, 84, 2, .5), (17, 81, 1, .4), (18, 79, 1, .4), (19, 77, 1, .4), (20, 74, 1, .4), (21, 72, 3, .5)]
    x = play(clarinet, tune, 96, 24) * 0.8
    notes = []
    for i, (low, a, b_) in enumerate(chords):
        notes += [(i * 3, low, 1, .5), (i * 3 + 1, a, .6, .35), (i * 3 + 1, b_, .6, .35), (i * 3 + 2, a, .6, .3), (i * 3 + 2, b_, .6, .3)]
    x += play(piano, notes, 96, 24)
    x = band(np.tanh(echo_loop(x, 1.6, 0.6) * 2.0), 450, 2900)
    return x / np.max(np.abs(x)) + band(noise(len(x) / RATE), 700, 5000)[: len(x)] * 0.09


def hotel_odd_owl():
    out = silence(3.2)
    for at, long, f in ((0.0, 0.32, 395), (0.62, 0.16, 400), (0.86, 0.16, 400), (1.2, 0.75, 385)):
        t = times(long)
        x = sine(slide(f * 0.94, f, long, 0.3) * (1 + 0.012 * np.sin(2 * np.pi * 7 * t)), long) + sine(f * 2, long) * 0.06
        out += mix(3.2, (at, shape(x, 0.05, 0.12), 1))
    return room(out, 1.6, 0.6, 1800)


def hotel_odd_whistle():
    out = silence(1.3)
    for at, long, a, b_ in ((0.0, 0.3, 1150, 1480), (0.42, 0.5, 1480, 1180)):
        x = sine(slide(a, b_, long, 0.6), long) + band(noise(long), 1000, 3000) * 0.05
        out += mix(1.3, (at, shape(x, 0.04, 0.1), 1))
    return room(out, 1.2, 0.4, 3500)


def hotel_odd_cap():
    return room(ring(392, [(1, 1, 1.0), (2.0, 0.18, 0.5), (3.93, 0.16, 0.25), (6.1, 0.05, 0.1)], 1.5), 1.2, 0.4, 3000)


def hotel_odd_rustle():
    x = band(noise(1.0), 900, 7000) * slow(1.0, 12, 0.0, 1.0)
    return shape(x, 0.08, 0.35)


def hotel_odd_splash():
    x = [(0, decay(band(noise(0.35), 300, 3500), 0.16, 0.01), 0.9)]
    x += [(dice.uniform(0.05, 0.4), decay(sine(slide(f, f * 1.5, 0.07), 0.07), 0.04, 0.006), 0.35) for f in dice.uniform(500, 1500, 9)]
    return mix(0.7, *x)


def hotel_odd_match():
    return mix(1.3, (0, shape(band(noise(0.22), 2000, 9000), 0.03, 0.05), 0.7), (0.2, decay(band(noise(1.0), 300, 3500), 0.5, 0.04), 1))


names = [n for n, f in list(globals().items()) if n.startswith(("hotel_odd", "loop_hotel_odd")) and callable(f)]
for name in sys.argv[1:] or [n for n in names if not (OUT / f"{n}.ogg").exists()]:
    save(name, globals()[name](), peak=0.6, quality=1)
    print(name)
