"""Makes the sounds of the museum's ages area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def museum_ages_dial():
    ticks = [(0.02 + i * 0.045 * (1 + i * 0.05), decay(band(noise(0.04), 1500, 7000), 0.01), 0.5) for i in range(9)]
    return room(mix(1.1, *ticks, (0.55, ring(620, METAL, 0.5), 0.5), (0.56, ring(1240, GLASS, 0.5), 0.15)), 0.5, 0.2)


def museum_ages_lever():
    return mix(0.5, (0, ring(310, METAL, 0.25), 0.7), (0, decay(band(noise(0.08), 400, 3000), 0.03), 0.8),
               (0.2, ring(260, METAL, 0.2), 0.4), (0.2, decay(band(noise(0.06), 600, 4000), 0.02), 0.5))


def museum_ages_snap():
    x = mix(0.6, (0, decay(band(noise(0.12), 500, 5000), 0.03), 1), (0, ring(420, WOOD, 0.3), 1.2), (0.004, ring(690, WOOD, 0.2), 0.8),
            (0.05, ring(520, WOOD, 0.2), 0.3))
    return room(x, 0.9, 0.35)


def museum_ages_ratchet():
    return mix(1.5, *[(i * 0.095, mix(0.08, (0, decay(band(noise(0.05), 1200, 6000), 0.012), 0.8), (0, ring(900, METAL, 0.08), 0.3)), 0.7 + 0.3 * dice.random()) for i in range(15)])


def museum_ages_counter():
    return mix(0.3, (0, decay(band(noise(0.05), 1800, 8000), 0.01), 0.8), (0.06, ring(1500, METAL, 0.15), 0.35), (0.065, decay(band(noise(0.05), 800, 4000), 0.015), 0.9))


def museum_ages_bone():
    return mix(0.4, (0, ring(560, WOOD, 0.25), 1), (0.045, ring(740, WOOD, 0.2), 0.5), (0.1, ring(610, WOOD, 0.2), 0.25))


def museum_ages_whole():
    notes = [(0, 45), (0, 52), (0.35, 57), (0.7, 61), (1.05, 64), (1.4, 69)]
    return room(mix(5.5, *[(t, vibes(n, 2.8, 0.7), 0.5) for t, n in notes], (0, strings(45, 4.0, 0.5), 0.35), (1.0, strings(64, 3.0, 0.4), 0.25)), 1.4, 0.3)


def museum_ages_gallop():
    # Paws on dry ground: four quick beats a stride, coming up to speed and dying away.
    beats = []
    t = 0.5
    while t < 6.4:
        loud = min(1, (t - 0.3) / 0.8) * min(1, (6.9 - t) / 1.6)
        for k, late in enumerate((0, 0.09, 0.24, 0.31)):
            beats.append((t + late, mix(0.12, (0, decay(band(noise(0.1), 70, 420), 0.05), 1), (0, decay(band(noise(0.05), 900, 3000), 0.012), 0.18)), loud * (1 - k * 0.12)))
        t += 1 / 1.9
    return room(mix(7.2, *beats), 0.6, 0.2)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith("museum_ages_"):
            save(name, make())
            print(name)
