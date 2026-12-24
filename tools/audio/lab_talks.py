#!/usr/bin/env python3
"""The sounds of the secret lab's interview room, observation room and canteen, all made
here from arithmetic, the radio's tune included. Name some to make only those:

  tools/audio/lab_talks.py lab_talks_bell"""
import sys

import numpy as np

from synth import (BELL, METAL, RATE, WOOD, band, bass, brush, clarinet, decay, dice, echo_loop, mix, noise, piano, play,
                   ring, room, save, seamless, shape, silence, sine, slide, times, vibes)

MADE = {}


def sound(peak=0.5, quality=2):
    def keep(function):
        MADE["loop_lab_talks_" + function.__name__[5:] if function.__name__.startswith("loop_") else "lab_talks_" + function.__name__] = (function, peak, quality)
        return function
    return keep


def tap(pitch, seconds, dull=2500, loud=1.0):
    return (decay(band(noise(seconds), 120, dull), seconds * 0.45, 0.0006) * 0.8 + decay(sine(pitch, seconds), seconds * 0.6) * 0.7) * loud


def drift(seconds, slow, low, high):
    points = max(4, int(seconds / slow))
    level = dice.uniform(low, high, points + 1)
    level[-1] = level[0]
    return np.interp(times(seconds), np.linspace(0, seconds, points + 1), level)


# --- Machines

@sound(0.55)
def switch():
    return mix(0.2, (0, tap(900, 0.03, 6000), 0.7), (0.035, tap(340, 0.06, 3500), 1))


@sound(0.6)
def deck_key():
    return room(mix(0.5, (0, tap(210, 0.07, 2600), 1), (0.05, tap(120, 0.16, 1500), 1.1), (0.06, ring(1400, METAL, 0.12), 0.12)), 0.3, 0.1)


@sound(0.35)
def rewind():
    n = 2.0
    whirr = sum(sine(slide(p, p * 3.2, n, 0.7), n) * w for p, w in ((95, 1), (190, 0.4), (410, 0.25)))
    flap = band(noise(n), 900, 5200) * (0.6 + 0.4 * sine(slide(11, 34, n), n))
    return shape(whirr * 0.35 + flap * 0.4, 0.3, 0.2)


@sound(0.32)
def loop_reels():
    n = 6.0
    hum = sine(60, n) * 0.5 + sine(120, n) * 0.4 + sine(180, n) * 0.12
    turn = band(noise(n), 300, 1800) * (0.5 + 0.5 * sine(1.5, n)) * 0.35
    return seamless(hum + turn + band(noise(n), 3000, 9000) * 0.1, 0.8)


@sound(0.2)
def loop_hiss():
    n = 6.0
    return seamless(band(noise(n), 1500, 10000) * drift(n, 0.5, 0.8, 1.0) + sine(60, n) * 0.1, 0.8)


@sound(0.35)
def loop_pens():
    """Four pens on moving paper, and the motor that pulls it."""
    n = 6.0
    out = sine(100, n) * 0.12 + band(noise(n), 200, 700) * 0.12
    for low in (2300, 3100, 3900, 4600):
        out = out + band(noise(n), low, low + 900) * np.abs(sine(dice.uniform(0.8, 3.0), n, dice.uniform(0, 6))) ** 3 * 0.5
    ticks = [(i * 0.5, tap(1500, 0.02, 6000), 0.10) for i in range(12)]
    return seamless(out + mix(n, *ticks), 0.6)


@sound(0.7)
def pen_jump():
    return mix(0.35, (0, shape(band(noise(0.25), 1800, 7000), 0.01, 0.15), 0.7), (0.02, tap(520, 0.05, 4000), 0.5))


@sound(0.4)
def loop_typing():
    n = 6.0
    placed, at = [], 0.0
    while at < n - 0.2:
        placed.append((at, tap(dice.uniform(260, 400), 0.05, 5500), dice.uniform(0.6, 1)))
        at += dice.choice([0.07, 0.08, 0.1, 0.13], p=[0.3, 0.4, 0.2, 0.1])
    return mix(n, *placed) + sine(120, n) * 0.03


@sound(0.5)
def carriage():
    slip = shape(band(noise(0.3), 700, 4500) * (0.6 + 0.4 * np.sign(sine(60, 0.3))), 0.02, 0.05) * 0.5
    return mix(1.1, (0, slip, 1), (0.28, tap(170, 0.12, 2200), 1), (0.3, ring(2350, BELL, 0.7), 0.12))


@sound(0.25)
def loop_room():
    """An empty room, heard through a small speaker, with its clock."""
    n = 12.0
    air = band(noise(n), 180, 900) * drift(n, 1.2, 0.5, 1.0) * 0.4 + sine(60, n) * 0.08
    ticks = [(i + 0.1, band(tap(1300 if i % 2 else 1100, 0.03, 4000), 300, 3500), 0.35) for i in range(12)]
    return seamless(air + mix(n, *ticks), 0.8)


@sound(0.4)
def creak():
    n = 0.9
    out = silence(n)
    at = 0.05
    while at < 0.6:
        out = mix(n, (0, out, 1), (at, decay(band(noise(0.05), 500, 1500) + sine(slide(420, 520, 0.05), 0.05) * 0.4, 0.03), dice.uniform(0.4, 1)))
        at += dice.uniform(0.012, 0.05)
    return room(band(out, 300, 3200), 0.7, 0.4)


def visitor(notes, seconds):
    """The visitor's answers, as the tape has them: a soft chord with no mouth behind it."""
    out = silence(seconds + 1.2)
    for i, (at, pitch) in enumerate(notes):
        n = seconds - at
        wave = sum(sine(pitch * r * (1 + 0.004 * np.sin(2 * np.pi * 4.5 * times(n) + r)), n) * w for r, w in ((1, 1), (1.5, 0.45), (2.01, 0.3), (3.02, 0.1)))
        out = mix(len(out) / RATE, (0, out, 1), (at, shape(wave + band(noise(n), pitch * 2, pitch * 6) * 0.25, 0.18, min(0.7, n * 0.6)), 0.8))
    return room(band(out, 150, 3800), 1.6, 0.45)


@sound(0.42)
def visitor_1():
    return visitor([(0, 196), (0.35, 247)], 1.4)


@sound(0.42)
def visitor_2():
    return visitor([(0, 262), (0.3, 220), (0.7, 175)], 1.7)


@sound(0.42)
def visitor_3():
    return visitor([(0, 165), (0.5, 330)], 1.9)


@sound(0.6)
def button():
    return mix(0.35, (0, tap(260, 0.07, 2600), 1), (0.16, tap(420, 0.04, 3200), 0.5))


@sound(0.6)
def knock():
    return room(mix(0.9, *[(at, band(tap(170, 0.1, 1600), 90, 2600) + ring(880, METAL, 0.1) * 0.08, l) for at, l in ((0, 0.9), (0.2, 1), (0.42, 0.8))]), 0.5, 0.25)


@sound(0.5)
def blind():
    n = 0.8
    return mix(1.1, (0, shape(band(noise(n), 400, 3500) * (0.55 + 0.45 * np.sign(sine(slide(26, 40, n), n))), 0.03, 0.1), 0.6), (0.78, tap(230, 0.12, 2000), 1))


@sound(0.4)
def stopwatch():
    return mix(0.12, (0, tap(2100, 0.02, 9000), 1), (0.04, tap(1500, 0.02, 7000), 0.5))


# --- Things on the table

@sound(0.55)
def duck():
    n = 0.32
    f = slide(620, 980, 0.12, 0.5)
    f = np.concatenate([f, slide(980, 540, n - 0.12)])
    return shape(np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * 0.25 + band(noise(n), 700, 3000)[:len(f)] * 0.2, 0.01, 0.08)


@sound(0.5)
def thing_down():
    return mix(0.25, (0, tap(240, 0.07, 2200), 1), (0.06, tap(300, 0.05, 2400), 0.35))


@sound(0.4)
def stone():
    n = 2.4
    return room(sum(shape(sine(p, n), 0.5, 1.4) * w for p, w in ((131, 1), (197, 0.6), (329.5, 0.35), (661, 0.12))), 1.8, 0.5)


@sound(0.35)
def tissue():
    return shape(band(noise(0.35), 1800, 8000), 0.12, 0.12)


@sound(0.4)
def ash():
    return mix(0.4, (0, ring(1900, [(1, 1, 0.2), (2.7, 0.4, 0.1)], 0.3), 0.5), (0, tap(500, 0.05, 5000), 0.6))


# --- The canteen

@sound(0.5)
def bell():
    return ring(2093, [(1, 1, 1.6), (2.76, 0.45, 0.7), (5.4, 0.18, 0.25)], 2.0)


@sound(0.45)
def pour():
    n = 1.7
    f = slide(420, 900, n)
    bubbles = silence(n)
    for _ in range(46):
        at = dice.uniform(0.05, n - 0.12)
        p = np.interp(at, [0, n], [380, 950]) * dice.uniform(0.8, 1.25)
        bubbles = mix(n, (0, bubbles, 1), (at, decay(sine(slide(p, p * 1.4, 0.06), 0.06), 0.04), dice.uniform(0.2, 0.8)))
    return shape(band(noise(n), 500, 5200) * 0.35 + bubbles * 0.5, 0.12, 0.2)


@sound(0.45)
def cup():
    return mix(0.35, (0, ring(1700, [(1, 1, 0.14), (2.3, 0.5, 0.08)], 0.3), 0.6), (0, tap(420, 0.05, 4500), 0.8))


@sound(0.45)
def plate():
    return mix(0.6, (0, ring(1250, [(1, 1, 0.3), (2.41, 0.5, 0.16), (4.1, 0.2, 0.08)], 0.5), 0.7), (0, tap(350, 0.06, 4500), 0.8), (0.07, ring(1290, [(1, 1, 0.2)], 0.3), 0.25))


@sound(0.5)
def ladle():
    drops = mix(1.2, *[(t, decay(sine(slide(p, p * 1.6, 0.09), 0.09), 0.06), 0.6) for t, p in ((0.3, 300), (0.42, 380), (0.58, 260), (0.75, 420))])
    return drops + mix(1.2, (0, ring(980, METAL, 0.35), 0.35), (0.25, shape(band(noise(0.5), 400, 2600), 0.1, 0.3), 0.4), (0.95, tap(380, 0.06, 3500), 0.6))


@sound(0.28)
def loop_simmer():
    n = 6.0
    out = band(noise(n), 100, 500) * 0.12
    placed = []
    for _ in range(90):
        p = dice.uniform(160, 420)
        placed.append((dice.uniform(0, n - 0.15), decay(sine(slide(p, p * 1.7, 0.08), 0.08), 0.05), dice.uniform(0.1, 0.6)))
    return seamless(out + mix(n, *placed), 0.5)


@sound(0.35)
def loop_sizzle():
    n = 5.0
    crackle = band(noise(n) * (dice.uniform(0, 1, int(n * RATE)) > 0.992), 1500, 9000) * 5
    return seamless(band(noise(n), 2800, 10000) * drift(n, 0.15, 0.5, 1.0) * 0.5 + crackle, 0.5)


@sound(0.55)
def scrape():
    return mix(0.6, (0, shape(band(noise(0.35), 1200, 6000) + sine(slide(1900, 2400, 0.35), 0.35) * 0.12, 0.08, 0.1), 0.7), (0.36, tap(300, 0.08, 3800), 1), (0.36, ring(1500, METAL, 0.15), 0.2))


@sound(0.6)
def toast_down():
    return mix(0.3, (0, shape(band(noise(0.12), 900, 4500), 0.02, 0.03), 0.5), (0.11, tap(330, 0.08, 3500), 1), (0.12, ring(1100, METAL, 0.12), 0.2))


@sound(0.65)
def toast_up():
    spring = decay(sine(slide(520, 380, 0.4) * (1 + 0.03 * sine(28, 0.4)), 0.4), 0.3) * 0.35
    return mix(0.5, (0, tap(260, 0.1, 3500), 1), (0.01, spring, 1), (0.03, ring(1450, METAL, 0.18), 0.25))


@sound(0.3)
def loop_ticking():
    return mix(2.0, *[(i * 0.2 + 0.02, tap(1700 if i % 2 else 1450, 0.018, 7000), 0.8) for i in range(10)])


@sound(0.45)
def lid():
    return mix(0.7, (0, ring(820, METAL, 0.35), 0.5), (0, tap(300, 0.09, 4000), 0.9), (0.09, ring(850, METAL, 0.2), 0.2))


@sound(0.45)
def case():
    return mix(0.6, (0, shape(band(noise(0.3), 500, 3000), 0.08, 0.1), 0.4), (0.29, ring(1580, [(1, 1, 0.16), (2.9, 0.4, 0.08)], 0.25), 0.4), (0.29, tap(260, 0.07, 3000), 0.9))


@sound(0.6)
def lever():
    return room(mix(1.2, (0, tap(180, 0.1, 2200), 0.8), (0.07, shape(band(noise(0.32), 350, 2400) * (0.5 + 0.5 * np.sign(sine(34, 0.32))), 0.02, 0.05), 0.5),
        (0.45, tap(130, 0.12, 1800), 1), (0.62, tap(210, 0.08, 2500), 0.8), (0.78, tap(110, 0.16, 1400), 1)), 0.3, 0.12)


@sound(0.5)
def coin():
    return mix(0.8, (0, ring(3200, [(1, 1, 0.12), (1.9, 0.5, 0.07)], 0.2), 0.5), (0.13, ring(2700, [(1, 1, 0.14), (2.2, 0.4, 0.07)], 0.2), 0.5), (0.3, tap(480, 0.05, 5000), 0.7), (0.38, ring(1500, METAL, 0.12), 0.25))


@sound(0.5)
def wrapper():
    n = 0.5
    return shape(band(noise(n), 2200, 11000) * (dice.uniform(0, 1, int(n * RATE)) > 0.7) * drift(n, 0.04, 0.1, 1.0), 0.02, 0.1)


@sound(0.55)
def fridge_open():
    return mix(0.6, (0, tap(240, 0.09, 2800), 1), (0.06, shape(band(noise(0.25), 200, 1600), 0.02, 0.2), 0.5), (0.2, ring(2600, [(1, 1, 0.1)], 0.15), 0.12))


@sound(0.6)
def fridge_shut():
    return mix(0.5, (0, tap(95, 0.18, 1100), 1.2), (0.03, tap(300, 0.07, 3000), 0.6), (0.06, ring(2500, [(1, 1, 0.12)], 0.18), 0.12))


@sound(0.2)
def loop_fridge():
    n = 6.0
    return seamless(sine(60, n) * 0.6 + sine(120, n) * 0.5 + sine(240, n) * 0.12 + band(noise(n), 150, 900) * 0.12, 0.8)


@sound(0.5)
def tile():
    return mix(0.25, (0, tap(650, 0.04, 5500), 1), (0.03, ring(1250, WOOD, 0.08), 0.4))


@sound(0.5)
def slot():
    return mix(0.7, (0, shape(band(noise(0.22), 1500, 7000), 0.05, 0.05), 0.5), (0.22, ring(720, METAL, 0.2), 0.3), (0.22, tap(230, 0.08, 2600), 1), (0.36, tap(260, 0.05, 2400), 0.35))


@sound(0.4)
def card():
    return mix(0.2, (0, shape(band(noise(0.09), 1800, 9000), 0.01, 0.05), 1), (0.05, tap(500, 0.04, 5000), 0.4))


@sound(0.45)
def matches():
    return mix(0.5, *[(dice.uniform(0, 0.25), tap(dice.uniform(900, 1700), 0.03, 7000), dice.uniform(0.3, 0.9)) for _ in range(9)])


@sound(0.4)
def pin():
    return mix(0.15, (0, tap(700, 0.03, 4000), 1))


@sound(0.3)
def loop_static():
    n = 6.0
    whistle = sine(900 + 500 * np.sin(2 * np.pi * times(n) / n) + 60 * np.sin(2 * np.pi * 2 * times(n) / n), n) * 0.12
    return seamless(band(noise(n), 350, 4200) * drift(n, 0.25, 0.4, 1.0) * 0.6 + whistle, 0.6)


@sound(0.5, 3)
def loop_radio():
    """A slow dance for a small band that has been told not to wake anyone. An original tune."""
    beats = 64
    chords = [(41, (57, 60, 64)), (46, (56, 60, 62)), (43, (58, 62, 65)), (48, (58, 62, 64)),
              (45, (55, 60, 64)), (50, (54, 60, 62)), (43, (53, 58, 62)), (48, (52, 58, 63))] * 2
    low, comp = [], []
    for bar, (root, notes) in enumerate(chords):
        at = bar * 4
        low += [(at, root, 1.6, 0.8), (at + 2, root + 7 if bar % 2 else root + 12, 1.4, 0.6)]
        for beat in (1, 2.5, 3):
            comp += [(at + beat, note, 0.6, 0.26) for note in notes]
    tune = [(0, 72, 1.5), (1.5, 76, .5), (2, 74, 2), (4.5, 72, .5), (5, 70, 1), (6, 68, 1.7), (8, 70, 1.5), (9.5, 74, .5), (10, 77, 2), (12.5, 76, .5), (13, 74, 1), (14, 70, 1.7),
            (16, 72, 1), (17, 76, 1), (18, 79, 2), (20.5, 78, .5), (21, 74, 1), (22, 72, 1.7), (24, 70, 2), (26, 67, 1), (27, 65, 1), (28, 64, 3)]
    second = [(32, 79, 1.5), (33.5, 77, .5), (34, 76, 2), (36.5, 74, .5), (37, 72, 1), (38, 70, 1.7), (40, 74, 1.5), (41.5, 77, .5), (42, 81, 2), (44.5, 79, .5), (45, 77, 1), (46, 74, 1.7),
              (48, 76, 1), (49, 79, 1), (50, 84, 2), (52.5, 81, .5), (53, 78, 1), (54, 74, 1.7), (56, 70, 1), (57, 72, 1), (58, 74, 1), (59, 70, 1), (60, 72, 1), (61, 65, 2.4)]
    hats = np.zeros(int(beats * 60 / 84 * RATE))
    for i in range(beats):
        for off, loud in ((0, 0.10), (0.66, 0.05)) if i % 2 else ((0, 0.06),):
            hit = brush(0.13, loud)
            j = int((i + off) * 60 / 84 * RATE)
            hats[j:j + len(hit)] += hit[:len(hats) - j]
    out = play(bass, low, 84, beats) * 0.7 + play(piano, comp, 84, beats) * 0.5 + play(clarinet, [(a, n, d, 0.5) for a, n, d in tune], 84, beats, 0.16) * 0.55
    out += play(vibes, [(a, n, d, 0.5) for a, n, d in second], 84, beats, 0.16) * 0.5 + hats
    return band(echo_loop(out, 1.2, 0.2), 220, 4200)


if __name__ == "__main__":
    for name, (make, peak, quality) in MADE.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            save(name, make(), peak, quality)
            print(name)
