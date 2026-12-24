#!/usr/bin/env python3
"""Makes the sounds of the machines in the Heavens, level 34, in art/sounds.

  tools/audio/rome_heavens.py          Make whatever is missing
  tools/audio/rome_heavens.py NAME     Make these again
"""
import sys

import soundfile

from synth import *

VOICES = OUT.parent / "voices" / "rome_heavens"


def wander(seconds, low, high, every):
    """A slow random line between two values."""
    n = int(seconds / every) + 2
    return np.interp(times(seconds), np.arange(n) * every, dice.uniform(low, high, n))


def knock(pitch, seconds=0.5):
    return ring(pitch, WOOD, seconds) + decay(band(noise(seconds), 80, 900), 0.05) * 0.7


def loop_rome_heavens_roll():
    """An iron ball in a wooden trough: a deep rumble with the ball's own turning in it."""
    low = band(noise(5), 32, 150) * 2.6 * wander(5, 0.6, 1, 0.09)
    mid = band(noise(5), 180, 620) * 0.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 7.5 * times(5)) ** 2)
    grain = silence(5)
    for _ in range(70):
        grain = mix(5, (0, grain, 1), (dice.uniform(0, 4.9), knock(dice.uniform(120, 260), 0.1), dice.uniform(0.03, 0.12)))
    return seamless(low + mid + grain, 0.8)


def rome_heavens_step():
    """The ball dropping from one trough to the next."""
    x = mix(2.4, (0, knock(74, 0.9), 1.4), (0.0, decay(band(noise(1.6), 30, 140), 0.9), 2.2), (0.13, knock(96, 0.5), 0.5), (0.21, knock(110, 0.4), 0.25))
    return room(x, 1.4, 0.4, 1200)


def rome_heavens_box():
    """And at last into the box at the bottom, lined with iron."""
    x = mix(3, (0, ring(82, METAL, 1.2), 0.5), (0, decay(band(noise(2.4), 26, 190), 1.5), 3), (0, knock(60, 0.9), 1.5), (0.17, ring(140, METAL, 0.5), 0.3), (0.3, knock(90), 0.4))
    return room(x, 1.8, 0.45, 1500)


def rome_heavens_sheet():
    """A copper sheet shaken by its lower edge."""
    out = silence(4)
    for pitch in (31, 47, 58, 73, 97, 118, 151, 203, 262, 340):
        wobble = pitch * (1 + 0.035 * np.sin(2 * np.pi * dice.uniform(3, 7) * times(4) + dice.uniform(0, 6)))
        out += sine(wobble, 4, dice.uniform(0, 6)) * wander(4, 0.1, 1, 0.07) * (70 / pitch) ** 0.35
    out += band(noise(4), 300, 3800) * wander(4, 0, 0.9, 0.05) * 1.4
    out *= np.interp(times(4), [0, 0.05, 0.6, 1.4, 4], [0, 1, 0.9, 0.45, 0])
    return shape(room(np.tanh(out * 0.5), 1.4, 0.3, 2500), 0.01, 1.0)


def loop_rome_heavens_wind():
    """Canvas dragged over a drum of slats: a howl that is mostly cloth."""
    t = times(10)
    howl = silence(10)
    for low, high, loud in ((170, 420, 1), (330, 760, 0.6), (620, 1500, 0.3)):
        pitch = wander(10, low, high, 1.1)
        x = noise(10)
        # A band that slides: cut in short pieces and laid over one another.
        n, hop = int(0.4 * RATE), int(0.2 * RATE)
        for i in range(0, len(x) - n, hop):
            f = pitch[i + hop]
            howl[i:i + n] += band(x[i:i + n], f * 0.88, f * 1.14) * np.hanning(n) * loud
    slats = band(noise(10), 500, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * 6.5 * t)) ** 3 * 0.16
    return seamless((howl * 1.5 + slats) * wander(10, 0.45, 1, 0.9), 1.5)


def loop_rome_heavens_rain():
    """Dried peas running down a long box, over pins."""
    seconds = 6.4 # Two tips of the box.
    out = band(noise(seconds), 1800, 9000) * 0.16
    for _ in range(2600):
        i = int(dice.uniform(0, seconds - 0.03) * RATE)
        tick = decay(band(noise(0.02), dice.uniform(900, 2400), 9500), dice.uniform(0.002, 0.008))
        out[i:i + len(tick)] += tick * dice.uniform(0.1, 0.7)
    out *= 0.35 + 0.65 * np.sin(np.pi * times(seconds) / 3.2) ** 2
    return seamless(np.concatenate([out, out[: int(0.6 * RATE)]]), 0.6)


def rome_heavens_flash():
    """Powdered resin thrown at a flame."""
    x = band(noise(1.1), 120, 5200) * np.interp(times(1.1), [0, 0.02, 0.09, 0.3, 1.1], [0, 0.6, 1, 0.35, 0])
    low = decay(band(noise(1.1), 40, 160), 0.35) * 1.6
    out = x + low
    for _ in range(30):
        out = mix(1.1, (0, out, 1), (dice.uniform(0.1, 0.9), decay(band(noise(0.03), 2000, 9000), 0.008), dice.uniform(0.1, 0.4)))
    return out


def rome_heavens_rope():
    """A rope pulled through a dry block."""
    x = band(noise(0.7), 700, 2600) * np.interp(times(0.7), [0, 0.1, 0.5, 0.7], [0, 0.4, 0.3, 0])
    squeal = sine(slide(520, 700, 0.5) * (1 + 0.02 * np.sin(2 * np.pi * 31 * times(0.5))), 0.5) * np.interp(times(0.5), [0, 0.1, 0.4, 0.5], [0, 0.12, 0.07, 0])
    return mix(0.8, (0, x, 0.6), (0.08, squeal, 1), (0.52, knock(210, 0.25), 0.5))


def rome_heavens_tick():
    return mix(0.25, (0, knock(420, 0.2), 0.8), (0.035, knock(560, 0.12), 0.35))


def rome_heavens_name():
    """A star being named: one small glass."""
    return shape(room(ring(1320, GLASS, 1.4) * 0.6 + ring(1980, GLASS, 1.4) * 0.3, 1.5, 0.4, 6000), 0.002, 0.8)


def rome_heavens_pole():
    """The northern star: the same glass, and a chord that does not move."""
    t = times(6)
    chord = sum(np.sin(2 * np.pi * f * t + p) * a for f, p, a in ((220, 0, 0.5), (330, 1, 0.4), (440.7, 2, 0.35), (660, 3, 0.2), (880.9, 0.5, 0.12)))
    chord *= np.interp(t, [0, 1.2, 3, 6], [0, 0.5, 0.45, 0])
    return room(mix(6, (0, ring(1760, GLASS, 2), 0.5), (0.25, ring(2640, GLASS, 2), 0.25), (0.1, chord, 0.6)), 2.2, 0.4, 5000)


def rome_heavens_comet():
    """Something long drawn up a wire."""
    t = times(4)
    rise = sum(sine(slide(f, f * 1.5, 4, 0.7) * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)), 4) * a for f, a in ((330, 0.5), (495, 0.3), (742, 0.15)))
    hiss = band(noise(4), 3000, 9000) * 0.12
    return room((rise * 0.4 + hiss) * np.interp(t, [0, 1.2, 2.8, 4], [0, 0.7, 1, 0]), 2, 0.4, 6000)


def loop_rome_heavens_nest():
    """Three or four young swallows, and long silences."""
    out = silence(14)
    for start in (0.6, 1.5, 4.8, 5.2, 9.7, 12.0):
        for i in range(int(dice.integers(3, 9))):
            pitch = dice.uniform(4200, 5600)
            chirp = sine(slide(pitch, pitch * dice.uniform(0.72, 1.2), 0.07), 0.07) * np.hanning(int(0.07 * RATE))
            out = mix(14, (0, out, 1), (start + i * dice.uniform(0.09, 0.14), chirp, dice.uniform(0.2, 0.9)))
    return out


def rome_heavens_plane():
    """One stroke of a plane along a plank."""
    x = band(noise(0.9), 900, 5200) * np.interp(times(0.9), [0, 0.07, 0.7, 0.82, 0.9], [0, 0.7, 1, 0.3, 0])
    return x * (0.75 + 0.25 * np.sin(2 * np.pi * 38 * times(0.9))) + mix(0.9, (0.0, knock(240, 0.2), 0.3), (0.78, knock(300, 0.1), 0.2))


def rome_heavens_lid():
    return mix(0.9, (0, ring(310, METAL, 0.8), 0.7), (0.09, ring(290, METAL, 0.6), 0.35), (0.15, ring(320, METAL, 0.4), 0.2))


def rome_heavens_thunk():
    return room(mix(1.0, (0, knock(88, 0.7), 1), (0.05, knock(130, 0.4), 0.4)), 0.8, 0.3, 1800)


def loop_rome_heavens_winch():
    """A wooden windlass: pawl on a ratchet, and the rope complaining."""
    out = band(noise(2.6), 200, 900) * 0.05 * wander(2.6, 0.5, 1, 0.1)
    for i in range(8):
        out = mix(2.6, (0, out, 1), (i * 0.3 + 0.02, knock(330 + 20 * (i % 3), 0.2), 0.7), (i * 0.3 + 0.16, band(noise(0.1), 600, 1600) * np.hanning(int(0.1 * RATE)), 0.12))
    return seamless(out, 0.2)


def loop_rome_heavens_pot():
    """A pot that is not quite boiling."""
    out = band(noise(6), 150, 700) * 0.1
    for _ in range(60):
        f, long = dice.uniform(160, 420), dice.uniform(0.04, 0.1)
        out = mix(6, (0, out, 1), (dice.uniform(0, 5.8), sine(slide(f, f * 1.9, long), long) * np.hanning(int(long * RATE)), dice.uniform(0.1, 0.5)))
    return seamless(out, 0.6)


def rome_heavens_bell():
    """The prompter's bell, once."""
    return shape(ring(1568, BELL, 1.6), 0.001, 0.6)


def rome_heavens_crowd():
    """Rome, shouting. All of it is one voice from tools/audio/voices.py, eighteen times over."""
    said, rate = soundfile.read(VOICES / "ivy_crowd.ogg")
    out = silence(6.5)
    for i in range(18):
        speed = rate / RATE * dice.uniform(0.84, 1.18)
        one = np.interp(np.arange(0, len(said) - 1, speed), np.arange(len(said)), said)
        out = mix(6.5, (0, out, 1), (abs(dice.normal(0, 0.3)) if i else 0, one, dice.uniform(0.3, 0.8)))
    murmur = band(noise(6.5), 200, 1100) * np.interp(times(6.5), [0, 0.5, 4, 6.5], [0.05, 0.3, 0.2, 0]) * wander(6.5, 0.4, 1, 0.12)
    return shape(room(out + murmur, 1.6, 0.4, 2600), 0.02, 1.0)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_heavens_", "loop_rome_heavens_"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
