#!/usr/bin/env python3
"""Makes the sounds of the tiring house, where the company keeps the play, in art/sounds.

  tools/audio/rome_tiring.py          Make whatever is missing
  tools/audio/rome_tiring.py NAME     Make these again, without the "rome_tiring_"

The shout of the crowd needs the voice that tools/audio/voices.py uses: it is one woman, nine times.
"""
import os
import sys
from pathlib import Path

from synth import *

P = "rome_tiring_"


def wood(pitch, loud=1.0, length=0.35):
    return ring(pitch, [(1, 1, 0.09), (2.7, 0.5, 0.05), (5.1, 0.3, 0.03)], length) * loud + mix(length, (0, decay(band(noise(0.04), 500, 5000), 0.012), 0.5 * loud))


def wood_0(): return room(mix(0.5, (0, wood(210), 1), (0.05, wood(260), 0.35)), 0.3, 0.2)
def wood_1(): return room(mix(0.5, (0, wood(330), 1), (0.07, wood(300), 0.4)), 0.3, 0.2)
def wood_2(): return room(mix(0.8, (0, wood(180), 1), (0.09, wood(250), 0.5), (0.17, wood(210), 0.3), (0.23, wood(290), 0.15)), 0.3, 0.2)


def drawer():
    slide_ = shape(band(noise(0.4), 250, 1900), 0.05, 0.25) * np.interp(times(0.4), [0, 0.2, 0.4], [0.5, 1, 0.3])
    return room(mix(0.6, (0, slide_, 0.5), (0.34, wood(240), 0.9)), 0.3, 0.15)


def wind():
    """The roll of scenery going round: a wooden ratchet, and canvas."""
    out = mix(1.9, (0, shape(band(noise(1.9), 120, 900), 0.2, 0.5), 0.35))
    at, k = 0.1, 0
    while at < 1.75:
        out = mix(1.9, (0, out, 1), (at, wood(420 + 40 * (k % 3), 1, 0.12), 0.55))
        at += 0.075 + 0.05 * abs(at - 0.95)
        k += 1
    return room(out, 0.3, 0.15)


def tin():
    """A sheet of tin held by the top and shaken."""
    n = 3.2
    t = times(n)
    wobble = 1 + 0.35 * np.sin(2 * np.pi * 5.2 * t) + 0.2 * np.sin(2 * np.pi * 8.1 * t + 1)
    x = band(noise(n), 45, 260) * 1.6
    for f in (71, 103, 148, 211, 287, 402, 561):
        x = x + np.sin(2 * np.pi * np.cumsum(f * (1 + 0.02 * np.sin(2 * np.pi * 5.2 * t + f))) / RATE + 2.5 * band(noise(n), 5, 60)) * (60 / f) ** 0.6 * 0.5
    x = x * wobble * np.interp(t, [0, 0.12, 0.9, 1.6, n], [0, 1, 0.75, 0.35, 0])
    return room(x, 1.0, 0.3, 2500)


def shout():
    from kokoro_onnx import Kokoro
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    voice = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin"))
    length = 3.4
    out = silence(length)
    for k in range(9): # Everybody in Rome is Ivy.
        x, rate = voice.create("We will be satisfied! Let us be satisfied!", voice="bf_alice", speed=0.95 + 0.06 * (k % 4), lang="en-gb")
        pitch = 0.78 + 0.065 * k
        x = np.interp(np.arange(0, len(x), pitch * rate / RATE), np.arange(len(x)), x)
        out = mix(length, (0, out, 1), (0.05 * k + dice.uniform(0, 0.25), shape(x[: int(2.9 * RATE)], 0.02, 0.4), dice.uniform(0.6, 1)))
    return shape(room(band(out, 180, 1500), 1.6, 0.6, 1800), 0.05, 0.8)


def clock(): return room(ring(392, [(1, 1, 1.4), (2.01, 0.6, 0.9), (2.98, 0.5, 0.6), (4.2, 0.3, 0.3), (5.4, 0.2, 0.2)], 1.8, 0.002), 0.8, 0.25)
def stab(): return room(mix(0.4, (0, decay(band(noise(0.14), 120, 900), 0.06), 1.3), (0.03, wood(150, 1, 0.2), 0.7)), 0.3, 0.15)
def tear(): return shape(band(noise(0.8), 1500, 9000), 0.02, 0.15) * np.interp(times(0.8), np.arange(0, 0.81, 0.02), dice.uniform(0.2, 1, 41))


def quill():
    out = silence(1.0)
    for at in (0.0, 0.16, 0.3, 0.52, 0.7):
        out = mix(1.0, (0, out, 1), (at, shape(band(noise(0.12), 2500, 9000), 0.02, 0.06), dice.uniform(0.5, 1)))
    return out


def drum():
    hit = lambda loud: (decay(sine(slide(130, 82, 0.5, 0.4), 0.5), 0.35) + decay(band(noise(0.5), 200, 2600), 0.09) * 0.5) * loud
    return room(mix(2.4, *[(at, hit(1), loud) for at, loud in ((0, 1), (0.4, 0.55), (0.6, 0.55), (0.8, 1), (1.2, 0.5), (1.4, 0.5), (1.6, 1))]), 0.7, 0.25)


NOTES = (55, 57, 60, 62, 64, 67, 69, 72)


def lute_note(note, seconds=1.8):
    x = pluck(note, seconds, 0.8)
    y = pluck(note + 12, seconds, 0.3) # A course is two strings, and these are not quite together.
    n = max(len(x), len(y))
    return room(band(np.pad(x, (0, n - len(x))) + np.roll(np.pad(y, (0, n - len(y))), 260), 90, 5200), 0.5, 0.2)


def lute():
    """The boy's sleepy tune, our own, stopping before the end."""
    out = silence(4.6)
    for at, k in ((0, 4), (0.45, 3), (0.9, 2), (1.35, 3), (1.8, 1), (2.4, 0), (3.1, 2)):
        out = mix(4.6, (0, out, 1), (at, lute_note(NOTES[k])[: int(1.8 * RATE)], 0.8))
    return shape(out, 0.005, 0.6)


def hooves():
    """Two halves of a coconut."""
    out, at = silence(2.4), 0.0
    while at < 2.2:
        for d, f in ((0, 620), (0.09, 520), (0.18, 700)):
            out = mix(2.4, (0, out, 1), (at + d, ring(f, [(1, 1, 0.05), (1.9, 0.5, 0.03)], 0.12), dice.uniform(0.6, 1)))
        at += 0.38
    return room(out, 0.4, 0.2)


def clash(): return room(ring(1370, [(1, 1, 0.5), (1.47, 0.8, 0.35), (2.3, 0.7, 0.25), (3.7, 0.4, 0.15)], 0.9, 0.004) + mix(0.9, (0, decay(band(noise(0.08), 2000, 10000), 0.03), 1)), 0.4, 0.2)


def clap():
    """One person, in no hurry."""
    out = silence(3.2)
    for k, at in enumerate((0.1, 0.62, 1.12, 1.66, 2.3)):
        out = mix(3.2, (0, out, 1), (at, decay(band(noise(0.1), 700, 3200), 0.035), 1 - k * 0.15))
    return room(out, 0.9, 0.35)


def mutter(pitch, seeds):
    """A wooden voice, saying nothing in particular."""
    dice2 = np.random.default_rng(seeds)
    n = 1.3
    t = times(n)
    f = np.interp(t, np.linspace(0, n, 8), pitch * dice2.uniform(0.85, 1.2, 8))
    buzz = sum(np.sin(2 * np.pi * np.cumsum(f * k) / RATE) / k for k in range(1, 12))
    formant = np.interp(t, np.linspace(0, n, 12), dice2.uniform(0, 1, 12))
    x = band(buzz, 250, 800) * (1 - formant) + band(buzz, 700, 1900) * formant
    return x * np.clip(np.sin(2 * np.pi * 3.6 * t + 0.5), 0.05, 1) * np.interp(t, [0, 0.05, 1.05, n], [0, 1, 0.8, 0])


def mutter_0(): return mutter(108, 1)
def mutter_1(): return mutter(142, 2)
def mutter_2(): return mutter(205, 3)


def whisper(seeds):
    dice2 = np.random.default_rng(seeds)
    n = 1.7
    t = times(n)
    x = band(noise(n), 1200, 6500) * np.interp(t, np.linspace(0, n, 17), np.clip(dice2.uniform(-0.3, 1, 17), 0.04, 1))
    return shape(x, 0.05, 0.3)


def whisper_0(): return whisper(1)
def whisper_1(): return whisper(2)
def whisper_2(): return whisper(3)


def blade():
    """A blade sliding into its own handle."""
    return mix(0.5, (0, shape(band(noise(0.16), 2500, 9000), 0.01, 0.05), 0.6), (0.15, ring(2100, [(1, 1, 0.05), (1.7, 0.6, 0.04)], 0.2), 0.8), (0.17, wood(500, 1, 0.12), 0.5))


def blade_out(): return mix(0.4, (0, ring(1500, [(1, 1, 0.12), (2.3, 0.6, 0.06)], 0.35), 0.7), (0, shape(band(noise(0.1), 3000, 9000), 0.005, 0.05), 0.5))
def pop(): return room(mix(0.7, (0, decay(band(noise(0.2), 100, 1500), 0.05), 1.4), (0.05, shape(band(noise(0.5), 400, 2500), 0.01, 0.4) * np.interp(times(0.5), np.arange(0, 0.51, 0.05), dice.uniform(0.1, 1, 11)), 0.5)), 0.3, 0.15)
def squeak(): return sine(np.interp(times(0.4), [0, 0.12, 0.25, 0.4], [600, 1250, 900, 500]), 0.4) * np.interp(times(0.4), [0, 0.03, 0.3, 0.4], [0, 1, 0.7, 0])
def cloth(): return shape(band(noise(0.7), 300, 3500), 0.08, 0.35) * np.interp(times(0.7), [0, 0.15, 0.3, 0.45, 0.7], [0.4, 1, 0.5, 0.8, 0.1])
def staff(): return room(wood(120, 1, 0.5), 0.5, 0.3)


def press():
    """The bar of a hand press pulled over and let back."""
    creak = sine(np.interp(times(0.7), [0, 0.3, 0.7], [170, 240, 190]), 0.7) * band(noise(0.7), 10, 60) * 6
    return room(mix(1.9, (0, shape(creak, 0.05, 0.1), 0.6), (0.62, wood(95, 1, 0.5), 1.3), (0.62, decay(band(noise(0.2), 100, 900), 0.08), 0.8), (1.2, shape(creak[::-1], 0.05, 0.2), 0.35), (1.7, wood(170), 0.6)), 0.4, 0.2)


def ink(): return shape(band(noise(0.5), 500, 3000), 0.05, 0.2) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * times(0.5)))
def lid(): return room(mix(1.0, (0, shape(sine(np.interp(times(0.6), [0, 0.6], [210, 330]), 0.6) * band(noise(0.6), 8, 40) * 5, 0.05, 0.1), 0.6), (0.62, wood(130), 1)), 0.4, 0.2)
def bell(): return ring(3150, [(1, 1, 0.5), (1.52, 0.6, 0.3), (2.4, 0.3, 0.2)], 0.8, 0.003) * 0.6 + mix(0.8, (0.17, ring(3150, [(1, 1, 0.4), (1.52, 0.6, 0.3)], 0.6), 0.5))
def tick(): return wood(900, 1, 0.1)
def pound(): return room(mix(0.4, (0, decay(sine(slide(240, 120, 0.2), 0.2), 0.08), 1), (0, decay(band(noise(0.1), 300, 2500), 0.03), 0.6)), 0.3, 0.15)


MADE = {k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and v.__code__.co_argcount == 0}
for i, note in enumerate(NOTES):
    MADE[f"note_{i}"] = lambda note=note: lute_note(note)
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{P}{name}.ogg").exists():
        save(P + name, MADE[name](), peak=0.7)
        print(name)
