#!/usr/bin/env python3
"""The sounds of the Bureau of Pending Matters. Everything is made here from
arithmetic, the hold music included. Run it with the names of sounds to make
only those: tools/audio/waiting.py waiting_chime"""
import sys

import numpy as np

from synth import (BELL, METAL, RATE, WOOD, band, bass, brush, decay, dice, echo_loop, electric_piano, mix, noise, organ,
                   ring, room, save, seamless, shape, silence, sine, slide, strings, times, vibes)

MADE = {}


def sound(peak=0.6, quality=2):
    def keep(function):
        MADE[function.__name__] = (function, peak, quality)
        return function
    return keep


def wander(seconds, slow, low, high):
    """A level that drifts between two values."""
    points = max(4, int(seconds / slow))
    level = dice.uniform(low, high, points + 1)
    level[-1] = level[0]
    return np.interp(times(seconds), np.linspace(0, seconds, points + 1), level)


def key(note):
    """The number of a note such as "C6"."""
    return 12 * (int(note[-1]) + 1) + "C D EF G A B".index(note[0])


def tap(pitch, seconds, dull=2500, loud=1.0):
    return (decay(band(noise(seconds), 120, dull), seconds * 0.45, 0.0006) * 0.8 + decay(sine(pitch, seconds), seconds * 0.6) * 0.7) * loud


# --- The hall

@sound(0.5, 3)
def waiting_chime():
    def bar(pitch):
        return ring(pitch, [(1, 1, 1.9), (2.0, 0.25, 1.1), (3.93, 0.16, 0.35), (9.2, 0.03, 0.08)], 2.6)
    return room(mix(3.4, (0.0, bar(659.3), 0.9), (0.52, bar(523.3), 1.0)), 1.8, 0.35, 2600)


@sound(0.65)
def waiting_shutter():
    out = silence(1.5)
    slats = 24
    for i in range(slats):
        at = 0.05 + 1.15 * (i / slats) ** 0.92
        out = mix(1.5, (0, out, 1), (at, tap(dice.uniform(230, 320), 0.07, 3400), dice.uniform(0.4, 0.8)))
    out += shape(band(noise(1.5), 300, 1600) * 0.07, 0.1, 0.4)
    out = mix(1.7, (0, out, 1), (1.24, tap(95, 0.3, 900), 1.7), (1.24, ring(410, METAL, 0.35), 0.18))
    return room(out, 0.9, 0.22, 2600)


@sound(0.45)
def waiting_tray():
    slip = shape(band(noise(0.42), 500, 3800), 0.12, 0.12) * 0.35
    return mix(0.75, (0, slip, 1), (0.38, ring(620, METAL, 0.3), 0.3), (0.38, tap(170, 0.16, 1800), 1))


@sound(0.75)
def waiting_stamp():
    return room(mix(0.8, (0, tap(240, 0.05, 3000), 0.35), (0.045, tap(72, 0.3, 1100), 1.6), (0.048, tap(150, 0.14, 2200), 0.8), (0.2, tap(320, 0.05, 3000), 0.22)), 0.5, 0.16, 2600)


@sound(0.55)
def waiting_till():
    keys = [(i * 0.13 + dice.uniform(0, 0.03), tap(dice.uniform(280, 360), 0.06, 4000), 0.6) for i in range(4)]
    grind = shape(band(noise(0.5), 400, 2600) * (0.5 + 0.5 * np.sign(sine(31, 0.5))), 0.02, 0.05) * 0.35
    return room(mix(1.9, *keys, (0.6, grind, 1), (1.12, tap(110, 0.24, 1500), 1.3), (1.13, ring(1870, BELL, 0.7), 0.16)), 0.5, 0.15, 3500)


@sound(0.5)
def waiting_button():
    return mix(0.3, (0, tap(210, 0.06, 2600), 1), (0.09, tap(290, 0.05, 3200), 0.55))


@sound(0.5)
def waiting_ticket():
    clicks = [(0.03 + i * 0.028, tap(dice.uniform(700, 900), 0.02, 5000), 0.35) for i in range(9)]
    tear = shape(band(noise(0.13), 1800, 7500), 0.01, 0.05) * np.linspace(0.4, 1, int(0.13 * RATE))
    return mix(0.6, *clicks, (0.36, tear, 0.7), (0.47, tap(330, 0.05, 3000), 0.3))


@sound(0.5)
def waiting_clip():
    return mix(0.35, (0, tap(520, 0.04, 5000), 0.7), (0.035, ring(1450, METAL, 0.2), 0.25), (0.035, tap(260, 0.09, 3000), 1))


@sound(0.4)
def waiting_belt():
    whirr = band(noise(0.55), 600, 3000) * (0.6 + 0.4 * sine(slide(90, 34, 0.55), 0.55))
    return mix(0.75, (0, shape(whirr, 0.03, 0.2), 0.7), (0.52, tap(230, 0.1, 2400), 0.8))


@sound(0.5)
def waiting_clack():
    return room(mix(0.35, (0, tap(410, 0.03, 3600), 0.8), (0.012, tap(150, 0.09, 1500), 0.9)), 0.4, 0.15, 2500)


@sound(0.5)
def waiting_tick():
    return room(ring(980, [(1, 1, 0.16), (2.41, 0.5, 0.1), (4.3, 0.2, 0.05)], 0.4) + mix(0.4, (0, tap(300, 0.05, 3500), 0.6)), 0.5, 0.2, 3000)


@sound(0.4)
def waiting_valve():
    turn = shape(band(noise(0.5), 900, 3200) * (0.4 + 0.6 * np.abs(sine(7, 0.5))), 0.05, 0.1) * 0.4
    return mix(0.7, (0, turn, 1), (0.25, shape(sine(slide(1250, 1100, 0.2), 0.2), 0.04, 0.1), 0.12), (0.5, tap(240, 0.08, 2000), 0.6))


@sound(0.45)
def waiting_cup():
    return mix(0.35, (0, shape(band(noise(0.12), 900, 5000), 0.02, 0.05), 0.4), (0.12, tap(640, 0.08, 3500), 0.8), (0.17, tap(560, 0.05, 3000), 0.3))


@sound(0.5)
def waiting_bead():
    return ring(1240, WOOD, 0.2) + mix(0.2, (0, tap(620, 0.03, 4000), 0.4))


@sound(0.45)
def waiting_lens():
    return mix(0.5, (0, ring(2300, METAL, 0.2), 0.2), (0, tap(450, 0.04, 4000), 0.8), (0.14, ring(2050, METAL, 0.25), 0.25), (0.14, tap(300, 0.07, 3000), 1))


@sound(0.4)
def waiting_leaf():
    return mix(0.6, *[(dice.uniform(0, 0.35), shape(band(noise(0.08), 1500, 6500), 0.01, 0.05), dice.uniform(0.3, 1)) for _ in range(9)])


@sound(0.45)
def waiting_flip():
    return mix(0.3, (0, shape(band(noise(0.05), 1500, 7000), 0.004, 0.03), 0.6), (0.05, tap(480, 0.06, 4000), 0.9))


@sound(0.6)
def waiting_drawer():
    roll = band(noise(0.7), 180, 1500) * (0.7 + 0.3 * sine(23, 0.7))
    return room(mix(1.0, (0, tap(330, 0.04, 3000), 0.5), (0.03, shape(roll, 0.08, 0.15), 0.5), (0.7, tap(120, 0.2, 1200), 1), (0.7, ring(380, METAL, 0.25), 0.15)), 0.6, 0.2, 2500)


@sound(0.6, 3)
def waiting_rest():
    """The lights of the hall going down, a bank at a time."""
    banks = [(i * 0.55, tap(82 - i * 4, 0.45, 700), 1.0 - i * 0.12) for i in range(5)]
    hum = decay(sine(slide(120, 100, 3.2), 3.2) + 0.4 * sine(slide(240, 200, 3.2), 3.2), 3.0) * 0.12
    return room(mix(4.6, *banks, (0, hum, 1)), 2.2, 0.45, 1800)


# --- Doors

@sound(0.6)
def waiting_knock():
    return room(mix(0.8, *[(at, tap(185, 0.12, 1500) + mix(0.12, (0, ring(340, WOOD, 0.1), 0.5)), loud) for at, loud in ((0.0, 0.8), (0.19, 1.0), (0.37, 0.85))]), 0.9, 0.25, 1800)


@sound(0.5)
def waiting_rattle():
    return room(mix(0.7, *[(at, ring(720 + 60 * i, METAL, 0.15) * 0.2 + mix(0.15, (0, tap(200, 0.08, 2400), 1)), loud) for i, (at, loud) in enumerate(((0, 0.9), (0.11, 0.6), (0.2, 1.0), (0.31, 0.5)))]), 0.8, 0.2, 2200)


def typing(seconds, dull, pace=0.13):
    out, at = [], 0.2
    while at < seconds - 0.3:
        run = dice.integers(3, 13)
        for _ in range(run):
            if at > seconds - 0.3:
                break
            out.append((at, tap(dice.uniform(240, 340), 0.07, dull), dice.uniform(0.5, 1.0)))
            at += pace * dice.uniform(0.6, 1.7)
        if dice.random() < 0.35 and at < seconds - 1.2:
            out.append((at, ring(1900, BELL, 0.6), 0.12))
            out.append((at + 0.25, tap(140, 0.2, dull * 0.6), 0.9))
            at += 0.4
        at += dice.uniform(0.4, 2.2)
    return mix(seconds, *out)


@sound(0.5)
def waiting_typing_far():
    return room(band(typing(3.4, 1800), 200, 2200), 1.0, 0.5, 1500)


@sound(0.45)
def loop_waiting_typing():
    return echo_loop(typing(17.0, 2600), 0.5, 0.2, 2200)


@sound(0.4)
def loop_waiting_murmur():
    """Somebody explaining something at length, through a door. No words in it."""
    seconds = 16.0
    out, at = [], 0.1
    while at < seconds - 1.4:
        phrase = int(dice.integers(4, 12))
        for i in range(phrase):
            long = dice.uniform(0.09, 0.22)
            if at + long > seconds - 0.6:
                break
            pitch = 118 * (1 + 0.12 * np.sin(i * 0.9) - 0.018 * i) * dice.uniform(0.97, 1.04)
            tone = sum(sine(pitch * k, long) / k for k in range(1, 7))
            first = dice.choice([330, 420, 520, 610])
            out.append((at, shape(band(tone, first * 0.7, first * 1.4), 0.03, 0.05), dice.uniform(0.6, 1)))
            at += long * dice.uniform(0.9, 1.25)
        at += dice.uniform(0.5, 1.8)
    return echo_loop(band(mix(seconds, *out), None, 620), 0.6, 0.3, 700)


# --- Rooms

def tubes(seconds, loud=1.0, buzz=1.0):
    """Fluorescent light: the mains, twice over, and a little fizz."""
    t = times(seconds)
    hum = sum(level * np.sin(2 * np.pi * pitch * t + phase) for pitch, level, phase in ((60, 0.2, 0), (120, 1.0, 1), (240, 0.45, 2), (360, 0.22, 0.4), (480, 0.12, 3), (600, 0.06, 1)))
    fizz = band(noise(seconds), 2600, 7000) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 60 * t)))
    return (hum * 0.3 + fizz * 0.05 * buzz) * loud


@sound(0.3)
def loop_waiting_hall():
    seconds = 24.0
    air = band(noise(seconds + 1), 60, 420)[: int(seconds * RATE) + RATE] * 0.55
    air = air[: int(seconds * RATE)] * wander(seconds, 4, 0.7, 1.0)
    return seamless(air + tubes(seconds, 0.16) * wander(seconds, 6, 0.8, 1.0), 1.0)


@sound(0.3)
def loop_waiting_office():
    seconds = 18.0
    fan = band(noise(seconds), 90, 700) * (0.8 + 0.2 * sine(1.5, seconds)) * 0.4
    return seamless(fan + tubes(seconds, 0.25, 0.7), 1.0)


@sound(0.3)
def loop_waiting_corridor():
    seconds = 20.0
    low = band(noise(seconds), 40, 210) * wander(seconds, 5, 0.6, 1.0) * 0.8
    far = sine(98.0, seconds) * 0.05 * wander(seconds, 5, 0.2, 1.0) + sine(147.2, seconds) * 0.025 * wander(seconds, 4, 0.0, 1.0)
    return seamless(low + far + tubes(seconds, 0.12), 1.5)


@sound(0.28)
def loop_waiting_custody():
    seconds = 14.0
    return seamless(band(noise(seconds), 40, 300) * 0.4 * wander(seconds, 3, 0.7, 1) + sine(55, seconds) * 0.08, 1.0)


@sound(0.3)
def loop_waiting_tube():
    """The one tube that is on its way out."""
    seconds = 9.0
    level = np.ones(int(seconds * RATE)) * 0.6
    for at in dice.uniform(0.5, seconds - 0.7, 11):
        i = int(at * RATE)
        level[i:i + int(dice.uniform(0.03, 0.16) * RATE)] = dice.choice([0.05, 1.3])
    level = band(level, None, 60)
    return seamless(tubes(seconds, 1.0, 2.2) * level, 0.4)


@sound(0.3)
def loop_waiting_hiss():
    seconds = 7.0
    return seamless(band(noise(seconds), 2500, 9000) * wander(seconds, 0.7, 0.6, 1.0) * 0.5, 0.5)


@sound(0.45, 3)
def loop_waiting_hold():
    """"Your Call": sixteen bars that never quite resolve, for organ and vibes.
    An original tune, written for this telephone system."""
    tempo = 92.0
    beat = 60.0 / tempo
    chords = [("C3", "E4", "G4", "B4"), ("A2", "E4", "G4", "C5"), ("D3", "F4", "A4", "C5"), ("G2", "F4", "A4", "B4")] * 2 + \
             [("F2", "E4", "A4", "C5"), ("E2", "D4", "G4", "B4"), ("D3", "F4", "A4", "C5"), ("G2", "F4", "A4", "D5"),
              ("C3", "E4", "G4", "B4"), ("A2", "E4", "G4", "C5"), ("D3", "F4", "A4", "E5"), ("G2", "F4", "B4", "D5")]
    tune = [(0, "G5", 1.5), (1.5, "E5", 0.5), (2, "B5", 2), (4, "A5", 1.5), (5.5, "G5", 0.5), (6, "E5", 2), (8, "F5", 1), (9, "A5", 1), (10, "C6", 1.5), (11.5, "A5", 0.5), (12, "B5", 3),
            (16, "G5", 1.5), (17.5, "E5", 0.5), (18, "B5", 2), (20, "C6", 1.5), (21.5, "B5", 0.5), (22, "G5", 2), (24, "A5", 1), (25, "F5", 1), (26, "D5", 2), (28, "G5", 3),
            (32, "A5", 2), (34, "C6", 1), (35, "A5", 1), (36, "G5", 3), (40, "F5", 1), (41, "E5", 1), (42, "F5", 1), (43, "A5", 1), (44, "D5", 3),
            (48, "G5", 1.5), (49.5, "E5", 0.5), (50, "B5", 2), (52, "A5", 1.5), (53.5, "G5", 0.5), (54, "E5", 2), (56, "F5", 1.5), (57.5, "E5", 0.5), (58, "D5", 2), (60, "F5", 2.5)]
    length = 64 * beat
    parts = []
    for i, chord in enumerate(chords):
        at = i * 4 * beat
        for note in chord[1:]:
            parts.append((at, organ(key(note), 3.8 * beat, 0.5), 0.13))
            for hit in (1.5, 3.0):
                parts.append((at + hit * beat, electric_piano(key(note), 0.8 * beat, 0.5), 0.12))
        parts.append((at, bass(key(chord[0]), 1.4 * beat, 0.8), 0.42))
        parts.append((at + 1.5 * beat, bass(key(chord[0]), 0.45 * beat, 0.6), 0.32))
        parts.append((at + 2 * beat, bass(key(chord[0]), 1.6 * beat, 0.7), 0.38))
        for k in range(8):
            parts.append((at + k * beat / 2, brush(0.08, 0.3), 0.5 if k % 4 == 2 else 0.2))
    for start, note, long in tune:
        parts.append((start * beat, vibes(key(note), (long + 0.6) * beat, 0.8), 0.34))
    tail = mix(length + 3, *parts)
    out = tail[: int(length * RATE)].copy()
    out[: len(tail) - len(out)] += tail[len(out):]
    # What the wires leave of it.
    out = band(band(out, 320, None), None, 3000)
    return np.tanh(out / np.abs(out).max() * 1.6) + band(noise(length), 1000, 3000)[: len(out)] * 0.006


if __name__ == "__main__":
    for name, (make, peak, quality) in MADE.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            save(name, make(), peak, quality)
