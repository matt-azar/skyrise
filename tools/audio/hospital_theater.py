#!/usr/bin/env python3
"""Makes the sounds of the hospital's old operating theater: tools/audio/hospital_theater.py [NAME...]

The gas, the lantern, the phonograph, the glass when it lights, and an audience that
nobody sees: coughs, yawns, and then forty-one people asleep.
"""
import sys

from synth import *


def creak(seconds, low, high, rate=26):
    speed = slide(rate, rate * 1.8, seconds) * (1 + 0.25 * band(noise(seconds), high=4) * 30)
    ticks = np.diff(np.floor(np.cumsum(speed) / RATE), prepend=0)
    x = fftconvolve(ticks, ring(low, [(1, 1, 0.05), (2.3, 0.7, 0.035), (4.7, 0.4, 0.02)], 0.12))[: len(ticks)]
    y = fftconvolve(ticks, ring(high, [(1, 1, 0.03), (1.7, 0.5, 0.02)], 0.08))[: len(ticks)]
    return shape(x + 0.4 * y, 0.05, 0.15)


def vowel(source, formants):
    return sum(band(source, f * 0.88, f * 1.12) * loud for f, loud in formants)


def buzz(pitch, seconds):
    phase = np.cumsum(pitch[: int(seconds * RATE)]) / RATE
    return 2 * (phase % 1) - 1


def in_room(x, wet=0.55):
    return room(x, 1.1, wet, 2600)


def bark(f, n, open_at):
    x = vowel(noise(n) * 1.2 + 0.7 * buzz(slide(f, f * 0.65, n), n), open_at) + 0.25 * band(noise(n), 300, 3000)
    return decay(x, n * 0.9, 0.012)


def hospital_theater_cough_1():
    v = [(620, 1.2), (1150, 0.8), (2500, 0.3)]
    return in_room(mix(1.1, (0, bark(150, 0.17, v), 1), (0.27, bark(135, 0.22, v), 0.7), (0.62, bark(120, 0.12, v), 0.3)))


def hospital_theater_cough_2():
    v = [(760, 1.2), (1400, 0.8), (2800, 0.3)]
    return in_room(mix(0.8, (0, bark(230, 0.12, v), 0.7), (0.2, bark(210, 0.13, v), 0.9)))


def hospital_theater_shh():
    x = band(noise(0.7), 2200, 6500) * np.minimum(times(0.7) / 0.12, 1)
    return in_room(shape(x, 0.09, 0.3), 0.4)


def hospital_theater_rustle():
    x = band(noise(1.2), 1500, 7500) * (0.15 + np.abs(band(noise(1.2), high=9)) * 26)
    return in_room(shape(x, 0.08, 0.4), 0.3)


def hospital_theater_scrape():
    x = band(noise(0.6), 200, 1300) * (0.4 + 0.6 * (sine(slide(30, 17, 0.6), 0.6) > 0.2))
    return in_room(mix(1.0, (0, shape(x, 0.05, 0.2), 0.5), (0.55, ring(105, WOOD, 0.3), 0.8)))


def hospital_theater_creak():
    return in_room(creak(1.0, 190, 720, 14), 0.4)


def yawn(f0, long, opened):
    t = np.linspace(0, 1, int(long * RATE))
    pitch = f0 * (1 + 0.45 * np.sin(np.pi * t ** 0.6) - 0.35 * t)
    x = buzz(pitch, long) * 0.6 + noise(long) * 0.5 * (0.3 + 0.7 * t)
    a, b = vowel(x, [(650, 1), (1050, 0.6), (2500, 0.15)]), vowel(x, [(430, 1), (850, 0.5), (2300, 0.1)])
    return shape(a * (1 - t) + b * t, 0.35, 0.8) * opened


def hospital_theater_yawn_1():
    return in_room(yawn(125, 2.1, 1), 0.5)


def hospital_theater_yawn_2():
    return in_room(yawn(210, 1.7, 1), 0.5)


def snore(long, rate, low):
    t = times(long)
    flutter = (np.sin(2 * np.pi * rate * t) > 0.1) * 0.8 + 0.2
    x = band(noise(long), low, low * 5) * band(flutter, high=120) * np.sin(np.pi * np.clip(t / long, 0, 1)) ** 0.7
    return x


def hospital_theater_snore():
    return in_room(mix(3.4, (0, snore(1.4, 27, 130), 1), (1.9, shape(band(noise(1.2), 300, 1500), 0.4, 0.6), 0.10)), 0.5)


def hospital_theater_settle():
    """A full house finding its places."""
    x = silence(4.6)
    for i in range(58):
        at = dice.beta(1.6, 2.4) * 3.6
        step = decay(band(noise(0.2), 80, dice.uniform(400, 1100)), 0.09)
        x = x + mix(4.6, (at, step, dice.uniform(0.2, 0.7)))
    for i in range(6):
        x = x + mix(4.6, (dice.uniform(0.3, 3), creak(0.6, dice.uniform(170, 260), dice.uniform(600, 900), 15), 0.35))
    for i in range(5):
        x = x + mix(4.6, (dice.uniform(0.2, 3.2), shape(band(noise(0.5), 1500, 6000), 0.1, 0.2), 0.12))
    return in_room(x, 0.6)


def loop_hospital_theater_breath():
    """Many people breathing slowly, not quite together, and one who whistles a little."""
    long = 24.0
    x = silence(long)
    for i in range(11):
        period = long / dice.integers(4, 7)
        at = dice.uniform(0, period)
        low, loud = dice.uniform(260, 520), dice.uniform(0.35, 1)
        while at < long:
            draw = shape(band(noise(period * 0.36), low * 1.3, low * 4.2), 0.5, 0.5) * 0.7
            out = shape(band(noise(period * 0.44), low, low * 3), 0.25, 1.0)
            both = np.concatenate([draw, silence(period * 0.05), out]) * loud
            i0 = int(at * RATE)
            idx = (i0 + np.arange(len(both))) % len(x)
            x[idx] += both
            at += period
    for at in (5.0, 17.0):
        i0 = int(at * RATE)
        y = shape(sine(slide(1150, 980, 1.1), 1.1) * 0.02 + 0, 0.3, 0.5)
        x[i0:i0 + len(y)] += y
    return echo_loop(x, 1.4, 0.5, 2200)


def hospital_theater_gas_up():
    x = band(noise(1.1), 700, 6000) * slide(0.15, 1, 1.1, 0.6)
    pop = decay(band(noise(0.3), 60, 500), 0.12)
    return mix(1.4, (0, shape(x, 0.03, 0.6), 0.4), (0.12, pop, 1.0), (0.3, pop, 0.5), (0.44, pop, 0.4), (0, ring(900, METAL, 0.2), 0.12))


def hospital_theater_gas_down():
    x = band(noise(1.3), 700, 5000) * slide(1, 0.05, 1.3, 0.5)
    return mix(1.5, (0, shape(x, 0.03, 0.7), 0.4), (0, creak(0.3, 700, 1900, 34), 0.25), (0.5, decay(band(noise(0.2), 60, 400), 0.1), 0.3))


def loop_hospital_theater_lime():
    long = 7.0
    x = band(noise(long), 900, 7000) * 0.35 + band(noise(long), 120, 500) * 0.5
    x *= 1 + 0.1 * band(noise(long), high=6) * 20
    return seamless(x)


def hospital_theater_lime():
    whoomph = shape(band(noise(0.9), 50, 700), 0.05, 0.6)
    crack = mix(0.5, *[(dice.uniform(0, 0.4), decay(noise(0.02), 0.006), dice.uniform(0.2, 0.7)) for _ in range(9)])
    return mix(1.6, (0, whoomph, 1.0), (0.12, crack, 0.5), (0.1, shape(band(noise(1.3), 1500, 8000) * slide(0.2, 1, 1.3), 0.1, 0.5), 0.3))


def hospital_theater_out():
    return mix(1.0, (0, shape(band(noise(0.5), 300, 5000) * slide(1, 0, 0.5, 0.4), 0.01, 0.2), 0.6), (0.04, decay(band(noise(0.4), 60, 600), 0.16), 1.0))


def hospital_theater_slide():
    rub = shape(band(noise(0.28), 500, 3500), 0.03, 0.08)
    return room(mix(0.6, (0, rub, 0.35), (0.27, ring(420, WOOD, 0.2), 1.0), (0.275, ring(2500, GLASS, 0.3), 0.18)), 0.5, 0.2)


def hospital_theater_mirror():
    return room(mix(1.0, (0, creak(0.45, 640, 1700, 22), 0.4), (0.45, ring(1180, METAL, 0.4), 0.7), (0.47, ring(3100, GLASS, 0.5), 0.15)), 0.6, 0.25)


def hospital_theater_bloom():
    """The glass lights: every pane a note, from the middle outward."""
    long = 11.0
    x = silence(long)
    chord = [52, 59, 64, 68, 71, 76, 80, 83, 88, 92, 95, 100]
    for i, note in enumerate(chord):
        f = hertz(note)
        t = times(long - 0.12 * i)
        swell = np.minimum(t / (1.6 + 0.12 * i), 1) ** 1.5 * np.exp(-np.maximum(t - 3.5, 0) / 2.6)
        y = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.003 * t) + 0.5 * np.sin(2 * np.pi * f * 0.9985 * t)) * swell * (0.6 if note < 60 else 0.3)
        x = x + mix(long, (0.12 * i, y, 1))
    for i in range(46):
        at = 0.4 + 5.2 * (i / 46) ** 0.8
        f = hertz(dice.choice([76, 80, 83, 88, 92, 95, 100, 104]))
        x = x + mix(long, (at, ring(f, GLASS, 1.0), dice.uniform(0.03, 0.11)))
    return shape(room(x, 2.6, 0.5, 6000), 0.02, 1.5)


def loop_hospital_theater_cylinder():
    """The groove of a wax cylinder, two and a half turns each second."""
    long = 6.0
    t = times(long + 1)
    x = band(noise(long + 1), 700, 5200) * 0.22 * (1 + 0.5 * np.sin(2 * np.pi * 2.5 * t))
    for i in range(110):
        x += mix(long + 1, (dice.uniform(0, long + 0.9), decay(band(noise(0.02), 900, 7000), 0.004), dice.uniform(0.2, 1.2)))
    for turn in range(int((long + 1) * 2.5)):
        x += mix(long + 1, (turn / 2.5 + 0.08, decay(band(noise(0.04), 400, 2400), 0.012), 0.5))
    x += band(noise(long + 1), 40, 160) * 0.4 * (1 + 0.6 * np.sin(2 * np.pi * 2.5 * t))
    return seamless(x)


def hospital_theater_wind():
    click = ring(1500, METAL, 0.06) * 0.5 + decay(noise(int(0.06 * RATE) / RATE), 0.01)[: int(0.06 * RATE)]
    return mix(1.1, *[(0.02 + i * 0.075, click, 0.5 + 0.3 * (i % 2)) for i in range(12)], (0, creak(0.95, 300, 1100, 13), 0.3))


def hospital_theater_needle():
    return mix(0.7, (0, decay(band(noise(0.1), 200, 3000), 0.03), 1), (0.03, shape(band(noise(0.6), 900, 5200), 0.02, 0.3), 0.35), (0, ring(240, WOOD, 0.2), 0.6))


def hospital_theater_cradle():
    """Brahms's lullaby (1868) as an old cylinder would give it back."""
    beat = 0.72
    tune = [(0, 67, .5), (.5, 67, .5), (1, 70, 1.5), (2.5, 67, .5), (3, 67, 1), (4, 70, 2), (6, 67, .5), (6.5, 70, .5), (7, 75, 1), (8, 74, 1.4), (9.5, 72, .5), (10, 72, 1), (11, 70, 1),
            (12, 65, .5), (12.5, 67, .5), (13, 68, 1.5), (14.5, 65, .5), (15, 65, .5), (15.5, 67, .5), (16, 68, 2), (18, 65, .5), (18.5, 68, .5), (19, 74, .5), (19.5, 72, .5), (20, 70, 1), (21, 74, 1), (22, 75, 2),
            (24, 63, .5), (24.5, 63, .5), (25, 75, 2), (27, 72, .5), (27.5, 68, .5), (28, 70, 2), (30, 67, .5), (30.5, 63, .5), (31, 68, 1), (32, 70, 1), (33, 72, 1), (34, 70, 2),
            (36, 63, .5), (36.5, 63, .5), (37, 75, 2), (39, 72, .5), (39.5, 68, .5), (40, 70, 2), (42, 67, .5), (42.5, 63, .5), (43, 68, 1), (44, 67, 1), (45, 65, 1), (46, 63, 3)]
    under = [(51, 58, 63)] * 3 + [(53, 58, 68), (51, 58, 67), (53, 58, 68), (53, 58, 68), (53, 58, 65), (51, 58, 67), (56, 60, 63), (51, 58, 67), (56, 60, 63), (51, 58, 67), (56, 60, 63), (51, 58, 67), (53, 58, 62), (51, 58, 67)]
    long = 50 * beat + 3
    x = silence(long)
    for at, note, held in tune:
        y = strings(note, held * beat, 0.8)
        x = x + mix(long, (0.6 + at * beat, y, 1.0))
    for bar in range(16):
        for i, note in enumerate(under[min(bar, len(under) - 1)]):
            x = x + mix(long, (0.6 + (1 + bar * 3 + i) * beat, pluck(note, 0.9, 0.9), 0.5))
    t = np.arange(len(x)) / RATE
    wow = np.interp(t + 0.0022 * np.sin(2 * np.pi * 2.5 * t) + 0.006 * np.sin(2 * np.pi * 0.31 * t), t, x)
    horn = band(np.tanh(band(wow, 280, 2900) * 1.6), 280, 3300)
    crackle = np.tile(loop_hospital_theater_cylinder(), 9)[: len(x)]
    return shape(horn / np.max(np.abs(horn)) + crackle / np.max(np.abs(crackle)) * 0.16, 0.2, 1.5)


def hospital_theater_bell():
    parts = [(0.5, 0.5, 3.2), (1, 1, 2.8), (1.19, 0.5, 2.0), (1.5, 0.35, 1.6), (2, 0.5, 1.4), (2.66, 0.3, 0.8), (4.1, 0.15, 0.4)]
    return room(mix(5.5, (0.25, ring(392, parts, 4.2), 1), (1.15, ring(392, parts, 4.2), 0.55), (0, creak(0.4, 280, 800, 12), 0.15)), 1.4, 0.35, 4000)


def hospital_theater_chalk():
    x = silence(1.7)
    for i in range(9):
        n = dice.uniform(0.08, 0.2)
        x = x + mix(1.7, (0.04 + i * 0.18 + dice.uniform(-0.03, 0.03), shape(band(noise(n), 1800, 6000) * (0.6 + 0.4 * (sine(slide(90, 60, n), n) > 0)), 0.005, 0.03), dice.uniform(0.4, 1)))
        x = x + mix(1.7, (0.04 + i * 0.18, ring(520, WOOD, 0.1), 0.5))
    return x


def hospital_theater_wipe():
    x = silence(1.5)
    for i in range(4):
        x = x + mix(1.5, (i * 0.34, shape(band(noise(0.36), 300, 2200), 0.1, 0.16), 0.8))
    return x


def hospital_theater_fork():
    t = times(6)
    x = np.sin(2 * np.pi * 440 * t) * np.exp(-t / 2.1) + 0.12 * np.sin(2 * np.pi * 2752 * t) * np.exp(-t / 0.25)
    return shape(x, 0.003, 0.8)


def hospital_theater_leaf():
    """Painted paper and glue, lifted off its pegs."""
    return mix(0.5, (0, ring(310, [(1, 1, 0.06), (1.8, 0.7, 0.04), (3.3, 0.3, 0.02)], 0.2), 1), (0.05, shape(band(noise(0.25), 700, 3500), 0.04, 0.12), 0.25), (0.02, ring(1900, METAL, 0.08), 0.12))


def hospital_theater_brick():
    return mix(0.25, (0, ring(720, [(1, 1, 0.03), (2.2, 0.6, 0.02), (3.9, 0.4, 0.01)], 0.12), 1), (0, decay(band(noise(0.05), 800, 5000), 0.012), 0.6))


def loop_hospital_theater_heart():
    """A clockwork heart in a paper one."""
    beat = silence(0.86)
    thud = ring(66, [(1, 1, 0.12), (1.9, 0.4, 0.06)], 0.25)
    beat = beat + mix(0.86, (0.02, thud, 1), (0.30, thud, 0.62), (0.02, ring(1300, METAL, 0.05), 0.05), (0.30, ring(1500, METAL, 0.05), 0.05))
    return np.tile(beat, 7)


if __name__ == "__main__":
    made = {k: v for k, v in list(globals().items()) if k.startswith(("hospital_theater_", "loop_hospital_theater_"))}
    for name in sys.argv[1:] or made:
        save(name, made[name]())
        print(name)
