#!/usr/bin/env python3
"""Makes the sounds of the rest stop on levels 72 and 73.

  tools/audio/reststop.py                      Make whatever is missing
  tools/audio/reststop.py reststop_horn        Make these again
"""
import sys

from synth import *


def slow(seconds, below=0.5):
    """A wandering level between 0 and 1."""
    x = band(np.concatenate([noise(3), noise(seconds)]), high=below)[int(3 * RATE):][: int(seconds * RATE)]
    x = (x - x.min()) / (x.max() - x.min() + 1e-9)
    return x


# The night


def loop_reststop_canopy():
    """Six ballasts that nearly agree."""
    t = times(9)
    x = sum(np.sin(2 * np.pi * 120.0 * k * t * d + k) / k ** 0.9 for k in (1, 2, 3, 4, 6, 8, 10) for d in (0.9995, 1.0, 1.0008))
    x = band(x, 180, 3600) + band(noise(9), 3000, 7000) * 0.25 * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 120 * t)))
    return seamless(x * (0.8 + 0.2 * slow(9, 1.5)))


def loop_reststop_neon():
    """A transformer, and a tube that spits."""
    t = times(11)
    x = np.tanh(2.5 * np.sin(2 * np.pi * 120 * t)) * 0.5 + 0.3 * np.sin(2 * np.pi * 360 * t) + band(noise(11), 1500, 6000) * 0.25 * np.abs(np.sin(2 * np.pi * 60 * t)) ** 3
    parts = [(0, band(x, 90, 5200), 0.6)]
    for _ in range(9):
        at = dice.uniform(1.2, 9.5)
        for i in range(dice.integers(1, 5)):
            parts.append((at + i * dice.uniform(0.02, 0.07), decay(band(noise(0.05), 1500, 9000), 0.012), 0.5 * dice.uniform(0.4, 1)))
    return seamless(mix(11, *parts))


def loop_reststop_crickets():
    """One field cricket near and a few beyond."""
    parts = []
    for voice, (pitch, gap, loud) in enumerate(((4300, 0.92, 1.0), (4620, 1.13, 0.35), (4050, 0.78, 0.25), (3900, 1.31, 0.15))):
        at = 0.2 * voice
        while at < 15.6:
            for i in range(3):
                t = times(0.045)
                parts.append((at + i * 0.058, shape(np.sin(2 * np.pi * pitch * t) * (1 + 0.3 * np.sin(2 * np.pi * 210 * t)), 0.008, 0.02), loud * dice.uniform(0.8, 1)))
            at += gap * dice.uniform(0.93, 1.09) + (2.6 if dice.random() < 0.08 else 0)
    return seamless(room(mix(16, *parts), 0.6, 0.18, 6000, tail=False))


def loop_reststop_truck():
    """A diesel at idle, behind something."""
    t = times(14)
    beat = 11.2 + 0.25 * np.sin(2 * np.pi * 0.21 * t)
    turn = np.cumsum(beat) / RATE
    knock = np.maximum(np.sin(2 * np.pi * turn), 0) ** 6
    x = np.sin(2 * np.pi * 3 * turn) * 0.9 + np.sin(2 * np.pi * 6 * turn) * 0.5 + band(noise(14), 60, 420) * knock * 6
    x += band(noise(14), 40, 110) * 2.0
    return seamless(band(x, 28, 340) * (0.85 + 0.15 * slow(14, 0.8)))


def reststop_pass():
    """A car on a wet road, far off, that never comes nearer than that."""
    s = 15
    t = times(s)
    swell = np.exp(-((t - 7.5) / 2.9) ** 2)
    tires = band(noise(s), 500, 3200) * swell * 0.8 + band(noise(s), 120, 500) * swell * 0.8
    pitch = 92 - 9 * np.tanh((t - 7.8) / 1.6)
    motor = sum(sine(pitch * k, s) / k for k in (1, 2, 3)) * swell ** 1.6 * 0.10
    return shape(room(tires + motor, 1.6, 0.35, 1800, tail=False), 1.5, 2.5)


def reststop_moth():
    x = sum((np.concatenate([silence(i * 0.031), decay(band(noise(0.03), 900, 5000), 0.007), silence(0.3)])[: int(0.3 * RATE)] * dice.uniform(0.3, 1) for i in range(6)))
    return x


def loop_reststop_pool():
    """Water in no hurry, a filter, and a gutter that swallows."""
    x = band(noise(13), 120, 700) * (0.25 + 0.75 * slow(13, 1.4) ** 2)
    parts = [(0, x, 0.7), (0, np.sin(2 * np.pi * 98 * times(13)) * 0.04, 1)]
    for _ in range(22):
        f = dice.uniform(320, 900)
        parts.append((dice.uniform(0, 12.3), decay(sine(slide(f, f * 1.7, 0.16), 0.16), 0.09), 0.10))
    return seamless(mix(13, *parts))


# The pumps


def reststop_ding():
    return ring(1870, [(1, 1, .5), (2.4, .4, .25), (4.1, .2, .1)], 0.9)


def reststop_nozzle():
    return mix(0.7, (0, ring(420, METAL, 0.4), 0.8), (0.0, decay(band(noise(0.08), 400, 4000), 0.03), 0.8), (0.11, ring(690, METAL, 0.35), 0.5), (0.16, decay(band(noise(0.05), 700, 5000), 0.015), 0.6))


def reststop_clunk():
    return mix(0.5, (0, ring(170, WOOD, 0.3), 1), (0, ring(330, METAL, 0.3), 0.4), (0.012, decay(band(noise(0.08), 200, 2500), 0.03), 0.9))


def loop_reststop_pump():
    t = times(7)
    x = np.sin(2 * np.pi * 58 * t) + 0.6 * np.sin(2 * np.pi * 116 * t + 1) + band(noise(7), 300, 1600) * 0.5 * (0.7 + 0.3 * np.sin(2 * np.pi * 9.5 * t))
    ticks = mix(7, *[(i * 0.125, decay(band(noise(0.02), 1500, 6000), 0.005), 0.5) for i in range(55)])
    return seamless(x * 0.5 + ticks)


# The car


def reststop_horn():
    t = times(0.75)
    x = sum(np.tanh(3 * np.sin(2 * np.pi * f * t + 0.05 * np.sin(2 * np.pi * 6 * t))) for f in (349, 440))
    return room(shape(band(x, 280, 4200), 0.015, 0.06), 1.8, 0.4, 2600)


def crank(seconds):
    t = times(seconds)
    turn = np.cumsum(5.2 + 0.5 * np.sin(2 * np.pi * 1.1 * t)) / RATE
    effort = 0.35 + 0.65 * np.abs(np.sin(np.pi * turn))
    whine = sum(sine(210 * k * (0.85 + 0.15 * effort), seconds) / k for k in (1, 2, 3, 5))
    return shape(whine * effort * 0.4 + band(noise(seconds), 150, 1400) * effort, 0.03, 0.08)


def reststop_crank():
    return mix(2.0, (0, crank(1.3), 1), (1.3, ring(150, WOOD, 0.3), 0.7), (1.36, decay(band(noise(0.3), 100, 700), 0.2), 0.5))


def reststop_start():
    n = 1.4
    pitch = np.concatenate([slide(26, 52, 0.35, 0.5), slide(52, 21, 1.1, 0.6)])[: int(n * RATE)]
    motor = sum(sine(pitch * k, n) / k ** 0.8 for k in (1, 2, 3, 4, 6)) + band(noise(n), 60, 600)
    return mix(2.4, (0, crank(0.8), 0.8), (0.75, shape(band(motor, 40, 900), 0.05, 0.4), 1))


def loop_reststop_engine():
    t = times(8)
    turn = np.cumsum(21 + 0.35 * np.sin(2 * np.pi * 0.4 * t) + 0.2 * np.sin(2 * np.pi * 1.7 * t)) / RATE
    x = sum(np.sin(2 * np.pi * k * turn + k * k) / k ** 0.7 for k in (0.5, 1, 1.5, 2, 3, 4, 6))
    x += band(noise(8), 80, 700) * (0.5 + 0.5 * np.maximum(np.sin(2 * np.pi * turn * 2), 0)) * 1.5
    return seamless(band(x, 35, 800))


def reststop_engine_stop():
    pitch = slide(21, 5, 0.9, 0.7)
    x = sum(sine(pitch * k, 0.9) / k for k in (1, 2, 3, 4)) + band(noise(0.9), 60, 500)
    ticks = [(1.4 + i * 0.7 + 0.1 * i * i, ring(2600 - 90 * i, METAL, 0.08), 0.09) for i in range(4)]
    return mix(5.0, (0, shape(band(x, 30, 700), 0.01, 0.3), 1), *ticks)


def reststop_car_open():
    return mix(0.9, (0, ring(300, METAL, 0.12), 0.5), (0, decay(band(noise(0.06), 400, 3500), 0.02), 1), (0.12, shape(band(noise(0.5), 250, 900) * (0.4 + slow(0.5, 12)), 0.1, 0.2), 0.35), (0.3, sine(slide(260, 330, 0.3), 0.3) * 0.05, 1))


def reststop_car_shut():
    return mix(0.8, (0.35, decay(band(noise(0.2), 60, 500), 0.08), 1), (0.35, ring(82, WOOD, 0.3), 1), (0.37, ring(410, METAL, 0.25), 0.25), (0.38, decay(band(noise(0.04), 800, 4000), 0.012), 0.5))


def reststop_wiper():
    s = 0.7
    x = band(noise(s), 300, 1500) * 0.6 + sine(slide(340, 410, s) + 25 * slow(s, 20), s) * 0.35 * slow(s, 8)
    return mix(0.85, (0, shape(x, 0.12, 0.12), 0.7), (0.68, ring(190, WOOD, 0.12), 0.6))


# The radio


def loop_reststop_static():
    x = band(noise(10), 500, 5200) * (0.7 + 0.3 * slow(10, 3)) + band(noise(10), 2500, 7000) * 0.3
    for _ in range(5):
        at = dice.uniform(1, 8)
        f = dice.uniform(700, 1800)
        x += mix(10, (at, shape(sine(slide(f, f * dice.uniform(0.4, 1.5), 0.9), 0.9), 0.3, 0.4), 0.05))
    return seamless(x)


def steel(note, seconds, loud):
    """A pedal steel sliding up to its note."""
    n = seconds + 0.9
    t = times(n)
    bend = -1.6 * np.exp(-t * 9) + 0.10 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / 0.5, 1)
    f = hertz(note) * 2 ** (bend / 12)
    x = sum(sine(f * k, n) * np.exp(-t * (0.45 + 0.3 * k)) / k ** 1.3 for k in range(1, 6))
    return shape(x * loud, 0.05, 0.6)


def radio_sound(x, low=230, high=3600):
    return np.tanh(band(x, low, high) * 1.4) * 0.8


def loop_reststop_steel():
    """Sixteen slow bars in E flat, for whoever is still driving."""
    chords = [(51, 55, 58), (51, 55, 58), (56, 60, 63), (56, 60, 63), (51, 55, 58), (48, 51, 55), (53, 56, 60), (58, 62, 65)] * 2
    lead = [(0, 70, 3), (3, 72, 1), (4, 75, 3), (7, 74, 1), (8, 72, 3.5), (12, 68, 3), (15, 70, 1), (16, 67, 3), (20, 63, 2), (22, 67, 2), (24, 65, 3.5), (28, 62, 3)]
    notes, under, low, tick = [], [], [], []
    for bar, chord in enumerate(chords):
        low += [(bar * 4, chord[0] - 12, 1.8, 0.8), (bar * 4 + 2, chord[2] - 24, 1.7, 0.6)]
        for i, note in enumerate(chord):
            under += [(bar * 4 + 1 + i * 0.03, note, 0.7, 0.3), (bar * 4 + 3 + i * 0.03, note, 0.7, 0.26)]
    for start, note, length in lead:
        notes += [(start, note, length, 0.55), (start, note - 5 if note % 2 else note - 3, length, 0.25)]
        if start < 28:
            notes.append((start + 32, note + (12 if start in (4, 16) else 0), length, 0.5))
    beats, tempo = 64, 66
    x = play(steel, notes, tempo, beats) * 0.8 + play(pluck, under, tempo, beats) * 0.8 + play(bass, low, tempo, beats) * 0.9
    x += play(lambda n, s, l: brush(0.12, l), [(b, 60, 0.2, 0.05 if b % 2 else 0.02) for b in range(beats)], tempo, beats)
    return radio_sound(echo_loop(x, 1.6, 0.3))


def loop_reststop_organ():
    """A waltz for an empty rink."""
    chords = [(53, 57, 60), (53, 57, 60), (58, 62, 65), (53, 57, 60), (55, 58, 62), (48, 52, 58), (53, 57, 60), (48, 52, 58)] * 2
    tune = [69, None, 72, 70, 74, None, 69, 72, 77, 76, 74, 72, 70, 67, 64, 65, None, None, 72, None, 69, 74, 72, 70, 69, None, 65, 67, 69, 70, 72, 70, 67, 65, None, None]
    notes, pad = [], []
    for bar, chord in enumerate(chords):
        pad.append((bar * 3, chord[0] - 12, 0.9, 0.5))
        for beat in (1, 2):
            pad += [(bar * 3 + beat, n, 0.5, 0.2) for n in chord]
    for i, note in enumerate(tune):
        if note:
            hold = 1 + sum(1 for k in range(i + 1, min(i + 3, len(tune))) if all(q is None for q in tune[i + 1:k + 1]))
            notes.append((i, note, hold * 0.95, 0.5))
    beats, tempo = 48, 96
    notes = [n for n in notes if n[0] < beats]
    return radio_sound(echo_loop(play(organ, notes + pad, tempo, beats), 2.4, 0.45), 200, 3000)


def loop_reststop_movie():
    """The late movie's piano, through a two-inch speaker and a wall of years."""
    left = [(b, n, 1.6, 0.3) for bar, (r, c) in enumerate([(45, (57, 60, 64)), (45, (57, 60, 64)), (50, (57, 62, 65)), (45, (57, 60, 64)), (52, (56, 59, 62)), (52, (56, 59, 64)), (45, (57, 60, 64)), (52, (56, 59, 62))]) for b, n in [(bar * 4, r)] + [(bar * 4 + k, m) for k in (1, 2, 3) for m in c]]
    right = [(0, 76, 1.5, .5), (1.5, 77, .5, .4), (2, 76, 2, .5), (4, 72, 1.5, .5), (5.5, 74, .5, .4), (6, 72, 2, .5), (8, 69, 1, .5), (9, 74, 1, .5), (10, 77, 2, .5), (12, 76, 3.5, .5), (16, 71, 1, .5), (17, 74, 1, .5), (18, 80, 2, .5), (20, 76, 3, .5), (24, 72, 1, .5), (25, 71, 1, .5), (26, 69, 2, .5), (28, 68, 3.5, .5)]
    x = play(piano, left + right, 92, 32)
    t = np.arange(len(x)) / RATE
    wow = x[np.clip((np.arange(len(x)) + 60 * np.sin(2 * np.pi * round(0.7 * len(x) / RATE) / (len(x) / RATE) * t)).astype(int), 0, len(x) - 1)]
    crackle = band(noise(len(x) / RATE + 0.1)[: len(x)], 1500, 6000) * 0.02
    return radio_sound(wow + crackle, 300, 3200)


def loop_reststop_murmur():
    """A television in the next room: voices with the words worn off."""
    s = 12
    t = times(s)
    x = silence(s)
    for base, part in ((118, slow(s, 3.5)), (205, slow(s, 3.0))):
        gate = np.clip((part - 0.45) * 5, 0, 1)
        voice = sum(sine(base * k * (1 + 0.12 * (slow(s, 2.5) - 0.5)), s) / k for k in range(1, 9))
        x += band(voice, 180, 620) * gate
    return seamless(band(x, high=480) + band(noise(s), 100, 400) * 0.05)


# The telephone


def tone(low, high):
    t = times(0.28)
    return shape(np.sin(2 * np.pi * low * t) + np.sin(2 * np.pi * high * t), 0.005, 0.03)


for _i, _key in enumerate("123456789*0#"):
    if _key.isdigit():
        globals()["reststop_tone_" + _key] = (lambda low, high: lambda: tone(low, high))((697, 770, 852, 941)[_i // 3], (1209, 1336, 1477)[_i % 3])


def reststop_receiver():
    return mix(0.45, (0, decay(band(noise(0.05), 500, 4000), 0.02), 1), (0.04, ring(540, WOOD, 0.2), 0.8), (0.1, ring(1600, METAL, 0.25), 0.3))


def reststop_fold():
    x = band(noise(0.7), 300, 2200) * (0.3 + 0.7 * slow(0.7, 14))
    return mix(1.0, (0, shape(x, 0.05, 0.15), 0.5), (0.62, ring(210, METAL, 0.3), 0.8), (0.63, decay(band(noise(0.1), 200, 2500), 0.03), 0.7))


# Things that take money


def reststop_coin():
    return mix(0.9, (0, ring(3100, GLASS, 0.3), 0.6), (0.09, ring(2500, METAL, 0.2), 0.5), (0.2, ring(2800, METAL, 0.2), 0.4), (0.34, ring(420, METAL, 0.25), 0.8), (0.35, decay(band(noise(0.05), 600, 4000), 0.02), 0.6))


def reststop_can_drop():
    return mix(1.0, (0, ring(260, METAL, 0.4), 0.8), (0.0, decay(band(noise(0.1), 150, 2000), 0.05), 1), (0.17, ring(330, METAL, 0.3), 0.6), (0.27, decay(band(noise(0.25), 400, 2500), 0.15), 0.4), (0.46, ring(290, METAL, 0.3), 0.5))


def reststop_can():
    return mix(0.35, (0, ring(1150, METAL, 0.2), 0.6), (0.0, decay(band(noise(0.04), 800, 5000), 0.015), 0.7), (0.09, ring(980, METAL, 0.2), 0.3))


def reststop_ice():
    return mix(1.6, *[(0.75 * (i / 26) ** 0.7 + dice.uniform(0, 0.05), ring(dice.uniform(1500, 4200), GLASS, 0.12) * 0.4 + np.pad(decay(band(noise(0.05), 700, 5000), 0.02), (0, int(0.12 * RATE) - int(0.05 * RATE))), dice.uniform(0.3, 1)) for i in range(26)])


def loop_reststop_washer():
    s = 11
    t = times(s)
    slosh = band(noise(s), 200, 1500) * (0.15 + np.maximum(np.sin(2 * np.pi * t / 1.0), 0) ** 3)
    motor = np.sin(2 * np.pi * 50 * t) * 0.35 + np.sin(2 * np.pi * 100 * t) * 0.25 + band(noise(s), 60, 260) * 0.8
    knocks = mix(s, *[(i + 0.3, ring(95, WOOD, 0.25), 0.5) for i in range(10)])
    return seamless(slosh * 1.2 + motor * 0.5 + knocks)


def loop_reststop_dryer():
    s = 11
    t = times(s)
    air = band(noise(s), 120, 1100) * 0.7 + np.sin(2 * np.pi * 60 * t) * 0.25
    parts = [(0, air, 0.7)]
    for i in range(14):
        parts.append((i * 0.73 + dice.uniform(0, 0.05), decay(band(noise(0.16), 60, 500), 0.07), 0.9))
        parts.append((i * 0.73 + 0.31, ring(2700, METAL, 0.06), 0.10)) # A button.
    return seamless(mix(s, *parts))


def reststop_buzzer():
    t = times(0.9)
    return shape(band(np.sign(np.sin(2 * np.pi * 120 * t)) + 0.4 * np.sign(np.sin(2 * np.pi * 240 * t)), 200, 3500), 0.01, 0.05)


def reststop_cloth():
    return shape(band(noise(0.6), 300, 3800) * (0.15 + slow(0.6, 9) ** 2), 0.05, 0.25)


def reststop_curtain():
    x = band(noise(0.8), 500, 3000) * (0.2 + slow(0.8, 6)) * 0.5
    return mix(1.0, (0, shape(x, 0.1, 0.25), 1), *[(0.05 + i * 0.055, ring(dice.uniform(2600, 3600), METAL, 0.07), 0.12) for i in range(11)])


def loop_reststop_shower():
    s = 9
    x = band(noise(s), 900, 9000) * 0.6 + band(noise(s), 200, 900) * 0.4
    return seamless(x * (0.9 + 0.1 * slow(s, 4)))


# Small things


def reststop_toggle():
    return mix(0.12, (0, decay(band(noise(0.03), 1200, 7000), 0.006), 1), (0.015, ring(820, WOOD, 0.08), 0.8))


def reststop_key():
    return mix(0.7, *[(0.02 + 0.07 * i + dice.uniform(0, 0.02), ring(dice.uniform(2900, 5200), METAL, 0.18), dice.uniform(0.2, 0.6)) for i in range(5)], (0.42, ring(620, METAL, 0.15), 0.8), (0.43, decay(band(noise(0.04), 500, 3500), 0.015), 0.9))


def reststop_locked():
    return mix(0.5, *[(at, mix(0.15, (0, ring(230, WOOD, 0.12), 1), (0, decay(band(noise(0.05), 300, 2600), 0.02), 0.8), (0.004, ring(900, METAL, 0.1), 0.25)), loud) for at, loud in ((0, 1), (0.13, 0.7), (0.25, 0.85))])


def reststop_knock():
    return mix(0.9, *[(at, mix(0.2, (0, ring(185, WOOD, 0.18), 1), (0, decay(band(noise(0.04), 150, 1600), 0.012), 0.8)), loud) for at, loud in ((0, 0.9), (0.21, 1), (0.42, 0.85))])


def reststop_tongs():
    return mix(0.4, (0, ring(1700, METAL, 0.15), 0.4), (0.12, ring(1900, METAL, 0.15), 0.6), (0.13, decay(band(noise(0.1), 300, 2000), 0.05), 0.4))


def reststop_pour():
    s = 1.8
    x = band(noise(s), 500, 4500) * 0.35
    for _ in range(60):
        f = dice.uniform(420, 1100)
        x += mix(s, (dice.uniform(0, s - 0.1), decay(sine(slide(f, f * 1.5, 0.06), 0.06), 0.03), 0.25))
    return shape(x * np.linspace(0.8, 1, len(x)), 0.05, 0.2)


def reststop_sip():
    return mix(0.8, (0, shape(band(noise(0.4), 900, 5000) * np.linspace(0.3, 1, int(0.4 * RATE)), 0.05, 0.08), 0.5), (0.48, decay(sine(slide(190, 120, 0.15), 0.15), 0.08), 0.7))


def reststop_springs():
    parts = [(0, shape(band(noise(0.7), 100, 900), 0.05, 0.4), 0.7)]
    for i in range(7):
        f = dice.uniform(300, 900)
        parts.append((0.05 + i * 0.09, decay(sine(slide(f, f * dice.uniform(0.7, 1.3), 0.25), 0.25), 0.12), 0.18))
    return mix(1.2, *parts)


def reststop_scope():
    return mix(0.6, (0, ring(310, METAL, 0.3), 0.7), (0.02, decay(band(noise(0.06), 500, 3500), 0.02), 1), *[(0.12 + i * 0.05, decay(band(noise(0.02), 2000, 7000), 0.005), 0.4) for i in range(7)])


def loop_reststop_scope():
    return mix(4.0, *[(i * 0.2, decay(band(noise(0.02), 1800, 7000), 0.004) , 0.7 if i % 2 else 1.0) for i in range(20)])


def loop_reststop_room():
    """An air conditioner under a motel window, holding one note."""
    t = times(10)
    x = band(noise(10), 80, 900) * 0.8 + sum(np.sin(2 * np.pi * f * t + f) * w for f, w in ((60, 0.3), (120, 0.35), (177, 0.12), (240, 0.1)))
    return seamless(x * (0.92 + 0.08 * slow(10, 0.7)))


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("reststop_", "loop_reststop_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.6)
            print("made", name)


if __name__ == "__main__":
    main()
