#!/usr/bin/env python3
"""Makes the sounds of the chase: sea, wind, oars, the line, the whale, breaking wood.

  tools/audio/moby_chase.py [NAME...]
"""
import sys

import numpy as np

from synth import *

N = lambda s, lo, hi: band(noise(s), lo, hi)


def swell(seconds, period, low=0.25, phase=0.0, power=1.6):
    """Loudness that comes and goes like waves. Whole periods, so that a loop has no seam."""
    t = times(seconds)
    return low + (1 - low) * (0.5 + 0.5 * np.sin(2 * np.pi * t / period + phase)) ** power


def gurgle(seconds, count, low=280, high=900, loud=0.5):
    """Bubbles: short tones that rise as they shrink."""
    out = silence(seconds)
    for _ in range(count):
        d, f = dice.uniform(0.02, 0.09), dice.uniform(low, high)
        x = sine(slide(f, f * dice.uniform(1.2, 1.9), d), d) * np.hanning(int(d * RATE)) * dice.uniform(0.2, 1) * loud
        i = int(dice.uniform(0, seconds - d) * RATE)
        out[i:i + len(x)] += x
    return out


def drops(seconds, count, fade=1.0):
    out = silence(seconds)
    for _ in range(count):
        d = dice.uniform(0.008, 0.03)
        x = N(d, dice.uniform(900, 3000), 9000) * np.hanning(int(d * RATE)) * dice.uniform(0.1, 1)
        i = int(dice.beta(1.2, 2.6) * (seconds - d) * RATE)
        out[i:i + len(x)] += x * np.exp(-i / RATE / fade)
    return out


def splash(seconds=1.6, big=1.0):
    hit = decay(N(seconds, 90 / big, 1800 / big), 0.35 * big, 0.01) * 1.2 + decay(N(seconds, 500, 6500), 0.7 * big, 0.03) * 0.6
    low = decay(sine(slide(120 / big, 45 / big, seconds, 0.4), seconds), 0.25 * big, 0.004) * 0.7
    return hit + low + drops(seconds, int(130 * big), 0.8 * big) * 0.6


def creak(seconds, start, end, rough=26):
    """Wood under strain: a run of little slips that ring the plank."""
    out = silence(seconds + 0.2)
    at = 0.0
    while at < seconds:
        k = at / seconds
        f = start + (end - start) * k
        x = ring(f, [(1, 1, 0.05), (2.3, 0.6, 0.035), (4.1, 0.35, 0.02)], 0.07, 0.03) * np.sin(np.pi * k) ** 0.6
        i = int(at * RATE)
        out[i:i + len(x)] += x
        at += dice.uniform(0.6, 1.4) / (rough * (1 + 1.2 * np.sin(np.pi * k)))
    return out


def crack(big=1.0):
    x = decay(N(0.5, 300, 7000), 0.05 * big, 0.0005) + ring(180 / big, WOOD, 0.5, 0.1) * 0.9 + decay(sine(slide(90, 50, 0.5), 0.5), 0.12 * big) * 0.6
    for _ in range(int(9 * big)):
        i, d = int(dice.uniform(0.01, 0.32) * RATE), 0.06
        q = (decay(N(d, 900, 8000), 0.02, 0.0005) + ring(dice.uniform(300, 1100), WOOD, d)) * dice.uniform(0.2, 0.7)
        x[i:i + len(q)] += q
    return x


def click(loud=1.0):
    """A sperm whale's click, with the echo inside his head."""
    x = silence(0.06)
    for k, w in enumerate((1.0, 0.45, 0.2)):
        q = decay(N(0.012, 1200, 9000), 0.004, 0.0002) + decay(sine(2600, 0.012), 0.003, 0.0002) * 0.6
        i = int(k * 0.0062 * RATE)
        x[i:i + len(q)] += q * w
    return x * loud


# Loops

def loop_moby_chase_sea():
    s = 24.0
    x = N(s + 1.5, 120, 900) * 0.5 * swell(s + 1.5, 8, 0.45) + N(s + 1.5, 700, 3800) * 0.22 * swell(s + 1.5, 6, 0.2, 1.0, 2.4)
    lap = silence(s + 1.5)
    for at in np.arange(0.5, s, 1.55):  # Water slapping along her planks
        q = decay(N(0.5, 250, 1500), 0.16, 0.03) * dice.uniform(0.3, 0.9) + gurgle(0.5, 5, 260, 700, 0.35)
        i = int((at + dice.uniform(-0.3, 0.3)) * RATE)
        lap[i:i + len(q)] += q
    save("loop_moby_chase_sea", seamless(x + lap * 0.55, 1.5), 0.45, 1)


def loop_moby_chase_gale():
    s = 24.0
    x = N(s + 1.5, 60, 700) * 0.9 * swell(s + 1.5, 6, 0.4) + N(s + 1.5, 500, 5200) * 0.42 * swell(s + 1.5, 4.8, 0.15, 2.0, 2.6)
    x += N(s + 1.5, 2500, 9000) * 0.14 * swell(s + 1.5, 4.8, 0.05, 1.2, 4.0)
    save("loop_moby_chase_gale", seamless(x, 1.5), 0.6, 1)


def loop_moby_chase_wind():
    s, t = 20.0, times(21.5)
    x = silence(21.5)
    for f, p, q in ((310, 5.0, 0.0), (520, 4.0, 1.7), (790, 6.6667, 3.1)):
        r = noise(21.5)
        a = np.convolve(np.abs(np.sin(np.pi * t / p + q)) ** 2, np.ones(1), "same")
        x += band(r, f * 0.93, f * 1.07, 2) * a * (400 / f)
    x += N(21.5, 100, 500) * 0.15
    save("loop_moby_chase_wind", seamless(x, 1.5), 0.4, 1)


def loop_moby_chase_line():
    """The line round the loggerhead: a hum with grit in it."""
    s = 6.5
    t = times(s)
    f = 128 * (1 + 0.02 * np.sin(2 * np.pi * t * 2) + 0.012 * np.sin(2 * np.pi * t * 7))
    x = sum(sine(f * k, s) / k ** 0.9 for k in (1, 2, 3, 4, 6)) * 0.3
    x *= 0.7 + 0.3 * np.sin(2 * np.pi * 34 * t)
    x += N(s, 1500, 6000) * 0.35 * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * t)) + N(s, 200, 900) * 0.3
    save("loop_moby_chase_line", seamless(x, 0.5), 0.5, 2)


def loop_moby_chase_rush():
    s = 9.0
    x = N(s, 300, 4200) * 0.6 * swell(s, 2.6667, 0.7) + N(s, 2500, 10000) * 0.25 + N(s, 60, 260) * 0.7 * swell(s, 2.0, 0.5) + gurgle(s, 130, 300, 1400, 0.3)
    save("loop_moby_chase_rush", seamless(x, 1.0), 0.6, 1)


def loop_moby_chase_vortex():
    s = 17.5
    x = N(s, 30, 160) * 1.5 * swell(s, 8, 0.6) + N(s, 150, 700) * 0.7 * swell(s, 4, 0.55, 1.0) + N(s, 900, 4000) * 0.16 * swell(s, 2.6667, 0.3)
    x += band(sum(sine(f, s) for f in (41, 43.5, 62)), None, 120) * 0.22 * swell(s, 5.3333, 0.4) + gurgle(s, 200, 90, 340, 0.5)
    save("loop_moby_chase_vortex", seamless(x, 1.5), 0.7, 1)


# The boat

def moby_chase_stroke():
    """Five oars on their pins, and the blades taking hold."""
    x = silence(1.5)
    for k in range(5):
        at = 0.02 + 0.013 * k + dice.uniform(0, 0.012)
        x = x + mix(1.5, (at, ring(dice.uniform(150, 235), WOOD, 0.25, 0.05), 0.6), (at + 0.02, decay(N(0.3, 250, 1800), 0.12, 0.012), 0.5))
    x += mix(1.5, (0.1, shape(N(0.75, 300, 2400), 0.12, 0.5), 0.35), (0.12, gurgle(0.8, 26, 250, 800), 0.6), (0.85, drops(0.6, 40, 0.3), 0.3))
    save("moby_chase_stroke", x, 0.6)


def moby_chase_heave():
    x = mix(0.9, (0, ring(96, WOOD, 0.3, 0.02), 1.0), (0.01, creak(0.28, 300, 240, 40), 0.35), (0.04, shape(N(0.7, 200, 1500), 0.1, 0.5), 0.6))
    save("moby_chase_heave", x, 0.6)


def moby_chase_crab():
    save("moby_chase_crab", mix(0.8, (0, ring(320, WOOD, 0.2, 0.1), 0.6), (0.02, splash(0.7, 0.35), 0.6)), 0.5)


def moby_chase_paddle():
    save("moby_chase_paddle", mix(1.1, (0, shape(N(0.7, 200, 1300), 0.2, 0.4), 0.6), (0.1, gurgle(0.7, 20, 240, 700), 0.7), (0.7, drops(0.4, 16, 0.3), 0.4)), 0.4)


def moby_chase_falls():
    """The boat going down on her tackles: blocks turning, rope running."""
    s = 5.2
    x = N(s, 700, 3500) * 0.10 * swell(s, 0.65, 0.4)
    for at in np.arange(0.1, 4.6, 0.31):
        x += mix(s, (at, creak(0.24, dice.uniform(800, 1000), dice.uniform(1050, 1350), 70), 0.35), (at + 0.1, ring(dice.uniform(210, 260), WOOD, 0.2), 0.4))
    x += mix(s, (4.45, splash(0.75, 0.7), 0.8))
    save("moby_chase_falls", x, 0.6)


def moby_chase_wood_creak():
    save("moby_chase_wood_creak", mix(2.1, (0, creak(1.7, 170, 260, 24), 1), (0.4, creak(1.2, 420, 330, 18), 0.4)), 0.7)


def moby_chase_wood_break():
    x = mix(2.6, (0, creak(0.4, 220, 420, 50), 0.6), (0.36, crack(1.6), 1.2), (0.62, crack(1.0), 0.8), (0.95, crack(0.7), 0.5), (0.45, splash(2.0, 1.1), 0.6))
    save("moby_chase_wood_break", x, 0.85)


def moby_chase_bail():
    save("moby_chase_bail", mix(1.1, (0, decay(N(0.25, 300, 1600), 0.12, 0.02), 0.8), (0.02, ring(210, WOOD, 0.2), 0.5), (0.35, splash(0.7, 0.4), 0.8)), 0.5)


def moby_chase_tap():
    save("moby_chase_tap", mix(0.4, (0, ring(1900, GLASS, 0.3), 0.7), (0.12, ring(1850, GLASS, 0.25), 0.5)), 0.35)


def moby_chase_drink():
    x = mix(1.9, (0, ring(420, WOOD, 0.15), 0.6), (0.2, gurgle(0.9, 34, 280, 620, 1.0), 1.0), (1.2, ring(300, WOOD, 0.2), 0.6), (1.35, decay(N(0.3, 300, 1500), 0.15, 0.08), 0.3))
    save("moby_chase_drink", x, 0.45)


def moby_chase_biscuit():
    x = mix(1.6, (0, ring(300, WOOD, 0.2), 0.7))
    for at in (0.45, 0.62, 0.95, 1.12):
        x += mix(1.6, (at, decay(N(0.1, 900, 6000), 0.03, 0.001), 0.8), (at, ring(dice.uniform(700, 1000), WOOD, 0.1), 0.4))
    save("moby_chase_biscuit", x, 0.45)


def moby_chase_flag():
    x = silence(1.6)
    for at in (0.0, 0.22, 0.4, 0.61, 0.78, 1.0, 1.15):
        x += mix(1.6, (at, decay(N(0.2, 150, 1600), 0.07, 0.012), dice.uniform(0.5, 1)))
    save("moby_chase_flag", x, 0.45)


# The iron and the line

def moby_chase_dart():
    save("moby_chase_dart", mix(0.8, (0, shape(N(0.4, 500, 2600) * slide(0.2, 1, 0.4), 0.05, 0.2), 0.8), (0.12, shape(N(0.6, 1600, 5000), 0.1, 0.4), 0.3)), 0.5)


def moby_chase_thud():
    x = mix(1.1, (0, decay(sine(slide(130, 55, 0.4, 0.5), 0.4), 0.2), 1.0), (0, decay(N(0.3, 150, 1200), 0.07, 0.001), 0.7), (0.03, creak(0.5, 200, 120, 60), 0.3), (0.05, splash(0.9, 0.4), 0.4))
    save("moby_chase_thud", x, 0.75)


def moby_chase_clink():
    x = mix(1.0, (0, ring(1240, METAL, 0.6, 0.02), 0.8), (0.09, ring(930, METAL, 0.6, 0.02), 0.6), (0.2, ring(1510, METAL, 0.5, 0.02), 0.4), (0.0, ring(200, WOOD, 0.2), 0.5))
    save("moby_chase_clink", x, 0.55)


def moby_chase_line_out():
    s = 2.4
    f = slide(70, 190, s, 0.7)
    x = sum(sine(f * k, s) / k for k in (1, 2, 3, 5)) * 0.4 * np.linspace(0.3, 1, int(s * RATE)) + N(s, 1200, 6000) * 0.4 * np.linspace(0.1, 1, int(s * RATE))
    save("moby_chase_line_out", shape(x, 0.03, 0.7), 0.6)


def moby_chase_hiss():
    save("moby_chase_hiss", mix(1.6, (0, splash(0.5, 0.35), 0.6), (0.06, decay(N(1.5, 2800, 12000), 1.2, 0.02), 1.0), (0.06, decay(gurgle(1.0, 60, 1200, 3000), 0.8), 0.4)), 0.6)


def moby_chase_snarl():
    x = mix(3.0, (0, creak(1.0, 160, 330, 34), 0.8))
    for at in np.arange(0.6, 2.7, 0.23):
        x += mix(3.0, (at, ring(dice.uniform(700, 1700), METAL, 0.5, 0.03), dice.uniform(0.2, 0.6)), (at, decay(N(0.2, 600, 4000), 0.05), 0.2))
    save("moby_chase_snarl", x, 0.65)


def moby_chase_cut():
    x = mix(1.6, (0, decay(N(0.12, 1500, 9000), 0.05, 0.01), 0.9), (0.05, decay(sine(slide(300, 90, 0.5, 0.4), 0.5), 0.25), 0.7), (0.05, decay(N(0.5, 400, 5000), 0.09, 0.0005), 1.0), (0.12, shape(N(0.7, 900, 5000) * slide(1, 0.1, 0.7), 0.02, 0.5), 0.4))
    save("moby_chase_cut", x, 0.7)


def moby_chase_snap():
    x = mix(1.8, (0, decay(N(0.3, 500, 12000), 0.03, 0.0002), 1.4), (0, decay(sine(slide(520, 60, 0.6, 0.3), 0.6), 0.2, 0.0005), 0.8), (0.05, shape(N(0.9, 700, 6000) * slide(1, 0, 0.9), 0.01, 0.6), 0.35))
    save("moby_chase_snap", room(x, 0.9, 0.15), 0.85)


# The whale

def moby_chase_spout():
    """"An enormous wallowing sound": his breath, let out and taken in."""
    out = shape(N(1.25, 180, 2600) * slide(1.0, 0.25, 1.25, 0.6), 0.03, 0.5)
    hollow = shape(band(noise(1.25), 210, 330), 0.05, 0.6) * 1.6
    taken = shape(N(0.7, 300, 1500), 0.3, 0.25) * 0.35
    save("moby_chase_spout", room(mix(2.8, (0, out, 1.0), (0, hollow, 1.0), (1.5, taken, 1.0), (0.4, drops(1.8, 120, 1.2), 0.45)), 1.1, 0.25, 2500), 0.75)


def moby_chase_breach_out():
    x = mix(3.4, (0, decay(N(3.2, 40, 500), 1.6, 0.35), 1.4), (0.2, decay(N(3.0, 400, 7000), 1.4, 0.3), 0.6), (0.4, drops(2.8, 420, 1.6), 0.9), (0, shape(band(noise(2.0), 30, 90), 0.5, 1.0), 1.5))
    save("moby_chase_breach_out", x, 0.85)


def moby_chase_breach_fall():
    s = 5.0
    boom = decay(sine(slide(74, 26, s, 0.35), s), 0.9, 0.003) * 1.6 + decay(N(s, 28, 220), 1.1, 0.003) * 1.6
    x = boom + decay(N(s, 200, 3500), 0.9, 0.02) * 0.9 + mix(s, (0.25, decay(N(4.5, 500, 8000), 2.4, 0.5), 0.55), (0.3, drops(4.5, 900, 2.4), 0.8))
    save("moby_chase_breach_fall", room(x, 1.6, 0.18, 1800), 0.95)


def moby_chase_rush_down():
    s = 3.6
    x = shape(N(s, 90, 900) * 0.9 + N(s, 700, 4000) * 0.3, 0.8, 2.0) + mix(s, (0.8, gurgle(2.6, 160, 90, 420, 0.6), 1.0))
    save("moby_chase_rush_down", x, 0.7)


def moby_chase_slap():
    x = mix(3.0, (0, decay(N(0.8, 60, 3000), 0.12, 0.0005), 1.6), (0, decay(sine(slide(95, 38, 0.8, 0.4), 0.8), 0.35, 0.001), 1.2), (0.05, splash(2.6, 1.8), 0.7))
    save("moby_chase_slap", x, 0.9)


def moby_chase_splash():
    save("moby_chase_splash", splash(2.0, 1.3), 0.7)


def moby_chase_dip():
    save("moby_chase_dip", splash(0.9, 0.45), 0.5)


def moby_chase_plunge():
    """Over the player's head, and up again."""
    s = 3.6
    x = mix(s, (0, splash(1.2, 1.6), 1.0), (0.25, band(shape(N(2.2, 40, 420), 0.1, 0.6), None, 500), 1.2), (0.3, gurgle(2.1, 210, 100, 500, 0.7), 1.0), (2.3, splash(1.2, 0.9), 0.7))
    save("moby_chase_plunge", x, 0.8)


def moby_chase_touch():
    """A hand on his side: skin, and a slow heart under it."""
    s = 6.0
    x = mix(s, (0, shape(N(0.7, 250, 1100), 0.2, 0.4), 0.18))
    for at in (0.9, 3.7):
        for d, w in ((0, 1.0), (0.42, 0.7)):
            x += mix(s, (at + d, decay(sine(slide(46, 31, 0.9, 0.5), 0.9), 0.55, 0.03) + decay(sine(slide(92, 62, 0.9, 0.5), 0.9), 0.3, 0.03) * 0.5, w))
    save("moby_chase_touch", x, 0.8)


def moby_chase_clicks():
    s = 4.6
    x = silence(s)
    for start, gaps in ((0.1, (0.21, 0.21, 0.21, 0.42)), (1.7, (0.21, 0.21, 0.21, 0.42)), (3.1, (0.12,) * 9)):
        at = start
        for g in (0,) + gaps:
            at += g
            x += mix(s, (at, click(), dice.uniform(0.8, 1)))
    save("moby_chase_clicks", room(x, 1.4, 0.30, 5000), 0.75)


def moby_chase_clicks_deep():
    """From far below, nearer and quicker."""
    s = 9.0
    x, at, gap = silence(s), 0.3, 0.62
    while at < s - 0.3:
        k = at / s
        x += mix(s, (at, band(click(), None, 1800 + 7000 * k ** 2), 0.25 + 0.75 * k ** 1.5))
        gap = 0.62 * (1 - k) ** 1.2 + 0.035
        at += gap
    x += sine(slide(33, 48, s), s) * 0.05 * np.linspace(0, 1, int(s * RATE)) ** 2
    save("moby_chase_clicks_deep", room(x, 2.0, 0.4, 3000), 0.7)


def moby_chase_rumble():
    """"A low rumbling sound was heard; a subterraneous hum\""""
    s = 9.0
    t = times(s)
    rise = (t / s) ** 1.6
    x = (sum(sine(f * (1 + 0.15 * t / s), s) for f in (29, 36.5, 43.7, 58)) * 0.35 * (0.8 + 0.2 * np.sin(2 * np.pi * 5.1 * t)) + N(s, 25, 130) * 1.1) * rise + gurgle(s, 120, 60, 200, 0.5) * rise
    save("moby_chase_rumble", shape(x, 0.5, 0.15), 0.9)


# Birds, beasts and the ship

def cry(start, top, end, seconds, rasp=0.25):
    t = times(seconds)
    k = t / seconds
    f = np.where(k < 0.3, start + (top - start) * (k / 0.3) ** 0.7, top + (end - top) * ((k - 0.3) / 0.7) ** 1.3)
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 31 * t))
    x = sum(sine(f * n, seconds) * w for n, w in ((1, 0.6), (2, 1.0), (3, 0.55), (4, 0.3), (5, 0.15)))
    x = x * (1 - rasp + rasp * np.sin(2 * np.pi * 55 * t)) + band(noise(seconds), 1500, 6000) * 0.12
    return shape(x, 0.03, 0.09)


def moby_chase_gulls():
    s = 6.0
    x = silence(s)
    for at in (0.0, 0.5, 0.95, 1.35, 2.2, 2.5, 3.3, 3.7, 4.05, 4.7):
        p = dice.uniform(0.85, 1.25)
        x += mix(s, (at + dice.uniform(0, 0.12), cry(560 * p, 1150 * p, 820 * p, dice.uniform(0.28, 0.6)), dice.uniform(0.25, 0.9)))
    save("moby_chase_gulls", room(x, 1.2, 0.2, 5000), 0.5)


def moby_chase_hawk():
    """"With archangelic shrieks\""""
    x = mix(2.6, (0, cry(1500, 2500, 1500, 1.1, 0.4), 1.0), (1.25, cry(1450, 2300, 1300, 0.9, 0.4), 0.7))
    save("moby_chase_hawk", room(x, 1.5, 0.3, 6000), 0.55)


def moby_chase_bite():
    x = mix(0.8, (0, splash(0.7, 0.45), 0.7), (0.06, decay(N(0.1, 700, 5000), 0.02, 0.0005), 1.0), (0.06, ring(520, WOOD, 0.2, 0.1), 0.9), (0.13, crack(0.35), 0.5))
    save("moby_chase_bite", x, 0.6)


def moby_chase_ship_struck():
    s = 6.0
    x = mix(s, (0, decay(sine(slide(60, 24, 2.5, 0.4), 2.5), 1.2, 0.002) + decay(N(2.5, 25, 260), 0.8, 0.002), 1.6), (0.02, crack(2.2), 1.0), (0.3, crack(1.5), 0.6), (0.5, creak(3.2, 70, 120, 12), 0.9),
            (0.9, crack(1.2), 0.45), (1.0, shape(N(4.5, 80, 1400), 1.5, 2.5), 0.5), (1.6, ring(520, BELL, 3.0), 0.12), (2.5, ring(520, BELL, 3.0), 0.08))
    save("moby_chase_ship_struck", room(x, 1.8, 0.35, 1800), 0.95)


def moby_chase_bubble():
    x = mix(3.2, (0, decay(sine(slide(70, 210, 0.5, 2.0), 0.5), 0.6, 0.05), 0.9), (0.32, decay(N(0.6, 80, 2500), 0.1, 0.0005), 1.3), (0.34, splash(2.6, 1.3), 0.9), (0.4, gurgle(1.8, 120, 120, 600), 0.8), (0.75, ring(118, WOOD, 0.6), 0.9))
    save("moby_chase_bubble", x, 0.85)


def moby_chase_climb():
    x = mix(2.0, (0, splash(1.0, 0.6), 0.6), (0.3, ring(110, WOOD, 0.4), 0.9), (0.55, ring(135, WOOD, 0.4), 0.6), (0.5, drops(1.4, 160, 0.7), 0.7), (0.7, creak(0.6, 260, 200, 24), 0.4))
    save("moby_chase_climb", x, 0.55)


def moby_chase_chalk():
    x = silence(0.9)
    for at, d in ((0.0, 0.16), (0.24, 0.10), (0.40, 0.22), (0.68, 0.06)):
        q = shape(N(d, 1800, 6500) * (0.6 + 0.4 * np.sin(2 * np.pi * 95 * times(d))), 0.01, 0.03)
        x += mix(0.9, (at, decay(N(0.03, 700, 4000), 0.008, 0.0005), 0.6), (at, q, 0.5))
    save("moby_chase_chalk", x, 0.3)


def moby_chase_bell_far():
    x = mix(6.0, (0, ring(470, BELL, 3.5), 0.8), (0.42, ring(470, BELL, 3.5), 0.65), (1.7, ring(470, BELL, 4), 0.7), (2.12, ring(470, BELL, 3.8), 0.5))
    save("moby_chase_bell_far", room(band(x, 200, 2200), 2.0, 0.5, 1500), 0.35)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if "moby_chase" in name and callable(make) and (len(sys.argv) < 2 or name in sys.argv[1:] or name.replace("moby_chase_", "") in sys.argv[1:]):
            make()
            print(name)
