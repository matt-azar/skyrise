#!/usr/bin/env python3
"""Makes the sounds of the Skyline Wheel and the Lighthouse Slide. Name some to make only those again."""
import sys

from synth import *


def loop_pier_wheel_turn():
    """Six tons of iron going round: a low groan each time a spoke comes by, and a tick from the rim."""
    t = times(9)
    sway = 0.55 + 0.45 * np.sin(2 * np.pi * t / 2)
    groan = band(noise(9), 55, 190) * sway + 0.35 * band(np.sign(np.sin(2 * np.pi * 27 * t + 3 * np.sin(2 * np.pi * t / 4))), 90, 420) * np.clip(np.sin(2 * np.pi * t / 4), 0, 1) ** 3
    ticks = np.zeros(len(t))
    for i in range(8):
        knock = decay(band(noise(0.12), 500, 2600), 0.05) * dice.uniform(0.3, 0.8)
        at = int((0.3 + i) * RATE)
        ticks[at:at + len(knock)] += knock
    return seamless(groan + ticks * 0.5)


def loop_pier_wheel_wind():
    """Air round the car at the top."""
    t = times(11)
    gust = 0.6 + 0.4 * np.sin(2 * np.pi * t / 5 + np.sin(2 * np.pi * t / 10))
    return seamless(band(noise(11), 180, 900) * gust + band(noise(11), 60, 200) * 0.8)


def pier_wheel_bar():
    """The bar across the seat drops home and its catch snaps."""
    return room(mix(0.9, (0, decay(band(noise(0.3), 200, 1400), 0.12), 0.5), (0.2, ring(310, METAL, 0.5), 0.8), (0.29, ring(720, METAL, 0.3), 0.6)), 0.5, 0.15)


def pier_wheel_lever():
    """An iron lever thrown into the next notch."""
    return room(mix(0.8, (0, decay(band(noise(0.18), 300, 2000), 0.1), 0.35), (0.16, ring(190, METAL, 0.5), 1), (0.17, decay(band(noise(0.1), 900, 5000), 0.03), 0.6)), 0.6, 0.2)


def pier_wheel_brake():
    """The tire is let go and the shoes take hold."""
    t = times(2.0)
    squeal = np.sin(2 * np.pi * np.cumsum(slide(880, 690, 2.0) + 18 * np.sin(2 * np.pi * 23 * t)) / RATE) * np.clip(t * 3, 0, 1) * np.exp(-t * 1.6)
    return room(mix(2.4, (0, squeal, 0.22), (0, shape(band(noise(1.8), 300, 1500), 0.3, 1.0), 0.4), (1.75, decay(sine(slide(90, 50, 0.4), 0.4), 0.3), 0.9)), 0.9, 0.25)


def pier_wheel_squeak():
    """A hanger turning on a dry pin."""
    t = times(0.7)
    cry = np.sin(2 * np.pi * np.cumsum(slide(1150, 1420, 0.7, 0.5) + 60 * np.sin(2 * np.pi * 31 * t)) / RATE)
    return room(shape(cry * 0.5 + band(noise(0.7), 1000, 2600) * 0.3, 0.12, 0.4), 0.8, 0.3)


def loop_pier_wheel_rush():
    """A coir mat on polished boards, with the joints going by."""
    t = times(5)
    hiss = band(noise(5), 700, 5200) * 0.5 + band(noise(5), 120, 600)
    joints = np.zeros(len(t))
    for i in range(40):
        knock = decay(band(noise(0.06), 90, 420), 0.04) * dice.uniform(0.6, 1.4)
        at = int(i * 0.125 * RATE)
        joints[at:at + len(knock)] += knock[:len(joints) - at]
    return seamless(hiss * 0.5 + joints * 1.4)


def pier_wheel_push():
    """Shoes scuff and the mat lets go."""
    return room(shape(band(noise(0.7), 400, 3600) * (0.4 + 0.6 * np.sin(np.pi * np.linspace(0, 1, int(0.7 * RATE))) ** 2), 0.1, 0.3), 0.4, 0.15)


def pier_wheel_land():
    """Off the end and along the canvas."""
    skid = shape(band(noise(0.9), 250, 2600) * np.exp(-times(0.9) * 3.5), 0.01, 0.2)
    return room(mix(1.3, (0, decay(sine(slide(120, 48, 0.35), 0.35), 0.25), 1), (0.02, skid, 0.9), (0.55, decay(band(noise(0.3), 100, 700), 0.15), 0.4)), 0.6, 0.18)


def pier_wheel_rung():
    """A hand or a shoe on an old rung."""
    return room(mix(0.4, (0, ring(170, WOOD, 0.2), 1), (0.01, decay(band(noise(0.15), 200, 1500), 0.05), 0.5)), 0.4, 0.15)


def loop_pier_wheel_clockwork():
    """The works that turn the lamp."""
    t = times(5)
    out = band(noise(5), 100, 500) * 0.05
    for i in range(20):
        tick = decay(band(noise(0.08), 1400 if i % 2 else 1000, 5200), 0.03)
        at = int((0.05 + i * 0.25) * RATE)
        out[at:at + len(tick)] += tick[:len(out) - at]
    return seamless(out)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
