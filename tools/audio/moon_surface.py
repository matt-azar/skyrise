#!/usr/bin/env python3
"""Makes the sounds of the Moon's surface around the base on level 69.

  tools/audio/moon_surface.py                              Make whatever is missing
  tools/audio/moon_surface.py moon_surface_earthrise       Make these again
"""
import sys

from synth import *


def note(name):
    step = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}[name[0]] + (1 if "#" in name else 0)
    return 440 * 2 ** ((step + 12 * (int(name[-1]) - 4)) / 12)


def moon_surface_earthrise():
    """She comes up: slow chords on something between strings and wet glasses, and a few bells."""
    long = 54
    out = silence(long)
    chords = [(0, 11, "D2 A2 D3 F#3", 0.55), (8, 11, "B1 F#2 D3 A3", 0.65), (16, 11, "G1 D3 B3 F#4", 0.8), (24, 10, "E2 B2 G3 D4 F#4", 0.9),
              (31, 9, "A1 E3 A3 D4 E4", 0.95), (37, 17, "D2 A2 F#3 A3 E4 F#4 D5", 1.15)]
    for start, seconds, names, loud in chords:
        t = times(seconds)
        swell = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 1.1
        for k, name in enumerate(names.split()):
            f = note(name)
            x = silence(seconds)
            for apart in (-1.0, 0.0, 1.0):
                wobble = f * (1 + 0.0011 * apart + 0.0013 * np.sin(2 * np.pi * (0.21 + 0.05 * k) * t + k + apart))
                for h, w in ((1, 1.0), (2, 0.34), (3, 0.16), (4, 0.05), (5, 0.03)):
                    if f * h < 5000:
                        x += np.sin(2 * np.pi * h * np.cumsum(wobble) / RATE + k * h + apart) * w
            x *= swell * loud * (0.23 if k == 0 else 0.14) * min(1.0, 330 / f) ** 0.35
            i = int(start * RATE)
            n = min(len(x), len(out) - i)
            out[i:i + n] += x[:n]
    for at, name, loud in ((18.5, "F#5", 0.10), (21, "A5", 0.09), (25.5, "B5", 0.11), (28, "D6", 0.08), (32.5, "E6", 0.09), (37.2, "F#6", 0.13), (39.6, "D6", 0.09), (42.3, "A5", 0.08), (46, "F#5", 0.05)):
        bell = ring(note(name), [(1, 1, 3.4), (2.0, 0.3, 2.0), (3.01, 0.12, 1.1), (5.4, 0.04, 0.5)], 5)
        i = int(at * RATE)
        n = min(len(bell), len(out) - i)
        out[i:i + n] += bell[:n] * loud
    out = room(out, 3.6, 0.55, 3800, tail=False)
    return shape(out, 2.5, 6)


def loop_moon_surface_radio():
    """An open channel with nobody on it."""
    x = band(noise(9), 500, 3000) * 0.4
    t = times(9)
    x *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.37 * t) * np.sin(2 * np.pi * 0.23 * t)
    x += np.sin(2 * np.pi * (930 + 60 * np.sin(2 * np.pi * 0.11 * t)) * t) * 0.02
    for _ in range(14):
        i = dice.integers(0, len(x) - 4000)
        x[i:i + 2000] += decay(band(noise(2000 / RATE), 900, 4000), 0.02) * dice.uniform(0.3, 0.9)
    return seamless(x)


def moon_surface_lid():
    """Wicker."""
    parts = [(0.02 + 0.5 * k / 22 + dice.uniform(0, 0.02), decay(band(noise(0.05), 700, 3800), 0.02), dice.uniform(0.2, 0.8)) for k in range(22)]
    return mix(0.9, *parts, (0.62, decay(band(noise(0.2), 120, 900), 0.09), 1.2))


def moon_surface_clap():
    """A clapper board, through the soles of the boots."""
    return mix(0.5, (0.0, ring(620, WOOD, 0.4, 0.02), 1.0), (0.0, decay(noise(0.1), 0.02), 0.9))


def loop_moon_surface_camera():
    """Film running through a camera at twenty-four frames a second."""
    long = 5.0
    parts = []
    for k in range(int(long * 24)):
        parts += [(k / 24, decay(band(noise(0.03), 900, 5200), 0.010), 0.55), (k / 24 + 0.017, decay(band(noise(0.03), 300, 1800), 0.014), 0.5)]
    x = mix(long, *parts) + band(noise(long), 120, 700) * 0.12
    return seamless(x, 0.5)


def moon_surface_breaker():
    """A large switch thrown, and lamps warming."""
    return mix(1.4, (0, decay(band(noise(0.1), 200, 3000), 0.04), 1.2), (0.0, ring(180, METAL, 0.5), 0.5), (0.1, shape(sine(120, 1.2) + 0.4 * sine(240, 1.2), 0.3, 0.7), 0.12))


def moon_surface_wheel():
    """A hatch wheel that won't turn."""
    x = band(noise(1.1), 200, 1500) * np.abs(np.sin(np.linspace(0, 40, int(1.1 * RATE)))) ** 3
    return mix(1.8, (0, shape(x, 0.1, 0.3), 0.6), (1.05, ring(96, METAL, 0.7), 0.9))


def moon_surface_knock():
    """Knuckles in a glove on thick iron."""
    return mix(1.6, *[(0.38 * k, ring(74, [(1, 1, 0.4), (2.3, 0.4, 0.2), (3.9, 0.2, 0.1)], 0.8), 1.0) for k in range(3)])


def moon_surface_answer():
    """The same from below, slower, and one more."""
    return mix(3.2, *[(0.62 * k, room(ring(58, [(1, 1, 0.5), (2.3, 0.3, 0.2)], 0.8), 0.7, 0.6, 700), 1.0) for k in range(4)])


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("moon_surface_", "loop_moon_surface_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.6)
            print("made", name)


if __name__ == "__main__":
    main()
