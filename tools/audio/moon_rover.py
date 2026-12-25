#!/usr/bin/env python3
"""Makes the moon rover's sounds: what comes up through the seat, as there is no air to carry any.

  python3 tools/audio/moon_rover.py
"""
from synth import *




def motor():
    """Four small motors in their hubs, not quite in step. All pitches are whole hertz, so it repeats."""
    t = times(4.0)
    out = silence(4.0)
    for pitch in (55, 56, 110, 111):
        for k, loud in ((1, 1.0), (2, 0.5), (3, 0.34), (5, 0.12)):
            out += np.sin(2 * np.pi * pitch * k * t + pitch * k) * loud * (0.7 if pitch > 100 else 1.0)
    whine = np.sin(2 * np.pi * 660 * t + 0.6 * np.sin(2 * np.pi * 55 * t)) * 0.16 + np.sin(2 * np.pi * 993 * t) * 0.05
    return out * (1 + 0.08 * np.sin(2 * np.pi * 7 * t)) + whine


def roll():
    """Wire wheels over grit, heard through a tube frame."""
    x = noise(7.0)
    low = band(x, 40, 190) * 2.4
    grit = band(noise(7.0), 300, 900) * (0.4 + 0.6 * np.clip(band(noise(7.0), None, 9) * 14, 0, 1.6)) * 0.5
    return seamless(low + grit, 1.0)


def thud():
    body = decay(sine(slide(95, 38, 0.8, 0.35), 0.8), 0.55, 0.002)
    frame = ring(212, METAL, 0.8, 0.02) * 0.2
    return room(body + frame + decay(band(noise(0.8), 60, 420), 0.18) * 0.8, 0.3, 0.12, 900)


def creak():
    n = 0.5
    rub = np.sign(sine(slide(38, 90, n, 0.7), n)) * 0.5
    return decay(band(rub, 380, 1500) + ring(520, METAL, n, 0.03) * 0.15, 0.4, 0.05)


def switch():
    return mix(0.25, (0, decay(band(noise(0.1), 900, 5000), 0.012), 1), (0.035, ring(1900, METAL, 0.12), 0.35), (0.0, decay(sine(160, 0.2), 0.06), 0.8))


def gate():
    """The timer's bell, on the radio."""
    return shape(band(mix(0.7, (0, ring(1318, BELL, 0.6), 1), (0.11, ring(1760, BELL, 0.55), 0.8)), 500, 3400), 0.003, 0.1)


def finish():
    x = mix(1.9, *[(k * 0.13, ring(p, BELL, 0.9), 1) for k, p in enumerate((1047, 1319, 1568, 2093))])
    return shape(band(x, 400, 3400), 0.003, 0.3)


for name, make, peak in (("loop_moon_rover_motor", motor, 0.6), ("loop_moon_rover_roll", roll, 0.6), ("moon_rover_thud", thud, 0.85),
        ("moon_rover_creak", creak, 0.4), ("moon_rover_switch", switch, 0.5), ("moon_rover_gate", gate, 0.4), ("moon_rover_finish", finish, 0.45)):
    save(name, make(), peak)
    print(name)
