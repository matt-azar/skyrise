#!/usr/bin/env python3
"""Makes the office machines' sounds. The functions can move into
tools/audio/sounds.py as they are; they live here because this folder was made
separately. Run it with the same Python as that script.

  game/props/office_machines/make_sounds.py          Make whatever is missing
  game/props/office_machines/make_sounds.py stapler  Make these again
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools" / "audio"))
from synth import *  # noqa: E402,F403


def drawer_open():
    roll = band(noise(0.42), 180, 2400) * np.linspace(0.5, 0.9, int(0.42 * RATE)) * (0.8 + 0.4 * sine(46, 0.42))
    return mix(0.7, (0, ring(410, METAL, 0.12), 0.25), (0, decay(band(noise(0.05), 700, 4000), 0.02), 0.7), (0.02, shape(roll, 0.03, 0.08), 0.8),
               (0.42, decay(band(noise(0.1), 150, 1400), 0.05), 1.0), (0.42, ring(240, METAL, 0.25), 0.18))


def drawer_close():
    roll = band(noise(0.36), 180, 2600) * np.linspace(0.4, 1.0, int(0.36 * RATE)) * (0.8 + 0.4 * sine(52, 0.36))
    return mix(0.8, (0, shape(roll, 0.03, 0.04), 0.6), (0.37, decay(band(noise(0.15), 90, 1100), 0.08), 1.6), (0.37, ring(190, METAL, 0.4), 0.35),
               (0.4, decay(band(noise(0.04), 1500, 6000), 0.012), 0.5))


def loop_marker():
    """A felt tip on a glossy board: a wandering squeak over a soft rub."""
    t = times(2.6)
    wander = 1450 + 130 * np.sin(2 * np.pi * 1.7 * t) + 90 * np.sin(2 * np.pi * 4.3 * t + 1) + 260 * band(noise(2.6), high=9) * 4
    phase = 2 * np.pi * np.cumsum(wander) / RATE
    squeak = np.sin(phase) + 0.45 * np.sin(2 * phase + 0.4) + 0.2 * np.sin(3 * phase)
    grip = np.clip(0.35 + 5 * np.abs(band(noise(2.6), high=11)), 0, 1)
    return seamless(squeak * grip * 0.28 + band(noise(2.6), 900, 5200) * 0.5, 0.4)


def loop_eraser():
    return seamless(band(noise(2.4), 250, 2200) * (0.75 + 2.0 * band(noise(2.4), high=8)), 0.4)


def marker_tap():
    return mix(0.12, (0, ring(780, WOOD, 0.1), 0.8), (0, decay(band(noise(0.05), 900, 5000), 0.012), 0.7))


def loop_copier():
    t = times(4)
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .6), (120, 1), (240, .35), (357.5, .2)))
    gears = band(np.sign(np.sin(2 * np.pi * 19 * t)) * noise(4), 700, 2600) * 0.25
    return seamless((hum * 0.35 + gears + band(noise(4), 200, 2400) * 0.45), 0.5)


def copier_scan():
    n = 1.5
    motor = sine(slide(310, 345, n), n) * 0.4 + np.sign(sine(slide(155, 172, n), n)) * 0.18
    return mix(1.75, (0, decay(band(noise(0.1), 300, 3000), 0.04), 0.8), (0.03, shape(band(motor + noise(n) * 0.25, 200, 3600), 0.08, 0.12), 1.0),
               (1.52, decay(band(noise(0.1), 200, 1800), 0.05), 1.0))


def copier_feed():
    rollers = band(noise(0.8), 500, 4200) * (0.4 + 0.6 * (np.sin(2 * np.pi * 21 * times(0.8)) > 0))
    return mix(1.3, (0, ring(260, WOOD, 0.15), 1.0), (0.05, decay(band(noise(0.06), 400, 3000), 0.03), 1), (0.12, shape(rollers, 0.05, 0.2), 0.6),
               (0.86, shape(band(noise(0.22), 1800, 8000), 0.02, 0.15), 0.6), (1.02, decay(band(noise(0.1), 300, 2500), 0.05), 0.6))


def copier_beep():
    return mix(0.4, (0, shape(sine(1980, 0.09), 0.004, 0.02), 0.6), (0.13, shape(sine(1980, 0.09), 0.004, 0.02), 0.6))


def paper_crumple():
    parts = [(0.55 * dice.random() ** 0.8, decay(band(noise(0.05), dice.uniform(900, 2500), dice.uniform(5000, 11000)), dice.uniform(0.006, 0.03)), dice.uniform(0.2, 1))
             for _ in range(70)]
    return mix(0.75, *parts, (0, shape(band(noise(0.6), 1500, 7000), 0.1, 0.3), 0.12))


def paper_bin():
    return mix(0.45, (0, ring(330, METAL, 0.3), 0.35), (0, decay(band(noise(0.08), 300, 2600), 0.03), 1), (0.09, decay(band(noise(0.06), 900, 5000), 0.02), 0.5),
               (0.15, ring(370, METAL, 0.15), 0.1))


def stapler():
    return mix(0.4, (0, decay(band(noise(0.05), 600, 4500), 0.016), 0.8), (0.055, ring(900, METAL, 0.12), 0.4), (0.055, decay(band(noise(0.08), 200, 3500), 0.03), 1.2),
               (0.2, decay(band(noise(0.05), 800, 5000), 0.015), 0.5))


def harmonica():
    out = silence(2.6)
    for start, notes, long in ((0, (60, 64, 67), 0.55), (0.6, (62, 65, 69), 0.45), (1.1, (60, 64, 67, 72), 1.3)):
        t = times(long)
        x = sum(sum(np.sin(2 * np.pi * hertz(n) * d * k * t) / k ** 1.1 for k in range(1, 9)) for n in notes for d in (1, 1.004))
        out += mix(2.6, (start, shape(band(x, 350, 5000) * (1 + 0.22 * np.sin(2 * np.pi * 5.5 * t)), 0.05, 0.15), 0.1))
    return out


def music_box():
    """The first phrase of a cradle song that was never written down, in three."""
    tune = [(0, 76, 1), (1, 79, 1), (2, 84, 1), (3, 83, 2), (5, 79, 1), (6, 81, 1), (7, 77, 1), (8, 74, 1), (9, 76, 3),
            (12, 76, 1), (13, 79, 1), (14, 84, 1), (15, 86, 2), (17, 83, 1), (18, 84, 5)]
    low = [(0, 60, 1), (3, 55, 1), (6, 53, 1), (9, 60, 1), (12, 57, 1), (15, 55, 1), (18, 60, 1)]
    beat = 0.36
    parts = [(s * beat + dice.uniform(0, 0.012), ring(hertz(n + 12), [(1, 1, 1.1), (2.76, 0.35, 0.35), (5.4, 0.18, 0.12)], 1.4), 0.5) for s, n, _ in tune + low]
    ticks = [(i * beat / 3, decay(band(noise(0.02), 2500, 8000), 0.004), 0.12) for i in range(60)]
    return mix(9.0, *parts, *ticks)


def screen_pull():
    run = band(noise(0.85), 250, 3200) * (0.55 + 0.45 * np.sign(sine(slide(38, 22, 0.85), 0.85)))
    return mix(1.15, (0, shape(run, 0.05, 0.1), 0.6), (0.85, decay(band(noise(0.12), 120, 1500), 0.06), 1.2), (0.85, ring(520, METAL, 0.2), 0.2))


def loop_slide_projector():
    t = times(4)
    return seamless(band(noise(4), 250, 3200) * 0.8 + np.sin(2 * np.pi * 233 * t) * 0.07 + np.sin(2 * np.pi * 466 * t) * 0.03, 0.5)


def slide_click():
    return mix(0.3, (0, decay(band(noise(0.05), 500, 3500), 0.02), 1), (0.07, ring(240, WOOD, 0.12), 0.9), (0.07, decay(band(noise(0.05), 900, 4500), 0.015), 0.6))


# Telephone, at the usual North American pitches.

def phone_lift():
    return mix(0.35, (0, decay(band(noise(0.06), 300, 2800), 0.025), 1), (0.05, ring(620, WOOD, 0.1), 0.5), (0.12, decay(band(noise(0.03), 1500, 6000), 0.01), 0.4))


def phone_hang():
    return mix(0.4, (0, ring(300, WOOD, 0.15), 1), (0, decay(band(noise(0.08), 200, 2600), 0.03), 1), (0.07, decay(band(noise(0.06), 400, 3500), 0.02), 0.7))


def loop_phone_dial():
    return sine(350, 2) + sine(440, 2)


def loop_phone_ringback():
    return mix(4, (0.0, shape(sine(440, 1.6) + sine(480, 1.6), 0.01, 0.02), 1))


def loop_phone_busy():
    return mix(1, (0, shape(sine(480, 0.5) + sine(620, 0.5), 0.005, 0.01), 1))


def loop_phone_ring():
    """An electronic warble, two bursts and a wait."""
    t = times(0.8)
    burst = band(np.sign(np.sin(2 * np.pi * np.where(np.floor(t * 22) % 2 == 0, 780, 980) * t)), 500, 5000)
    return mix(4, (0, shape(burst, 0.005, 0.03), 0.5), (1.0, shape(burst, 0.005, 0.03), 0.5))


def key(low, high):
    return lambda: shape(sine(low, 0.16) + sine(high, 0.16), 0.004, 0.02)


SOUNDS = {name: made for name, made in list(globals().items())
          if callable(made) and getattr(made, "__module__", "") == "__main__" and name != "key"}
for _row, _low in enumerate((697, 770, 852, 941)):
    for _column, _high in enumerate((1209, 1336, 1477)):
        SOUNDS["phone_" + ["1", "2", "3", "4", "5", "6", "7", "8", "9", "star", "0", "hash"][_row * 3 + _column]] = key(_low, _high)

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, made in SOUNDS.items():
        if name in wanted or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7)
            print("made", name)
