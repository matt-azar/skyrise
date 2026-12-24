#!/usr/bin/env python3
"""Makes the sounds of the Pequod's forge, workshop, galley and candle works. Name some to make only those."""
import sys

from synth import *

IRON = [(1, 1, 0.5), (1.51, 0.55, 0.4), (2.24, 0.6, 0.3), (2.93, 0.4, 0.25), (4.17, 0.35, 0.15), (5.42, 0.2, 0.1), (6.79, 0.15, 0.07)]
CRICKET = [(1, 1, 0.07), (2.1, 0.5, 0.04), (3.7, 0.25, 0.02)]


def tick(low=900, high=6000, fade=0.012):
    return decay(band(noise(0.09), low, high), fade, 0.0005)


def grains(seconds, count, low, high, fade=0.006, ease=1.0):
    return mix(seconds, *[(seconds * 0.92 * dice.uniform(0, 1) ** ease, tick(low, high, fade * dice.uniform(0.5, 1.6)), dice.uniform(0.2, 1)) for _ in range(count)])


def wet(seconds, low, high, rate):
    slips = np.cumsum(dice.uniform(-1, 1, int(seconds * RATE))) / 700
    pulse = np.maximum(np.sin(2 * np.pi * np.cumsum(rate * np.clip(1 + slips, 0.4, 1.8)) / RATE), 0) ** 6
    return band(noise(seconds) * pulse, low, high)


def blip(low, high, seconds=0.09, fade=0.06):
    return decay(sine(slide(low, high, seconds), seconds), fade, 0.008)


def creak(pitch, seconds, start=40, end=24):
    teeth = np.maximum(sine(slide(start, end, seconds), seconds), 0) ** 9
    return shape(band(teeth * noise(seconds), pitch * 0.7, pitch * 1.4) + 0.4 * band(teeth * noise(seconds), pitch * 2.2, pitch * 3), 0.05, seconds * 0.35)


# The forge

def loop_moby_craft_fire():
    t = times(9)
    roar = band(noise(9), 70, 420) * (0.8 + 0.2 * np.sin(2 * np.pi * t / 4.5)) + band(noise(9), 420, 1500) * 0.25
    return seamless(roar + mix(9, *[(dice.uniform(0, 8.8), tick(900, 7000, dice.uniform(0.004, 0.02)), dice.uniform(0.2, 1.3)) for _ in range(48)]), 1.0)


def moby_craft_bellows():
    air = band(noise(1.1), 160, 1500) * np.interp(times(1.1), [0, 0.12, 0.45, 0.7, 1.1], [0, 0.7, 1, 0.3, 0])
    return mix(1.2, (0, air, 1), (0, creak(420, 0.35), 0.35), (0.05, band(noise(0.8), 1500, 5000) * np.interp(times(0.8), [0, 0.3, 0.8], [0, 0.25, 0]), 1), (0.72, ring(140, WOOD, 0.2), 0.5))


def _strike(pitch):
    """Hot iron on the anvil: a soft body, and the anvil's ring over it."""
    body = decay(band(noise(0.2), 120, 1400), 0.05, 0.0008)
    ringing = ring(pitch, IRON, 1.5, 0.002)
    second = ring(pitch * 0.998, IRON, 0.8, 0.002)
    return room(mix(1.7, (0, body, 1.1), (0, decay(sine(slide(170, 95, 0.12), 0.12), 0.07), 0.9), (0, ringing, 0.42), (0.19, second, 0.09), (0.0, tick(2000, 9000, 0.008), 0.5)), 0.7, 0.18)


def moby_craft_strike_0(): return _strike(873)
def moby_craft_strike_1(): return _strike(902)
def moby_craft_strike_2(): return _strike(851)


def moby_craft_dull():
    return room(mix(0.5, (0, decay(band(noise(0.2), 100, 900), 0.05, 0.001), 1), (0, ring(610, IRON, 0.4), 0.18)), 0.4, 0.12)


def moby_craft_rod():
    return room(mix(1.0, (0, ring(1320, METAL, 0.5), 0.6), (0.09, ring(1410, METAL, 0.5), 0.45), (0.15, ring(1290, METAL, 0.6), 0.3)), 0.4, 0.12)


def moby_craft_wind():
    return shape(creak(520, 0.6, 30, 20) + 0.2 * band(noise(0.6), 1800, 4200), 0.04, 0.2)


def moby_craft_tongs():
    return room(mix(0.6, (0, ring(980, METAL, 0.4), 0.7), (0.05, tick(1500, 7000, 0.01), 0.8), (0.11, ring(1130, METAL, 0.35), 0.45)), 0.35, 0.12)


def moby_craft_quench():
    """A long hiss that boils down to a mutter."""
    t = times(3.2)
    hiss = band(noise(3.2), 1800, 11000) * np.interp(t, [0, 0.03, 0.5, 1.4, 3.2], [0, 1, 0.65, 0.2, 0])
    boil = band(noise(3.2), 150, 900) * np.interp(t, [0, 0.05, 0.8, 2.6, 3.2], [0, 1, 0.8, 0.15, 0]) * (0.6 + 0.4 * np.abs(band(noise(3.2), high=30) * 14))
    return room(mix(3.3, (0, hiss, 1), (0, boil, 1.2), (0, blip(320, 90, 0.2, 0.14), 1.2), *[(dice.uniform(0.3, 2.8), blip(dice.uniform(150, 300), dice.uniform(350, 600), 0.07), 0.4) for _ in range(26)]), 0.6, 0.15)


def moby_craft_nails():
    return room(mix(0.8, *[(dice.uniform(0, 0.55), ring(dice.uniform(2600, 5200), METAL, 0.12), dice.uniform(0.1, 0.5)) for _ in range(34)]), 0.3, 0.1)


def moby_craft_rope():
    return shape(creak(900, 0.9, 60, 40) * 0.6 + band(noise(0.9), 700, 2600) * 0.25 * (0.5 + 0.5 * sine(6, 0.9)), 0.05, 0.3)


def moby_craft_heft():
    return mix(0.5, (0, band(noise(0.35), 200, 900) * np.interp(times(0.35), [0, 0.15, 0.35], [0, 1, 0]), 0.8), (0.05, ring(190, WOOD, 0.2), 0.4))


def moby_craft_rack():
    return room(mix(0.7, (0, ring(230, WOOD, 0.25), 1), (0.09, ring(1050, METAL, 0.4), 0.4), (0.15, ring(180, WOOD, 0.25), 0.6)), 0.4, 0.12)


def moby_craft_knock():
    return room(mix(0.4, (0, ring(310, WOOD, 0.25), 1), (0, tick(900, 4000, 0.01), 0.4), (0.14, ring(300, WOOD, 0.2), 0.45)), 0.3, 0.1)


# The carpenter

def loop_moby_craft_lathe():
    """The cord creeping, the pole creaking, and a wooden rumble."""
    t = times(4)
    turn = 0.5 + 0.5 * np.sin(2 * np.pi * 1.0 * t)
    rumble = band(noise(4), 90, 380) * (0.5 + 0.5 * turn) + sine(74, 4) * 0.18
    flap = np.maximum(np.sin(2 * np.pi * 11 * t), 0) ** 6 * band(noise(4), 500, 2200) * 0.4
    return seamless(rumble + flap + mix(4, *[(i + 0.35, creak(310, 0.4, 26, 18), 0.4) for i in range(3)]), 0.5)


def loop_moby_craft_scrape():
    t = times(3)
    return seamless(band(noise(3), 2300, 7500) * (0.65 + 0.35 * np.sin(2 * np.pi * 23 * t)) + 0.4 * band(noise(3), 900, 1900) * (0.6 + 0.4 * np.sin(2 * np.pi * 41 * t)), 0.4)


def moby_craft_sand():
    stroke = lambda s: band(noise(s), 2500, 9000) * np.interp(times(s), [0, s * 0.4, s], [0, 1, 0])
    return mix(0.9, (0, stroke(0.26), 0.8), (0.29, stroke(0.24), 0.6), (0.56, stroke(0.28), 0.8))


def moby_craft_sneeze():
    """The old carpenter's bone dust: a breath, a wait, and it arrives."""
    breath = band(noise(0.5), 700, 2600) * np.interp(times(0.5), [0, 0.42, 0.5], [0, 0.5, 0])
    voice = lambda s: sum(sine(slide(240, 150, s) * k, s) / k for k in (1, 2, 3, 4, 5))
    burst = shape(band(noise(0.32), 900, 8500), 0.008, 0.26) + band(voice(0.32), 350, 2400) * 0.35 * np.interp(times(0.32), [0, 0.02, 0.1, 0.32], [0, 1, 0.4, 0])
    return room(mix(1.4, (0, breath, 0.6), (0.62, burst, 1)), 0.4, 0.12)


def moby_craft_brush():
    return shape(band(noise(0.5), 1800, 6500) * (0.4 + 0.6 * np.abs(sine(3.2, 0.5))), 0.05, 0.18) * 0.7


def moby_craft_screw():
    return room(mix(0.9, (0, creak(260, 0.75, 34, 14), 1), (0.72, ring(150, WOOD, 0.15), 0.6)), 0.3, 0.1)


def moby_craft_tooth():
    return mix(0.4, (0, creak(1500, 0.12, 90, 60), 0.6), (0.13, blip(420, 1100, 0.05, 0.04), 1), (0.13, tick(1800, 8000, 0.006), 0.7))


def moby_craft_latch():
    return mix(0.35, (0, tick(2200, 9000, 0.006), 1), (0.05, ring(2100, WOOD, 0.1), 0.5), (0.13, creak(1700, 0.16, 70, 50), 0.35))


def moby_craft_bird():
    """A small land bird, a long way from land."""
    out = []
    at = 0.0
    for start, end, length in ((3600, 4600, 0.07), (4300, 3400, 0.09), (3900, 4900, 0.06), (4900, 3300, 0.14), (3500, 3700, 0.05), (3500, 3700, 0.05), (3700, 5000, 0.12), (4700, 3800, 0.2)):
        x = sine(slide(start, end, length) + 160 * sine(38, length)[:int(length * RATE)], length)
        out.append((at, shape(x, 0.012, length * 0.45), dice.uniform(0.6, 1)))
        at += length + dice.uniform(0.04, 0.12)
    return room(mix(at + 0.2, *out), 1.0, 0.35, 7000)


def moby_craft_plane():
    s = 0.5
    return mix(0.9, (0, band(noise(s), 1600, 7000) * np.interp(times(s), [0, 0.05, 0.42, s], [0, 0.7, 1, 0]) * (0.7 + 0.3 * sine(57, s)), 1), (0, band(noise(s), 250, 700) * np.interp(times(s), [0, 0.1, s], [0, 1, 0]), 0.6), (0.66, ring(260, WOOD, 0.15), 0.3))


def moby_craft_cork():
    return mix(0.35, (0, creak(1300, 0.13, 80, 110), 0.4), (0.14, blip(480, 900, 0.05, 0.035), 1), (0.14, tick(900, 5000, 0.006), 0.5))


# Sperm and candles

def _squeeze(rate, low):
    press = shape(wet(0.75, 180, 1300, slide(rate, rate * 0.5, 0.75)), 0.12, 0.3)
    return mix(1.0, (0, press, 0.9), (0.1, shape(band(noise(0.6), 120, 500), 0.15, 0.3), 0.5), (0.52, blip(low, low * 1.6, 0.12, 0.09), 0.5))


def moby_craft_squeeze_0(): return _squeeze(34, 190)
def moby_craft_squeeze_1(): return _squeeze(27, 160)
def moby_craft_squeeze_2(): return _squeeze(40, 220)


def loop_moby_craft_kindness():
    """Long soft voices, a hymn that has forgotten which one it is."""
    beats, tempo = 32, 48
    chords = [(53, 60, 65, 69), (50, 57, 65, 69), (58, 62, 65, 70), (48, 60, 64, 67), (53, 60, 69, 72), (57, 60, 64, 69), (58, 62, 65, 74), (48, 58, 64, 67)]

    def voice(note, seconds, loud):
        f, t = hertz(note), times(seconds + 1.8)
        drift = 0.05 * np.sin(2 * np.pi * 4.4 * t + note) * np.minimum(t / 1.5, 1)
        x = sum(np.sin(2 * np.pi * f * d * k * t + drift * k + note * k) * w for d in (0.998, 1.0025) for k, w in ((1, 1), (2, 0.34), (3, 0.13), (4, 0.05)))
        return shape(x * loud, 1.3, 1.7)
    notes = [(i * 4, n, 4, 0.5 if j else 0.7) for i, c in enumerate(chords) for j, n in enumerate(c)]
    notes += [(i * 4 + 2, m, 2.5, 0.3) for i, m in enumerate((77, 76, 74, 72, 77, 76, 81, 79))]
    x = play(voice, notes, tempo, beats)
    return echo_loop(x, 2.4, 0.5, 3000)


def moby_craft_dip():
    return room(mix(0.6, (0, blip(280, 110, 0.18, 0.12), 0.8), (0.02, shape(band(noise(0.4), 400, 2600), 0.02, 0.3), 0.35), (0.16, blip(300, 620, 0.07, 0.05), 0.4)), 0.3, 0.1)


def moby_craft_drip():
    return room(mix(0.9, *[(at, blip(p, p * 1.9, 0.05, 0.04), l) for at, p, l in ((0, 620, 1), (0.21, 710, 0.6), (0.38, 590, 0.5), (0.63, 760, 0.35))]), 0.3, 0.14)


def moby_craft_pour():
    t = times(1.4)
    run = band(noise(1.4), 500, 3600) * np.interp(t, [0, 0.12, 1.1, 1.4], [0, 0.6, 0.5, 0])
    return mix(1.5, (0, run, 0.5), *[(dice.uniform(0.05, 1.25), blip(q := dice.uniform(300, 700) * (1 + 0.4 * i / 40), q * 1.7, 0.06, 0.04), dice.uniform(0.15, 0.5)) for i in range(40)])


def loop_moby_craft_simmer():
    out = [(dice.uniform(0, 5.8), blip(q := dice.uniform(110, 300), q * 1.6, 0.1, 0.07), dice.uniform(0.15, 0.8)) for _ in range(44)]
    return seamless(mix(6, (0, band(noise(6), 100, 600), 0.14), *out), 0.8)


def moby_craft_tin():
    return room(mix(0.6, (0, creak(1900, 0.16, 100, 70), 0.6), (0.14, ring(760, METAL, 0.3), 0.6), (0.2, tick(1500, 7000, 0.01), 0.5)), 0.25, 0.1)


def moby_craft_snip():
    return mix(0.25, (0, band(noise(0.06), 3000, 9000) * np.linspace(0.2, 1, int(0.06 * RATE)), 0.5), (0.06, tick(2500, 10000, 0.005), 1), (0.065, ring(3400, METAL, 0.12), 0.25))


def moby_craft_match():
    s = 0.9
    return mix(s, (0, band(noise(0.12), 2500, 9000) * np.linspace(0.3, 1, int(0.12 * RATE)), 0.6), (0.12, shape(band(noise(0.7), 700, 6000), 0.03, 0.6), 0.7), *[(0.12 + dice.uniform(0, 0.3), tick(1500, 8000, 0.006), 0.6) for _ in range(9)])


def moby_craft_blow():
    return shape(band(noise(0.4), 350, 2300), 0.06, 0.28) * 0.7


def moby_craft_set():
    return mix(0.25, (0, ring(420, WOOD, 0.15), 1), (0, tick(700, 3500, 0.012), 0.5))


# The cooper

def moby_craft_stave():
    return room(mix(0.4, (0, ring(520, WOOD, 0.2), 1), (0.05, ring(610, WOOD, 0.2), 0.45), (0, tick(700, 4000, 0.01), 0.4)), 0.3, 0.12)


def moby_craft_bend():
    return room(mix(1.2, (0, creak(230, 1.0, 22, 34), 1), (0.3, creak(480, 0.5, 40, 55), 0.4), (0.83, tick(500, 3000, 0.02), 0.5)), 0.4, 0.15)


def moby_craft_rap():
    return room(mix(0.5, (0, ring(240, WOOD, 0.3), 1), (0, ring(1480, METAL, 0.35), 0.35), (0, tick(900, 6000, 0.008), 0.5)), 0.4, 0.15)


def moby_craft_thump():
    hollow = decay(sine(slide(128, 112, 0.7), 0.7), 0.4, 0.003) + decay(sine(233, 0.7), 0.16, 0.002) * 0.5 + decay(sine(371, 0.7), 0.09, 0.002) * 0.3
    return room(mix(0.9, (0, hollow, 1), (0, decay(band(noise(0.1), 200, 1500), 0.03, 0.001), 0.6)), 0.6, 0.2)


def moby_craft_roll():
    t = times(1.1)
    return room(shape(band(noise(1.1), 60, 420) * (0.55 + 0.45 * np.sin(2 * np.pi * 5.5 * t)) + 0.3 * grains(1.1, 26, 300, 1500, 0.015), 0.1, 0.35), 0.4, 0.15)


# The galley

def moby_craft_door():
    return room(mix(0.8, (0, creak(620, 0.32, 36, 50), 0.5), (0.3, ring(330, METAL, 0.45), 0.8), (0.3, tick(400, 3000, 0.02), 0.7)), 0.35, 0.12)


def moby_craft_coal():
    return room(mix(0.9, *[(dice.uniform(0, 0.5) ** 1.2, ring(dice.uniform(500, 1100), WOOD, 0.12), dice.uniform(0.2, 0.9)) for _ in range(15)], (0.45, shape(band(noise(0.4), 1200, 6000), 0.05, 0.3), 0.3)), 0.3, 0.1)


def loop_moby_craft_kettle():
    t = times(5)
    sing = np.sin(2 * np.pi * 1230 * t + 1.2 * np.sin(2 * np.pi * 3.2 * t)) * 0.10 + np.sin(2 * np.pi * 1846 * t + np.sin(2 * np.pi * 2.6 * t)) * 0.05
    return seamless(band(noise(5), 250, 1400) * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t)) * 0.5 + band(noise(5), 2500, 7000) * 0.12 + sing, 0.8)


def moby_craft_lid():
    return room(mix(0.9, (0, ring(690, IRON, 0.8), 0.7), (0.07, ring(705, IRON, 0.6), 0.3), (0, tick(800, 5000, 0.01), 0.4)), 0.3, 0.1)


def moby_craft_sip():
    air = band(noise(0.45), 900, 4200) * (0.4 + 0.6 * np.maximum(sine(slide(34, 52, 0.45), 0.45), 0))
    return mix(0.8, (0, shape(air, 0.06, 0.12), 0.7), (0.52, blip(240, 120, 0.12, 0.08), 0.6))


def moby_craft_crunch():
    bite = lambda: grains(0.18, 30, 600, 4200, 0.011) + 0.6 * decay(band(noise(0.18), 200, 1100), 0.05)
    return mix(1.0, (0, bite(), 1), (0.3, bite(), 0.6), (0.55, bite(), 0.45), (0.78, bite(), 0.3))


def moby_craft_sniff():
    s = 0.55
    return band(noise(s), 1200, 6500) * np.interp(times(s), [0, 0.3, 0.45, s], [0, 1, 0.7, 0])


def moby_craft_glass():
    return room(mix(0.5, (0, ring(2350, GLASS, 0.4), 0.7), (0, tick(1500, 7000, 0.006), 0.4)), 0.25, 0.1)


# The port

def loop_moby_craft_lap():
    t = times(11)
    swell = lambda rate, off: np.maximum(np.sin(2 * np.pi * rate * t + off), 0) ** 2
    water = band(noise(11), 200, 900) * swell(2 / 11, 0) + band(noise(11), 600, 2600) * 0.35 * swell(3 / 11, 1.7) + band(noise(11), 60, 260) * 0.5
    return seamless(water + mix(11, *[(dice.uniform(0, 10.7), blip(q := dice.uniform(180, 420), q * 1.8, 0.09, 0.07), dice.uniform(0.05, 0.25)) for _ in range(34)]), 1.2)


def _slap(pitch):
    hit = decay(band(noise(0.35), 180, 2400), 0.09, 0.001)
    spray = shape(band(noise(0.8), 1500, 7500), 0.03, 0.65)
    return room(mix(1.1, (0, hit, 1), (0, blip(pitch, pitch * 0.5, 0.16, 0.12), 0.8), (0.05, spray, 0.3), (0.4, blip(300, 640, 0.07, 0.05), 0.2)), 0.5, 0.2)


def moby_craft_slap_0(): return _slap(210)
def moby_craft_slap_1(): return _slap(160)


names = sys.argv[1:] or [k for k in dict(globals()) if k.startswith(("moby_craft_", "loop_moby_craft_"))]
for name in names:
    save(name, globals()[name](), 0.6 if name.startswith("loop_") else 0.75, 1)
    print(name)
