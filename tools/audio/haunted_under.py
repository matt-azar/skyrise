#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's cellar: stone, bones, coal and the furnace.

  tools/audio/haunted_under.py            Make everything
  tools/audio/haunted_under.py chime bell Only these

The whispers are lines of speech with the voice taken out, so they need Kokoro
(see voices.py). Without it they are left as they are.
"""
import os
import sys
from pathlib import Path

from synth import *


def grind(seconds, low=60, high=900, grit=9):
    x = band(noise(seconds), low, high) * (0.55 + 0.45 * np.abs(band(noise(seconds), high=grit) * 30).clip(0, 1))
    return shape(x + 0.25 * band(noise(seconds), 1500, 5000) * (band(noise(seconds), high=25) * 14).clip(0, 1), 0.12, 0.25)


def thud(pitch=58, seconds=0.6):
    return decay(sine(slide(pitch * 1.7, pitch, seconds, 0.3), seconds), seconds * 0.6) + decay(band(noise(seconds), 80, 700), 0.09) * 0.7


def lid():
    """A stone lid pushed aside."""
    return room(mix(2.9, (0, grind(2.3), 0.9), (2.2, thud(), 1.0)), 1.0, 0.35)


def stone():
    """One block sliding in its wall."""
    return room(mix(1.4, (0, grind(0.8, 90, 1400), 0.8), (0.75, thud(80, 0.4), 0.9)), 0.8, 0.3)


def sink():
    return room(mix(3.4, (0, thud(90, 0.3), 0.6), (0.25, grind(2.7, 45, 600, 6), 1), (2.8, thud(44, 0.6), 1.2)), 1.0, 0.35)


def chime():
    """A clay urn struck with a knuckle, at C4. Scripts raise it to the other notes."""
    clay = [(1, 1, 0.9), (2.0, 0.35, 0.5), (2.76, 0.4, 0.28), (5.4, 0.12, 0.1)]
    return room(ring(261.63, clay, 1.8) + mix(1.8, (0, decay(band(noise(0.05), 300, 2500), 0.018), 0.4)), 1.0, 0.3)


def bell():
    return room(ring(1510, BELL, 1.5) * 0.8 + mix(1.5, (0, decay(band(noise(0.03), 3000, 9000), 0.01), 0.4)), 0.9, 0.3)


def bell_below():
    """The same bell, rung by somebody under a good deal of earth."""
    return band(ring(1440, BELL, 1.6), 200, 1900) + 0.03 * band(noise(1.6), 80, 300)


def lid_knock():
    return room(mix(1.2, *[(t, thud(130, 0.22), v) for t, v in ((0, 1), (0.23, 0.8), (0.62, 1.1))]), 0.7, 0.3)


def drop():
    """A pebble arriving a very long way down."""
    return band(room(mix(1.4, (0, ring(2700, METAL, 0.3), 0.5), (0.21, ring(3100, METAL, 0.2), 0.25), (0.33, ring(2900, METAL, 0.2), 0.12)), 2.2, 1.4), 300, 3200)


def water():
    n = 0.5
    return mix(n, *[(0.03 * i, shape(sine(slide(420 + 160 * i, 900 + 260 * i, 0.09, 0.6), 0.09), 0.01, 0.05), 0.6 / (i + 1)) for i in range(4)], (0, decay(band(noise(0.2), 600, 3000), 0.06), 0.25))


def chisel():
    return room(mix(0.35, (0, ring(2300, METAL, 0.16), 0.6), (0.0, decay(band(noise(0.1), 900, 6000), 0.03), 0.9), *[(0.05 + 0.2 * dice.random(), decay(band(noise(0.03), 2000, 8000), 0.008), 0.3) for _ in range(7)]), 0.6, 0.25)


def gate():
    n = 1.7
    pitch = 520 + 90 * np.sin(np.linspace(0, 9, int(n * RATE))) + 60 * np.cumsum(noise(n)) / 400
    squeal = sum(sine(pitch * k, n) / k for k in (1, 2.02, 3.05, 4.4)) * (0.35 + 0.65 * np.clip(band(noise(n), high=7) * 40, 0, 1))
    return room(mix(1.9, (0, shape(squeal, 0.2, 0.4), 0.3), (1.5, ring(210, METAL, 0.4), 0.6)), 0.9, 0.3)


def rattle():
    """A skull turning on its shelf."""
    return mix(0.45, (0, grind(0.35, 500, 3500, 20), 0.6), (0.33, ring(900, WOOD, 0.1), 0.9))


def chalk():
    return shape(band(noise(0.42), 1800, 8000) * (0.5 + 0.5 * sine(17, 0.42)) + 0.12 * sine(slide(2900, 3400, 0.42), 0.42), 0.02, 0.08)


def loop_train():
    """An underground train, heard through forty feet of rock."""
    n = 11.0
    t = times(n)
    swell = np.exp(-((t - 5.2) / 2.3) ** 2)
    body = band(noise(n), 28, 160) * 2.2 + 0.25 * band(noise(n), 160, 700)
    clack = mix(n, *[(1.0 + i * 0.41 + d, thud(70, 0.25), 0.5) for i in range(22) for d in (0, 0.13)])
    squeal = band(noise(n), 2300, 2500) * np.exp(-((t - 7.2) / 0.8) ** 2) * 0.5
    return (body + clack + squeal) * swell


def shovel():
    return mix(0.8, (0, shape(band(noise(0.45), 500, 5000), 0.05, 0.2), 0.7), (0.05, ring(980, METAL, 0.3), 0.2), *[(0.1 + 0.5 * dice.random(), ring(dice.uniform(900, 2200), WOOD, 0.06), 0.5) for _ in range(12)])


def throw():
    return room(mix(1.0, (0, shape(band(noise(0.2), 400, 3000), 0.05, 0.1), 0.5), *[(0.12 + 0.45 * dice.random() ** 2, ring(dice.uniform(500, 1700), WOOD, 0.08), 0.6) for _ in range(20)], (0.3, shape(band(noise(0.6), 60, 500), 0.15, 0.4), 1.4)), 0.5, 0.25)


def tumble():
    n = 3.4
    return room(mix(n, (0, shape(band(noise(3.0), 70, 1500), 0.3, 1.2), 0.5), *[(3.0 * dice.random() ** 0.8, ring(dice.uniform(350, 1900), WOOD, 0.1), dice.uniform(0.2, 0.8)) for _ in range(150)]), 0.8, 0.25)


def firedoor():
    return room(mix(1.0, (0, ring(620, METAL, 0.3), 0.3), (0.05, grind(0.35, 300, 2500, 18), 0.3), (0.4, ring(170, METAL, 0.6), 1), (0.4, thud(90, 0.3), 0.8)), 0.6, 0.3)


def valve():
    return mix(0.8, *[(i * 0.17, shape(sine(slide(720 + 60 * i, 900 + 60 * i, 0.13), 0.13) + 0.5 * band(noise(0.13), 1500, 5000), 0.02, 0.05), 0.35) for i in range(4)])


def steam():
    return shape(band(noise(2.2), 1800, 9000) + 0.4 * band(noise(2.2), 300, 900), 0.12, 1.5)


def pipe_knock():
    return room(ring(300, METAL, 0.5) * 0.7 + mix(0.5, (0, thud(140, 0.2), 1)), 1.3, 0.6)


def rake():
    return mix(0.9, (0, grind(0.75, 700, 5000, 14), 0.6), *[(0.7 * dice.random(), ring(dice.uniform(1400, 2600), METAL, 0.12), 0.25) for _ in range(5)])


def loop_fire():
    """The furnace drawing, with a slow breath in it."""
    n = 9.0
    t = times(n)
    x = band(noise(n), 35, 260) * (0.75 + 0.35 * np.sin(2 * np.pi * t / 4.0)) * 1.6 + band(noise(n), 500, 1800) * 0.1
    pops = [(dice.uniform(0, n - 0.2), decay(band(noise(0.07), 600, 6000), dice.uniform(0.006, 0.03)), dice.uniform(0.2, 0.9) ** 2) for _ in range(45)]
    return seamless(x + mix(n, *pops), 1.0)


def loop_street():
    """A street in 1890, from underneath: hooves on cobbles, wheels, sparrows and a hawker."""
    n = 13.0
    t = times(n)
    x = band(noise(n), 90, 700) * 0.25 * (1 + 0.5 * np.sin(2 * np.pi * t / 6))
    parts = []
    for start, pace, loud in ((0.3, 0.27, 0.6), (6.2, 0.36, 0.4)):
        for i in range(20):
            parts.append((start + i * pace + 0.03 * (i % 2), ring(dice.uniform(650, 820), WOOD, 0.08), loud * np.sin(np.pi * (i + 1) / 21)))
    for _ in range(26):
        f = dice.uniform(3200, 4800)
        parts.append((dice.uniform(0, n - 0.4), shape(sine(slide(f, f * dice.uniform(0.7, 1.3), 0.09), 0.09), 0.02, 0.04), dice.uniform(0.05, 0.2)))
    return seamless(x + mix(n, *parts), 1.0)


def canary():
    """Clockwork: a small whistle and a bellows, with the cogs showing."""
    parts, at = [], 0.0
    for f, long, wobble in ((3100, 0.5, 9), (3600, 0.32, 0), (3300, 0.7, 14), (4000, 0.2, 0), (3800, 0.2, 0), (3500, 0.9, 11), (2900, 0.45, 0)):
        t = times(long)
        pitch = f * (1 + (0.05 * np.sin(2 * np.pi * wobble * t) if wobble else 0.08 * t / long))
        parts.append((at, shape(sine(pitch, long) + 0.12 * band(noise(long), 2500, 6000), 0.02, 0.06), 0.6))
        at += long + 0.09
    ticks = [(i * 0.125, decay(band(noise(0.02), 2500, 8000), 0.006), 0.14) for i in range(int(at / 0.125))]
    return room(mix(at + 0.2, *parts, *ticks), 0.4, 0.15)


def wind_key():
    return mix(0.9, *[(i * 0.075, decay(band(noise(0.03), 1200, 6000), 0.01), 0.7) for i in range(11)])


def chain():
    return mix(0.9, *[(0.8 * dice.random(), ring(dice.uniform(1800, 3400), METAL, 0.09), 0.35) for _ in range(22)])


def coin():
    return mix(0.9, (0, ring(3300, BELL, 0.3), 0.5), (0.18, ring(700, METAL, 0.2), 0.4), (0.4, *[ring(1200, WOOD, 0.1)], 0.6))


def knocker():
    return room(mix(1.0, *[(t, ring(240, WOOD, 0.25) + ring(900, METAL, 0.25) * 0.15, 1) for t in (0, 0.28, 0.56)]), 0.7, 0.35)


WHISPERS = [
    ("af_nicole", "This way. This way. No, not that way. Follow the moth. It knows the way out."),
    ("bf_emma", "Who has the lantern? Did you bring the lantern? Hold it up, let us see you."),
    ("am_onyx", "Seven in the family, and room for one more. Left, and left, and left again."),
    ("bm_george", "Mind your step. We used to have a street here. We used to have such a view."),
]


def loop_whispers():
    """Speech turned to breath: each line's loudness in twenty bands, given to noise."""
    from kokoro_onnx import Kokoro
    from scipy.signal import resample_poly
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    kokoro = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin"))
    n = 20.0
    out = silence(n)
    edges = np.geomspace(260, 9000, 21)
    for i, (voice, words) in enumerate(WHISPERS):
        said, rate = kokoro.create(words, voice=voice, speed=0.85, lang="en-us")
        said = resample_poly(said, RATE, rate)
        breath = np.zeros(len(said))
        for low, high in zip(edges, edges[1:]):
            loud = band(np.abs(band(said, low, high)), high=28)
            breath += band(dice.uniform(-1, 1, len(said)), low, high) * np.maximum(loud, 0) * (1 + high / 2500)
        breath /= np.max(np.abs(breath)) + 1e-9
        out += mix(n, (i * 4.6 + 0.2, breath, 0.8))
    return seamless(out, 0.6)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and name not in ("main", "grind", "thud") and (not wanted or name in wanted):
            file = "loop_haunted_under_" + name[5:] if name.startswith("loop_") else "haunted_under_" + name
            try:
                save(file, made(), 0.7)
            except ImportError as problem:
                print("left out", file, problem)
                continue
            print("made", file)


if __name__ == "__main__":
    main()
