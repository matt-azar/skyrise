#!/usr/bin/env python3
"""Makes the sounds of the library's stair hall: tools/audio/lib_stairs.py"""
import numpy as np
from synth import RATE, band, decay, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times, WOOD


def knock(pitch, seconds=0.12, bright=1800):
    return decay(band(noise(seconds), 90, bright), seconds * 0.4) * 0.6 + decay(sine(pitch, seconds), seconds * 0.5) * 0.7


def rub(seconds, low, high, rough=60):
    """Stone on stone: noise that catches as it goes."""
    t = times(seconds)
    grit = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * rough * t + 3 * np.sin(2 * np.pi * 2.3 * t)))
    return shape(band(noise(seconds), low, high) * grit, 0.06, 0.18)


def hoot():
    """A great owl's low call, as if through a yard of limestone."""
    out = []
    at = 0.0
    for long, gap, loud in ((0.26, 0.14, 0.6), (0.5, 0.32, 1.0), (0.3, 0.1, 0.55)):
        rise = np.concatenate([slide(196, 233, long * 0.3), slide(233, 214, long * 0.71)])
        x = sine(rise, long) + 0.16 * sine(rise * 2, long) + 0.05 * sine(rise * 3, long) + 0.05 * band(noise(long), 200, 900)
        out.append((at, shape(x, 0.06, 0.12), loud))
        at += long + gap
    return room(mix(at + 0.4, *out), 1.6, 0.45, 1500)


def steps_of(count, gap, make):
    return mix(count * gap + 0.4, *[(i * gap, make(i), 1.0) for i in range(count)])


def horn_noise():
    """What a brass horn hears when nobody speaks: hiss, and a tick at each turn."""
    long = 7.2
    x = band(noise(long), 500, 4800) * 0.12 + band(noise(long), 60, 180) * 0.05
    for turn in np.arange(0, long - 0.7, 0.77):
        for off, loud in ((0.05, 0.5), (0.31, 0.22), (0.58, 0.3)):
            i = int((turn + off) * RATE)
            tick = decay(band(noise(0.012), 1200, 6000), 0.004, 0.0003) * loud
            x[i:i + len(tick)] += tick
    return seamless(x, 0.6)


save("lib_stairs_pat", room(mix(0.5, (0, decay(band(noise(0.16), 120, 1400), 0.07), 1), (0.17, decay(band(noise(0.16), 120, 1300), 0.07), 0.7)), 0.7, 0.2), 0.45)
save("lib_stairs_hoot", hoot(), 0.6)
save("lib_stairs_grind", room(mix(1.1, (0, rub(0.72, 90, 1100), 1), (0.7, knock(130, 0.1, 900), 0.6)), 0.7, 0.2), 0.5)
save("lib_stairs_stool", mix(0.6, (0, decay(band(noise(0.3), 200, 1500), 0.14), 0.6), (0.1, shape(sine(slide(310, 260, 0.22), 0.22) * (0.5 + 0.5 * np.sign(sine(41, 0.22))), 0.03, 0.08), 0.12)), 0.35)
save("lib_stairs_dial", steps_of(3, 0.055, lambda i: decay(band(noise(0.03), 900, 5200), 0.008, 0.0005) + decay(sine(1450 - 160 * i, 0.03), 0.008) * 0.4), 0.45)
save("lib_stairs_needle", mix(0.8, (0, decay(band(noise(0.05), 300, 2500), 0.02), 0.7), (0.12, decay(band(noise(0.5), 700, 4500), 0.3), 0.35), (0.12, decay(sine(120, 0.1), 0.04), 0.6)), 0.4)
save("lib_stairs_curtain", mix(1.0, (0, shape(band(noise(0.6), 700, 5200) * (0.6 + 0.4 * sine(9, 0.6)), 0.12, 0.25), 0.7), *[(0.03 + i * 0.058, decay(ring(2300 + 170 * (i % 4), [(1, 1.0, 1.0), (2.7, 0.4, 0.6)], 0.09), 0.05), 0.16) for i in range(9)]), 0.4)
save("lib_stairs_crate", room(mix(0.9, (0, decay(band(noise(0.3), 700, 6000), 0.12), 0.35), (0.09, knock(150, 0.2, 1500), 1), (0.2, knock(190, 0.12, 2200), 0.4)), 0.5, 0.15), 0.55)
save("lib_stairs_lid", mix(0.8, (0, decay(band(noise(0.05), 1200, 6000), 0.02), 0.5), (0.05, shape(sine(slide(520, 700, 0.4), 0.4) * (0.5 + 0.5 * sine(63, 0.4)), 0.1, 0.15), 0.08), (0.5, knock(420, 0.12, 4200), 0.45)), 0.35)
save("loop_lib_stairs_horn", horn_noise(), 0.3)
