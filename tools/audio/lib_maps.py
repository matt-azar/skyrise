#!/usr/bin/env python3
"""Makes the sounds of the library's map room: tools/audio/lib_maps.py [NAME...]"""
import sys

from synth import *


def knock(pitch, seconds=0.18, body=0.4):
    return ring(pitch, WOOD, seconds) + decay(band(noise(seconds), pitch * 0.6, pitch * 3), 0.03) * body


def rustle(seconds, low=900, high=7000, flutter=9):
    t = times(seconds)
    gate = np.interp(t, np.linspace(0, seconds, int(seconds * flutter) + 2), dice.uniform(0.1, 1, int(seconds * flutter) + 2))
    return shape(band(noise(seconds), low, high) * gate, 0.03, seconds * 0.35)


def dial():
    return mix(0.9, *[(0.085 * i ** 0.9, ring(3300, METAL, 0.05) * 0.4 + decay(band(noise(0.05), 1800, 6500), 0.009), 0.45) for i in range(5)], (0.42, ring(1450, METAL, 0.3), 0.35), (0.42, knock(380, 0.15), 0.6))


def tick(): return mix(0.12, (0, decay(band(noise(0.04), 2500, 8000), 0.007), 0.8), (0, ring(2900, METAL, 0.06), 0.25))
def tool(): return mix(0.4, (0, ring(2500, METAL, 0.25), 0.25), (0, knock(520, 0.12), 0.7), (0.07, ring(2900, METAL, 0.12), 0.12))
def tap(): return mix(0.6, (0, ring(2050, GLASS, 0.2), 0.3), (0, knock(850, 0.08), 0.6), (0.15, ring(2050, GLASS, 0.2), 0.25), (0.15, knock(850, 0.08), 0.5), (0.24, ring(4100, METAL, 0.2), 0.1))
def card(): return mix(0.45, (0, shape(band(noise(0.12), 900, 5000), 0.02, 0.06), 0.4), (0.13, decay(band(noise(0.06), 700, 5000), 0.02), 0.9), (0.14, knock(600, 0.08), 0.4))
def paper(): return mix(1.0, (0, rustle(0.8), 1.0), (0.25, rustle(0.5, 1800, 9000, 14), 0.5))
def pen(): return mix(0.3, (0, shape(band(noise(0.2), 2800, 9000) * (0.5 + 0.5 * np.sin(2 * np.pi * 70 * times(0.2))), 0.03, 0.08), 1.0))
def stamp(): return mix(0.4, (0, knock(170, 0.2, 1.0), 1.0), (0.0, decay(band(noise(0.06), 300, 2500), 0.02), 0.6), (0.17, shape(band(noise(0.07), 1200, 5000), 0.01, 0.05), 0.12))


def drawer(): # Oak on oak, wide and well waxed, and the brass drop pulls after it
    t = times(0.72)
    slide_ = band(noise(0.72), 130, 1100) * (0.6 + 0.4 * np.sin(2 * np.pi * 17 * t + 2 * np.sin(9 * t)))
    return mix(1.2, (0, knock(260, 0.12), 0.5), (0.02, shape(slide_, 0.05, 0.12), 0.75), (0.7, knock(150, 0.25, 0.9), 0.9), (0.73, ring(1900, METAL, 0.2), 0.12), (0.8, ring(2050, METAL, 0.15), 0.07))


def globe(): # A push: a palm on varnish, and the bearing taking it up
    return mix(1.3, (0, shape(band(noise(0.35), 250, 1500), 0.03, 0.2), 0.7), (0.05, shape(band(noise(1.1), 60, 260), 0.2, 0.7), 0.8), (0.12, ring(240, METAL, 0.5), 0.12))


def loop_globe():
    t = times(6.0)
    turn = 0.7 + 0.3 * np.sin(2 * np.pi * t / 1.5)
    return seamless(band(noise(6.0), 55, 240) * turn + band(noise(6.0), 600, 1100) * turn ** 4 * 0.07, 1.2)


def roller_down():
    clicks = [(0.05 + 0.75 * (i / 26) ** 0.9, decay(band(noise(0.03), 1500, 5500), 0.006), 0.5) for i in range(26)]
    return mix(1.2, (0, rustle(0.9, 500, 4500), 0.55), *clicks, (0.86, ring(1200, METAL, 0.2), 0.25), (0.86, knock(330, 0.14), 0.6))


def roller_up(): # The snap
    t = times(0.42)
    whirr = band(noise(0.42), 400, 5200) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(slide(16, 75, 0.42)) / RATE))) * slide(0.25, 1, 0.42)
    flaps = [(0.44 + 0.075 * i, decay(band(noise(0.08), 500, 5000), 0.03), 0.9 * 0.72 ** i) for i in range(7)]
    return mix(1.3, (0, whirr, 0.7), (0.42, knock(190, 0.25, 1.0), 1.0), (0.42, ring(760, METAL, 0.3), 0.2), *flaps)


ONE_SHOT = [dial, tick, tool, tap, card, paper, pen, stamp, drawer, globe, roller_down, roller_up]
if __name__ == "__main__":
    wanted = sys.argv[1:]
    for make in ONE_SHOT:
        if not wanted or make.__name__ in wanted:
            save("lib_maps_" + make.__name__, make(), 0.7, 1)
    if not wanted or "loop_globe" in wanted:
        save("loop_lib_maps_globe", loop_globe(), 0.6, 1)
