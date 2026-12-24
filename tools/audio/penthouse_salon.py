#!/usr/bin/env python3
"""Makes the sounds of the penthouse's salon. Needs numpy, scipy, soundfile and ffmpeg."""
from synth import *


def loop_penthouse_fire():
    """A gas fire: a soft steady roar, with small cracks from the logs."""
    x = band(noise(9), 60, 420) * 0.5 + band(noise(9), 900, 3200) * 0.05
    x *= 1 + 0.35 * band(noise(9), high=3) / 0.012 * 0.2
    for _ in range(46):
        crack = decay(band(noise(0.06), dice.uniform(900, 2200), 7000), dice.uniform(0.008, 0.03), 0.0005)
        i = int(dice.uniform(0, 8.8) * RATE)
        x[i:i + len(crack)] += crack * dice.uniform(0.2, 1.1)
    return seamless(x)


def penthouse_fire_light():
    """Gas catching: a tick, then a soft thump of air."""
    puff = band(noise(0.9), 40, 380) * np.exp(-((times(0.9) - 0.16) / 0.13) ** 2)
    return mix(1.3, (0, ring(2600, METAL, 0.1), 0.3), (0.13, ring(2500, METAL, 0.1), 0.3), (0.25, puff, 1.6), (0.35, shape(band(noise(0.9), 60, 500), 0.05, 0.7), 0.25))


def loop_penthouse_shade():
    """An old electric motor behind the wall, turning a long roller."""
    t = times(4)
    hum = sum(np.sin(2 * np.pi * 118 * k * t + 0.3 * np.sin(2 * np.pi * 3 * t)) / k for k in (1, 2, 3, 5))
    cloth = band(noise(4), 700, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * 1.5 * t) ** 2)
    ticks = silence(4)
    for i in range(32):
        tick = ring(900, WOOD, 0.05)
        start = int(i * RATE / 8)
        ticks[start:start + len(tick)] += tick * 0.25
    return seamless(hum * 0.16 + cloth * 0.22 + ticks[:len(hum)], 1.0)


def penthouse_clock_tick():
    return mix(0.35, (0, ring(1150, WOOD, 0.12), 1), (0.012, ring(2700, METAL, 0.08), 0.25), (0, ring(190, WOOD, 0.3), 0.8))


def penthouse_clock_wind():
    """Eleven clicks of a ratchet, slowing as the spring tightens."""
    parts, at = [], 0.0
    for i in range(11):
        parts.append((at, ring(1500 + 40 * i, WOOD, 0.08), 0.8))
        parts.append((at + 0.01, ring(3300, METAL, 0.1), 0.18))
        at += 0.085 + 0.007 * i
    return mix(1.7, *parts)


def penthouse_clock_strike():
    """One low note on a coiled gong. There should have been more."""
    return room(ring(174, [(1, 1, 3.2), (2.76, 0.5, 1.6), (5.4, 0.25, 0.7), (8.9, 0.1, 0.2)], 3.6), 1.0, 0.2)


def penthouse_piano_lid():
    """The long lid settling on its rim."""
    knock = ring(92, [(1, 1, 0.5), (2.3, 0.5, 0.2), (3.9, 0.3, 0.08)], 0.7)
    strings = sum(ring(p, [(1, 1, 1.6), (2, 0.4, 0.9)], 1.8) for p in (65, 98, 131, 165, 196, 247)) * 0.05
    return room(mix(1.9, (0, knock, 1), (0.02, band(noise(0.1), 200, 1800) * np.exp(-times(0.1) * 60), 0.5), (0.02, strings, 1)), 0.6, 0.15)


def penthouse_umbrella():
    """Up it goes."""
    whoosh = band(noise(0.35), 250, 2200) * np.sin(np.pi * times(0.35) / 0.35) ** 2
    snap = decay(band(noise(0.15), 500, 5000), 0.05)
    return mix(0.7, (0, whoosh, 0.6), (0.24, snap, 1), (0.25, ring(1900, METAL, 0.15), 0.3))


def penthouse_pen():
    """A name in ink: short scratches of a nib."""
    x = silence(1.1)
    for i in range(9):
        n = int(dice.uniform(0.05, 0.11) * RATE)
        stroke = band(dice.uniform(-1, 1, n), 1800, 6500) * np.sin(np.pi * np.arange(n) / n)
        at = int((0.05 + i * 0.105) * RATE)
        x[at:at + n] += stroke * dice.uniform(0.5, 1)
    return x


def penthouse_switch():
    """A heavy Bakelite and brass switch."""
    return mix(0.25, (0, ring(480, WOOD, 0.12), 1), (0.004, ring(2100, METAL, 0.1), 0.3), (0.045, ring(620, WOOD, 0.08), 0.5))


if __name__ == "__main__":
    for make, loud in ((loop_penthouse_fire, 0.5), (penthouse_fire_light, 0.7), (loop_penthouse_shade, 0.45), (penthouse_clock_tick, 0.5), (penthouse_clock_wind, 0.5),
                       (penthouse_clock_strike, 0.7), (penthouse_piano_lid, 0.7), (penthouse_umbrella, 0.6), (penthouse_pen, 0.4), (penthouse_switch, 0.6)):
        save(make.__name__, make(), loud)
