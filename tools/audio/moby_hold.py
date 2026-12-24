#!/usr/bin/env python3
"""Makes the sounds of the Pequod's hold and forecastle into art/sounds/moby_hold_*.ogg.

  tools/audio/moby_hold.py [TEXT]   All, or only those with TEXT in their name

Needs numpy, scipy, soundfile and ffmpeg.
"""
import sys

import numpy as np
from scipy.signal import lfilter

from synth import *

MADE = {}


def sound(function):
    MADE[function.__name__] = function
    return function


def put(name, x, peak=0.7, quality=2): save(name, x, peak, quality)
def knock(pitch, seconds=0.35, loud=1.0, partials=WOOD): return ring(pitch, partials, seconds, 0.02) * loud
def thump(pitch, seconds=0.3): return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.4), seconds), seconds, 0.003)


def grains(seconds, rate, low, high, long=0.012):
    """Many tiny clicks: fibers, scratches, straw."""
    out = silence(seconds)
    for _ in range(int(seconds * rate)):
        n = int(dice.uniform(0.3, 1.4) * long * RATE)
        i = int(dice.uniform(0, max(len(out) - n - 1, 1)))
        out[i:i + n] += decay(noise(n / RATE + 0.0001)[:n], n / RATE, 0.0004) * dice.uniform(0.1, 1)
    return band(out, low, high)


def creak(seconds, low, high, rough=1.0):
    """Wood under load: a slow stick and slip that slides in pitch."""
    t = times(seconds)
    rate = slide(low, high, seconds) * (1 + 0.15 * np.sin(2 * np.pi * 1.7 * t + dice.uniform(0, 6)))
    phase = np.cumsum(rate) / RATE
    teeth = np.where(np.diff(np.floor(phase), prepend=0) > 0, 1.0, 0.0) * dice.uniform(0.5, 1, len(t))
    body = sum(lfilter([1], [1, -2 * r * np.cos(2 * np.pi * f / RATE), r * r], teeth) * w
               for f, r, w in ((340, 0.994, 1), (610, 0.992, 0.7), (1150, 0.988, 0.4), (2100, 0.98, 0.25 * rough)))
    return shape(body / (np.max(np.abs(body)) + 1e-9), seconds * 0.25, seconds * 0.35)


# Scrimshaw

@sound
def loop_moby_hold_scratch():
    x = band(noise(3.2), 2400, 7800) * (0.55 + 0.45 * np.abs(band(noise(3.2), 20, 60)) * 12) + grains(3.2, 260, 3000, 9000, 0.004) * 0.8
    put("loop_moby_hold_scratch", seamless(x, 0.4), 0.5)


@sound
def loop_moby_hold_rub():
    t = times(3.0)
    x = band(noise(3.0), 400, 2600) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * t) ** 2) + grains(3.0, 80, 700, 3000) * 0.3
    put("loop_moby_hold_rub", seamless(x, 0.5), 0.5)


@sound
def moby_hold_tool(): put("moby_hold_tool", mix(0.35, (0, knock(520, 0.3), 1), (0.05, knock(760, 0.2), 0.5), (0, decay(band(noise(0.05), 1500, 6000), 0.02), 0.4)), 0.5)
@sound
def moby_hold_paper(): put("moby_hold_paper", mix(0.6, (0, decay(grains(0.4, 300, 1500, 9000, 0.006), 0.4, 0.05), 1), (0.25, decay(grains(0.3, 260, 1200, 8000), 0.25), 0.7)), 0.45)
@sound
def moby_hold_scrape():
    t = times(1.3)
    put("moby_hold_scrape", shape(band(noise(1.3), 900, 5200) * np.abs(np.sin(2 * np.pi * 1.6 * t)) ** 0.7, 0.05, 0.2), 0.5)
@sound
def moby_hold_tooth_set(): put("moby_hold_tooth_set", room(mix(0.3, (0, ring(980, GLASS, 0.25), 0.4), (0, knock(410), 1), (0.07, knock(430), 0.4)), 0.3, 0.15), 0.6)


# The leak

@sound
def loop_moby_hold_drip():
    out = silence(9.0)
    for at in (0.6, 2.5, 4.25, 6.3, 8.0):
        pitch = dice.uniform(780, 980)
        drop = decay(sine(slide(pitch, pitch * 1.7, 0.09, 0.6), 0.09), 0.07, 0.002) + 0.25 * decay(band(noise(0.09), 1500, 5000), 0.012)
        i = int(at * RATE)
        out[i:i + len(drop)] += drop * dice.uniform(0.6, 1)
        low = decay(sine(slide(300, 420, 0.12), 0.12), 0.08) * 0.35
        out[i + 2600:i + 2600 + len(low)] += low
    put("loop_moby_hold_drip", echo_loop(out, 0.7, 0.5, 2600), 0.55)


@sound
def moby_hold_cask_full(): put("moby_hold_cask_full", room(mix(0.5, (0, thump(86, 0.35), 1), (0, knock(205, 0.2), 0.5), (0, decay(band(noise(0.06), 300, 2200), 0.03), 0.5)), 0.4, 0.2, 1500), 0.75)
@sound
def moby_hold_cask_hollow(): put("moby_hold_cask_hollow", room(mix(0.8, (0, ring(172, [(1, 1, 0.5), (2.1, 0.6, 0.35), (3.4, 0.35, 0.2), (5.2, 0.2, 0.1)], 0.7), 1), (0, decay(band(noise(0.05), 600, 4000), 0.02), 0.5)), 0.9, 0.5, 2200), 0.75)
@sound
def moby_hold_ear():
    x = band(noise(1.4), 60, 320) * 1.2 + sine(slide(92, 88, 1.4), 1.4) * 0.12
    put("moby_hold_ear", shape(mix(1.4, (0, x, 1), (0.02, thump(120, 0.12), 0.4)), 0.2, 0.7), 0.4)
@sound
def moby_hold_chalk(): put("moby_hold_chalk", mix(0.9, (0, shape(grains(0.32, 700, 1800, 7000, 0.005), 0.03, 0.05), 1), (0.45, shape(grains(0.3, 700, 2000, 7600, 0.005), 0.03, 0.05), 1)), 0.5)
@sound
def moby_hold_block():
    x = mix(1.1, *[(i * 0.09 + dice.uniform(0, 0.02), knock(dice.uniform(700, 900), 0.1), 0.5) for i in range(10)])
    put("moby_hold_block", x + creak(1.1, 60, 95) * 0.35, 0.55)
@sound
def moby_hold_hook(): put("moby_hold_hook", room(mix(0.7, (0, ring(620, METAL, 0.5), 1), (0.09, ring(540, METAL, 0.5), 0.6), (0.02, thump(110, 0.2), 0.5)), 0.6, 0.3), 0.6)
@sound
def moby_hold_haul(): put("moby_hold_haul", mix(1.0, (0, creak(0.8, 70, 150), 0.9), (0, shape(band(noise(0.6), 300, 1800), 0.08, 0.3), 0.25), (0.6, thump(95, 0.2), 0.5), *[(0.05 + i * 0.1, knock(820, 0.08), 0.25) for i in range(6)]), 0.65)
@sound
def moby_hold_sway(): put("moby_hold_sway", creak(2.2, 28, 44, 0.4) * 0.8 + creak(2.2, 60, 48, 0.4) * 0.4, 0.5)
@sound
def moby_hold_cask_down(): put("moby_hold_cask_down", room(mix(0.9, (0, thump(62, 0.5), 1), (0.0, knock(150, 0.3), 0.6), (0.16, knock(170, 0.3), 0.3), (0.3, thump(70, 0.25), 0.3)), 0.7, 0.35, 1200), 0.85)
@sound
def moby_hold_bung(): put("moby_hold_bung", room(mix(0.45, (0, knock(330, 0.3), 1), (0, thump(130, 0.25), 0.8), (0, decay(band(noise(0.05), 800, 5000), 0.015), 0.6)), 0.5, 0.3, 2400), 0.8)


# The coffin

@sound
def moby_hold_caulk(): put("moby_hold_caulk", room(mix(0.5, (0, ring(560, [(1, 1, 0.16), (2.76, 0.5, 0.08), (0.5, 0.5, 0.25), (5.4, 0.2, 0.03)], 0.45), 1), (0, ring(1900, METAL, 0.2), 0.22), (0, decay(band(noise(0.04), 900, 5000), 0.012), 0.5)), 0.5, 0.35, 3000), 0.75)
@sound
def moby_hold_nail(): put("moby_hold_nail", room(mix(0.4, (0, ring(1450, METAL, 0.3), 0.5), (0, knock(300, 0.3), 1), (0, thump(150, 0.15), 0.6)), 0.4, 0.25), 0.8)
@sound
def loop_moby_hold_pitch():
    bubbles = silence(4.0)
    for _ in range(70):
        i = int(dice.uniform(0, 3.8) * RATE)
        p = dice.uniform(150, 420)
        b = decay(sine(slide(p, p * 1.8, 0.06), 0.06), 0.05) * dice.uniform(0.2, 0.9)
        bubbles[i:i + len(b)] += b
    put("loop_moby_hold_pitch", seamless(bubbles + band(noise(4.0), 2500, 9000) * 0.12 + band(noise(4.0), 200, 700) * 0.2, 0.5), 0.5)
@sound
def moby_hold_line(): put("moby_hold_line", mix(0.45, (0, creak(0.3, 90, 220), 0.7), (0.2, thump(140, 0.12), 0.6), (0, decay(grains(0.3, 200, 800, 4000), 0.3), 0.5)), 0.5)
@sound
def moby_hold_buoy_up(): put("moby_hold_buoy_up", mix(3.2, *[(i * 0.62, creak(0.5, 60 + i * 8, 130 + i * 8), 0.8) for i in range(4)], *[(i * 0.62 + 0.45, thump(90, 0.2), 0.5) for i in range(4)], (2.7, ring(700, METAL, 0.45), 0.8)), 0.65)
@sound
def moby_hold_buoy_down(): put("moby_hold_buoy_down", room(mix(1.4, (0, ring(880, METAL, 0.3), 0.6), (0.38, thump(58, 0.6), 1.2), (0.38, knock(140, 0.4), 0.9), (0.62, knock(155, 0.3), 0.4), *[(0.45 + i * 0.03, knock(dice.uniform(500, 700), 0.1), 0.15) for i in range(12)]), 0.9, 0.45, 1600), 0.9)
@sound
def moby_hold_lid(): put("moby_hold_lid", room(mix(1.2, (0, creak(0.7, 90, 60), 0.5), (0, shape(band(noise(0.7), 200, 1200), 0.1, 0.3), 0.2), (0.75, knock(190, 0.35), 1), (0.75, thump(80, 0.3), 0.8)), 0.5, 0.3, 1800), 0.75)
@sound
def loop_moby_hold_inside():
    # What it is like with the hatch over you: your own heart, and the sea a long way down.
    out = silence(8.0)
    for i in range(8):
        beat = mix(0.6, (0, thump(48, 0.22), 1), (0.26, thump(42, 0.2), 0.6))
        n = int(i * RATE)
        out[n:n + len(beat)] += beat[: len(out) - n]
    t = times(8.0)
    sea = band(noise(9.0), 60, 260) * (0.6 + 0.4 * np.sin(2 * np.pi * times(9.0) / 4.5))
    put("loop_moby_hold_inside", out * 0.9 + seamless(sea, 1.0)[: len(t)] * 0.7, 0.6)


# Bunks, chests and small things

@sound
def moby_hold_canvas(): put("moby_hold_canvas", mix(1.0, (0, shape(band(noise(0.7), 250, 2400) * np.abs(np.sin(2 * np.pi * 1.1 * times(0.7))), 0.05, 0.3), 0.8), (0.05, creak(0.7, 40, 70), 0.4), (0.1, decay(grains(0.6, 160, 1500, 6000), 0.6), 0.4)), 0.5)
@sound
def moby_hold_curtain(): put("moby_hold_curtain", mix(0.9, (0, shape(band(noise(0.65), 700, 4500), 0.1, 0.25), 0.5), *[(0.04 + i * 0.06 + dice.uniform(0, 0.02), ring(dice.uniform(1700, 2300), WOOD, 0.1), 0.4) for i in range(10)]), 0.45)
@sound
def moby_hold_match(): put("moby_hold_match", mix(0.9, (0, decay(band(noise(0.35), 2500, 9000), 0.12, 0.02), 1), (0.12, shape(band(noise(0.7), 500, 3500), 0.08, 0.5), 0.45)), 0.5)
@sound
def moby_hold_snuff(): put("moby_hold_snuff", mix(0.5, (0, shape(band(noise(0.28), 300, 2600), 0.03, 0.2), 0.8), (0.1, decay(band(noise(0.3), 4000, 9000), 0.15), 0.25)), 0.4)
@sound
def moby_hold_chest_open(): put("moby_hold_chest_open", mix(1.0, (0, ring(900, METAL, 0.15), 0.4), (0.08, creak(0.75, 55, 120), 0.9), (0.72, knock(230, 0.25), 0.5)), 0.6)
@sound
def moby_hold_chest_close(): put("moby_hold_chest_close", room(mix(1.0, (0, creak(0.5, 110, 60), 0.5), (0.6, knock(170, 0.3), 1), (0.6, thump(85, 0.25), 0.8), (0.63, ring(800, METAL, 0.2), 0.3)), 0.3, 0.2, 1800), 0.7)
@sound
def moby_hold_rustle(): put("moby_hold_rustle", decay(grains(0.7, 260, 700, 5000), 0.7, 0.08) + shape(band(noise(0.7), 400, 2200), 0.1, 0.4) * 0.25, 0.45)
@sound
def moby_hold_clink(): put("moby_hold_clink", mix(0.7, (0, ring(1850, GLASS, 0.6), 0.8), (0.11, ring(2240, GLASS, 0.5), 0.4)), 0.45)
@sound
def moby_hold_jingle(): put("moby_hold_jingle", mix(0.9, *[(i * 0.07 + dice.uniform(0, 0.04), ring(dice.uniform(3300, 5200), METAL, 0.3), dice.uniform(0.3, 0.8)) for i in range(8)]), 0.4)
@sound
def moby_hold_wood(): put("moby_hold_wood", mix(0.4, (0, knock(480, 0.3), 1), (0.12, knock(560, 0.2), 0.5)), 0.5)
@sound
def moby_hold_slosh():
    t = times(1.0)
    x = band(noise(1.0), 250, 1300) * np.abs(np.sin(2 * np.pi * 1.4 * t)) ** 2
    for _ in range(12):
        i, p = int(dice.uniform(0, 0.85) * RATE), dice.uniform(400, 900)
        b = decay(sine(slide(p, p * 1.6, 0.05), 0.05), 0.04) * 0.5
        x[i:i + len(b)] += b
    put("moby_hold_slosh", shape(x, 0.05, 0.3), 0.45)
@sound
def moby_hold_cork(): put("moby_hold_cork", mix(0.4, (0, creak(0.15, 200, 420), 0.4), (0.16, decay(sine(slide(520, 900, 0.06), 0.06), 0.05), 1), (0.16, decay(band(noise(0.1), 800, 4000), 0.03), 0.4)), 0.5)
@sound
def moby_hold_bead(): put("moby_hold_bead", mix(0.25, (0, knock(1500, 0.15), 1), (0.03, knock(1750, 0.1), 0.5)), 0.5)
@sound
def moby_hold_tin(): put("moby_hold_tin", shape(sum(sine(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * times(0.55))), 0.55) * w for f, w in ((1175, 1), (2350, 0.3), (3525, 0.08))) + band(noise(0.55), 2000, 7000) * 0.12, 0.03, 0.12), 0.35)
@sound
def moby_hold_puff(): put("moby_hold_puff", mix(1.9, (0, shape(band(noise(0.6), 900, 4200), 0.2, 0.2), 0.35), (0.1, decay(grains(0.5, 60, 2000, 8000, 0.004), 0.5), 0.5), (1.0, shape(band(noise(0.8), 250, 1700), 0.1, 0.6), 0.6)), 0.4)
@sound
def moby_hold_biscuit(): put("moby_hold_biscuit", mix(1.5, (0, knock(620, 0.15), 0.8), (0.2, knock(610, 0.15), 0.8), (0.62, knock(1100, 0.08), 0.12), (0.72, knock(1100, 0.08), 0.12), (1.0, decay(grains(0.4, 260, 800, 6000), 0.3), 1)), 0.55)
@sound
def moby_hold_mew():
    t = times(0.75)
    p = 480 + 330 * np.sin(np.pi * np.minimum(t / 0.7, 1)) ** 1.2
    x = sum(sine(p * k, 0.75) * w for k, w in ((1, 1), (2, 0.8), (3, 0.5), (4, 0.25), (5, 0.12)))
    put("moby_hold_mew", room(band(shape(x, 0.12, 0.3), 400, 2600), 0.8, 0.8, 1600), 0.3)


# Overhead

@sound
def moby_hold_step(): put("moby_hold_step", room(band(mix(0.4, (0, thump(74, 0.25), 1), (0.05, knock(150, 0.2), 0.5), (0.1, thump(66, 0.15), 0.4)), None, 700), 0.5, 0.3, 700), 0.65)
@sound
def moby_hold_ivory(): put("moby_hold_ivory", room(band(mix(0.4, (0, ring(265, WOOD, 0.3), 1), (0, thump(110, 0.12), 0.7), (0, ring(620, WOOD, 0.2), 0.4)), None, 1300), 0.6, 0.3, 1100), 0.65)
@sound
def loop_moby_hold_timbers():
    long = 24.0
    t = times(long + 2)
    water = band(noise(long + 2), 90, 520) * (0.55 + 0.45 * np.sin(2 * np.pi * t / 6.5) ** 2) + band(noise(long + 2), 40, 120) * 0.6
    x = seamless(water, 2.0) * 0.5
    for at, low, high, loud, many in ((1.5, 24, 40, 0.5, 2.0), (6.0, 60, 36, 0.35, 1.4), (10.5, 18, 30, 0.55, 2.4), (15.0, 75, 110, 0.25, 0.9), (18.4, 32, 22, 0.5, 2.6), (22.0, 90, 60, 0.2, 0.8)):
        c = room(creak(many, low, high, 0.3), 0.6, 0.6, 1200)[: int((long - at) * RATE)] * loud
        i = int(at * RATE)
        x[i:i + len(c)] += c[: len(x) - i]
    put("loop_moby_hold_timbers", x, 0.5, 1)


# Dice, strings and the concertina

@sound
def moby_hold_dice_shake(): put("moby_hold_dice_shake", mix(0.8, *[(i * 0.045 + dice.uniform(0, 0.03), knock(dice.uniform(900, 1500), 0.08), dice.uniform(0.3, 0.9)) for i in range(16)]), 0.5)
@sound
def moby_hold_dice_roll(): put("moby_hold_dice_roll", mix(1.1, *[(0.02 + (i / 14) ** 1.6 * 0.8 + dice.uniform(0, 0.02), knock(dice.uniform(1100, 1700), 0.07), (1 - i / 18) * dice.uniform(0.4, 1)) for i in range(15)]), 0.55)
@sound
def moby_hold_strings(): put("moby_hold_strings", room(mix(2.4, *[(i * 0.16, pluck(n, 1.4, 0.8), 1) for i, n in enumerate((55, 62, 69, 76))]), 0.4, 0.2), 0.5)


def reed(note, seconds, loud=1.0):
    """Two reeds a hair apart, brass on brass."""
    f, t = hertz(note), times(seconds + 0.09)
    x = 0
    for tune in (0.9985, 1.0015):
        phase = 2 * np.pi * f * tune * t
        for k in range(1, 15):
            if f * k < 9000:
                x = x + np.sin(phase * k + k * k * 0.7) / k ** 0.85 * (1 if k % 2 else 0.6)
    x = band(x, 180, 4800) * (1 + 0.03 * np.sin(2 * np.pi * 4.1 * t))
    return shape(x * loud * 0.15, 0.035, 0.08) + shape(band(noise(len(t) / RATE), 1500, 5000)[: len(t)], 0.03, 0.08) * 0.012


SCALE = [62, 64, 65, 67, 69, 70, 72, 74] # D minor, for Spanish Ladies


@sound
def moby_hold_reed():
    for i, note in enumerate(SCALE):
        t = 1.1
        put(f"moby_hold_reed_{i}", reed(note, t) * np.linspace(1, 0.75, len(reed(note, t))), 0.45)


@sound
def moby_hold_spanish_ladies():
    # The minor tune, as well as the crew remembers it. (note, beats), three to the bar.
    A, B, C, D, E, F, G = 57, 58, 60, 62, 64, 65, 67
    a = 69
    tune = [(A, 1), (D, 1), (D, 1), (D, 1), (E, 2), (E, 1), (F, 1), (E, 1), (D, 1), (A, 2),
            (A, 1), (D, 1), (D, 1), (D, 1), (E, 1), (F, 1), (G, 1), (a, 3), (a, 2),
            (a, 1), (70, 2), (70, 1), (a, 2), (a, 1), (G, 1), (F, 1), (E, 1), (C, 2),
            (C, 1), (D, 1), (E, 1), (F, 1), (E, 2), (C + 1, 1), (D, 3), (D, 2)]
    beat = 0.36
    out = silence(sum(b for _, b in tune) * 2 * beat + 2)
    at = 0.2
    for time in range(2):
        for note, beats in tune:
            x = reed(note, beats * beat * 0.94)
            i = int(at * RATE)
            out[i:i + len(x)] += x
            if time == 1: # The second time through, somebody finds a chord.
                under = reed(note - 12 if beats > 1 else 50, beats * beat * 0.9, 0.5)
                out[i:i + len(under)] += under
            at += beats * beat
    put("moby_hold_spanish_ladies", room(out[: int((at + 0.6) * RATE)], 0.6, 0.25, 3000), 0.55)


if __name__ == "__main__":
    for name, make in MADE.items():
        if len(sys.argv) < 2 or sys.argv[1] in name:
            make()
            print(name)
