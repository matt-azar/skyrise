#!/usr/bin/env python3
"""Makes the sounds of the hotel's guest rooms: water, cloth, drawers, a safe and
what is on the radio. Run it once; name sounds to make only those again.
"""
import sys

from synth import *


def loop_hotel_bath():
    """A tap falling into deep water."""
    x = band(noise(5), 180, 900) * (0.7 + 2.2 * np.abs(band(noise(5), high=7))) + band(noise(5), 1200, 5000) * 0.35
    glugs = mix(5, *[(dice.uniform(0, 4.8), decay(sine(slide(p, p * 1.7, 0.09), 0.09), 0.07), 0.12) for p in dice.uniform(260, 620, 70)])
    return seamless(x * 0.6 + glugs, 0.6)


def loop_hotel_shower():
    return seamless(band(noise(4.5), 900, 8500) * (0.85 + 0.8 * band(noise(4.5), high=5)) + band(noise(4.5), 250, 900) * 0.4, 0.6)


def hotel_drain():
    gurgle = mix(3.2, *[(1.0 + i * 0.075 + dice.uniform(0, 0.03), decay(sine(slide(p, p * 0.6, 0.1), 0.1), 0.08), 0.5) for i, p in enumerate(dice.uniform(150, 380, 26))])
    return shape(gurgle + band(noise(3.2), 150, 1100) * np.linspace(0.5, 0.05, int(3.2 * RATE)), 0.02, 0.4)


def hotel_flush():
    t = times(5.5)
    rush = band(noise(5.5), 200, 3800) * np.minimum(t / 0.25, 1) * np.exp(-np.maximum(t - 1.8, 0) * 1.5)
    refill = band(noise(5.5), 2200, 6500) * np.clip((t - 1.5) / 0.8, 0, 1) * np.clip((5.4 - t) / 1.5, 0, 1) * 0.16
    clank = mix(5.5, (0, ring(420, METAL, 0.3), 0.25), (0.12, ring(260, METAL, 0.3), 0.18))
    return room(rush + refill + clank, 0.6, 0.2, tail=False)


def hotel_tap_squeak():
    f = 900 + 260 * np.sin(np.linspace(0, 5, int(0.28 * RATE)))
    return shape(np.sign(sine(f, 0.28)) * 0.2 + band(noise(0.28), 500, 3000) * 0.4, 0.03, 0.1)


def hotel_splash():
    x = decay(band(noise(1.4), 250, 3500), 0.7, 0.03)
    return mix(1.8, (0, x, 1), *[(dice.uniform(0.3, 1.5), decay(sine(slide(p, p * 1.8, 0.07), 0.07), 0.05), 0.25) for p in dice.uniform(400, 1100, 14)])


def hotel_wipe():
    t = times(0.9)
    return shape(band(noise(0.9), 600, 3000) * (0.4 + 0.6 * np.abs(np.sin(t * 7))) + sine(slide(700, 1150, 0.9), 0.9) * 0.08, 0.05, 0.2)


def hotel_sheets():
    t = times(0.95)
    return shape(band(noise(0.95), 350, 4200) * (0.25 + np.abs(np.sin(t * 6.6)) ** 2) * (0.6 + 2 * np.abs(band(noise(0.95), high=30))), 0.05, 0.3)


def hotel_curtain():
    rings = [(i * 0.034 + dice.uniform(0, 0.012), ring(dice.uniform(1700, 2600), METAL, 0.09), 0.13) for i in range(24)]
    return mix(1.1, (0, shape(band(noise(0.95), 300, 2600), 0.1, 0.3), 0.6), *rings)


def hotel_drawer():
    slide_ = shape(band(noise(0.42), 180, 1300) * (0.6 + 0.5 * band(noise(0.42), high=40) * 5), 0.04, 0.08)
    return mix(0.7, (0, slide_, 0.8), (0.38, ring(170, WOOD, 0.2), 0.9), (0.4, ring(1900, METAL, 0.12), 0.08))


def hotel_bell_far():
    x = mix(2.2, *[(0.35 + i * 0.13, ring(1480 + 30 * (i % 2), BELL, 0.7), 0.9 - i * 0.08) for i in range(8)])
    return mix(3, (0, ring(300, METAL, 0.2), 0.12), (0, band(room(x, 1.4, 0.8), 200, 1900), 0.6))


def hotel_safe_tick():
    return mix(0.08, (0, ring(1300, METAL, 0.05), 0.5), (0, decay(band(noise(0.04), 900, 5000), 0.012), 0.8))


def hotel_safe_door():
    return mix(0.9, (0, ring(520, METAL, 0.25), 0.6), (0.09, shape(band(noise(0.35), 150, 700), 0.05, 0.1), 0.5), (0.45, ring(180, METAL, 0.4), 0.7))


def hotel_pen():
    return mix(1.5, *[(i * 0.115 + dice.uniform(0, 0.03), shape(band(noise(0.08), 1800, 6500), 0.015, 0.03), dice.uniform(0.3, 0.8)) for i in range(12)])


def loop_hotel_hearth():
    t = times(4)
    hum = np.sin(2 * np.pi * 60 * t) * 0.5 + np.sin(2 * np.pi * 120 * t) * 0.5 + np.sin(2 * np.pi * 240 * t) * 0.12
    return hum + mix(4, *[(dice.uniform(0.1, 3.8), ring(dice.uniform(1500, 3200), METAL, 0.06), 0.25) for _ in range(9)])


def on_air(x, hiss=0.05):
    """An old set: narrow, a little rough, with the station's hiss."""
    x = np.tanh(band(x / (np.max(np.abs(x)) + 1e-9) * 1.6, 260, 3400))
    crackle = band((dice.random(len(x)) > 0.99985) * 1.0, 700, 5000) * 2
    n = int(0.5 * RATE)
    air = seamless(band(dice.uniform(-1, 1, len(x) + n), 500, 4500), 0.5)[:len(x)]
    return x + air * hiss + crackle * 0.5


def loop_hotel_radio_music():
    """A slow foxtrot, thirty-two bars, for an empty floor."""
    # Eb Cm Fm Bb, twice round, a bridge, and home.
    a = [(51, [67, 70, 74]), (48, [67, 70, 75]), (53, [68, 72, 75]), (46, [68, 74, 77]), (55, [65, 70, 74]), (48, [64, 70, 75]), (53, [68, 72, 75]), (46, [68, 72, 74])]
    bridge = [(56, [67, 72, 75]), (56, [68, 71, 74]), (51, [67, 70, 74]), (48, [64, 70, 75]), (53, [69, 72, 75]), (53, [69, 72, 75]), (46, [68, 74, 77]), (46, [68, 72, 74])]
    bars = a + a + bridge + a
    tune = [(0, 79, 1.5), (1.5, 77, .5), (2, 75, 2), (4, 72, 1), (5, 75, 1), (6, 79, 2), (8, 80, 1.5), (9.5, 79, .5), (10, 77, 1), (11, 75, 1), (12, 74, 3.5),
            (16, 77, 1.5), (17.5, 74, .5), (18, 70, 2), (20, 72, 1), (21, 76, 1), (22, 79, 2), (24, 80, 1), (25, 77, 1), (26, 75, 1), (27, 72, 1), (28, 75, 3.5)]
    middle = [(0, 84, 2), (2, 82, 1), (3, 80, 1), (4, 83, 3), (8, 82, 1.5), (9.5, 79, .5), (10, 75, 2), (12, 76, 1), (13, 79, 1), (14, 82, 2), (16, 81, 2), (18, 77, 2), (20, 75, 3), (24, 77, 2), (26, 80, 2), (28, 74, 3)]
    low, keys, lead, sweet = [], [], [], []
    for i, (root, notes) in enumerate(bars):
        low += [(i * 4, root - 12, 1.2, 0.9), (i * 4 + 2, root - 5, 1.2, 0.8)]
        keys += [(i * 4 + b, n, 0.35, 0.35) for b in (1, 3) for n in notes]
        sweet += [(i * 4, n, 3.8, 0.3) for n in notes]
    lead += [(s, n, l, 0.8) for s, n, l in tune] + [(s + 96, n, l, 0.8) for s, n, l in tune]
    answer = [(s + 32, n, l, 0.8) for s, n, l in tune]
    lead_bridge = [(s + 64, n, l, 0.8) for s, n, l in middle]
    tempo, beats = 104, 128
    x = play(bass, low, tempo, beats) * 0.7 + play(piano, keys, tempo, beats) * 0.6 + play(strings, sweet, tempo, beats) * 0.35
    x += play(clarinet, lead, tempo, beats, 0.12) * 0.8 + play(muted_trumpet, answer, tempo, beats, 0.12) * 1.4 + play(clarinet, lead_bridge, tempo, beats, 0.12) * 0.7
    for i in range(beats):
        start = int(i * 60 / tempo * RATE)
        hit = brush(0.07, 0.2 if i % 2 else 0.12)
        x[start:start + len(hit)] += hit[: len(x) - start]
    span = len(x) / RATE
    t = np.arange(len(x)) / RATE
    x = np.interp((t + 0.0016 * np.sin(2 * np.pi * 41 * t / span)) % span, t, x) # A worn record.
    return on_air(echo_loop(x, 1.4, 0.3, 3000))


def loop_hotel_radio_serial():
    """Rain on a window, a clock, and an organ that knows something."""
    beats, tempo = 48, 60
    chords = [(0, [45, 60, 64, 69]), (12, [44, 59, 65, 68]), (24, [43, 58, 63, 67]), (36, [44, 59, 62, 68])]
    x = play(organ, [(s, n, 7.5, 0.35) for s, notes in chords for n in notes], tempo, beats) * 0.35
    rain = seamless(band(noise(49), 900, 5200) * 0.1, 1.0)
    ticks = mix(48, *[(i, ring(1500 if i % 2 else 1250, WOOD, 0.08), 0.25) for i in range(48)])
    return on_air(x + rain[: len(x)] + ticks, 0.03)


def loop_hotel_radio_weather():
    """The rest between forecasts: a carrier, wind, and three soft pips."""
    t = times(24)
    wind = seamless(band(noise(25), 200, 900), 1.0) * (0.5 + 0.4 * np.sin(2 * np.pi * t / 12))
    pips = mix(24, *[(s + i, shape(sine(1000, 0.12), 0.01, 0.02), 0.35) for s in (6, 18) for i in range(3)])
    return on_air(wind * 0.5 + np.sin(2 * np.pi * 150 * t) * 0.06 + pips, 0.12)


def loop_hotel_radio_numbers():
    """Eight notes from a music box, then only the carrier."""
    notes = [(i * 0.5, n, 0.5, 0.7) for i, n in enumerate((84, 79, 76, 79, 83, 79, 74, 71))]
    x = play(vibes, notes, 60, 16)
    t = times(16)
    wander = np.sin(2 * np.pi * 412.5 * t + 3 * np.sin(2 * np.pi * t / 8)) * 0.05
    return on_air(x * 0.6 + wander, 0.2)


QUIET = {"loop_hotel_hearth": 0.4, "loop_hotel_radio_weather": 0.4, "loop_hotel_radio_numbers": 0.5}


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "hotel_" in name and (not wanted or name in wanted):
            save(name, made(), QUIET.get(name, 0.7), 1 if name.startswith("loop_hotel_radio") else 2)
            print("made", name)


if __name__ == "__main__":
    main()
