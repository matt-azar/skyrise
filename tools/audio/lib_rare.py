#!/usr/bin/env python3
"""Makes the sounds of the rare books room, in art/sounds: parchment, gold leaf, wax, iron and a quiet chain.

  tools/audio/lib_rare.py [NAME ...]
"""
import sys

import numpy as np

from synth import *


def crackle(seconds, rate, low, high, seed):
    """Little ticks, thick or thin on the ground: skin and paper are mostly these."""
    dice = np.random.default_rng(seed)
    out = silence(seconds)
    for at in np.sort(dice.uniform(0, seconds * 0.92, int(rate * seconds))):
        tick = band(noise(0.012), low, high) * np.exp(-np.linspace(0, 9, len(noise(0.012)))) * dice.uniform(0.1, 1) ** 2
        i = int(at * len(out) / seconds)
        out[i:i + len(tick)] += tick[:len(out) - i]
    return out


def swell(seconds, peak=0.4, power=1.5):
    t = np.linspace(0, 1, len(silence(seconds)))
    return np.where(t < peak, (t / peak) ** power, ((1 - t) / (1 - peak)) ** power)


def struck(pitch, partials, seconds):
    """Like ring, with every partial fading in half the time given."""
    return ring(pitch, [(ratio, loud, seconds / 2) for ratio, loud in partials], seconds)


def pitched(start, end, seconds): return sine(slide(start, end, seconds), seconds)


def parchment():
    wobble = 1 + 0.5 * np.sin(times(0.85) * 2 * np.pi * 7)
    return room((band(noise(0.85), 500, 3800) * 0.35 * wobble + crackle(0.85, 160, 900, 6000, 4) * 1.3) * swell(0.85, 0.45), 0.4, 0.12)


def leaf(): return room((band(noise(0.6), 2500, 9000) * 0.12 + crackle(0.6, 70, 4000, 11000, 9)) * swell(0.6, 0.3), 0.3, 0.12)
def breath(): return room(band(noise(1.3), 350, 2400) * swell(1.3, 0.35, 1.3), 0.4, 0.1)
def click(): return room(mix(0.18, (0, decay(band(noise(0.05), 1200, 5000), 0.012), 0.8), (0.004, struck(780, [(1, 1), (2.7, 0.4)], 0.06), 0.3)), 0.3, 0.12)
def brush_loop(): return seamless(band(noise(3.2), 1800, 6500) * (0.6 + 0.25 * np.sin(times(3.2) * 2 * np.pi * 2.5)) + crackle(3.2, 60, 2500, 8000, 2) * 0.4, 0.6)
def burnish_loop(): return seamless(band(noise(3.2), 700, 1900) * 0.8 * (0.6 + 0.4 * np.sin(times(3.2) * 2 * np.pi * 3)) + sine(410, 3.2) * 0.012, 0.6)
def wax(): return room(mix(0.5, (0, band(noise(0.4), 150, 900) * swell(0.4, 0.2), 0.7), (0.1, crackle(0.3, 50, 800, 3000, 6), 0.4)), 0.3, 0.1)


def pour():
    out = silence(1.2)
    dice = np.random.default_rng(5)
    for at in np.linspace(0.02, 0.95, 9):
        drop = pitched(260 + dice.uniform(-30, 50), 150, 0.07) * np.exp(-np.linspace(0, 6, len(silence(0.07))))
        i = int(at * len(out) / 1.2)
        out[i:i + len(drop)] += drop * dice.uniform(0.5, 1)
    return room(out, 0.3, 0.12)


def post(): return room(mix(1.7, (0, struck(620, [(1, 1), (2.3, 0.6), (3.9, 0.3)], 0.12), 0.35), (0.02, decay(band(noise(0.1), 600, 3500), 0.03), 0.5), (0.16, band(noise(0.5), 700, 2500) * swell(0.5), 0.12), (1.25, decay(band(noise(0.2), 80, 500), 0.05), 0.5)), 1.0, 0.35)


def chain():
    dice = np.random.default_rng(12)
    hits = []
    for i in range(34):
        at = abs(dice.normal(0.35, 0.22))
        hits.append((min(at, 1.1), struck(dice.uniform(1900, 4600), [(1, 1), (1.62, 0.6), (2.41, 0.35)], 0.1), dice.uniform(0.05, 0.3)))
        hits.append((min(at, 1.1), decay(band(noise(0.03), 1500, 7000), 0.007), dice.uniform(0.05, 0.25)))
    return room(mix(1.4, *hits), 0.6, 0.18)


def paste(): return band(noise(0.45), 250, 1700) * swell(0.45, 0.3) * (0.7 + 0.3 * np.sin(times(0.45) * 2 * np.pi * 14))
def press(): return room(mix(0.5, (0, pitched(330, 410, 0.32) * swell(0.32, 0.6) * (0.5 + 0.5 * np.sin(times(0.32) * 2 * np.pi * 46)), 0.4), (0, band(noise(0.32), 300, 1800) * swell(0.32), 0.3)), 0.4, 0.15)


def gate():
    wail = pitched(520, 610, 1.1) * (0.5 + 0.5 * np.sin(times(1.1) * 2 * np.pi * 31)) * swell(1.1, 0.4)
    return room(mix(1.9, (0, wail, 0.16), (0, band(noise(1.1), 200, 1400) * swell(1.1, 0.5), 0.25), (1.2, struck(290, [(1, 1), (2.31, 0.7), (4.1, 0.4), (6.7, 0.2)], 0.5), 0.5), (1.2, decay(band(noise(0.1), 200, 2500), 0.02), 0.6)), 0.9, 0.25)


def drawer(): return room(mix(0.7, (0, band(noise(0.42), 180, 1500) * swell(0.42, 0.5), 0.5), (0.4, decay(band(noise(0.12), 90, 700), 0.03), 0.9)), 0.4, 0.15)


def pen():
    dice = np.random.default_rng(3)
    out = silence(0.7)
    for at in (0.0, 0.12, 0.2, 0.36, 0.47):
        stroke = band(noise(0.1), 2600, 8000) * swell(0.1, dice.uniform(0.2, 0.7))
        i = int(at * len(out) / 0.7)
        out[i:i + len(stroke)] += stroke * dice.uniform(0.5, 1)
    return out


SOUNDS = {"lib_rare_parchment": parchment, "lib_rare_leaf": leaf, "lib_rare_breath": breath, "lib_rare_click": click, "loop_lib_rare_brush": brush_loop, "loop_lib_rare_burnish": burnish_loop,
    "lib_rare_wax": wax, "lib_rare_pour": pour, "lib_rare_post": post, "lib_rare_chain": chain, "lib_rare_paste": paste, "lib_rare_press": press, "lib_rare_gate": gate, "lib_rare_drawer": drawer, "lib_rare_pen": pen}
LEVEL = {"lib_rare_leaf": 0.35, "lib_rare_breath": 0.3, "loop_lib_rare_brush": 0.3, "loop_lib_rare_burnish": 0.35, "lib_rare_paste": 0.35, "lib_rare_pen": 0.4, "lib_rare_parchment": 0.5}

for name, make in SOUNDS.items():
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        save(name, make(), LEVEL.get(name, 0.6))
