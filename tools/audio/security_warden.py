#!/usr/bin/env python3
"""Makes the sounds of the warden's rooms on the security floor.

  tools/audio/security_warden.py                         Make whatever is missing
  tools/audio/security_warden.py security_warden_tick    Make these again
"""
import sys

from synth import *


def security_warden_tick():
    return mix(0.08, (0, ring(3100, METAL, 0.05), 0.5), (0, decay(band(noise(0.03), 1800, 7000), 0.008), 1))


def security_warden_catch():
    return mix(0.35, (0, ring(640, METAL, 0.2), 0.7), (0, decay(band(noise(0.05), 300, 3000), 0.02), 1), (0.05, ring(410, METAL, 0.25), 0.6))


def security_warden_bolts():
    parts = [(0.0, ring(300, METAL, 0.4), 0.6)]
    for i in range(3):
        parts += [(0.16 + 0.11 * i, ring(190 + 14 * i, METAL, 0.4), 0.9), (0.16 + 0.11 * i, decay(band(noise(0.1), 120, 1600), 0.05), 1.0)]
    return room(mix(1.0, *parts), 0.6, 0.2)


def security_warden_whistle():
    """Somebody blows down the speaking tube."""
    t = times(1.1)
    breath = band(noise(1.1), 1500, 5000) * 0.35
    tone = sine(1480 + 40 * np.sin(2 * np.pi * 23 * t) - 160 * np.exp(-t / 0.05), 1.1) + 0.3 * sine(2965, 1.1)
    return room(shape((tone * 0.8 + breath) * (0.75 + 0.25 * np.sin(2 * np.pi * 23 * t)), 0.05, 0.25), 0.7, 0.35)


def security_warden_bird():
    """A clockwork bird: gears, and a tune cut in tin."""
    parts = [(0.045 * i, decay(band(noise(0.02), 2500, 8000), 0.005), 0.10) for i in range(150)]
    at = 0.3
    for low, high, long in [(2600, 3500, .16), (3500, 2900, .14), (2600, 3500, .16), (3500, 2900, .3), (3100, 3900, .1), (3100, 3900, .1), (3100, 3900, .1),
                            (3900, 2500, .45), (2500, 2500, .12), (2800, 2800, .12), (3300, 3300, .12), (3750, 3750, .4), (3300, 2500, .5)]:
        t = times(long)
        pitch = slide(low, high, long) + 90 * np.sin(2 * np.pi * 26 * t)
        parts.append((at, shape(sine(pitch, long) + 0.2 * sine(pitch * 2, long), 0.012, 0.04), 0.7))
        at += long + 0.09
    parts.append((at + 0.5, ring(1200, METAL, 0.2), 0.3))
    return room(mix(6.9, *parts), 0.5, 0.18)


def security_warden_wind():
    return mix(0.9, *[(0.07 * i, mix(0.06, (0, ring(1500 + 30 * i, METAL, 0.05), 0.4), (0, decay(band(noise(0.03), 900, 5000), 0.01), 1)), 0.8) for i in range(12)])


def loop_security_warden_music_box():
    """A slow waltz that never quite gets home."""
    beat = 0.46
    tune = [76, None, 72, 74, None, 71, 72, None, 69, 71, None, None, 69, None, 72, 71, None, 67, 69, None, 65, 64, None, None,
            76, None, 72, 74, None, 77, 76, None, 72, 74, None, None, 72, None, 69, 71, None, 68, 69, None, 64, 66, None, None]
    base = [57, 55, 53, 52, 53, 48, 50, 52] * 2
    comb = [(1, 1, 1.4), (2.0, 0.25, 0.7), (5.4, 0.22, 0.18), (9.1, 0.08, 0.08)]
    length = beat * len(tune)
    parts = []
    for i, note in enumerate(tune):
        if note:
            parts.append((i * beat + dice.uniform(0, 0.015), ring(hertz(note + 12), comb, 1.5), 0.6))
        if i % 3:
            low = base[i // 3]
            parts.append((i * beat + 0.01, ring(hertz(low + (16 if i % 3 == 1 else 19)), comb, 1.0), 0.18))
        else:
            parts.append((i * beat, ring(hertz(base[i // 3] + 12), comb, 1.4), 0.35))
    parts += [(i * beat / 3, decay(band(noise(0.015), 2500, 7000), 0.004), 0.03) for i in range(len(tune) * 3)]
    return echo_loop(mix(length, *parts), 0.6, 0.15)


def loop_security_warden_belt():
    """The hiss and turn of a dictation belt."""
    x = band(noise(5.0), 500, 6000) * 0.4 + band(noise(5.0), 60, 200) * 0.5
    t = times(5.0)
    x *= 1 + 0.35 * np.sin(2 * np.pi * 1.25 * t)
    return seamless(x, 1.0)


def security_warden_kazoo():
    parts = []
    for i, note in enumerate((67, 67, 74, 71, 67)):
        f = hertz(note)
        t = times(0.26)
        x = np.sign(np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 6 * t))) * 0.5 + 0.3 * np.sin(2 * np.pi * f * 2 * t)
        parts.append((0.24 * i, shape(band(x, 400, 5000), 0.02, 0.05), 0.8))
    return mix(1.35, *parts)


def security_warden_teeth():
    return mix(1.8, *[(0.075 * i, mix(0.06, (0, ring(1900 + 200 * (i % 2), WOOD, 0.05), 1), (0, decay(band(noise(0.03), 1500, 6000), 0.008), 0.6)), 1 - 0.03 * i) for i in range(23)])


def security_warden_laugh():
    """A laughing bag with a flat battery."""
    parts = []
    for i in range(9):
        f = 300 * (1 - 0.055 * i)
        t = times(0.13 + 0.012 * i)
        x = sum(np.sin(2 * np.pi * f * h * t) / h for h in range(1, 12))
        parts.append((0.17 * i + 0.012 * i * i, shape(band(x, 500, 2600), 0.02, 0.06), 0.8))
    return mix(3.0, *parts)


def security_warden_flap():
    return mix(0.6, (0, decay(band(noise(0.12), 200, 2500), 0.05), 0.8), (0.1, ring(520, METAL, 0.3), 0.5), (0.3, band(noise(0.28), 300, 1200) * np.linspace(1, 0, int(0.28 * RATE)), 0.4))


def security_warden_creak():
    t = times(0.8)
    return shape(band(np.sign(np.sin(2 * np.pi * np.cumsum(38 + 30 * np.sin(2 * np.pi * 0.7 * t)) / RATE)), 300, 2200) * (0.4 + 0.6 * np.sin(np.pi * t / 0.8)), 0.05, 0.2)


QUIET = {"security_warden_tick": 0.4, "loop_security_warden_belt": 0.3}


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if name.startswith(("security_", "loop_security_")) and callable(made)]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
