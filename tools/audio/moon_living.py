#!/usr/bin/env python3
"""Makes the sounds of the moon base's galley and bunks in art/sounds.

  tools/audio/moon_living.py          Make whatever is missing
  tools/audio/moon_living.py NAME     Make these again
"""
import csv
import sys

from synth import *

ROOT = OUT.parents[1]


def hump(seconds, power=1.0):
    return np.sin(np.linspace(0, np.pi, int(seconds * RATE))) ** power


def bubble(pitch, seconds, rise=1.6):
    return sine(slide(pitch, pitch * rise, seconds), seconds) * hump(seconds, 0.7)


def moon_living_blob():
    """A blob of water the size of a grape lands and lets go of another."""
    return mix(0.3, (0.0, bubble(420, 0.05, 1.9), 1.0), (0.06, bubble(700, 0.035, 1.7), 0.4), (0.0, band(noise(0.04), 900, 4000) * decay(np.ones(int(0.04 * RATE)), 0.03), 0.25))


def moon_living_hiss():
    x = band(noise(1.3), 1500, 7000) * hump(1.3, 0.4) * 0.5
    for i in range(16):
        x += mix(1.3, (dice.uniform(0.05, 1.15), bubble(dice.uniform(300, 900), 0.05), 0.4))
    return x


def loop_moon_living_pour():
    """Coffee arriving in no hurry."""
    long = 4.0
    x = band(noise(long), 300, 1400) * 0.12
    for i in range(70):
        x += mix(long, (dice.uniform(0, long - 0.1), bubble(dice.uniform(260, 620), dice.uniform(0.03, 0.08), 1.5), dice.uniform(0.2, 0.7)))
    return seamless(x, 0.6)


def loop_moon_living_oven():
    t = times(3)
    return seamless(sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 0.6), (120, 1.0), (180, 0.35), (240, 0.2))) + band(noise(3), 200, 900) * 0.25, 0.5)


def loop_moon_living_wheel():
    t = times(2.5)
    return seamless(band(noise(2.5), 300, 2200) * (0.7 + 0.3 * np.sin(2 * np.pi * 8 * t)) + 0.25 * np.sin(2 * np.pi * 190 * t), 0.5)


def loop_moon_living_shower():
    long = 4.0
    x = band(noise(long), 700, 5000) * 0.35
    for i in range(90):
        x += mix(long, (dice.uniform(0, long - 0.1), bubble(dice.uniform(240, 800), 0.05), dice.uniform(0.15, 0.5)))
    return seamless(x, 0.6)


def moon_living_squish():
    x = band(noise(0.28), 250, 1600) * hump(0.28, 1.5)
    return x * (1 + 0.8 * np.sin(2 * np.pi * 31 * times(0.28))) + mix(0.28, (0.05, bubble(200, 0.09), 0.5), (0.14, bubble(310, 0.07), 0.4))


def moon_living_squeeze():
    return mix(0.4, (0.0, band(noise(0.35), 500, 2600) * hump(0.35, 0.8) * (1 + np.sin(2 * np.pi * 52 * times(0.35))), 0.6), (0.2, bubble(260, 0.1), 0.5))


def moon_living_sip():
    x = band(noise(0.42), 1100, 4200) * np.linspace(0.15, 1, int(0.42 * RATE)) ** 2 * (1 + 0.5 * np.sin(2 * np.pi * 45 * times(0.42)))
    return mix(0.8, (0, x, 0.7), (0.56, bubble(190, 0.1, 0.6), 0.8))


def moon_living_ding():
    return room(ring(1760, [(1, 1, 1.1), (2.76, 0.4, 0.5), (5.4, 0.2, 0.2)], 1.6), 0.5, 0.2)


def moon_living_bell():
    a = ring(2350, [(1, 1, 0.8), (2.2, 0.5, 0.4), (3.9, 0.25, 0.2)], 1.1)
    return mix(1.4, *[(i * 0.045, a, 0.8 - i * 0.08) for i in range(6)])


def moon_living_stir():
    x = silence(1.3)
    for i in range(7):
        x += mix(1.3, (0.05 + i * 0.15, ring(dice.uniform(2500, 3000), [(1, 1, 0.12), (2.3, 0.4, 0.06)], 0.2), 0.5), (0.05 + i * 0.15, band(noise(0.12), 400, 1800) * hump(0.12), 0.3))
    return x


def moon_living_blow():
    return band(noise(0.8), 400, 2600) * np.minimum(times(0.8) / 0.08, 1) * np.exp(-times(0.8) * 3.2)


def moon_living_snip():
    crisp = silence(0.4)
    for i in range(14):
        crisp += mix(0.4, (dice.uniform(0, 0.22) ** 1.0, decay(band(noise(0.03), 1500, 9000), 0.015), dice.uniform(0.3, 1)))
    return crisp


def moon_living_needle():
    x = decay(band(noise(0.1), 80, 1200), 0.06) * 1.2
    crackle = silence(0.9)
    for i in range(26):
        crackle += mix(0.9, (dice.uniform(0.05, 0.85), decay(noise(0.004), 0.003), dice.uniform(0.05, 0.35)))
    return mix(0.9, (0, x, 1.0), (0, crackle, 0.8))


def moon_living_slide():
    x = band(noise(0.4), 500, 2400) * hump(0.4, 0.7) * 0.5
    return mix(0.5, (0, x, 0.6), (0.38, decay(band(noise(0.05), 700, 5000), 0.03), 1.0))


def moon_living_think():
    """Relays making up their mind."""
    x = silence(0.95)
    for i in range(17):
        at = 0.9 * (i / 17) + dice.uniform(0, 0.03)
        x += mix(0.95, (at, decay(band(noise(0.02), 900, 7000), 0.012), dice.uniform(0.4, 1)))
    return x


def moon_living_tape():
    x = silence(0.8)
    for i in range(15):
        x += mix(0.8, (i * 0.047, decay(band(noise(0.03), 1200, 6000), 0.014) + decay(sine(310, 0.03), 0.02) * 0.5, dice.uniform(0.6, 1)))
    return x


def moon_living_dart():
    return mix(0.35, (0, decay(band(noise(0.08), 120, 1500), 0.04), 1.4), (0, decay(sine(slide(210, 120, 0.12), 0.12), 0.07), 1.0), (0.01, decay(sine(330, 0.3) * (1 + np.sin(2 * np.pi * 28 * times(0.3))), 0.15), 0.12))


def moon_living_whoosh():
    return band(noise(0.45), 500, 3000) * hump(0.45, 1.6)


def moon_living_cloth():
    return band(noise(0.6), 350, 3600) * hump(0.6, 1.3) * (0.5 + 0.5 * band(noise(0.6), None, 14) * 12)


def moon_living_wind():
    x = silence(1.0)
    for i in range(18):
        x += mix(1.0, (i * 0.045 + (0.12 if i > 8 else 0), decay(band(noise(0.02), 1800, 8000), 0.01), 0.5 + 0.03 * i))
    return x


def moon_living_heart():
    beat = decay(sine(slide(72, 44, 0.16), 0.16), 0.13, 0.012)
    return mix(0.7, (0.0, beat, 1.0), (0.27, beat, 0.7))


def moon_living_pedal():
    return mix(0.2, (0, decay(band(noise(0.06), 300, 2400), 0.04), 1.0), (0.02, decay(sine(150, 0.1), 0.06), 0.5))


def moon_living_twang():
    t = times(0.8)
    return sine(slide(130, 210, 0.4).repeat(2)[:len(t)], 0.8) * np.exp(-t * 4) * 0.7 + band(noise(0.8), 300, 1200) * np.exp(-t * 7) * 0.5


def moon_living_pills():
    x = silence(0.5)
    for i in range(22):
        x += mix(0.5, (dice.uniform(0, 0.4), ring(dice.uniform(2600, 5200), [(1, 1, 0.03), (1.7, 0.5, 0.02)], 0.06), dice.uniform(0.2, 0.8)))
    return x


if __name__ == "__main__":
    made = {name: f for name, f in list(globals().items()) if "moon_living" in name and callable(f)}
    table = ROOT / "docs/assets.csv"
    for name, make in made.items():
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
        path = f"art/sounds/{name}.ogg"
        if path + "," not in table.read_text():
            with table.open("a") as file:
                csv.writer(file, lineterminator="\n").writerow([path, "Made by tools/audio/moon_living.py", "Made for Skyrise", "Skyrise", "Own work"])
