#!/usr/bin/env python3
"""Makes the sounds of the thirteenth floor in art/sounds.

  tools/audio/yellow.py               Make whatever is missing
  tools/audio/yellow.py yellow_ring   Make these again

The hum is two loops that the game mixes: the tubes, which buzz at twice the mains and
its harmonics, and the ceiling they hang from, which only rumbles.
"""
import sys

from synth import *


def partials(base, seconds, loud, drift=0.0):
    """Steady tones that come round exactly at the end of the loop."""
    t = times(seconds)
    out = silence(seconds)
    for k, amount in loud.items():
        whole = round(base * k * seconds) / seconds
        sway = 1 + drift * np.sin(2 * np.pi * round((0.13 + 0.07 * k) * seconds) / seconds * t + k)
        out += amount * sway * np.sin(2 * np.pi * whole * t + k * k * 1.7)
    return out


def loop_yellow_hum():
    x = partials(120, 12, {1: 0.45, 2: 1, 3: 0.35, 4: 0.6, 5: 0.22, 6: 0.34, 7: 0.12, 8: 0.2, 10: 0.12, 12: 0.08, 15: 0.05}, 0.22)
    x += partials(121.25, 12, {2: 0.4, 4: 0.3, 6: 0.15}, 0.3) # A second ballast, a little out.
    fizz = band(noise(13), 3500, 9000)
    fizz = seamless(fizz, 1.0) * (0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 60 * times(12))))
    return x + fizz * 0.10


def loop_yellow_low():
    x = partials(60, 12, {1: 1, 2: 0.7, 3: 0.22, 4: 0.12}, 0.12) + partials(59.5, 12, {1: 0.5, 2: 0.35}, 0.2)
    return x + seamless(band(noise(13), 60, 260), 1.0) * 0.8


def loop_yellow_air():
    x = band(noise(15), 90, 900) + 0.4 * band(noise(15), 900, 2600)
    sway = 0.85 + 0.15 * np.sin(2 * np.pi * times(15) / 7)
    return seamless(x * sway, 1.0)


def loop_yellow_dial():
    return partials(1, 2, {350: 0.5, 440: 0.5}) + partials(60, 2, {1: 0.03})


def loop_yellow_busy():
    x = partials(1, 1, {480: 0.5, 620: 0.5})
    gate = np.clip(np.minimum(times(1) / 0.006, (0.5 - times(1)) / 0.006), 0, 1)
    return x * gate


def loop_yellow_tape():
    x = band(noise(7), 2500, 8000) * 0.5 + band(noise(7), 200, 700) * 0.12
    for i in range(14): # The reels tick round.
        x += mix(7, (i * 0.5, decay(band(noise(0.03), 900, 3000), 0.012), 0.5))
    return seamless(x, 1.0)


def yellow_settle():
    x = decay(sine(slide(82, 48, 0.5, 0.5), 0.5), 0.3) + decay(band(noise(0.5), 60, 420), 0.16) * 0.8
    return room(mix(0.9, (0.0, x, 1), (0.21, x, 0.35)), 1.0, 0.4, 900)


def yellow_switch():
    return mix(0.12, (0, ring(1450, WOOD, 0.08), 0.7), (0.012, decay(band(noise(0.05), 1200, 7000), 0.02), 1.0), (0.02, ring(420, WOOD, 0.08), 0.6))


def yellow_tubes_on():
    out = silence(1.5)
    for at, loud in ((0.10, 0.5), (0.22, 0.8), (0.31, 0.5), (0.55, 0.9), (0.72, 0.4), (0.98, 0.7)):
        buzz = partials(120, 0.25, {1: 0.6, 2: 1, 4: 0.6, 6: 0.4, 9: 0.25})
        out += mix(1.5, (at, ring(3300 + at * 900, [(1, 1, 0.05), (1.9, 0.5, 0.03)], 0.1), loud), (at, decay(buzz, 0.12), loud * 0.35))
    return room(out, 0.5, 0.2)


def yellow_tick():
    return mix(0.06, (0, ring(2600, METAL, 0.05), 0.5), (0, decay(band(noise(0.04), 2000, 8000), 0.01), 0.6))


def yellow_relay():
    clunk = decay(sine(slide(190, 90, 0.2), 0.2), 0.1) + ring(610, METAL, 0.2) * 0.3
    return room(mix(0.6, (0, clunk, 1), (0.09, clunk, 0.4)), 0.7, 0.35, 2000)


def yellow_ring():
    t = times(1.9)
    warble = np.where(np.mod(t * 20, 2) < 1, 1.0, 0.0)
    warble = band(warble, high=300)
    x = (np.sin(2 * np.pi * 1330 * t) + 0.4 * np.sin(2 * np.pi * 2660 * t)) * warble + (np.sin(2 * np.pi * 1060 * t) + 0.4 * np.sin(2 * np.pi * 2120 * t)) * (1 - warble)
    return room(shape(x, 0.01, 0.06), 0.8, 0.3)


def yellow_receiver():
    return mix(0.35, (0, ring(520, WOOD, 0.1), 1), (0.05, ring(780, WOOD, 0.1), 0.6), (0.09, decay(band(noise(0.1), 900, 5000), 0.03), 0.4))


def yellow_key():
    return mix(0.1, (0, ring(900, WOOD, 0.06), 0.8), (0, decay(band(noise(0.04), 1000, 6000), 0.012), 0.8))


def yellow_ringback():
    x = partials(1, 1.9, {440: 0.5, 480: 0.5})
    return mix(2.4, (0.35, shape(band(x, 300, 3000), 0.02, 0.05), 1.0))


def yellow_foam():
    return shape(band(noise(0.22), 200, 1400) * np.linspace(0.4, 1, int(0.22 * RATE)), 0.05, 0.1)


def yellow_beep():
    return mix(0.3, (0, shape(sine(2350, 0.07), 0.004, 0.02), 1), (0.12, shape(sine(2350, 0.07), 0.004, 0.02), 1))


def yellow_tape_tear():
    pull = band(noise(0.45), 700, 5200) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 43 * times(0.45)))) * slide(0.4, 1, 0.45)
    return mix(0.75, (0, shape(pull, 0.02, 0.03), 0.8), (0.47, decay(band(noise(0.1), 1500, 9000), 0.03), 1.2), (0.62, decay(band(noise(0.1), 120, 900), 0.04), 0.8))


def yellow_tape_peel():
    return shape(band(noise(0.4), 900, 6000) * (0.3 + 0.7 * np.abs(np.sin(2 * np.pi * slide(25, 70, 0.4) * times(0.4)))), 0.03, 0.08)


def yellow_plug():
    return mix(0.25, (0, ring(700, WOOD, 0.08), 0.6), (0.05, ring(430, WOOD, 0.1), 1), (0.05, decay(band(noise(0.05), 800, 5000), 0.02), 0.6))


def yellow_pencil():
    out = silence(0.8)
    for at, long in ((0.0, 0.2), (0.27, 0.22), (0.56, 0.12)):
        out += mix(0.8, (at, shape(band(noise(long), 1800, 6500) * (0.7 + 0.3 * sine(31, long)), 0.02, 0.04), 1))
    return out


def yellow_chair():
    return room(mix(0.6, (0, ring(410, METAL, 0.3), 0.5), (0.03, ring(1270, METAL, 0.25), 0.35), (0.16, ring(300, METAL, 0.3), 0.9), (0.16, decay(band(noise(0.1), 300, 3000), 0.03), 0.8), (0.24, ring(870, METAL, 0.2), 0.25)), 0.4, 0.15)


def yellow_bucket():
    return mix(0.8, (0, ring(530, METAL, 0.5), 0.8), (0.07, ring(1180, METAL, 0.4), 0.4), (0.05, shape(band(noise(0.5), 300, 1600), 0.1, 0.3), 0.25))


def yellow_drip():
    drop = decay(sine(slide(620, 1450, 0.09, 0.6), 0.09), 0.05)
    return room(mix(0.5, (0, ring(880, METAL, 0.3), 0.12), (0.012, drop, 1.0), (0.10, drop, 0.25)), 0.6, 0.35)


def yellow_drip_carpet():
    return mix(0.2, (0, decay(band(noise(0.15), 90, 700), 0.05), 1.0), (0, decay(sine(slide(180, 90, 0.1), 0.1), 0.05), 0.6))


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("yellow_", "loop_yellow_")) and (name in sys.argv[1:] or not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), peak=0.5 if name.startswith("loop_") else 0.7, quality=4 if name.startswith("loop_") else 2)
            print(name)
