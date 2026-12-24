#!/usr/bin/env python3
"""Makes the bar's sounds.

  tools/audio/bowling_bar.py            Makes the ones that are missing
  tools/audio/bowling_bar.py bowling_bar_sip   Makes these again
"""
import sys

import numpy as np

from synth import *


def bubbles(seconds, rate, low, high, loud=1.0, fade=0.03):
    """Little rising blips, as in poured water."""
    out = silence(seconds)
    for start in np.sort(dice.uniform(0, seconds - 0.1, int(seconds * rate))):
        f = dice.uniform(low, high)
        n = dice.uniform(0.4, 1.4) * fade
        x = decay(sine(slide(f, f * dice.uniform(1.1, 1.5), n * 2), n * 2), n, 0.003)
        i = int(start * RATE)
        out[i:i + len(x)] += x[: len(out) - i] * loud * dice.uniform(0.3, 1)
    return out


def loop_bowling_bar_pour():
    return seamless(bubbles(4, 46, 420, 1500) * 0.8 + band(noise(4), 500, 3800) * 0.09, 0.4)


def loop_bowling_bar_tap():
    return seamless(band(noise(4), 1200, 7500) * 0.3 + bubbles(4, 30, 250, 800) * 0.5, 0.4)


def loop_bowling_bar_siphon():
    return seamless(band(noise(2.5), 2400, 11000) * (0.8 + band(noise(2.5), high=25) * 3) + bubbles(2.5, 40, 700, 2200) * 0.25, 0.3)


def bowling_bar_siphon():
    return shape(band(noise(0.6), 2000, 11000) * np.linspace(1, 0.6, int(0.6 * RATE)), 0.015, 0.12) + bubbles(0.6, 40, 600, 2000) * 0.2


def bowling_bar_shake():
    out = silence(1.45)
    for i in range(14):
        start = 0.02 + i * 0.1
        knock = ring(dice.uniform(1500, 1900), METAL, 0.12) * 0.35 + decay(band(noise(0.12), 1800, 8500), 0.045) * 1.1
        ice = sum(decay(sine(dice.uniform(2200, 4800), 0.08), 0.02) * 0.25 for _ in range(3))
        out += mix(1.45, (start, knock, 1.0 if i % 2 else 0.75), (start + dice.uniform(0.01, 0.03), ice, 0.8))
    return room(out, 0.25, 0.12)


def bowling_bar_stir():
    out = silence(1.5)
    for i in range(15):
        f = dice.uniform(2300, 3400)
        out += mix(1.5, (0.05 + i * 0.088 + dice.uniform(0, 0.02), ring(f, GLASS, 0.3) * decay(np.ones(int(0.3 * RATE)), 0.16), dice.uniform(0.25, 0.7)))
    return out


def bowling_bar_clink():
    return room(ring(2150, GLASS, 0.7), 0.4, 0.12)


def bowling_bar_set():
    return mix(0.35, (0, ring(420, WOOD, 0.2), 1.0), (0.002, ring(1900, GLASS, 0.3), 0.25), (0, decay(band(noise(0.05), high=900), 0.02), 0.8))


def bowling_bar_tin():
    return room(mix(0.5, (0, ring(980, METAL, 0.4), 1), (0.03, ring(1240, METAL, 0.3), 0.4)), 0.3, 0.1)


def bowling_bar_sip():
    pull = shape(band(noise(0.42), 700, 3600) * (0.5 + 0.5 * np.sin(2 * np.pi * slide(18, 34, 0.42) * times(0.42))), 0.08, 0.12)
    return mix(0.85, (0, pull, 0.55), (0.55, decay(sine(slide(260, 130, 0.12), 0.12), 0.07), 0.9), (0.56, decay(band(noise(0.08), 200, 900), 0.03), 0.6))


def bowling_bar_cap():
    return mix(0.6, (0, ring(3100, METAL, 0.12), 0.5), (0.015, decay(band(noise(0.4), 2500, 10000), 0.22), 0.9), (0.33, ring(4200, METAL, 0.15), 0.35), (0.42, ring(4000, METAL, 0.12), 0.2))


def bowling_bar_till():
    clunk = ring(230, METAL, 0.3) * 0.7 + decay(band(noise(0.3), 200, 2500), 0.04)
    bell = ring(1850, BELL, 1.3)
    slide_ = shape(band(noise(0.25), 500, 3500), 0.05, 0.1) * 0.25
    return room(mix(1.8, (0, clunk, 0.8), (0.09, bell, 0.6), (0.12, slide_, 1), (0.34, clunk, 0.5), (0.36, ring(3300, METAL, 0.3), 0.25)), 0.4, 0.12)


def bowling_bar_coin():
    return mix(0.8, *[(t, ring(f, METAL, 0.4), a) for t, f, a in ((0, 4100, 0.8), (0.07, 4400, 0.5), (0.13, 3900, 0.6), (0.2, 4700, 0.25), (0.24, 4300, 0.2))])


def bowling_bar_crunch():
    return mix(0.9, *[(i * 0.17 + dice.uniform(0, 0.04), decay(band(noise(0.1), 900, 5500), 0.03) + decay(band(noise(0.1), 200, 900), 0.04) * 0.8, 1 - i * 0.13) for i in range(5)])


def bowling_bar_wipe():
    out = silence(1.9)
    for i in range(6):
        out += mix(1.9, (i * 0.29, shape(band(noise(0.3), 400, 3000), 0.12, 0.14), 1.0 if i % 2 else 0.7))
    return out


def bowling_bar_match():
    scratch = decay(band(noise(0.25), 2500, 9000), 0.12, 0.02)
    flare = shape(band(noise(1.0), 300, 4500) * np.exp(-times(1.0) * 3.5), 0.05, 0.2)
    return mix(1.3, (0, scratch, 0.8), (0.13, flare, 1.0))


def bowling_bar_stool():
    t = times(0.5)
    creak = band(np.sign(np.sin(2 * np.pi * (70 + 40 * np.sin(6 * t)) * t)) * 0.3 + noise(0.5) * 0.1, 400, 2400) * np.sin(np.pi * t / 0.5) ** 2
    return mix(0.6, (0.06, creak, 0.6), (0, decay(band(noise(0.35), 80, 700), 0.25, 0.05), 1.6))


def bowling_bar_receiver():
    return mix(0.35, (0, ring(700, WOOD, 0.15), 1), (0.045, ring(1150, WOOD, 0.12), 0.6), (0.05, ring(2600, METAL, 0.25), 0.18))


def bowling_bar_dial():
    out = silence(0.75)
    out += mix(0.75, (0, shape(band(noise(0.25), 1200, 5000), 0.03, 0.06), 0.25))
    for i in range(9):
        out += mix(0.75, (0.27 + i * 0.05, decay(band(noise(0.03), 1500, 6500), 0.008), 0.9))
    return out


def _wire(x):
    return band(x, 320, 3100)


def loop_bowling_bar_dial_tone():
    return _wire(sine(350, 2) + sine(440, 2) + noise(2) * 0.03)


def loop_bowling_bar_busy():
    on = shape(sine(480, 0.5) + sine(620, 0.5), 0.005, 0.005)
    return _wire(np.concatenate([on, silence(0.5)] * 2))


def bowling_bar_ringing():
    return _wire(shape(sine(440, 1.6) + sine(480, 1.6), 0.02, 0.04))


def loop_bowling_bar_line():
    """A quiet room at the other end: hum, air and slow breath."""
    t = times(9)
    breath = np.clip(np.sin(2 * np.pi * t / 4.0), 0, 1) ** 1.6 * band(noise(9), 500, 1700)
    away = sum(mix(9, (at, room(ring(f, WOOD, 0.2), 1.2, 1.5), a)) for at, f, a in ((2.2, 520, 0.25), (2.27, 610, 0.2), (2.31, 480, 0.2), (6.4, 300, 0.1)))
    return seamless(_wire(np.sin(2 * np.pi * 120 * t) * 0.02 + np.sin(2 * np.pi * 360 * t) * 0.03 + breath * 0.5 + band(noise(9), 300, 2500) * 0.1 + away * 0.4), 1.0)


def loop_bowling_bar_neon():
    t = times(4)
    x = sum(np.sin(2 * np.pi * 120 * k * t + k) / k ** 0.8 for k in range(1, 14))
    return x * 0.5 + seamless(band(noise(4.5), 2500, 6000), 0.5) * 0.06


def bowling_bar_flicker():
    return mix(0.4, *[(at, decay(band(noise(0.05), 800, 7000), 0.012) + ring(240, METAL, 0.05) * 0.3, a) for at, a in ((0, 1), (0.06, 0.6), (0.17, 0.8), (0.2, 0.4), (0.31, 0.7))])


def bowling_bar_hanger():
    scrape = shape(band(noise(0.35), 1800, 6000), 0.05, 0.15) * 0.3
    return mix(0.7, (0, scrape, 1), (0.18, ring(2400, METAL, 0.4), 0.5), (0.27, ring(2700, METAL, 0.3), 0.3))


def bowling_bar_ticket():
    return mix(0.5, *[(i * 0.045, decay(band(noise(0.03), 1500, 6000), 0.01), 0.5) for i in range(5)], (0.27, decay(band(noise(0.14), 1800, 9000), 0.08), 1))


def bowling_bar_cloth():
    return shape(band(noise(0.5), 250, 2400) * (0.6 + 0.4 * np.sin(2 * np.pi * 5 * times(0.5))), 0.12, 0.25)


QUIET = {"loop_bowling_bar_neon": 0.35, "loop_bowling_bar_line": 0.5, "loop_bowling_bar_dial_tone": 0.4, "loop_bowling_bar_busy": 0.4}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and "bowling_bar_" in name]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
