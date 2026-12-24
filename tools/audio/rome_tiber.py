#!/usr/bin/env python3
"""Makes the river, the crowd and the feast of Lupercal in art/sounds, for the Julius Caesar floor.

  tools/audio/rome_tiber.py          Make whatever is missing
  tools/audio/rome_tiber.py NAME     Make these again

The crowd is one voice, many times over. It needs kokoro-onnx, as voices.py does.
"""
import os
import sys

from scipy.signal import resample

from synth import *


def swell(seconds, points, low, high):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def bubbles(seconds, count, low=350, high=1500):
    """Air rising: short tones that slide upward."""
    out = silence(seconds)
    for _ in range(count):
        long, pitch = dice.uniform(0.02, 0.09), dice.uniform(low, high)
        out = mix(seconds, (0, out, 1), (dice.uniform(0, seconds - long), decay(sine(slide(pitch, pitch * 1.5, long), long), long), dice.uniform(0.1, 0.7)))
    return out


def loop_rome_tiber_river():
    """Water going by a stone quay."""
    x = band(noise(13), 120, 900) * swell(13, 40, 0.25, 0.7) + band(noise(13), 1200, 5000) * swell(13, 60, 0.02, 0.12) + bubbles(13, 130) * 0.14
    for i in range(9): # It slaps the wall
        x = mix(13, (0, x, 1), (0.4 + i * 1.35 + dice.uniform(0, 0.4), shape(band(noise(0.5), 200, 1800), 0.06, 0.4), 0.5))
    return seamless(x, 1.0)


def loop_rome_tiber_flood():
    """The same river with a swimmer's ears in it: a roar, wind and close slaps."""
    x = band(noise(13), 40, 420) * swell(13, 26, 0.6, 1.4) * 1.5 + band(noise(13), 500, 2500) * swell(13, 50, 0.05, 0.4) + bubbles(13, 200, 250, 900) * 0.2
    wind = band(noise(13), 300, 900) * swell(13, 14, 0.05, 0.5)
    return seamless(x + wind, 1.0)


def loop_rome_tiber_under():
    """Under it."""
    return seamless(band(noise(9), 30, 170) * swell(9, 12, 0.7, 1.2) * 2 + bubbles(9, 150, 160, 600) * 0.35, 1.0)


def splash(seconds, low, high, drops):
    x = band(noise(seconds), low, high) * np.interp(times(seconds), [0, 0.03, 0.16, seconds], [0, 1, 0.35, 0])
    return x + bubbles(seconds, drops) * np.interp(times(seconds), [0, 0.1, seconds], [0, 0.5, 0.1])


def rome_tiber_stroke_1():
    return shape(splash(0.8, 250, 3200, 26), 0.02, 0.3)


def rome_tiber_stroke_2():
    return shape(splash(0.9, 200, 2600, 32), 0.03, 0.3)


def rome_tiber_plunge():
    boom = decay(sine(slide(120, 38, 0.9, 0.5), 0.9), 0.6)
    return mix(2.6, (0, splash(2.4, 120, 5200, 120), 1), (0.02, boom, 1.1))


def rome_tiber_breaker():
    x = band(noise(3.2), 60, 1600) * np.interp(times(3.2), [0, 1.0, 1.25, 3.2], [0, 0.35, 1.2, 0])
    return x + band(noise(3.2), 1500, 6000) * np.interp(times(3.2), [0, 1.1, 1.3, 2.4, 3.2], [0, 0.05, 0.6, 0.1, 0])


def rome_tiber_gasp():
    """Breaking the surface."""
    air = band(noise(0.7), 700, 3500) * np.interp(times(0.7), [0, 0.12, 0.5, 0.7], [0, 0.25, 1, 0])
    return mix(1.3, (0, splash(1.0, 300, 4000, 30), 0.7), (0.25, air, 0.45))


def rome_tiber_plink():
    return mix(0.7, (0, decay(sine(slide(520, 1150, 0.09), 0.09), 0.08), 0.8), (0.02, splash(0.5, 800, 5000, 9), 0.35))


def rome_tiber_wade():
    return shape(splash(0.55, 200, 2200, 14), 0.05, 0.25)


def rome_tiber_reel():
    return mix(0.3, *[(i * 0.045, decay(band(noise(0.03), 1200, 5000), 0.012), 0.6) for i in range(6)])


def rome_tiber_tear():
    """A little glass vial emptied."""
    return mix(1.0, (0, ring(2300, GLASS, 0.5), 0.25), (0.25, bubbles(0.6, 16, 700, 1900), 0.8))


def rome_tiber_cloth():
    """A scarf pulled off stone."""
    x = band(noise(1.1), 500, 5200) * np.interp(times(1.1), [0, 0.15, 0.35, 0.5, 1.1], [0, 0.8, 0.3, 0.7, 0])
    return x + mix(1.1, (0.72, decay(band(noise(0.25), 60, 420), 0.15), 1.4))


def rome_tiber_gilt():
    """The coronet, touched."""
    return ring(1750, METAL, 0.9, 0.02) * 0.6 + ring(2620, METAL, 0.9, 0.03) * 0.3


def rome_tiber_topple():
    x = [(0, ring(150, WOOD, 0.4), 1.2), (0.0, decay(band(noise(0.2), 80, 900), 0.12), 1.2), (0.32, ring(190, WOOD, 0.4), 0.7), (0.5, ring(170, WOOD, 0.4), 0.4)]
    return mix(1.0, *x)


def rome_tiber_peg():
    return mix(0.25, (0, ring(620, WOOD, 0.2), 0.8), (0, decay(band(noise(0.03), 800, 4000), 0.012), 0.5))


def rome_tiber_rub():
    return shape(band(noise(0.45), 900, 3800) * (0.6 + 0.4 * np.sin(times(0.45) * 60)), 0.1, 0.2)


def rome_tiber_runner():
    """Bare feet, from far behind to far ahead, and the wind of him."""
    x = silence(5.6)
    for i in range(24):
        at = 0.15 + i * 0.215
        near = 1 / (1 + ((at - 2.75) / 0.55) ** 2)
        pat = decay(band(noise(0.1), 90, 1400), 0.05) + decay(sine(slide(130, 70, 0.1), 0.1), 0.06)
        x = mix(5.6, (0, x, 1), (at, pat, 0.10 + near))
    gust = band(noise(5.6), 200, 1500) * np.exp(-((times(5.6) - 2.85) / 0.33) ** 2)
    strap = mix(5.6, (2.72, decay(band(noise(0.08), 900, 7000), 0.03), 1.5))
    return x + gust * 0.7 + strap


def loop_rome_tiber_wheels():
    """Bronze rims turning in the air on greased axles."""
    x = band(noise(5), 60, 500) * (0.7 + 0.3 * np.sin(times(5) * math_tau * 7))
    for i in range(35):
        x = mix(5, (0, x, 1), (i / 7, ring(410 + 25 * (i % 3), METAL, 0.2, 0.01), 0.10), (i / 7, ring(130, WOOD, 0.2), 0.45))
    return seamless(x, 0.5)


def rome_tiber_reins():
    return mix(0.6, (0.05, decay(band(noise(0.06), 1500, 9000), 0.02), 1), (0.0, shape(band(noise(0.3), 300, 1500), 0.1, 0.15), 0.3), (0.12, ring(1300, METAL, 0.4, 0.04), 0.12))


math_tau = 2 * np.pi
_said = {}


def shouts():
    """One citizen saying a few things. Everybody else is the same citizen."""
    if not _said:
        from kokoro_onnx import Kokoro
        folder = os.path.expanduser(os.environ.get("KOKORO", "~/.cache/skyrise-tools"))
        speaker = Kokoro(folder + "/kokoro-v1.0.onnx", folder + "/voices-v1.0.bin")
        for words in ("Hurrah!", "Heyyy!", "Ohhh!", "Caesar!", "Hail Caesar!", "Yes! Yes!", "Hooray!"):
            samples, rate = speaker.create(words, voice="af_nova", speed=0.95, lang="en-us")
            _said[words] = resample(np.asarray(samples, float), int(len(samples) * RATE / rate))
    return list(_said.values())


def crowd(seconds, count, start, spread, dark):
    lines, out = shouts(), silence(seconds)
    for _ in range(count):
        x = lines[dice.integers(len(lines))]
        x = resample(x, int(len(x) * dice.uniform(0.78, 1.5))) # Deeper and higher, so that one is many
        out = mix(seconds, (0, out, 1), (min(max(dice.normal(start, spread), 0), seconds - 0.4), x, dice.uniform(0.25, 1)))
    out = band(out, 160, dark)
    clap = silence(seconds)
    for _ in range(count * 5):
        clap = mix(seconds, (0, clap, 1), (min(max(dice.normal(start + 0.7, spread * 1.8), 0), seconds - 0.1), decay(band(noise(0.04), 700, 3200), 0.012), dice.uniform(0.1, 0.6)))
    return shape(room(out + clap * 0.8, 1.6, 0.5, 2600, tail=False), 0.02, 1.2)


def rome_tiber_shout_1():
    return crowd(4.2, 45, 0.5, 0.4, 2600)


def rome_tiber_shout_2():
    return crowd(5.0, 75, 0.7, 0.6, 3000)


def rome_tiber_shout_3():
    return crowd(7.0, 130, 1.4, 1.1, 3600)


def loop_rome_tiber_crowd():
    """The press, far off and expectant."""
    lines, x = shouts(), silence(13)
    for _ in range(150):
        y = lines[dice.integers(len(lines))]
        y = resample(y, int(len(y) * dice.uniform(1.0, 1.9)))
        x = mix(13, (0, x, 1), (dice.uniform(0, 12), y, dice.uniform(0.1, 0.5)))
    return seamless(band(room(x, 2.0, 0.9, 1200, tail=False), 120, 850), 1.0)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_tiber", "loop_rome_tiber"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
