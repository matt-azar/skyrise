#!/usr/bin/env python3
"""Makes the sounds of the casino's sign yard and Hob Pickett's workshop. Name some to make only those again."""
import sys

from synth import *


def buzz(seconds, loud=1.0):
    """A transformer and the glass it feeds, at 120 hertz and up."""
    t = times(seconds)
    x = sum(np.sin(2 * np.pi * 120 * k * t + k) / k ** 0.9 for k in (1, 2, 3, 4, 5, 7, 9, 12))
    hiss = band(noise(seconds), 2500, 7000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 120 * t))) * 0.25
    return (x * 0.5 + hiss) * loud


def loop_casino_neon_buzz():
    t = times(5.0)
    return seamless(buzz(5.0) * (1 + 0.06 * np.sin(2 * np.pi * 0.7 * t)), 1.0)


def loop_casino_neon_burner():
    x = band(noise(5.0), 90, 900) + band(noise(5.0), 900, 5000) * 0.35
    return seamless(x * (1 + 0.15 * band(noise(5.0), None, 6) * 20), 1.0)


def loop_casino_neon_pump():
    beat = 1 / 6
    parts = [(i * beat, mix(0.15, (0, decay(band(noise(0.12), 100, 700), 0.09), 1), (0, decay(sine(74, 0.14), 0.12), 0.8), (0.07, decay(band(noise(0.05), 1200, 3000), 0.03), 0.25)), 0.8 + 0.1 * (i % 2)) for i in range(24)]
    x = mix(4.0, *parts) + buzz(4.0, 0.06)
    return x


def casino_neon_strike():
    ticks = [(at, mix(0.12, (0, buzz(length), 0.7), (0, decay(band(noise(0.02), 3000, 9000), 0.012), 1.0)), loud) for at, length, loud in ((0.0, 0.05, 0.7), (0.13, 0.08, 0.8), (0.31, 0.05, 0.6), (0.44, 0.11, 1.0))]
    return room(mix(1.3, *ticks, (0.62, shape(buzz(0.65), 0.01, 0.6), 0.55), (0.62, ring(2900, GLASS, 0.4), 0.08)), 0.5, 0.2)


def casino_neon_off():
    return room(mix(0.5, (0, decay(band(noise(0.02), 2000, 8000), 0.012), 1), (0.0, decay(buzz(0.3), 0.16), 0.5), (0.02, ring(700, WOOD, 0.2), 0.5)), 0.5, 0.2)


def casino_neon_lever():
    return room(mix(0.5, (0, ring(420, METAL, 0.3), 0.5), (0, decay(band(noise(0.03), 700, 5000), 0.02), 1), (0.07, ring(260, WOOD, 0.2), 0.9)), 0.5, 0.2)


def casino_neon_main():
    """A big knife switch."""
    return room(mix(1.2, (0, ring(310, METAL, 0.3), 0.4), (0.13, ring(95, WOOD, 0.5), 1.0), (0.13, ring(520, METAL, 0.7), 0.5), (0.13, decay(band(noise(0.07), 300, 6000), 0.05), 1.0), (0.17, decay(buzz(0.4), 0.3), 0.3)), 1.4, 0.35)


def casino_neon_relay():
    return room(mix(0.7, (0, ring(140, WOOD, 0.3), 1.0), (0, ring(880, METAL, 0.2), 0.25), (0.012, decay(band(noise(0.04), 1500, 8000), 0.025), 0.7), (0.03, shape(buzz(0.35), 0.005, 0.3), 0.22)), 0.9, 0.3)


def casino_neon_comet():
    """The star, and the tail running away behind it."""
    rush = band(noise(3.4), 300, 4200) * np.linspace(0, 1, int(3.4 * RATE)) ** 0.4 * np.linspace(1, 0, int(3.4 * RATE)) ** 1.6
    notes = [659, 784, 988, 1318, 1568, 1976]
    return room(mix(5.0, (0, rush, 0.35), *[(i * 0.09, ring(n, BELL, 2.6), 0.45) for i, n in enumerate(notes)], (0.55, ring(330, BELL, 3.0), 0.4), (0.55, ring(494, BELL, 3.0), 0.3)), 2.2, 0.4)


def casino_neon_bend():
    return room(mix(0.6, (0, shape(sine(slide(900, 1250, 0.4), 0.4) * 0.25 + band(noise(0.4), 1800, 4200) * 0.2, 0.08, 0.2), 1), (0.05, ring(2300, GLASS, 0.3), 0.15)), 0.4, 0.15)


def casino_neon_set():
    return room(mix(0.8, (0, ring(2100, GLASS, 0.7), 0.8), (0.03, ring(3150, GLASS, 0.5), 0.3)), 0.6, 0.2)


def casino_neon_glass():
    return room(mix(0.8, (0, ring(1500, GLASS, 0.4), 0.7), (0.08, ring(1850, GLASS, 0.4), 0.5), (0.15, ring(1420, GLASS, 0.3), 0.3)), 0.5, 0.2)


def casino_neon_crack():
    bits = [(0.02 + dice.uniform(0, 0.4), ring(dice.uniform(1800, 5200), GLASS, 0.3), dice.uniform(0.2, 0.7)) for _ in range(16)]
    return room(mix(1.0, (0, decay(band(noise(0.08), 1500, 9000), 0.05), 1.0), *bits), 0.6, 0.2)


def casino_neon_puff():
    return shape(band(noise(0.5), 500, 3500) * np.hanning(int(0.5 * RATE)), 0.05, 0.2)


def casino_neon_weld():
    return room(mix(0.9, (0, shape(band(noise(0.35), 2500, 8000), 0.01, 0.3), 0.5), (0.3, ring(1250, METAL, 0.4), 0.4)), 0.5, 0.2)


def casino_neon_fill():
    x = band(noise(1.6), 1800, 9000) * np.exp(-times(1.6) * 1.8)
    return mix(1.8, (0, ring(800, METAL, 0.2), 0.3), (0.05, shape(x, 0.03, 0.4), 0.8), (1.5, ring(700, METAL, 0.2), 0.3))


def casino_neon_paper():
    return shape(band(noise(0.32), 1200, 8000) * (0.4 + 0.6 * np.abs(np.sin(times(0.32) * 40))) * np.hanning(int(0.32 * RATE)), 0.01, 0.1)


def casino_neon_pencil():
    return shape(band(noise(0.13), 1800, 6000) * (0.5 + 0.5 * np.sin(times(0.13) * 190)), 0.01, 0.05)


def casino_neon_tick():
    return room(mix(0.2, (0, ring(1500, METAL, 0.12), 0.5), (0, decay(band(noise(0.015), 2000, 9000), 0.008), 1)), 0.3, 0.12)


def casino_neon_hinge():
    f = slide(330, 520, 0.5) + 25 * np.sin(times(0.5) * 60)
    return room(mix(0.8, (0, shape(np.sign(sine(f, 0.5)) * 0.25 + band(noise(0.5), 800, 3000) * 0.2, 0.08, 0.15) * 0.5, 1), (0.5, ring(240, METAL, 0.3), 0.6)), 0.6, 0.2)


def casino_neon_heave():
    return room(mix(0.7, (0, shape(band(noise(0.25), 200, 1500), 0.05, 0.1), 0.35), (0.24, ring(82, WOOD, 0.4), 1.0), (0.24, ring(330, METAL, 0.4), 0.45)), 0.6, 0.2)


def casino_neon_hang():
    return room(mix(0.7, (0, ring(980, METAL, 0.25), 0.5), (0.11, ring(1120, METAL, 0.25), 0.5), (0.12, ring(1900, GLASS, 0.4), 0.3)), 0.5, 0.2)


def casino_neon_nest():
    return mix(1.6, *[(0.02 + dice.uniform(0, 0.8), shape(band(noise(0.08), 1500, 7000), 0.01, 0.05), dice.uniform(0.15, 0.4)) for _ in range(14)], (1.0, sine(slide(3100, 3900, 0.09), 0.09) * np.hanning(int(0.09 * RATE)), 0.35), (1.18, sine(slide(3300, 4200, 0.1), 0.1) * np.hanning(int(0.1 * RATE)), 0.35))


def casino_neon_ladder():
    return room(mix(1.2, *[(i * 0.3, ring(190 + 12 * (i % 2), WOOD, 0.2), 0.8) for i in range(4)]), 0.5, 0.15)


def casino_neon_tap():
    return room(mix(0.5, (0, ring(410, METAL, 0.35), 0.7), (0, ring(150, WOOD, 0.2), 0.6)), 0.5, 0.2)


def casino_neon_brush():
    strokes = [(i * 0.12, shape(band(noise(0.12), 900, 5000) * np.hanning(int(0.12 * RATE)), 0.01, 0.03), 0.8 - 0.1 * i) for i in range(4)]
    return mix(0.6, *strokes)


def casino_neon_dip():
    return mix(0.4, (0, decay(sine(slide(420, 260, 0.12), 0.12), 0.09), 0.6), (0.1, ring(1700, METAL, 0.15), 0.4), (0.18, ring(1650, METAL, 0.15), 0.3))


def casino_neon_cloth():
    return shape(band(noise(0.45), 300, 2600) * np.hanning(int(0.45 * RATE)), 0.03, 0.1)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
