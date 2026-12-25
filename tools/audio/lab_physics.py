#!/usr/bin/env python3
"""Makes the sounds of the secret lab's physics rooms in art/sounds.

  tools/audio/lab_physics.py          Make whatever is missing
  tools/audio/lab_physics.py NAME     Make these again
"""
import sys

from synth import *


def wander(seconds, speed, low, high):
    points = max(4, int(seconds * speed) + 3)
    return low + (high - low) * np.interp(np.linspace(0, points - 1, int(seconds * RATE)), np.arange(points), dice.uniform(0, 1, points))


def hum(seconds, parts):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * f * t + i) * w for i, (f, w) in enumerate(parts))


def loop_lab_physics_motor():
    """The centrifuge's motor and gears, at full speed."""
    n = 6
    growl = hum(n, ((55, 1), (110, 0.7), (165, 0.45), (220, 0.3), (437, 0.18), (874, 0.1), (1311, 0.05)))
    beat = 1 + 0.18 * np.sin(2 * np.pi * 0.8 * times(n))
    return seamless(growl * beat + band(noise(n), 80, 700) * 0.7 + band(noise(n), 1500, 4000) * 0.06, 1.0)


def loop_lab_physics_wind():
    """Air going past the cab."""
    n = 7
    return seamless(band(noise(n), 160, 1300) * wander(n, 1.2, 0.5, 1) + band(noise(n), 1500, 5000) * wander(n, 2, 0.02, 0.14), 1.5)


def loop_lab_physics_breath():
    """Somebody breathing the way pilots are taught to: short, and tight."""
    out = silence(6.0)
    for i in range(4):
        out += mix(6.0, (i * 1.5 + 0.05, shape(band(noise(0.35), 900, 3800), 0.05, 0.12), 0.5), (i * 1.5 + 0.75, shape(band(noise(0.55), 350, 2000), 0.02, 0.35), 0.9))
    return seamless(out, 0.05)


def loop_lab_physics_field():
    """Sample 9, awake: a chord that almost agrees with itself."""
    n = 9
    x = sum(sine(f * k, n, i + k) * wander(n, 0.5, 0.25, 1) / k ** 1.4 for i, f in enumerate((98.0, 98.6, 146.9, 147.7, 220.4, 311.1)) for k in (1, 2, 3))
    glass = sum(sine(f, n, i) * wander(n, 0.8, 0, 1) for i, f in enumerate((1244, 1661, 1865, 2489))) * 0.06
    return seamless(room(x + glass, 2.0, 0.5, 4000, tail=False), 2.0)


def loop_lab_physics_fan():
    n = 5
    return seamless(hum(n, ((87, 1), (174, 0.5), (261, 0.25), (348, 0.15))) * 0.5 + band(noise(n), 200, 2200) * (1 + 0.2 * np.sin(2 * np.pi * 14.5 * np.linspace(0, n, int(n * RATE)))), 1.0)


def loop_lab_physics_belt():
    """The generator's rubber belt, with a seam in it."""
    n = 4.0
    x = band(noise(n), 300, 2600) * 0.4 + hum(n, ((60, 0.5), (120, 0.35), (240, 0.12)))
    return seamless(x + mix(n, *[(i * 0.25, decay(band(noise(0.06), 200, 1800), 0.03), 1.4) for i in range(16)]), 0.25)


def loop_lab_physics_pump():
    n = 4.0
    beat = [(i * 0.25, ring(95, WOOD, 0.2) + band(noise(0.2), 100, 900)[: int(0.2 * RATE)] * np.exp(-times(0.2) * 22), 1.0 if i % 2 else 0.7) for i in range(16)]
    return seamless(mix(n, *beat) + hum(n, ((58, 0.3), (116, 0.2))), 0.25)


def loop_lab_physics_wheel():
    """A bicycle wheel turning fast."""
    n = 2.0
    return seamless(mix(n, *[(i * 0.05, decay(band(noise(0.02), 2500, 8000), 0.006), dice.uniform(0.6, 1)) for i in range(40)]) + band(noise(n), 400, 1500) * 0.08, 0.05)


def crack(seconds, bright):
    x = noise(seconds) * np.exp(-times(seconds) * 90) * 2.2
    for i in range(9): # It jumps more than once, very fast.
        x += mix(seconds, (abs(dice.normal(0, 0.02)), decay(noise(0.03), 0.012), dice.uniform(0.3, 1)))
    return band(x, 250, bright)


def lab_physics_spark():
    return room(crack(0.5, 14000) + decay(sine(slide(170, 60, 0.5, 0.3), 0.5), 0.12) * 0.8, 1.6, 0.5, 6000)


def lab_physics_spark_small():
    return room(band(crack(0.2, 15000), 1500, None), 0.4, 0.2, 7000)


def lab_physics_tick():
    """Two steel balls."""
    return ring(3400, [(1, 1, 0.05), (1.71, 0.7, 0.035), (2.4, 0.5, 0.02), (3.3, 0.3, 0.015)], 0.12)


def lab_physics_gate():
    """The cab's door and its latch."""
    return room(mix(0.9, (0, shape(band(noise(0.35), 200, 1400), 0.1, 0.05), 0.35), (0.36, ring(190, METAL, 0.45), 0.8), (0.36, decay(noise(0.06), 0.02), 0.7), (0.52, ring(820, METAL, 0.3), 0.5)), 0.5, 0.2)


def lab_physics_brake():
    n = 1.4
    return room(shape(band(noise(n), 700, 3800) * np.linspace(1, 0.1, int(n * RATE)) + sine(slide(1250, 940, n), n) * 0.12, 0.03, 0.4), 0.7, 0.25)


def lab_physics_lamp(): return ring(1380, [(1, 1, 0.1), (2, 0.3, 0.06)], 0.16)
def lab_physics_miss(): return shape(np.sign(sine(150, 0.16)) * 0.5, 0.01, 0.05)
def lab_physics_knob(): return ring(1150, WOOD, 0.08) + decay(band(noise(0.08), 1500, 7000), 0.01)
def lab_physics_count(): return decay(band(noise(0.02), 900, 9000), 0.004) + decay(sine(1900, 0.02), 0.006) * 0.5
def lab_physics_found(): return room(mix(1.6, *[(i * 0.11, ring(hertz(n), GLASS, 1.2), 0.6) for i, n in enumerate((69, 76, 81))]), 1.0, 0.3)


def lab_physics_switch(): return room(mix(0.35, (0, ring(260, WOOD, 0.15), 1), (0.02, decay(noise(0.04), 0.012), 0.8), (0.05, ring(640, METAL, 0.2), 0.25)), 0.3, 0.15)
def lab_physics_slide(): return shape(band(noise(0.4), 500, 3200), 0.08, 0.15) * wander(0.4, 40, 0.4, 1)
def lab_physics_thud(): return room(decay(sine(slide(120, 52, 0.35, 0.4), 0.35), 0.18) + decay(band(noise(0.35), 100, 900), 0.06) * 0.7, 0.6, 0.25, 2000)
def lab_physics_tap(): return ring(540, WOOD, 0.14) + decay(band(noise(0.14), 600, 4000), 0.012) * 0.5
def lab_physics_clink(): return ring(1750, METAL, 0.4) + ring(2700, GLASS, 0.4) * 0.4


def lab_physics_hiss():
    n = 1.6
    return shape(band(noise(n), 1400, 8000) * np.exp(-times(n) * 1.8), 0.02, 0.4)


def lab_physics_release():
    """Many small catches let go at once."""
    return mix(0.5, *[(i * 0.007, ring(dice.uniform(900, 1700), WOOD, 0.1), 0.5) for i in range(14)])


def lab_physics_paper(): return shape(band(noise(0.45), 1800, 9000) * np.abs(wander(0.45, 60, -0.6, 1)), 0.04, 0.15)


def lab_physics_tape(): return room(mix(0.5, (0, ring(330, WOOD, 0.12), 1), (0.09, ring(520, METAL, 0.2), 0.35), (0.12, shape(band(noise(0.3), 300, 2000), 0.05, 0.2), 0.12)), 0.2, 0.1)


if __name__ == "__main__":
    made = {n: f for n, f in list(globals().items()) if n.startswith(("lab_physics_", "loop_lab_physics_")) and callable(f)}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
