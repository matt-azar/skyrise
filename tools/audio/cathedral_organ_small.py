"""The small sounds of the organ's console: knobs, buttons, the click of the keys, pages, a lamp and a metronome.

  python3 tools/audio/cathedral_organ.py --small
"""
from synth import *

N = "cathedral_organ_"


def knock(pitches, seconds, bright, dull=80):
    """Wood struck: a few short rings and a puff of noise."""
    x = shape(band(noise(seconds), dull, bright), 0.0008, seconds * 0.4) * np.exp(-times(seconds) * 90)
    for pitch, loud, long in pitches:
        x = x + loud * sine(pitch, seconds) * decay(np.ones(len(times(seconds))), long, 0.0008)
    return x


def slide_of_wood(seconds, low, high):
    x = band(noise(seconds), low, high)
    return x * np.sin(np.pi * times(seconds) / seconds) ** 0.7


def main():
    key = knock([(410, 0.5, 0.018), (980, 0.35, 0.010), (2350, 0.2, 0.006)], 0.12, 5200)
    save(N + "key", key, 0.6)
    save(N + "draw", mix(0.34, (0.0, slide_of_wood(0.12, 500, 3200), 0.16), (0.10, knock([(190, 0.9, 0.05), (520, 0.5, 0.025), (1300, 0.2, 0.012)], 0.22, 2600), 1.0)), 0.7)
    save(N + "push", mix(0.30, (0.0, slide_of_wood(0.07, 400, 2600), 0.12), (0.055, knock([(150, 1.0, 0.045), (430, 0.5, 0.022), (900, 0.2, 0.012)], 0.2, 1800), 1.0)), 0.7)
    # A piston: many knobs at once, a few hundredths apart
    rng = np.random.default_rng(4)
    many = [(0.03 + 0.09 * rng.random(), knock([(p, 0.9, 0.045), (p * 2.7, 0.4, 0.02)], 0.2, 2000), 0.4 + 0.6 * rng.random()) for p in rng.uniform(130, 260, 14)]
    save(N + "action", mix(0.5, (0.0, slide_of_wood(0.16, 200, 1500), 0.25), *many), 0.75)
    # A page: a soft swish that rises, then the flop
    turn = band(noise(0.42), 900, 7500) * np.sin(np.pi * (times(0.42) / 0.42) ** 1.6) ** 2 * (0.6 + 0.4 * band(noise(0.42), None, 40) / 0.05).clip(0, 1.6)
    save(N + "page", mix(0.62, (0.0, turn, 0.7), (0.36, shape(band(noise(0.16), 120, 1600), 0.004, 0.13), 0.5)), 0.5)
    save(N + "lamp", mix(0.14, (0.0, knock([(2900, 0.4, 0.006), (1500, 0.4, 0.01)], 0.06, 7000), 0.5), (0.035, knock([(1900, 0.5, 0.012), (720, 0.4, 0.015)], 0.09, 6000), 1.0)), 0.6)
    save(N + "tick", knock([(1650, 0.7, 0.02), (3300, 0.3, 0.008), (620, 0.5, 0.03)], 0.16, 6000), 0.6)
