#!/usr/bin/env python3
"""Makes the sounds of the cathedral's roof, attic and masons' lodge. Name some to make only those."""
import sys

from synth import *

STONE = [(1, 1, 0.035), (2.3, 0.6, 0.02), (4.1, 0.4, 0.012)]
STEEL = [(1, 1, 0.12), (2.76, 0.6, 0.08), (5.4, 0.35, 0.05)]


def tick(low=900, high=6000, fade=0.012):
    return decay(band(noise(0.09), low, high), fade, 0.0005)


def grains(seconds, count, low, high, fade=0.006, ease=1.0):
    return mix(seconds, *[(seconds * 0.92 * dice.uniform(0, 1) ** ease, tick(low, high, fade * dice.uniform(0.5, 1.6)), dice.uniform(0.2, 1)) for _ in range(count)])


def creak(pitch, seconds, start=40, end=24):
    teeth = np.maximum(sine(slide(start, end, seconds), seconds), 0) ** 9
    return shape(band(teeth * noise(seconds), pitch * 0.7, pitch * 1.4) + 0.4 * band(teeth * noise(seconds), pitch * 2.2, pitch * 3), 0.05, seconds * 0.35)


def thud(pitch=70, seconds=0.35, fade=0.16):
    return decay(sine(slide(pitch * 1.5, pitch, seconds, 0.4), seconds), fade, 0.002) + 0.5 * decay(band(noise(seconds), 80, 700), fade * 0.4, 0.001)


def _chisel(pitch):
    return mix(0.45, (0, ring(pitch, STEEL, 0.3, 0.01), 0.45), (0, ring(620, STONE, 0.1, 0.05), 0.9), (0.002, tick(1500, 8000, 0.014), 0.9), (0.05, grains(0.35, 9, 1800, 7000, 0.005, 1.6), 0.35))


def cathedral_roof_chisel_0(): return _chisel(2350)
def cathedral_roof_chisel_1(): return _chisel(2480)
def cathedral_roof_chisel_2(): return _chisel(2270)
def cathedral_roof_tool(): return mix(0.4, (0, ring(1900, STEEL, 0.3, 0.02), 0.5), (0.01, ring(300, WOOD, 0.1), 0.8))
def cathedral_roof_chalk(): return shape(band(noise(0.35), 2200, 7000) * (0.5 + 0.5 * np.sin(2 * np.pi * 16 * times(0.35))), 0.03, 0.12)
def cathedral_roof_block(): return room(mix(0.7, (0, thud(62, 0.5, 0.2), 1), (0.01, band(noise(0.4), 300, 2500) * np.exp(-times(0.4) * 9), 0.5), (0.09, thud(80, 0.3, 0.1), 0.4)), 0.7, 0.2)
def cathedral_roof_set(): return room(mix(1.6, (0, shape(band(noise(0.8), 200, 1600) * (0.6 + 0.4 * band(noise(0.8), None, 30) * 8), 0.1, 0.2), 0.6), (0.85, thud(52, 0.6, 0.25), 1.2), (0.87, tick(400, 3000, 0.03), 0.6)), 1.0, 0.25)
def cathedral_roof_pat(): return mix(0.25, (0, decay(band(noise(0.15), 150, 1300), 0.05), 1), (0.0, thud(120, 0.15, 0.06), 0.4))


def cathedral_roof_done():
    """Three steel chisels, tapped for their notes."""
    return room(mix(1.8, *[(0.16 * i, ring(p, [(1, 1, 0.7), (2.76, 0.4, 0.35), (5.4, 0.2, 0.15)], 1.3), 0.7) for i, p in enumerate((784, 988, 1175))]), 1.2, 0.3)


def loop_cathedral_roof_rasp():
    t = times(3)
    return seamless(band(noise(3), 900, 5200) * np.abs(np.sin(2 * np.pi * 2.0 * t)) ** 0.7, 0.5)


# The treadwheel

def loop_cathedral_roof_wheel():
    t = times(8)
    groan = band(noise(8), 60, 260) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 2))
    return seamless(groan * 0.8 + mix(8, *[(k * 1.0 + dice.uniform(0, 0.4), creak(dice.uniform(260, 460), dice.uniform(0.4, 0.8), 46, 26), dice.uniform(0.4, 0.9)) for k in range(7)]), 1.0)


def cathedral_roof_pawl(): return mix(0.3, (0, ring(520, WOOD, 0.15), 1), (0.004, ring(1250, METAL, 0.25, 0.02), 0.45))
def cathedral_roof_tread(): return mix(0.3, (0, ring(150, WOOD, 0.2), 1), (0, decay(band(noise(0.2), 100, 900), 0.05), 0.7))
def cathedral_roof_trolley(): return mix(3.8, (0, shape(band(noise(2.0), 90, 700) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * times(2.0))), 0.2, 0.4), 0.8), (2.0, creak(380, 1.5, 30, 18), 0.8))
def cathedral_roof_lid(): return mix(0.6, (0, creak(420, 0.3, 50, 30), 0.6), (0.24, ring(180, WOOD, 0.3), 1), (0.24, thud(95, 0.25, 0.08), 0.6))
def cathedral_roof_petals(): return shape(band(noise(0.8), 2500, 9000), 0.2, 0.55) * 0.5
def cathedral_roof_peg(): return room(mix(0.5, (0, ring(230, WOOD, 0.3, 0.02), 1), (0, thud(90, 0.3, 0.1), 0.9), (0, tick(700, 4000, 0.02), 0.6)), 0.6, 0.2)
def cathedral_roof_chain(): return mix(0.9, *[(0.055 * i + dice.uniform(0, 0.015), ring(dice.uniform(1500, 2300), METAL, 0.12, 0.03), dice.uniform(0.3, 0.8)) for i in range(11)])
def cathedral_roof_door(): return mix(1.3, (0, ring(700, METAL, 0.2), 0.4), (0.08, creak(310, 1.05, 34, 15), 1))
def cathedral_roof_knock(): return mix(0.7, *[(0.17 * i, ring(260, WOOD, 0.15), 1) for i in range(3)])


def cathedral_roof_owl():
    call = lambda p, s: shape(sine(p * (1 + 0.012 * np.sin(2 * np.pi * 5 * times(s))), s) + 0.18 * sine(p * 2, s), 0.06, s * 0.4)
    return room(mix(1.9, (0, call(392, 0.28), 0.7), (0.42, call(392, 0.16), 0.5), (0.68, call(370, 0.75), 0.9)), 1.4, 0.35)


def cathedral_roof_bat(): return mix(0.6, *[(0.05 + 0.07 * i + dice.uniform(0, 0.03), decay(sine(slide(6800 + 500 * (i % 3), 5200, 0.03), 0.03), 0.02, 0.003), dice.uniform(0.3, 0.8)) for i in range(5)], (0, shape(band(noise(0.45), 500, 2500) * np.abs(np.sin(2 * np.pi * 14 * times(0.45))), 0.05, 0.2), 0.35))


# The roof

def _wind(seconds, low, high, slow):
    t = times(seconds)
    swell = sum(np.sin(2 * np.pi * k * t / seconds + dice.uniform(0, 6)) / k for k in (1, 2, 3, 5)) * 0.25
    return seamless(band(noise(seconds), low, high) * (0.6 + slow * swell) + 0.25 * band(noise(seconds), high, high * 2.2) * np.clip(swell, 0, 1), 1.5)


def loop_cathedral_roof_wind(): return _wind(14, 110, 620, 0.8)
def loop_cathedral_roof_attic(): return _wind(12, 60, 260, 0.6) + mix(12 - 1.5, (3.2, creak(210, 1.4, 14, 8), 0.10), (8.4, creak(170, 1.1, 12, 9), 0.08))[: int((12 - 1.5) * RATE)]
def loop_cathedral_roof_draft(): return _wind(9, 180, 900, 0.9)
def cathedral_roof_gust(): return shape(band(noise(2.4), 150, 1300), 0.9, 1.2)


def loop_cathedral_roof_sea():
    t = times(12)
    surge = np.maximum(np.sin(2 * np.pi * t / 6), -0.35) + 0.4
    return seamless(band(noise(12), 80, 520) * surge + 0.3 * band(noise(12), 700, 3200) * np.maximum(np.sin(2 * np.pi * t / 6 - 0.8), 0) ** 2, 1.5)


def loop_cathedral_roof_kite():
    t = times(5)
    return seamless(band(noise(5), 500, 3800) * (0.25 + 0.75 * np.abs(np.sin(2 * np.pi * (11 * t + 0.6 * np.sin(2 * np.pi * t / 2.5)))) ** 3), 0.8)


def cathedral_roof_string(): return mix(0.6, (0, pluck(52, 0.5, 0.8), 0.7), (0, shape(band(noise(0.3), 900, 4000), 0.01, 0.2), 0.5))
def cathedral_roof_leaves(): return shape(grains(0.7, 70, 1200, 7500, 0.012) + 0.25 * band(noise(0.7), 800, 4000), 0.04, 0.3)
def cathedral_roof_gurgle(): return mix(2.0, *[(0.1 + 1.6 * (i / 16) ** 0.8, decay(sine(slide(dice.uniform(130, 260), dice.uniform(300, 520), 0.12), 0.12), 0.09, 0.01), dice.uniform(0.3, 1)) for i in range(16)], (0.6, shape(band(noise(1.4), 300, 1800), 0.8, 0.3), 0.25))


def loop_cathedral_roof_spout():
    t = 7
    return seamless(0.4 * band(noise(t), 700, 6000) + mix(t, *[(dice.uniform(0, t - 0.2), decay(sine(slide(dice.uniform(380, 700), dice.uniform(700, 1500), 0.06), 0.06), 0.04, 0.004), dice.uniform(0.1, 0.5)) for _ in range(110)]), 1)


def cathedral_roof_pump(): return mix(1.0, (0, creak(520, 0.4, 38, 26), 0.8), (0.35, ring(330, METAL, 0.3), 0.5), (0.4, shape(band(noise(0.45), 200, 1500), 0.08, 0.25), 0.7))
def cathedral_roof_scratch(): return mix(1.7, *[(0.36 * i, shape(band(noise(0.3), 1500, 6500) + 0.3 * sine(slide(2100, 2500, 0.3), 0.3) * noise(0.3), 0.04, 0.12), 0.8) for i in range(4)])
def loop_cathedral_roof_vane(): return seamless(mix(4, *[(0.6 * k, creak(880 + 90 * (k % 3), 0.62, 60, 48), 0.7) for k in range(6)]) + 0.1 * band(noise(4), 300, 900), 0.4)


def _gull(notes):
    out = []
    for at, low, high, s in notes:
        p = np.interp(times(s), [0, s * 0.25, s], [low, high, low * 0.86])
        out.append((at, shape(sine(p, s) + 0.55 * sine(p * 2, s) + 0.3 * sine(p * 3, s) + 0.2 * band(noise(s), 1500, 4000), 0.03, s * 0.4), 0.6))
    return room(mix(max(q[0] + q[3] for q in notes) + 0.2, *out), 0.9, 0.18)


def cathedral_roof_gull_0(): return _gull([(0, 900, 1350, 0.42), (0.5, 940, 1400, 0.3), (0.84, 930, 1380, 0.26), (1.13, 900, 1300, 0.24)])
def cathedral_roof_gull_1(): return _gull([(0, 700, 860, 0.16), (0.22, 690, 840, 0.16), (0.44, 700, 850, 0.2)])
def cathedral_roof_gull_feet(): return mix(0.7, *[(0.15 * i, tick(1200, 5000, 0.012), 0.8) for i in range(4)])


# The lodge and the den

def loop_cathedral_roof_stone(): return seamless(band(noise(4), 60, 320) * (0.7 + 0.3 * np.sin(2 * np.pi * 1.5 * times(4))) + 0.12 * mix(4, *[(0.67 * k, creak(600, 0.3, 40, 34), 1) for k in range(6)]), 0.5)
def loop_cathedral_roof_grind(): return seamless(band(noise(3), 2600, 9000) + 0.35 * band(noise(3), 900, 1600) + 0.08 * sine(3150, 3), 0.5)
def loop_cathedral_roof_scribe(): return seamless(band(noise(2.5), 1700, 5200) * (0.6 + 0.4 * band(noise(2.5), None, 25) * 6), 0.4)
def cathedral_roof_pin(): return mix(0.2, (0, tick(500, 3500, 0.02), 1), (0, ring(900, WOOD, 0.1), 0.5))
def cathedral_roof_brush(): return mix(0.9, *[(0.24 * i, shape(band(noise(0.28), 900, 5000), 0.08, 0.14), 0.7) for i in range(3)])
def cathedral_roof_match(): return mix(0.9, (0, shape(band(noise(0.16), 2500, 9000), 0.01, 0.05), 0.7), (0.14, shape(band(noise(0.7), 300, 3000), 0.05, 0.6), 0.6))
def cathedral_roof_puff(): return shape(band(noise(0.35), 250, 1800), 0.04, 0.25)
def cathedral_roof_pour(): return shape(band(noise(1.5), 500, 3500) * 0.4 + mix(1.5, *[(dice.uniform(0, 1.3), decay(sine(slide(420 + 300 * dice.uniform(0, 1), 1100, 0.07), 0.07), 0.05, 0.005), 0.4) for _ in range(28)]), 0.15, 0.3)
def cathedral_roof_sip(): return shape(band(noise(0.4), 900, 4200) * slide(0.3, 1, 0.4), 0.1, 0.08)
def cathedral_roof_piece(): return mix(0.2, (0, ring(720, WOOD, 0.12), 1), (0, ring(240, WOOD, 0.12), 0.5))


def loop_cathedral_roof_kettle():
    t = times(4)
    whistle = sine(1960 + 14 * np.sin(2 * np.pi * 6 * t), 4) + 0.5 * sine(2370 + 11 * np.sin(2 * np.pi * 5 * t), 4)
    return seamless(whistle * 0.5 + band(noise(4), 1500, 7000) * 0.35, 0.5)


def loop_cathedral_roof_hammock(): return seamless(mix(6, (0.2, creak(240, 1.0, 22, 14), 0.7), (1.75, creak(275, 0.9, 20, 14), 0.6), (3.2, creak(235, 1.0, 22, 14), 0.7), (4.7, creak(280, 0.8, 20, 14), 0.6)), 0.2)
def loop_cathedral_roof_static(): return seamless(band(noise(6), 400, 5200) * (0.8 + 0.2 * np.sin(2 * np.pi * times(6) / 3)) + mix(6, *[(dice.uniform(0, 5.9), tick(600, 8000, 0.006), dice.uniform(0.5, 1.5)) for _ in range(40)]), 0.8)


def loop_cathedral_roof_waltz():
    """A slow waltz of our own for a small dance band, through a small speaker."""
    beat = 0.52
    tune = [(67, 2), (71, 1), (74, 3), (72, 2), (69, 1), (66, 3), (64, 2), (67, 1), (71, 2), (69, 1), (62, 3), (62, 3), (67, 2), (71, 1), (76, 3), (74, 2), (72, 1), (69, 3), (66, 2), (69, 1), (72, 2), (66, 1), (67, 3), (67, 3)]
    chords = [(43, 59, 62), (43, 59, 62), (45, 60, 64), (38, 60, 66), (40, 59, 64), (45, 60, 64), (38, 60, 66), (38, 57, 60), (43, 59, 62), (48, 60, 64), (45, 60, 64), (38, 60, 66), (38, 57, 60), (38, 60, 66), (43, 59, 62), (43, 59, 62)]
    long = len(chords) * 3 * beat
    parts, at = [], 0.0
    for note, beats in tune:
        parts.append((at * beat, clarinet(note, beats * beat * 0.96, 0.5), 0.8))
        at += beats
    for i, (low, a, b) in enumerate(chords):
        parts += [(i * 3 * beat, bass(low, beat * 1.4, 0.5), 0.8)] + [((i * 3 + k) * beat, piano(n, beat * 0.7, 0.25), 0.7) for k in (1, 2) for n in (a, b)]
    return band(mix(long, *parts), 280, 3400) + 0.004 * noise(long)[: int(long * RATE)]


def loop_cathedral_roof_tolling():
    """Far off, eleven strokes of one bell, and then the length of one more."""
    stroke = ring(196, BELL, 2.6)
    x = mix(12 * 2.1, *[(k * 2.1, stroke, 0.8) for k in range(11)])
    return band(x + 0.02 * band(noise(12 * 2.1), 100, 900)[: len(x)], 240, 2600)


if __name__ == "__main__":
    makers = {name: f for name, f in globals().items() if name.startswith(("cathedral_roof_", "loop_cathedral_roof_"))}
    for name in sys.argv[1:] or makers:
        save(name, makers[name]())
