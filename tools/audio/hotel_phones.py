#!/usr/bin/env python3
"""Makes the sounds of the hotel's telephones, switchboard and office.

  tools/audio/hotel_phones.py              Make whatever is missing
  tools/audio/hotel_phones.py hotel_ring   Make these again
"""
import sys

from synth import *


def hotel_ring():
    """Two brass gongs with a clapper between them: one long ring."""
    x = silence(2.4)
    for i in range(34):
        x += mix(2.4, (i * 0.042, ring(1240 if i % 2 else 1490, [(1, 1, .5), (2.1, .5, .3), (3.4, .3, .16), (5.2, .2, .08)], 0.7), 0.35 + 0.1 * dice.random()),
                 (i * 0.042, decay(band(noise(0.02), 1500, 7000), 0.008), 0.25))
    return shape(x, 0.002, 0.3)


def hotel_ringback():
    """What the caller hears while a telephone rings."""
    t = times(1.6)
    x = (np.sin(2 * np.pi * 420 * t) + np.sin(2 * np.pi * 460 * t)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 20 * t)))
    return shape(band(x, 300, 2600) + band(noise(1.6), 400, 3000) * 0.05, 0.05, 0.15)


def hotel_receiver_up():
    return mix(0.4, (0, decay(band(noise(0.05), 500, 4000), 0.02), 1), (0.05, ring(620, WOOD, 0.2), 0.7), (0.12, ring(2300, METAL, 0.2), 0.25))


def hotel_receiver_down():
    return mix(0.5, (0, ring(420, WOOD, 0.2), 1), (0.01, decay(band(noise(0.06), 300, 3000), 0.03), 1), (0.03, ring(1490, METAL, 0.4), 0.3))


def hotel_dial():
    """The dial running back, one click a step."""
    x = band(noise(1.0), 900, 4500) * 0.07
    x += mix(1.0, *[(i * 0.09, decay(band(noise(0.03), 700, 5000), 0.012), 0.9) for i in range(11)])
    return shape(x, 0.01, 0.05)


def hotel_plug():
    return mix(0.35, (0, decay(band(noise(0.04), 900, 6000), 0.012), 0.8), (0.03, ring(540, WOOD, 0.15), 1), (0.035, ring(1900, METAL, 0.2), 0.35))


def hotel_unplug():
    return mix(0.35, (0, ring(760, WOOD, 0.12), 0.8), (0.0, decay(band(noise(0.08), 1200, 7000), 0.03), 0.7), (0.2, ring(300, WOOD, 0.15), 0.7))


def hotel_relay():
    return mix(0.35, (0, decay(band(noise(0.02), 1800, 9000), 0.006), 1), (0.004, ring(2600, METAL, 0.1), 0.3),
               (0.09, decay(band(noise(0.02), 1500, 8000), 0.006), 0.8), (0.13, decay(band(noise(0.02), 1800, 9000), 0.005), 0.6), (0.24, decay(band(noise(0.02), 1300, 7000), 0.006), 0.7))


def hotel_flag():
    """A shutter dropping on the annunciator, and its one small bell."""
    return mix(1.3, (0, decay(band(noise(0.03), 900, 6000), 0.01), 0.7), (0.05, ring(700, WOOD, 0.1), 0.6), (0.06, ring(1750, GLASS, 1.1), 0.8), (0.2, ring(1750, GLASS, 1.0), 0.5))


def hotel_tumbler():
    return mix(0.08, (0, decay(band(noise(0.03), 2500, 9000), 0.006), 1))


def hotel_safe():
    """The bolts going back."""
    return mix(1.2, (0, decay(band(noise(0.1), 200, 1800), 0.05), 1), (0.12, ring(180, METAL, 0.6), 0.9), (0.4, decay(band(noise(0.4), 120, 900), 0.35), 0.5), (0.8, ring(130, METAL, 0.4), 0.8))


def hotel_slide():
    """A wooden drawer."""
    x = band(noise(0.55), 250, 1800) * np.linspace(0.3, 1, int(0.55 * RATE)) * (0.7 + 0.3 * band(noise(0.55), high=20) * 5)
    return mix(0.7, (0, shape(x, 0.05, 0.05), 0.5), (0.5, ring(260, WOOD, 0.15), 1))


def hotel_owl():
    """A forest at night, down a telephone."""
    seconds = 9.0
    wind = band(noise(seconds), 200, 900) * (0.6 + 6 * np.abs(band(noise(seconds), high=0.6)))
    parts = [(0, shape(wind, 1.0, 1.5), 0.5)]
    for start in (2.2, 6.0):
        for at, long, loud in ((0, .22, .7), (.55, .2, .5), (.8, .2, .55), (1.15, .75, 1)):
            t = times(long)
            hoot = np.sin(2 * np.pi * (385 + 14 * np.sin(np.pi * t / long)) * t) + 0.18 * np.sin(2 * np.pi * 770 * t)
            parts.append((start + at, shape(hoot, 0.05, 0.1), loud * 0.5))
    return band(room(mix(seconds, *parts), 1.2, 0.5, 2500, tail=False), 250, 3000)


def hotel_line():
    """An open line: hum, and very distant other people."""
    t = times(4)
    x = 0.25 * np.sin(2 * np.pi * 120 * t) + band(noise(4), 500, 3000) * 0.3
    talk = band(noise(4), 400, 1200) * np.clip(band(noise(4), high=5) * 14, 0, 1)
    return shape(band(x + talk * 0.5, 250, 3000), 0.3, 0.6)


def loop_hotel_spool():
    t = times(4)
    x = 0.4 * np.sin(2 * np.pi * 60 * t) + 0.2 * np.sin(2 * np.pi * 180 * t)
    return x + seamless(band(noise(5), 600, 3500), 1.0) * (0.5 + 0.15 * np.sin(2 * np.pi * 1.5 * t))


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("hotel_", "loop_")) and getattr(made, "__module__", "") == "__main__"]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.6)
            print("made", name)


if __name__ == "__main__":
    main()
