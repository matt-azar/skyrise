#!/usr/bin/env python3
"""Makes Concourse D's sounds: its two room tones, the music, the board, belts, bells.

  tools/audio/airport.py                  Make whatever is missing
  tools/audio/airport.py airport_chime    Make these again
"""
import sys

from synth import *


def _tick(low=1200, high=6000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade, 0.0005)


def _thud(low=90, seconds=0.16, bright=700):
    return mix(seconds + 0.05, (0, decay(band(noise(seconds), 60, bright), seconds * 0.6), 1), (0, decay(sine(slide(low * 1.6, low, seconds), seconds), seconds), 0.9))


def _slow(seconds, high=0.3):
    """A slow, wandering loudness around 1, which repeats."""
    t = times(seconds)
    x = sum(np.sin(2 * np.pi * k * t / seconds + dice.uniform(0, 6)) / k for k in range(1, 5))
    return 1 + high * x / np.max(np.abs(x))


def _hum(pitches, seconds):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * round(f * seconds) / seconds * t + dice.uniform(0, 6)) * a for f, a in pitches)


# Rooms

def loop_airport_concourse():
    """A very long room at night: air, tubes, and a far-off escalator motor."""
    n = 24.0
    air = seamless(band(noise(n + 2), 70, 420), 2.0) * _slow(n, 0.25)
    hiss = seamless(band(noise(n + 2), 2500, 7000), 2.0) * 0.05
    tubes = _hum([(120, 0.05), (240, 0.028), (360, 0.012), (480, 0.008)], n) * _slow(n, 0.4)
    far = band(_hum([(43, 0.16), (86, 0.10), (129, 0.05)], n) * _slow(n, 0.7), high=260)
    return air * 0.9 + hiss + tubes + far


def loop_airport_claim():
    """Lower and closer: a duct, a ballast that is going, water in a pipe now and then."""
    n = 22.0
    air = seamless(band(noise(n + 2), 45, 240), 2.0) * _slow(n, 0.2)
    ballast = _hum([(120, 0.10), (180, 0.03), (240, 0.055), (600, 0.012), (1080, 0.006)], n) * _slow(n, 0.35)
    drops = mix(n, *[(t, decay(sine(slide(f, f * 1.25, 0.09), 0.09), 0.05), 0.05) for t, f in ((4.1, 640), (4.32, 760), (13.7, 580), (17.2, 700))])
    return air * 1.0 + ballast + room(drops, 1.6, 0.8, 1500, tail=False)


def loop_airport_music():
    """The music between announcements, from speakers a long way off. Our own tune."""
    chords = [(48, (60, 64, 67, 71)), (45, (60, 64, 67, 69)), (50, (60, 65, 69, 72)), (43, (59, 65, 67, 69)),
              (52, (59, 62, 67, 71)), (45, (60, 64, 67, 71)), (50, (60, 65, 69, 74)), (43, (59, 62, 65, 69))]
    keys, low, tune = [], [], []
    for bar, (root, notes) in enumerate(chords):
        at = bar * 4
        low += [(at, root - 12, 2.6, 0.5), (at + 2.5, root - 5, 1.2, 0.35)]
        for i, note in enumerate(notes):
            keys += [(at + 0.02 * i, note, 1.7, 0.32), (at + 2.5 + 0.02 * i, note, 1.2, 0.22)]
    for at, note, long in ((0, 76, 1.5), (1.5, 74, .5), (2, 71, 2), (4.5, 72, 1), (5.5, 69, 2), (8, 77, 1.5), (9.5, 76, .5), (10, 72, 2.4), (13, 71, 1), (14, 69, 1.6),
                           (16, 74, 1.5), (17.5, 71, .5), (18, 67, 2), (20.5, 71, 1), (21.5, 72, 2.2), (24.5, 74, 1), (25.5, 77, 1), (26.5, 76, 1.4), (28.5, 74, 1), (29.5, 71, 2)):
        tune.append((at, note, long, 0.5))
    x = play(electric_piano, keys, 66, 32) * 0.8 + play(bass, low, 66, 32) * 0.6 + play(vibes, tune, 66, 32) * 0.35 + play(strings, [(b * 4, c[1][1] + 12, 4, 0.12) for b, c in enumerate(chords)], 66, 32)
    drift = np.interp(np.arange(len(x)), np.arange(len(x)) + 60 * np.sin(2 * np.pi * 9 * np.arange(len(x)) / len(x)), x) # A worn tape.
    return band(echo_loop(band(drift, 260, 2600), 2.6, 0.9, 2200), high=3000)


def loop_airport_bridge():
    n = 9.0
    roar = seamless(band(noise(n + 1), 60, 500), 1.0) + seamless(band(noise(n + 1), 700, 2200), 1.0) * 0.16
    return roar * _slow(n, 0.25) + _hum([(98, 0.10), (196, 0.05), (411, 0.03), (1230, 0.012)], n)


def loop_airport_wind():
    n = 12.0
    gust = _slow(n, 0.75)
    return seamless(band(noise(n + 1), 120, 900), 1.0) * gust + seamless(band(noise(n + 1), 480, 620, 3), 1.0) * gust ** 3 * 0.8


# The board

def _flap(loud=1.0):
    return mix(0.09, (0, decay(band(noise(0.05), 1100, 5200), 0.012, 0.0004), loud), (0.001, ring(dice.uniform(620, 900), WOOD, 0.08), 0.35 * loud))


def airport_flap():
    return _flap()


def loop_airport_flaps():
    """Hundreds of letters turning at once."""
    n = 4.0
    flaps = [_flap(dice.uniform(0.35, 1.0)) for _ in range(24)]
    clatter = np.zeros(int(n * RATE) + RATE)
    for _ in range(1500):
        i = dice.integers(0, int(n * RATE))
        x = flaps[dice.integers(0, 24)]
        clatter[i:i + len(x)] += x * dice.uniform(0.3, 1)
    clatter[:RATE] += clatter[int(n * RATE):]
    clatter = clatter[:int(n * RATE)]
    return echo_loop(clatter + _hum([(100, 0.4), (200, 0.2)], n), 0.7, 0.35, 5000)


# Belts

def loop_airport_walkway():
    n = 5.0
    beat = np.zeros(int(n * RATE))
    for i in range(10): # Pallets passing over a roller, twice a second.
        x = _thud(68, 0.1, 420) * (1.0 if i % 2 else 0.8)
        a = int(i * 0.5 * RATE)
        beat[a:a + len(x)] += x[:len(beat) - a]
    return seamless(band(noise(n + 1), 90, 700), 1.0) * 0.55 + _hum([(58, 0.25), (116, 0.16), (174, 0.05), (928, 0.012)], n) + beat * 0.28


def _motor_slide(start, end, seconds):
    f = slide(start, end, seconds, 0.7)
    return sum(sine(f * k, seconds) / k for k in (1, 2, 3, 5)) * 0.4 + band(noise(seconds), 100, 900) * np.linspace(0.1, 0.4, int(seconds * RATE))[:: 1 if end > start else -1]


def airport_walkway_stop():
    return shape(mix(1.9, (0, _thud(80, 0.2, 900), 1), (0.02, shape(_motor_slide(116, 28, 1.6), 0.01, 0.5), 0.6)), 0.002, 0.2)


def airport_walkway_start():
    return shape(mix(1.9, (0, _tick(500, 3000, 0.02), 1), (0.12, shape(_motor_slide(28, 116, 1.6), 0.2, 0.4), 0.6)), 0.002, 0.2)


def loop_airport_carousel():
    n = 6.0
    squeak = mix(n, *[(t, shape(sine(slide(f, f * 0.93, 0.22), 0.22), 0.06, 0.1), 0.05) for t, f in ((0.9, 1480), (3.1, 1510), (3.4, 1390), (5.2, 1470))])
    plates = mix(n, *[(i * 0.9 + 0.1, _tick(300, 1500, 0.03), 0.22) for i in range(6)], *[(i * 0.9 + 0.55, _tick(260, 1200, 0.03), 0.14) for i in range(6)])
    return seamless(band(noise(n + 1), 70, 600), 1.0) * 0.6 + _hum([(50, 0.22), (100, 0.2), (150, 0.07), (300, 0.03)], n) + squeak + plates


def airport_carousel_start():
    return shape(mix(1.6, (0, _thud(60, 0.25, 700), 1), (0.05, shape(_motor_slide(24, 100, 1.4), 0.15, 0.3), 0.7), (0.32, ring(210, METAL, 0.4), 0.2)), 0.002, 0.15)


def airport_carousel_stop():
    return shape(mix(1.8, (0, shape(_motor_slide(100, 22, 1.2), 0.02, 0.3), 0.6), (1.1, _thud(56, 0.3, 500), 1), (1.12, ring(170, METAL, 0.5), 0.25)), 0.002, 0.15)


def airport_buzzer():
    """Three long rasps that mean stand clear."""
    t = times(0.62)
    rasp = np.tanh(3 * (np.sin(2 * np.pi * 196 * t) + 0.6 * np.sin(2 * np.pi * 392 * t + 1) + 0.4 * np.sin(2 * np.pi * 98 * t)))
    rasp = band(rasp, 180, 3600)
    return room(mix(2.6, *[(i * 0.82, shape(rasp, 0.012, 0.03), 1) for i in range(3)]), 1.8, 0.4, 3000)


# Voices of the building

def airport_chime():
    """Three soft notes, falling, the last of them a shade flat."""
    tones = [(0, 76, 1.2, 1), (0.42, 72, 1.2, 0.95), (0.84, 66.86, 1.9, 0.95)]
    return room(mix(3.0, *[(t, vibes(n, d, 0.8), l) for t, n, d, l in tones]), 1.8, 0.45, 3400)


def airport_ring():
    t = times(1.7)
    bell = (np.sin(2 * np.pi * 1180 * t) + 0.7 * np.sin(2 * np.pi * 1420 * t) + 0.2 * np.sin(2 * np.pi * 2840 * t)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 19 * t)))
    return room(mix(2.0, (0, shape(bell, 0.005, 0.25), 1)), 1.4, 0.3, 4500)


def airport_dial():
    pairs = [(697, 1209), (770, 1336), (852, 1477), (941, 1336), (770, 1209), (697, 1477), (852, 1209)]
    return mix(1.35, *[(i * 0.17, shape(sine(a, 0.1) + sine(b, 0.1), 0.004, 0.01), 0.5) for i, (a, b) in enumerate(pairs)])


def airport_handset():
    return mix(0.35, (0, _tick(500, 3200, 0.02), 1), (0.05, ring(420, WOOD, 0.2), 0.6), (0.11, _tick(900, 4200, 0.012), 0.5))


def airport_ding():
    return room(mix(1.6, (0, ring(1046, BELL, 1.4), 1)), 0.8, 0.25)


def airport_bell():
    return room(mix(1.6, (0, ring(2210, BELL, 1.5), 1), (0, _tick(2000, 8000), 0.4)), 0.7, 0.2)


# Machines

def airport_button():
    return mix(0.2, (0, _tick(600, 3600, 0.018), 1), (0.05, _tick(900, 5000, 0.01), 0.6))


def airport_key():
    return mix(0.15, (0, _tick(700, 4200, 0.012), 1), (0.004, ring(330, WOOD, 0.1), 0.5), (0.06, _tick(1400, 6000, 0.007), 0.35))


def airport_scan():
    return mix(0.35, (0, shape(sine(1568, 0.11), 0.004, 0.03), 0.8), (0.13, shape(sine(2093, 0.16), 0.004, 0.06), 0.8))


def airport_metal():
    beep = shape(np.tanh(2 * sine(932, 0.2)), 0.004, 0.02)
    return room(mix(1.1, *[(i * 0.34, beep, 0.8) for i in range(3)]), 0.9, 0.25, 3800)


def airport_locked():
    return mix(0.6, (0, _tick(500, 2600, 0.02), 1), (0.02, ring(260, METAL, 0.2), 0.5), (0.16, shape(np.tanh(2 * sine(220, 0.24)), 0.005, 0.03), 0.35))


def airport_printer():
    lines = [(i * 0.062, _tick(900, 4800, 0.02), 0.5 + 0.5 * dice.random()) for i in range(20)]
    return mix(1.75, *lines, (0, shape(band(noise(1.25), 300, 2200) * (0.6 + 0.4 * sine(16, 1.25)), 0.03, 0.1), 0.3), (1.38, _tick(600, 5000, 0.04), 1.0))


def airport_paper():
    x = band(noise(0.32), 1800, 9000)
    return shape(x * (0.35 + 0.65 * np.abs(band(noise(0.32), high=30) * 9).clip(0, 1)), 0.03, 0.14)


def airport_pen():
    return mix(1.5, *[(t, shape(band(noise(d), 2400, 8000), 0.02, 0.04), 0.5 + 0.4 * dice.random()) for t, d in ((0, .16), (.2, .1), (.33, .22), (.62, .12), (.78, .18), (1.05, .3))])


def airport_vend():
    n = 1.6
    return shape(_hum([(100, 0.3), (200, 0.2), (400, 0.08)], n) + band(noise(n), 200, 1600) * 0.3 * (0.7 + 0.3 * sine(12, n)), 0.05, 0.1)


def airport_thud():
    return mix(0.45, (0, _thud(95, 0.14, 1500), 1), (0.05, ring(190, METAL, 0.3), 0.25), (0.13, _thud(120, 0.08, 900), 0.4))


def airport_tick():
    return mix(0.08, (0, _tick(1500, 6000, 0.006), 1), (0.001, ring(900, WOOD, 0.05), 0.3))


def airport_wind():
    return mix(0.9, *[(i * 0.045, _tick(1600, 7000, 0.006), 0.4 + 0.4 * (i % 2)) for i in range(16)])


def loop_airport_clocks():
    """Six cheap alarm clocks that nearly agree."""
    n = 3.0
    placed = []
    for clock in range(6):
        off, pitch = clock * 0.013, 1000 + clock * 130
        for beat in range(12):
            placed.append((beat * 0.25 + off, mix(0.05, (0, _tick(pitch, pitch * 4, 0.005), 1), (0, ring(pitch * 0.8, WOOD, 0.04), 0.4)), 0.7 if beat % 2 else 1.0))
    return mix(n, *placed)


def loop_airport_fan():
    n = 5.0
    chop = 0.75 + 0.25 * np.sin(2 * np.pi * 17 * times(n))
    return seamless(band(noise(n + 1), 110, 1500), 1.0) * chop + _hum([(85, 0.2), (170, 0.12), (120, 0.08)], n)


def loop_airport_water():
    return seamless(band(noise(3.0), 700, 5200) * (0.5 + 0.9 * np.abs(band(noise(3.0), high=14) * 6).clip(0, 1)), 0.5)


# Luggage and its contents

def airport_latch():
    return mix(0.4, (0, _tick(700, 4500, 0.018), 1), (0.004, ring(840, METAL, 0.15), 0.4), (0.13, _tick(600, 4200, 0.018), 0.9), (0.134, ring(790, METAL, 0.18), 0.4))


def airport_case_open():
    return mix(0.9, (0, shape(band(noise(0.55), 250, 1900) * (0.6 + 0.4 * sine(23, 0.55)), 0.12, 0.2), 0.5), (0.62, _thud(110, 0.12, 800), 0.7))


def airport_case_lift():
    return mix(0.6, (0, shape(band(noise(0.3), 300, 2400), 0.05, 0.12), 0.45), (0.02, _thud(130, 0.1, 900), 0.6), (0.24, ring(520, METAL, 0.12), 0.18))


def airport_case_down():
    return mix(0.5, (0, _thud(78, 0.2, 900), 1), (0.03, ring(230, WOOD, 0.2), 0.4), (0.12, _tick(400, 2200, 0.02), 0.3))


def airport_cloth():
    return shape(band(noise(0.4), 500, 3600) * np.sin(np.linspace(0, np.pi, int(0.4 * RATE))) ** 0.7, 0.05, 0.15)


def airport_sand():
    return shape(band(noise(0.9), 2200, 11000) * (0.3 + 0.7 * np.abs(band(noise(0.9), high=9) * 5).clip(0, 1)), 0.08, 0.35)


def airport_rubber():
    return shape(sine(slide(150, 118, 0.7), 0.7) * 0.3 + band(noise(0.7), 150, 800) * (0.6 + 0.4 * sine(11, 0.7)), 0.12, 0.25)


def airport_bite():
    return mix(0.7, *[(i * 0.045 + dice.random() * 0.02, decay(band(noise(0.07), 900, 5200), 0.025), 0.4 + dice.random() * 0.6) for i in range(10)])


def airport_sip():
    return mix(0.9, (0, shape(band(noise(0.35), 1400, 5200) * slide(0.4, 1, 0.35), 0.06, 0.06), 0.5), (0.5, decay(sine(slide(240, 170, 0.12), 0.12), 0.1), 0.5))


def airport_psst():
    return mix(1.2, (0, _tick(900, 7000, 0.02), 1), (0.03, decay(band(noise(1.1), 2600, 13000), 0.8), 0.6))


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if not name.startswith(("airport_", "loop_airport")) or getattr(made, "__module__", "") != "__main__":
            continue
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            long = name in ("loop_airport_concourse", "loop_airport_claim", "loop_airport_music")
            save(name, made(), 0.45 if name.startswith("loop_") else 0.7, quality=3 if long else 1)
            print("made", name)


main()
