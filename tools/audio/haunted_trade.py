#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's chapel, showroom and back hall: the
bell, the reed organ, coffins, tools and the horse. Run it once; name sounds to
make only those again.
"""
import csv
import sys

from synth import *


def haunted_trade_toll():
    partials = [(0.5, 0.7, 5.5), (1, 1, 4.5), (1.183, 0.55, 3.2), (1.506, 0.35, 2.4), (2, 0.6, 2.2), (2.51, 0.25, 1.3), (3.01, 0.25, 1.0), (4.1, 0.2, 0.6), (5.4, 0.12, 0.35)]
    strike = decay(band(noise(0.2), 300, 3200), 0.05)
    return room(mix(6.5, (0, strike, 0.5), (0, ring(196, partials, 6.3), 1), (0, ring(196.7, partials, 6.3), 0.5)), 1.4, 0.35, 3000)


def haunted_trade_rope():
    x = band(noise(0.7), 300, 1800) * (0.4 + 0.6 * (sine(slide(24, 13, 0.7), 0.7) > 0.3))
    return mix(0.8, (0, shape(x, 0.06, 0.25), 0.5), (0.1, shape(band(noise(0.5), 80, 300), 0.05, 0.3), 0.6))


def creak(seconds, low, high, seed_rate=26):
    """Wood complaining: ticks that run together, through a box."""
    rate = slide(seed_rate, seed_rate * 1.8, seconds) * (1 + 0.25 * band(noise(seconds), high=4) * 30)
    ticks = np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0)
    x = fftconvolve(ticks, ring(low, [(1, 1, 0.05), (2.3, 0.7, 0.035), (4.7, 0.4, 0.02)], 0.12))[: len(ticks)]
    y = fftconvolve(ticks, ring(high, [(1, 1, 0.03), (1.7, 0.5, 0.02)], 0.08))[: len(ticks)]
    return shape(x + 0.4 * y, 0.05, 0.15)


def haunted_trade_pew_0():
    return creak(0.8, 260, 900, 20)


def haunted_trade_pew_1():
    return mix(1.0, (0, creak(0.5, 210, 700, 14), 1), (0.55, creak(0.35, 300, 1000, 30), 0.6))


def haunted_trade_pew_2():
    return mix(0.6, (0, ring(140, WOOD, 0.3), 1), (0.08, creak(0.45, 330, 1200, 22), 0.5))


def haunted_trade_cough():
    def bark(f, n):
        x = band(noise(n), 250, 2400) * 0.8 + sine(slide(f, f * 0.7, n), n) * 0.5
        return decay(x, n * 0.8, 0.012)
    return room(mix(0.9, (0, bark(170, 0.16), 1), (0.24, bark(150, 0.2), 0.7)), 1.0, 0.5, 2500)


def haunted_trade_lid_open():
    return mix(1.4, (0, decay(band(noise(0.1), 200, 1800), 0.03), 0.7), (0.05, creak(1.2, 180, 620, 16), 0.9), (0.02, ring(160, WOOD, 0.3), 0.5))


def haunted_trade_lid_close():
    air = shape(band(noise(0.8), 80, 500), 0.5, 0.2) * 0.5
    return mix(1.6, (0, air, 0.8), (0.74, ring(74, [(1, 1, 0.3), (2.1, 0.6, 0.18), (3.7, 0.4, 0.09)], 0.6), 1.3), (0.75, decay(band(noise(0.25), 60, 900), 0.12), 0.7))


def haunted_trade_latch():
    return mix(0.3, (0, ring(1300, METAL, 0.1), 0.6), (0.07, ring(900, METAL, 0.16), 0.8), (0.07, ring(240, WOOD, 0.12), 0.8))


def knock(pitch):
    return mix(0.4, (0, ring(pitch, [(1, 1, 0.12), (2.2, 0.5, 0.06), (4.1, 0.3, 0.03)], 0.35), 1), (0, decay(band(noise(0.05), 200, 2500), 0.015), 0.5))


def haunted_trade_knock():
    return mix(1.4, (0, knock(190), 1), (0.28, knock(182), 0.8), (0.55, knock(188), 0.9))


def haunted_trade_locked():
    return mix(0.6, *[(t, mix(0.2, (0, ring(700, METAL, 0.12), 0.4), (0, ring(130, WOOD, 0.18), 1)), 1 - t) for t in (0, 0.13, 0.27)])


def loop_haunted_trade_bees():
    n = 7.0
    x = silence(n)
    for i in range(16):
        f = dice.uniform(195, 275)
        wander = f * (1 + 0.03 * band(noise(n), high=1.2) * 40)
        voice = sum(np.sin(2 * np.pi * np.cumsum(wander * k) / RATE + dice.uniform(0, 6)) / k ** 0.9 for k in range(1, 7))
        x += voice * (0.6 + 0.4 * sine(dice.uniform(0.1, 0.5), n, dice.uniform(0, 6)))
    return seamless(band(x, 140, 1500), 1.2)


def plane(n):
    x = band(noise(n), 700, 5200) * (0.7 + 0.3 * band(noise(n), high=30) * 6) + band(noise(n), 120, 500) * 0.5
    return shape(x * np.sin(np.linspace(0.15, np.pi * 0.95, len(x))) ** 0.5, 0.03, 0.08)


def haunted_trade_plane():
    return mix(0.95, (0, plane(0.75), 0.8), (0.76, ring(320, WOOD, 0.15), 0.5))


def loop_haunted_trade_planing():
    return mix(6.0, *[(t, plane(0.7), v) for t, v in ((0.2, 0.9), (1.5, 1), (2.75, 0.8), (4.4, 0.95))], *[(t + 0.8, shape(band(noise(0.4), 400, 1500), 0.05, 0.2), 0.12) for t in (0.2, 1.5, 2.75, 4.4)])


def nail(pitch):
    return mix(0.45, (0, ring(pitch, METAL, 0.2), 0.5), (0, ring(150, WOOD, 0.3), 1.2), (0, decay(band(noise(0.06), 500, 6000), 0.015), 0.7))


def haunted_trade_nail_0():
    return nail(2100)


def haunted_trade_nail_1():
    return nail(2450)


def haunted_trade_nail_2():
    return mix(0.6, (0, nail(2900), 0.7), (0, ring(95, WOOD, 0.4), 1.4))


def haunted_trade_chisel():
    chips = [(0.02 + 0.2 * dice.random(), ring(dice.uniform(2500, 6000), [(1, 1, 0.02)], 0.05), 0.15) for _ in range(9)]
    return mix(0.4, (0, ring(1750, METAL, 0.1), 0.5), (0, ring(620, [(1, 1, 0.05), (2.6, 0.6, 0.03)], 0.15), 0.9), *chips)


def haunted_trade_press():
    return mix(1.6, (0, creak(0.4, 420, 1300, 40), 0.25), (0.35, ring(330, METAL, 0.4), 0.4), (0.36, ring(85, [(1, 1, 0.2), (2.3, 0.5, 0.1)], 0.5), 1.3), (0.8, shape(band(noise(0.3), 1200, 6000), 0.04, 0.2), 0.2), (1.15, ring(520, METAL, 0.3), 0.3))


def haunted_trade_punch():
    return mix(1.2, (0, ring(500, METAL, 0.1), 0.4), (0.12, ring(210, METAL, 0.25), 1), (0.12, ring(90, WOOD, 0.3), 1.2), (0.13, ring(1560, BELL, 1.0), 0.45))


def hoof(loud=1.0):
    return mix(0.2, (0, ring(dice.uniform(560, 700), [(1, 1, 0.045), (1.8, 0.6, 0.03), (3.4, 0.4, 0.015)], 0.15), loud), (0, decay(band(noise(0.05), 200, 1800), 0.018), 0.6 * loud))


def loop_haunted_trade_hooves():
    """One horse at a walk with a heavy carriage behind it, on stones."""
    n, beat = 9.2, 0.4
    steps = [(i * beat + dice.uniform(-0.012, 0.012) + 0.02, hoof(1.0 if i % 4 in (0, 2) else 0.75), 0.8) for i in range(int(n / beat))]
    wheels = band(noise(n), 60, 420) * 0.16 * (0.8 + 0.3 * sine(2.1, n))
    rattle = [(dice.uniform(0, n - 0.3), ring(dice.uniform(900, 2200), METAL, 0.2), 0.05) for _ in range(30)]
    creaks = [(t, creak(0.5, 240, 800, 14), 0.12) for t in (1.1, 3.7, 6.3)]
    return room(mix(n, *steps, (0, wheels, 1), *rattle, *creaks), 0.4, 0.15, tail=False)


def haunted_trade_hoof():
    return mix(1.0, (0, hoof(), 1), (0.5, hoof(0.7), 1))


def haunted_trade_snort():
    n = 1.0
    flutter = 0.5 + 0.5 * np.sign(sine(slide(34, 17, n), n)) * np.linspace(1, 0.4, int(n * RATE))
    x = band(noise(n), 180, 2600) * flutter
    return shape(x, 0.04, 0.45)


def haunted_trade_whicker():
    n = 1.3
    f = slide(330, 210, n) * (1 + 0.1 * sine(slide(13, 9, n), n))
    x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / RATE) / k for k in range(1, 9)) * (0.55 + 0.45 * sine(slide(13, 9, n), n))
    return shape(band(x + 0.5 * band(noise(n), 300, 2500), 250, 2600), 0.08, 0.5)


def haunted_trade_bells():
    return mix(1.6, *[(t + dice.uniform(0, 0.03), ring(dice.uniform(2300, 3900), BELL, 0.9), dice.uniform(0.3, 0.8)) for t in (0, 0.06, 0.1, 0.22, 0.27, 0.33, 0.46, 0.55, 0.7) for _ in range(2)])


def haunted_trade_sweep():
    return mix(0.7, (0, shape(band(noise(0.6), 900, 6500) * (0.6 + 0.4 * band(noise(0.6), high=40) * 5), 0.12, 0.3), 1))


def haunted_trade_slot():
    return mix(0.35, (0, shape(band(noise(0.12), 800, 4000), 0.02, 0.05), 0.35), (0.11, ring(430, WOOD, 0.15), 1))


def haunted_trade_wind_out():
    f = slide(196, 120, 2.2, 2)
    x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / RATE) / k ** 0.8 for k in range(1, 10)) * np.linspace(1, 0, int(2.2 * RATE)) ** 1.5
    return shape(x * 0.6 + band(noise(2.2), 200, 900) * np.linspace(0.2, 0.7, int(2.2 * RATE)) * 0.6, 0.05, 0.5)


def haunted_trade_treadle():
    return mix(0.6, (0, shape(band(noise(0.5), 120, 700), 0.15, 0.25), 0.5), (0.02, creak(0.3, 300, 900, 18), 0.25))


# --- The organ: one breath of each reed that repeats without a seam, every fourth key.

BREATH = 1.5


def reed(note, partials, beat, wind):
    """Whole numbers of waves in BREATH, so the end meets the beginning."""
    base, x = round(hertz(note) * BREATH), silence(BREATH)
    for number, loud in partials:
        if base * number / BREATH > 9000:
            break
        phase = 1.7 * number ** 2
        x += loud * (sine(base * number / BREATH, BREATH, phase) + 0.45 * sine((base * number + beat) / BREATH, BREATH, phase + 1))
    n = len(x)
    air = np.fft.irfft(np.fft.rfft(noise(BREATH)) * np.exp(-((np.fft.rfftfreq(n, 1 / RATE) - 1400) / 900) ** 2), n)
    return x / np.max(np.abs(x)) + wind * air / np.max(np.abs(air))


def organ_reeds():
    made = {}
    for note in range(24, 101, 4):
        soft = np.exp(-max(0, note - 72) / 24)
        made[f"haunted_trade_reed_{note}"] = (reed(note, [(k, (1.0 if k % 2 else 0.8) / k ** 0.85 * (1.4 if k in (3, 4, 5) else 1)) for k in range(1, 26)], 1, 0.02), 0.42 * soft)
        made[f"haunted_trade_flute_{note}"] = (reed(note, [(1, 1), (2, 0.28), (3, 0.12), (4, 0.05)], 2, 0.05), 0.5 * soft)
    return made


def main():
    wanted = sys.argv[1:]
    made = []
    for name, maker in list(globals().items()):
        if callable(maker) and getattr(maker, "__module__", "") == "__main__" and "haunted_trade" in name and (not wanted or name in wanted):
            save(name, maker(), 0.7)
            made.append(name)
    if not wanted or "organ" in wanted:
        for name, (x, peak) in organ_reeds().items():
            save(name, x, peak, 3)
            made.append(name)
    table = OUT.parents[1] / "docs" / "assets.csv"
    known = {row["path"] for row in csv.DictReader(table.open())}
    with table.open("a") as file:
        for name in made:
            if f"art/sounds/{name}.ogg" not in known:
                file.write(f"art/sounds/{name}.ogg,Made by tools/audio/haunted_trade.py,Made for Skyrise,Skyrise,Own work\n")
    print("made", len(made))


if __name__ == "__main__":
    main()
