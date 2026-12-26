#!/usr/bin/env python3
"""Makes the abandoned subway's sounds: the car, the signals and the station's machines.

  tools/audio/basement_subway.py                 Make whatever is missing
  tools/audio/basement_subway.py subway_gong     Make these again
"""
import sys

from synth import *

IRON = [(1, 1, 0.5), (1.51, 0.7, 0.4), (2.23, 0.6, 0.3), (3.17, 0.45, 0.22), (4.4, 0.3, 0.15), (6.1, 0.2, 0.08)]


def _thud(low=90, seconds=0.16, bright=700):
    return mix(seconds + 0.05, (0, decay(band(noise(seconds), 60, bright), seconds * 0.6), 1), (0, decay(sine(slide(low * 1.6, low, seconds), seconds), seconds), 0.9))


def _tick(low=1200, high=6000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade, 0.0005)


def _drift(seconds, rate, amount=1.0):
    """Slow random movement around 1."""
    n = int(seconds * rate) + 2
    points = dice.uniform(-1, 1, n)
    return 1 + amount * np.interp(times(seconds) * rate, np.arange(n), points)


def _tooth(pitch, seconds, partials=9):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * pitch * k * t + dice.uniform(0, 6)) / k ** 0.9 for k in range(1, partials + 1))


# The car

def loop_subway_motor():
    """Straight-cut gears and two old motors, growling."""
    n = 5.0
    gear = _tooth(148, n, 7) * 0.5 + _tooth(74.5, n, 9) * 0.6 + sine(593, n) * 0.22 + sine(1187, n) * 0.08
    gear *= 1 + 0.16 * sine(12.4, n) + 0.08 * sine(24.8, n)
    return seamless(band(gear * _drift(n, 3, 0.1) + band(noise(n), 100, 900) * 0.4, 50, 3200), 1.0)


def loop_subway_roll():
    n = 6.0
    low = band(noise(n), 35, 160) * 3.2 * _drift(n, 4, 0.35)
    middle = band(noise(n), 160, 700) * 1.0 * _drift(n, 7, 0.3)
    hiss = band(noise(n), 1400, 5200) * 0.16 * _drift(n, 5, 0.4)
    rattle = silence(n)
    for _ in range(46):
        i = dice.uniform(0, n - 0.1)
        rattle = rattle + mix(n, (i, _tick(1600, 6500, 0.006), dice.uniform(0.05, 0.22)))
    return seamless(low + middle + hiss + rattle, 1.0)


def loop_subway_squeal():
    n = 5.0
    a = sine(1712 * _drift(n, 3, 0.006), n) * _drift(n, 5, 0.6)
    c = sine(2563 * _drift(n, 4, 0.008), n) * 0.5 * _drift(n, 7, 0.8)
    d = sine(3421 * _drift(n, 6, 0.01), n) * 0.22 * _drift(n, 9, 0.9)
    return seamless(room(a + c + d + band(noise(n), 1500, 4000) * 0.25, 0.9, 0.35, 5000, tail=False), 1.0)


def loop_subway_shriek():
    """Iron shoes on iron wheels."""
    n = 4.0
    x = sine(934 * _drift(n, 9, 0.012), n) * _drift(n, 12, 0.7) + sine(1410 * _drift(n, 9, 0.014), n) * 0.5 * _drift(n, 14, 0.8) + band(noise(n), 700, 3600) * 0.8 * _drift(n, 18, 0.4)
    return seamless(x, 0.8)


def loop_subway_pump():
    """The air pump under the floor: chugga, chugga."""
    beat, n = 0.21, 0.21 * 16
    x = silence(n)
    for i in range(16):
        x += mix(n, (i * beat, _thud(66 if i % 2 else 82, 0.13, 900), 1.0 if i % 2 else 0.75), (i * beat + 0.05, shape(band(noise(0.09), 700, 3000), 0.01, 0.06), 0.22))
    return x


def subway_joint():
    """Two axles over one joint."""
    one = mix(0.3, (0, _thud(92, 0.11, 1500), 1), (0, ring(310, IRON, 0.25), 0.34))
    return room(mix(0.55, (0, one, 1), (0.2, one, 0.82)), 0.5, 0.18, 2600)


def subway_door_slide():
    n = 1.05
    x = band(noise(n), 90, 1100) * (0.55 + 0.45 * np.abs(sine(23, n))) * _drift(n, 11, 0.3)
    return mix(1.2, (0, shape(x, 0.12, 0.2), 0.8), (0, shape(band(noise(0.3), 2200, 7000), 0.02, 0.2), 0.18))


def subway_door_shut():
    return room(mix(0.4, (0, _thud(72, 0.2, 1300), 1), (0.004, ring(196, IRON, 0.3), 0.2), (0.06, _tick(900, 4200, 0.02), 0.5)), 0.4, 0.15)


def subway_gong():
    return room(mix(2.0, (0, ring(642, BELL, 1.9), 1), (0, _tick(1500, 7000), 0.5), (0.34, ring(642, BELL, 1.6), 0.9), (0.34, _tick(1500, 7000), 0.4)), 1.0, 0.25)


def _whistle(n, bend=0.0):
    rise = 1 - 0.05 * np.exp(-times(n) * 16) - bend * np.linspace(0, 1, int(n * RATE)) ** 3
    x = sum(sine(p * rise * _drift(n, 6, 0.002), n, dice.uniform(0, 6)) * v for p, v in ((523, 1), (659, 0.75), (784, 0.7), (1046, 0.3), (1318, 0.16)))
    return shape(x + band(noise(n), 900, 5200) * 0.55, 0.05, 0.16)


def subway_whistle():
    return room(mix(1.9, (0, _whistle(0.42), 0.9), (0.55, _whistle(1.15, 0.03), 1)), 1.8, 0.3, 3200)


def subway_far_train():
    n = 14.0
    swell = np.sin(np.pi * np.linspace(0, 1, int(n * RATE))) ** 1.7
    x = band(noise(n), 30, 210) * 3 * swell * _drift(n, 3, 0.25)
    t = 1.2
    while t < n - 1.5:
        x += mix(n, (t, _thud(70, 0.16, 300), 0.42 * np.sin(np.pi * t / n)), (t + 0.21, _thud(70, 0.16, 300), 0.34 * np.sin(np.pi * t / n)))
        t += 0.96
    return band(room(x, 2.6, 0.8, 700), 28, 700)


def subway_air():
    """Brakes let go."""
    n = 1.2
    return mix(1.4, (0, band(noise(n), 1500, 9000) * np.exp(-times(n) * 3.4), 1), (0, _tick(500, 2500, 0.03), 0.7), (0.9, _tick(600, 2600, 0.02), 0.25))


def subway_trip():
    return mix(1.8, (0, _thud(70, 0.2, 2200), 1), (0, ring(240, IRON, 0.5), 0.6), (0.05, band(noise(1.6), 900, 8000) * np.exp(-times(1.6) * 2.2), 0.8))


def subway_notch():
    return mix(0.22, (0, _tick(500, 3400, 0.022), 1), (0.012, ring(420, IRON, 0.18), 0.3), (0.05, _tick(800, 4400, 0.01), 0.35))


def subway_cord():
    one = ring(1480, BELL, 0.7)
    return room(mix(1.4, (0, one, 1), (0, _tick(), 0.6), (0.26, one, 0.95), (0.26, _tick(), 0.5)), 0.4, 0.12)


def subway_spark():
    n = 0.4
    buzz = np.sign(sine(120, n)) * band(noise(n), 1500, 11000)
    return mix(0.5, (0, decay(buzz, 0.16, 0.001), 1), (0.09, decay(buzz, 0.1, 0.001), 0.6), (0, _tick(2000, 12000, 0.01), 1))


def subway_roll_sign():
    return mix(0.95, *[(i * 0.055, _tick(900, 3800, 0.008), 0.5 + 0.1 * (i % 3)) for i in range(15)], (0, shape(band(noise(0.85), 500, 2600), 0.05, 0.1), 0.2))


# Signals and the tower

def subway_lever():
    n = 0.35
    drag = shape(band(noise(n), 140, 1300) * _drift(n, 24, 0.5), 0.05, 0.05)
    return room(mix(0.9, (0, _tick(700, 3600, 0.02), 0.6), (0.06, drag, 0.5), (0.38, _thud(84, 0.2, 1700), 1), (0.38, ring(228, IRON, 0.45), 0.4)), 0.4, 0.15)


def subway_lever_stuck():
    return mix(0.4, (0, _thud(120, 0.08, 1500), 1), (0, ring(262, IRON, 0.2), 0.4), (0.13, _thud(130, 0.06, 1300), 0.5))


def subway_relay():
    return mix(0.12, (0, _tick(1300, 6500, 0.006), 1), (0.028, _tick(1000, 5000, 0.006), 0.6))


def subway_points():
    return room(mix(0.8, (0, shape(band(noise(0.25), 150, 1400), 0.02, 0.05), 0.5), (0.24, _thud(76, 0.2, 1600), 1), (0.24, ring(330, IRON, 0.5), 0.5)), 1.2, 0.35, 2400)


# Telegraph, telephone and clocks

def subway_sounder_down():
    return mix(0.08, (0, _tick(1100, 5600, 0.007), 1), (0.002, ring(1850, WOOD, 0.06), 0.5))


def subway_sounder_up():
    return mix(0.08, (0, _tick(1700, 7000, 0.005), 1), (0.002, ring(2500, WOOD, 0.05), 0.4))


def loop_subway_line():
    """An open telephone line with something breathing in it, or only the wire."""
    n = 7.0
    x = band(noise(n), 300, 2600) * (0.5 + 0.22 * sine(0.3, n, 1.0)) + sine(60, n) * 0.1 + sine(180, n) * 0.06
    return band(seamless(x, 1.0), 280, 2800)


def subway_receiver():
    return mix(0.4, (0, _tick(600, 3400, 0.02), 1), (0.05, ring(880, WOOD, 0.1), 0.6), (0.16, _tick(700, 3000, 0.015), 0.5))


def subway_crank():
    n = 1.0
    x = mix(1.2, *[(i * 0.062, ring(1980 + 60 * (i % 2), [(1, 1, 0.12), (2.7, 0.4, 0.06)], 0.15), 0.6) for i in range(14)], (0, shape(band(noise(n), 300, 1800), 0.05, 0.1), 0.35))
    return x


def subway_ring():
    bell = sum((mix(1.7, (i * 0.05, ring(1720 if i % 2 else 1910, [(1, 1, 0.3), (2.6, 0.5, 0.15)], 0.35), 0.6)) for i in range(22)), silence(1.7))
    return room(bell, 0.6, 0.2)


def subway_wind():
    return mix(0.6, *[(i * 0.06, mix(0.06, (0, _tick(1500, 6000, 0.006), 1), (0.002, ring(1450, WOOD, 0.05), 0.4)), 0.7) for i in range(7)])


def loop_subway_clock():
    """Two seconds of a pendulum as tall as a child."""
    return mix(2.0, (0.05, mix(0.2, (0, _tick(700, 3600, 0.012), 1), (0, ring(420, WOOD, 0.15), 0.6)), 1), (1.05, mix(0.2, (0, _tick(600, 3000, 0.012), 0.9), (0, ring(360, WOOD, 0.15), 0.6)), 0.85))


# Tickets, coins and machines

def subway_ticket():
    return mix(0.5, (0, _tick(600, 3000, 0.02), 0.7), (0.08, shape(band(noise(0.16), 2200, 8500), 0.02, 0.08), 0.6), (0.3, _tick(1500, 6500, 0.01), 0.5))


def subway_chop():
    return room(mix(0.5, (0, _tick(700, 3600, 0.02), 0.7), (0.09, _thud(110, 0.1, 2400), 1), (0.09, ring(520, IRON, 0.3), 0.35), (0.12, shape(band(noise(0.08), 2500, 9000), 0.005, 0.05), 0.5)), 0.4, 0.15)


def subway_coin():
    x = mix(0.9, (0, _tick(2500, 9000, 0.008), 0.6))
    for t, p in ((0.06, 3900), (0.19, 3700), (0.28, 4050), (0.52, 2100)):
        x += mix(0.9, (t, ring(p, GLASS, 0.18), 0.5))
    return x


def subway_plunger():
    return mix(0.7, (0, _thud(140, 0.07, 1900), 0.8), (0.1, shape(band(noise(0.2), 400, 2400), 0.02, 0.05), 0.4), (0.34, _thud(180, 0.07, 2600), 1), (0.4, _tick(900, 4200, 0.02), 0.6))


def subway_chew():
    return mix(1.4, *[(i * 0.42, shape(band(noise(0.16), 250, 1600), 0.05, 0.08), 0.8) for i in range(3)])


def subway_scale():
    return mix(1.1, (0, _thud(66, 0.2, 700), 1), (0.05, shape(sine(slide(210, 150, 0.8), 0.8) * _drift(0.8, 12, 0.5), 0.05, 0.4), 0.16), (0.7, ring(1250, BELL, 0.35), 0.3))


def subway_till():
    return mix(1.3, (0, _tick(700, 3500, 0.02), 0.7), (0.08, ring(1650, BELL, 1.0), 0.7), (0.12, shape(band(noise(0.3), 250, 2000), 0.02, 0.12), 0.4), (0.42, _thud(90, 0.12, 1300), 0.8))


def subway_brush():
    n = 0.24
    return shape(band(noise(n), 1200, 6000), 0.06, 0.1) * _drift(n, 30, 0.3)


def subway_snap():
    """A shoeshine cloth pulled tight."""
    return mix(0.2, (0, shape(band(noise(0.08), 700, 3500), 0.05, 0.02), 0.4), (0.085, _tick(1200, 7000, 0.012), 1))


def subway_tile_set():
    return mix(0.5, (0, shape(band(noise(0.2), 1500, 6000), 0.05, 0.05), 0.25), (0.2, ring(1320, WOOD, 0.12), 0.8), (0.2, _tick(1200, 5600, 0.012), 0.8), (0.33, ring(1100, WOOD, 0.1), 0.5))


def subway_flap():
    return mix(0.09, (0, _tick(900, 4200, 0.01), 1), (0.004, ring(640, WOOD, 0.07), 0.5))


# The workshop, the handcar and the rest

def subway_wheel_good():
    return room(mix(2.6, (0, ring(392, [(1, 1, 2.4), (2.31, 0.6, 1.8), (3.92, 0.42, 1.2), (5.6, 0.25, 0.7)], 2.5), 1), (0, _tick(1200, 7000), 0.7)), 1.2, 0.22)


def subway_wheel_bad():
    return mix(0.6, (0, ring(318, [(1, 1, 0.16), (1.37, 0.8, 0.13), (2.1, 0.5, 0.08)], 0.4), 1), (0, _tick(900, 4800), 0.9), (0.012, decay(np.sign(sine(97, 0.2)) * band(noise(0.2), 600, 3000), 0.09), 0.5))


def loop_subway_chain():
    n = 0.12 * 14
    x = silence(n)
    for i in range(14):
        x += mix(n, (i * 0.12, mix(0.1, (0, _tick(1200, 5600, 0.01), 1), (0.002, ring(1250 + 70 * (i % 3), IRON, 0.09), 0.35)), 0.8))
    return x


def loop_subway_handcar():
    n = 4.0
    x = band(noise(n), 60, 420) * 1.6 * _drift(n, 6, 0.3) + band(noise(n), 1000, 3600) * 0.2
    return seamless(x, 0.8)


def subway_pump_stroke():
    n = 0.5
    creak = sine(slide(310, 240, n), n) * band(noise(n), high=40) * 7 + sine(slide(640, 470, n), n) * band(noise(n), high=50) * 3
    return mix(0.6, (0, shape(creak, 0.1, 0.2), 0.3), (0.02, _thud(96, 0.12, 900), 0.7), (0.4, _thud(120, 0.08, 1300), 0.6))


def subway_ratchet():
    return mix(0.5, *[(i * 0.045, _tick(1000, 5000, 0.009), 0.7) for i in range(9)])


def subway_hair_tonic():
    return mix(0.8, (0, ring(2100, GLASS, 0.2), 0.3), (0.14, shape(band(noise(0.22), 2500, 11000), 0.02, 0.1), 0.6), (0.42, shape(band(noise(0.22), 2500, 11000), 0.02, 0.1), 0.6))


def subway_strop():
    return mix(0.6, (0, shape(band(noise(0.22), 900, 4600) * slide(0.5, 1, 0.22), 0.05, 0.05), 0.7), (0.3, shape(band(noise(0.22), 1100, 5200) * slide(0.5, 1, 0.22), 0.05, 0.05), 0.7))


def subway_carriage_bell():
    return room(mix(1.5, (0, ring(1130, BELL, 1.3), 1), (0, _tick(), 0.5)), 1.4, 0.4)


def subway_brougham():
    """Springs taking a person's weight."""
    n = 0.8
    return mix(1.0, (0, shape(sine(slide(170, 230, n), n) * band(noise(n), high=35) * 8, 0.1, 0.4), 0.5), (0.1, shape(sine(slide(410, 330, 0.5), 0.5) * band(noise(0.5), high=60) * 6, 0.1, 0.2), 0.2))


def subway_megaphone():
    """No words, only the shape of an announcement, coming back from the vaults."""
    n = 2.6
    voice = silence(n)
    for t, p, d in ((0.0, 118, 0.3), (0.34, 126, 0.22), (0.6, 112, 0.5), (1.3, 122, 0.2), (1.54, 104, 0.7)):
        tone = _tooth(p * 1.0, d, 26)
        voice += mix(n, (t, shape(band(tone, 380, 1500) + band(tone, 1500, 2700) * 0.4, 0.04, 0.12), 0.5))
    return band(room(voice, 3.0, 0.9, 2200), 300, 2600)


def subway_match():
    return mix(1.0, (0, shape(band(noise(0.16), 2600, 10000), 0.01, 0.03), 0.8), (0.15, band(noise(0.7), 500, 7000) * np.exp(-times(0.7) * 6), 0.7))


def subway_pour():
    n = 1.4
    x = silence(n)
    for _ in range(60):
        t = dice.uniform(0.02, n - 0.12)
        p = dice.uniform(420, 900) + 420 * t
        x += mix(n, (t, decay(sine(slide(p, p * 1.4, 0.06), 0.06), 0.04), dice.uniform(0.1, 0.4)))
    return x + shape(band(noise(n), 1200, 6000), 0.1, 0.3) * 0.12


def subway_sip():
    return mix(0.7, (0, shape(band(noise(0.3), 1400, 6500) * slide(0.4, 1, 0.3), 0.1, 0.06), 0.5), (0.42, _thud(150, 0.08, 500), 0.4))


def loop_subway_mutoscope():
    n = 0.0625 * 24
    x = silence(n)
    for i in range(24):
        x += mix(n, (i * 0.0625, mix(0.05, (0, _tick(1800, 7500, 0.008), 1)), 0.6 + 0.2 * (i % 2)))
    return x


def loop_subway_drips():
    n = 16.0
    x = band(noise(n + 1), 60, 500) * 0.05
    for _ in range(17):
        t, p = dice.uniform(0.2, n - 0.6), dice.uniform(900, 2300)
        x += mix(n + 1, (t, decay(sine(slide(p, p * 1.5, 0.05), 0.05), 0.04), dice.uniform(0.15, 0.7)))
    return echo_loop(seamless(x, 1.0), 2.4, 0.55, 3800)


def loop_subway_water():
    n = 9.0
    x = band(noise(n), 140, 900) * _drift(n, 2.2, 0.7) * 0.6 + band(noise(n), 900, 2600) * 0.12 * _drift(n, 3, 0.8)
    return seamless(room(x, 1.6, 0.4, 1500, tail=False), 1.2)


def subway_paper():
    return mix(0.5, (0, shape(band(noise(0.35), 1800, 8000) * _drift(0.35, 26, 0.8), 0.05, 0.1), 0.8))


def subway_climb():
    return mix(0.8, (0, ring(410, IRON, 0.2), 0.3), (0, _thud(120, 0.08, 1400), 0.7), (0.26, ring(440, IRON, 0.2), 0.3), (0.26, _thud(124, 0.08, 1400), 0.7), (0.52, _thud(90, 0.12, 900), 0.9))


# The wheel shop and the horseshoes

def subway_wheels_push():
    """Two hands on cold iron, and the first grind of a wheel on its rail."""
    grind = shape(band(noise(0.5), 90, 700), 0.12, 0.3) * _drift(0.5, 30, 0.4)
    return mix(0.6, (0, _thud(120, 0.07, 500), 0.4), (0.03, grind, 0.8), (0.05, shape(ring(196, IRON, 0.4), 0.1, 0.25), 0.12))


def subway_wheels_meet():
    """Half a ton of iron knocking against another."""
    return room(mix(2.0, (0, _thud(70, 0.2, 900), 0.9), (0, ring(233, IRON, 1.4), 0.7), (0.006, ring(311, [(1, 1, 1.1), (2.4, 0.5, 0.8), (4.1, 0.3, 0.4)], 1.4), 0.4), (0, _tick(800, 6000, 0.02), 0.7)), 1.2, 0.2)


def subway_table_turn():
    """The turntable goes round on its rollers and drops into its catch."""
    n = 1.7
    rumble = shape(band(noise(n), 40, 260) * _drift(n, 11, 0.5), 0.2, 0.25) * 1.4
    creak = shape(sine(slide(310, 265, 0.5), 0.5) * _drift(0.5, 40, 0.8), 0.1, 0.2)
    x = mix(n + 0.5, (0, rumble, 0.9), (0.5, creak, 0.06), (n, _thud(95, 0.12, 1200), 0.8), (n, ring(420, IRON, 0.4), 0.25))
    for i in range(12):
        x += mix(n + 0.5, (0.08 + i * 0.133, _tick(500, 2600, 0.014), 0.22))
    return x


def subway_shoe_pick():
    return mix(0.5, (0, ring(1310, IRON, 0.3), 0.5), (0.05, ring(1480, IRON, 0.3), 0.35), (0, _tick(2000, 8000, 0.006), 0.4))


def subway_shoe_stake():
    """A horseshoe against an iron stake."""
    return room(mix(1.8, (0, ring(1568, [(1, 1, 1.0), (2.41, 0.7, 0.7), (3.9, 0.4, 0.35)], 1.5), 0.9), (0.03, ring(1840, IRON, 0.7), 0.4), (0.09, ring(1568, IRON, 0.5), 0.25), (0, _tick(1800, 9000, 0.01), 0.9)), 1.0, 0.2)


def subway_shoe_sand():
    return mix(0.45, (0, _thud(62, 0.12, 420), 0.9), (0.004, decay(band(noise(0.3), 900, 5200), 0.07, 0.004), 0.5))


def subway_shoe_ground():
    """A horseshoe on cobbles."""
    x = silence(1.0)
    for at, loud, pitch in ((0, 1.0, 1180), (0.13, 0.5, 1290), (0.21, 0.28, 1240), (0.26, 0.14, 1330)):
        x += mix(1.0, (at, ring(pitch, IRON, 0.3), 0.6 * loud), (at, _tick(1200, 7000, 0.012), loud))
    return room(x, 1.0, 0.2, tail=False)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if not name.startswith(("subway_", "loop_subway_")):
            continue
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)


main()
