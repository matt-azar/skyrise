"""Makes the sounds of the moon golf course and the bed shop in the mall. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *

HARD = [(1, 1, 0.05), (2.4, 0.6, 0.03), (4.6, 0.4, 0.02)]


# Golf.

def mall_golf_putt():
    return mix(0.25, (0, ring(1150, HARD, 0.1), 0.9), (0, decay(band(noise(0.04), 1200, 6000), 0.008), 0.6), (0.004, ring(410, WOOD, 0.12), 0.5))


def mall_golf_bank():
    return mix(0.3, (0, ring(520, WOOD, 0.2), 1), (0, decay(band(noise(0.04), 700, 4000), 0.012), 0.5))


def mall_golf_land():
    return mix(0.35, (0, decay(sine(slide(160, 70, 0.2), 0.2), 0.12), 1), (0, decay(band(noise(0.06), 300, 2500), 0.03), 0.5))


def mall_golf_star():
    x = mix(1.1, (0, vibes(84, 0.6, 0.8), 0.8), (0.03, vibes(91, 0.5, 0.6), 0.5), (0, decay(sine(slide(500, 1500, 0.09), 0.09), 0.08), 0.35))
    return room(x, 0.6, 0.2)


def mall_golf_cup():
    knocks = [(0, 1.0, 430), (0.075, 0.6, 470), (0.125, 0.4, 445), (0.16, 0.25, 480)]
    x = mix(1.7, *[(t, ring(f, WOOD, 0.18), v) for t, v, f in knocks], *[(t, decay(band(noise(0.05), 300, 2400), 0.02), v * 0.6) for t, v, f in knocks],
            (0.32, vibes(72, 0.3, 0.6), 0.35), (0.42, vibes(79, 0.3, 0.6), 0.35), (0.52, vibes(84, 0.9, 0.7), 0.4))
    return room(x, 0.7, 0.2)


def mall_golf_splash():
    x = decay(band(noise(0.7), 300, 5000), 0.35, 0.01) * 0.7
    out = mix(1.2, (0, x, 1))
    for i in range(12):
        f = dice.uniform(500, 1400)
        out += mix(1.2, (dice.uniform(0.05, 0.8), decay(sine(slide(f, f * 1.8, 0.07), 0.07), 0.05, 0.004), dice.uniform(0.15, 0.45)))
    return room(out, 0.5, 0.2)


def mall_golf_swallow():
    n = 5.0
    x = sine(slide(150, 24, n, 0.5), n) + 0.5 * sine(slide(226, 36, n, 0.5), n) + 0.25 * sine(slide(75, 20, n), n)
    x = shape(x, 0.02, 2.0) * np.linspace(1, 0.6, len(x))
    air = band(noise(n), 60, 900) * shape(np.ones(int(n * RATE)), 1.2, 2.5) * 0.35
    return room(x + air, 2.5, 0.5, 1500)


def mall_golf_rise():
    notes = [(0, 60), (0.7, 67), (1.4, 71), (2.1, 74), (2.8, 79), (3.5, 83), (4.4, 86), (5.4, 91)]
    x = mix(9, *[(t, vibes(n, 2.5, 0.6), 0.45) for t, n in notes], (0, strings(48, 5.5, 0.4), 0.25), (2.4, strings(67, 4.0, 0.35), 0.2))
    return room(x, 2.8, 0.45)


def mall_golf_lights():
    x = silence(1.6)
    for t in (0.02, 0.3, 0.42, 0.7, 0.95):
        x += mix(1.6, (t, ring(2100, METAL, 0.1), 0.25), (t, decay(band(noise(0.05), 1500, 7000), 0.01), 0.5), (t, shape(sine(120, 0.12) + 0.5 * sine(240, 0.12), 0.005, 0.05), 0.35))
    return x


def loop_mall_golf_space():
    n = 24
    x = sum(sine(f, n, i) * (0.5 + 0.5 * sine(1 / p, n, i)) * v for i, (f, p, v) in enumerate(((65.4, 12, 1), (98, 8, 0.7), (130.8, 24, 0.5), (164.8, 12, 0.35), (246.9, 8, 0.22), (329.6, 6, 0.12))))
    for i in range(9):
        x += mix(n, (dice.uniform(0, 21), vibes(int(dice.choice([72, 76, 79, 83, 88, 91])), 1.4, 0.5), dice.uniform(0.08, 0.2)))
    return seamless(room(x + band(noise(n), 100, 500) * 0.12, 2.5, 0.4, tail=False), 3)


def loop_mall_golf_rocket():
    x = band(noise(4), 40, 700) + band(noise(4), 700, 3000) * 0.25
    return seamless(x * (0.85 + 0.15 * sine(17, 4)), 0.6)


def loop_mall_golf_roll():
    x = band(noise(3), 180, 1400) * 0.6 + band(noise(3), 60, 200)
    return seamless(x * (0.85 + 0.15 * sine(9, 3)), 0.5)


def loop_mall_golf_swirl():
    t = times(4)
    x = band(noise(4), 500, 2200) * (0.5 + 0.5 * np.sin(2 * np.pi * 1.5 * t)) + sine(220, 4) * 0.12 + band(noise(4), 100, 300) * 0.6
    return seamless(x, 0.6)


def mall_golf_torch():
    return mix(0.15, (0, decay(band(noise(0.03), 1200, 6000), 0.008), 1), (0.03, ring(1700, METAL, 0.06), 0.3))


def mall_golf_scale():
    x = mix(1.6, (0, decay(sine(slide(120, 60, 0.15), 0.15), 0.1), 0.8), *[(0.2 + i * 0.09 * (1 + i * 0.08), decay(band(noise(0.03), 1500, 6000), 0.006), 0.5) for i in range(9)], (1.2, vibes(76, 0.3, 0.6), 0.4))
    return x


def mall_golf_register():
    x = mix(1.4, (0, ring(300, METAL, 0.2), 0.4), (0.02, decay(band(noise(0.1), 500, 3000), 0.04), 0.7), (0.12, ring(1900, BELL, 1.1), 0.7), (0.16, decay(band(noise(0.3), 200, 1200), 0.2), 0.4))
    return room(x, 0.5, 0.15)


# Beds.

def mall_beds_lie():
    x = mix(1.1, (0, decay(band(noise(0.5), 200, 2200), 0.3, 0.05), 0.7), (0.1, decay(sine(slide(90, 55, 0.3), 0.3), 0.2, 0.02), 0.8), (0.25, decay(band(noise(0.5), 500, 4500), 0.3, 0.08), 0.35))
    return x


def mall_beds_plank():
    return mix(0.6, (0, ring(150, WOOD, 0.3), 1), (0, decay(sine(slide(110, 60, 0.2), 0.2), 0.12), 0.9), (0.02, decay(band(noise(0.08), 300, 2000), 0.03), 0.6), (0.2, ring(240, WOOD, 0.2), 0.3))


def mall_beds_slosh():
    n = 2.6
    x = band(noise(n), 120, 900) * np.abs(sine(0.9, n)) ** 2 * np.exp(-times(n) * 0.8)
    for i in range(16):
        f = dice.uniform(180, 520)
        x += mix(n, (dice.uniform(0, 2.2), decay(sine(slide(f, f * 1.7, 0.12), 0.12), 0.09, 0.01), dice.uniform(0.1, 0.4)))
    return room(x, 0.4, 0.15, 1500)


def mall_beds_spring():
    out = silence(1.1)
    for t, f, v in ((0, 210, 1), (0.11, 260, 0.6), (0.2, 190, 0.4)):
        n = 0.7
        wob = f * (1 + 0.25 * np.exp(-times(n) * 6) * np.sin(2 * np.pi * 24 * times(n)))
        out += mix(1.1, (t, decay(sine(wob, n) + 0.4 * sine(wob * 2.76, n), 0.4), v))
    return out


def loop_mall_beds_motor():
    x = sum(sine(98 * k, 3, k) / k for k in range(1, 8)) * 0.3 + band(noise(3), 300, 1800) * 0.3
    return seamless(x * (0.9 + 0.1 * sine(14, 3)), 0.4)


def loop_mall_beds_massage():
    x = sum(sine(41 * k, 4, k) / k for k in range(1, 7)) * (0.65 + 0.35 * sine(1.5, 4)) + band(noise(4), 60, 300) * 0.3
    return seamless(x, 0.4)


def mall_beds_rip():
    n = 0.5
    grains = np.sign(noise(n)) * (np.abs(noise(n)) > 0.985)
    return shape(band(noise(n), 1500, 9000) * 0.5 + fftconvolve(grains, decay(noise(0.01), 0.004))[: int(n * RATE)] * 0.6, 0.01, 0.1) * np.linspace(0.5, 1, int(n * RATE))


def mall_beds_cloth():
    x = band(noise(0.8), 700, 6000) * np.interp(times(0.8), [0, 0.1, 0.25, 0.4, 0.8], [0, 1, 0.3, 0.7, 0])
    return x


def mall_beds_pillow():
    return mix(0.4, (0, decay(band(noise(0.3), 100, 900), 0.12, 0.004), 1), (0, decay(sine(slide(130, 60, 0.2), 0.2), 0.1), 0.6))


def mall_beds_baa():
    n = 0.75
    t = times(n)
    f = np.interp(t, [0, 0.1, 0.6, n], [390, 430, 400, 340]) * (1 + 0.06 * np.sin(2 * np.pi * 9.5 * t))
    buzz = sum(sine(f * k, n) / k ** 0.8 for k in range(1, 16))
    x = band(buzz, 600, 1100) + 0.7 * band(buzz, 1700, 2400) + 0.2 * buzz
    return room(shape(x * (0.7 + 0.3 * np.sin(2 * np.pi * 9.5 * t)), 0.04, 0.2), 0.5, 0.15)


def mall_beds_counter():
    return mix(0.2, (0, decay(band(noise(0.04), 1500, 7000), 0.01), 0.9), (0.05, ring(1300, METAL, 0.1), 0.35))


# The alarm clocks.

def loop_mall_beds_alarm_bell():
    x = silence(2.0)
    for i in range(int(2.0 * 22)):
        x += mix(2.0, (i / 22, ring(2350 if i % 2 else 2620, [(1, 1, 0.12), (2.7, 0.5, 0.08), (5.2, 0.3, 0.04)], 0.14), 0.6))
    return x


def loop_mall_beds_alarm_beep():
    one = shape(np.sign(sine(2050, 0.07)) * 0.5, 0.002, 0.004)
    return mix(1.0, *[(i * 0.125, one, 1) for i in range(4)])


def loop_mall_beds_alarm_buzz():
    x = band(np.sign(sine(119, 1.2)) + 0.5 * np.sign(sine(238, 1.2)), 80, 3500)
    return mix(1.8, (0, shape(x, 0.005, 0.02), 0.8))


def loop_mall_beds_alarm_chime():
    return mix(4.0, *[(i * 0.45, vibes(n, 1.4, 0.6), 0.6) for i, n in enumerate((79, 76, 72, 67, 72, 76))])


def loop_mall_beds_alarm_rooster():
    n = 1.9
    t = times(n)
    f = np.interp(t, [0, 0.12, 0.2, 0.32, 0.4, 0.8, 1.3, 1.9], [520, 720, 640, 880, 820, 1010, 900, 420])
    loud = np.interp(t, [0, 0.03, 0.13, 0.17, 0.22, 0.32, 0.36, 0.45, 1.2, 1.7, 1.9], [0, 1, 0.8, 0, 1, 0.8, 0, 1, 0.9, 0.3, 0])
    x = sum(sine(f * k * (1 + 0.01 * np.sin(2 * np.pi * 28 * t)), n) / k ** 0.9 for k in range(1, 9))
    return mix(4.2, (0, room(band(x, 500, 5000) * loud, 0.6, 0.2), 0.8))


def loop_mall_beds_alarm_soft():
    x = silence(6)
    for i, n in enumerate((60, 64, 67, 71, 72, 71, 67, 64)):
        x += mix(6, (i * 0.7, electric_piano(n, 1.2, 0.4), 0.6))
    return x


# The sleep machine.

def loop_mall_beds_rain():
    x = band(noise(14), 1200, 9000) * 0.3 + band(noise(14), 200, 1200) * 0.12
    for i in range(420):
        x += mix(14, (dice.uniform(0, 13.8), decay(band(noise(0.03), 1500, 8000), 0.008), dice.uniform(0.1, 0.8)))
    return seamless(x, 1.5)


def loop_mall_beds_surf():
    t = times(18)
    swell = np.maximum(np.sin(2 * np.pi * t / 9), 0) ** 1.5
    return seamless(band(noise(18), 150, 900) * (0.25 + swell) + band(noise(18), 1500, 7000) * np.roll(swell, int(0.7 * RATE)) ** 2 * 0.7, 1.5)


def loop_mall_beds_fan():
    x = band(noise(6), 120, 900) + sum(sine(58 * k, 6, k) / k for k in range(1, 5)) * 0.15
    return seamless(x * (0.92 + 0.08 * sine(6.5, 6)), 1)


def loop_mall_beds_train():
    n = 16
    x = band(noise(n), 40, 260) * 0.8
    beat = 0.8
    for i in range(int(n / beat)):
        for late, v in ((0, 1), (0.13, 0.75)):
            x += mix(n, (i * beat + late, decay(band(noise(0.12), 90, 700), 0.07), v * 1.3))
    horn = sum(sine(f, 2.4) for f in (277, 330, 415, 494)) * 0.25
    x += mix(n, (8.2, room(shape(horn, 0.2, 0.9), 2.5, 0.9, 1100), 0.35))
    return seamless(x, 0.8)


def loop_mall_beds_fire():
    x = band(noise(12), 60, 500) * 0.35
    for i in range(170):
        x += mix(12, (dice.uniform(0, 11.9), decay(band(noise(0.03), 900, 7000), dice.uniform(0.003, 0.015)), dice.uniform(0.1, 1.1) ** 2))
    return seamless(x, 1)


def loop_mall_beds_next_door():
    """Two people talking on the other side of a wall. There are no words in it."""
    n = 22
    x = band(noise(n), 60, 200) * 0.05
    for who, base in ((0, 118), (1, 196)):
        t = who * 3.1 + 0.4
        while t < n - 3:
            for _ in range(int(dice.integers(5, 13))):
                long = dice.uniform(0.09, 0.26)
                f = slide(base * dice.uniform(0.9, 1.25), base * dice.uniform(0.85, 1.1), long)
                voice = sum(sine(f * k, long) / k for k in range(1, 9))
                formant = dice.uniform(300, 750)
                x += mix(n, (t, shape(band(voice, formant * 0.7, formant * 1.4), 0.02, 0.04), 0.5))
                t += long + dice.uniform(0.0, 0.05)
            t += dice.uniform(2.2, 4.0)
    return seamless(room(band(x, 90, 620, 3), 0.9, 0.5, 700, tail=False), 1.0)


def loop_mall_beds_ring():
    warble = (np.sign(sine(20, 2.0)) + 1) / 2
    x = (sine(1000, 2.0) * warble + sine(1250, 2.0) * (1 - warble))
    return mix(5.5, (0, room(shape(band(x, 600, 4000), 0.01, 0.05), 0.4, 0.2), 0.8))


def loop_mall_beds_room():
    n = 26
    x = sum(sine(f, n, i) * (0.5 + 0.5 * sine(1 / p, n, i)) * v for i, (f, p, v) in enumerate(((110, 13, 1), (164.8, 26, 0.6), (220, 8.67, 0.4), (277.2, 13, 0.25))))
    for i in range(10):
        x += mix(n, (1 + i * 2.3, vibes(int((69, 73, 76, 80, 81, 76, 73, 71, 68, 64)[i]), 1.6, 0.4), 0.22))
    return seamless(room(x, 2.0, 0.4, 2500, tail=False), 2)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("mall_", "loop_mall_")) and (not wanted or name in wanted):
            save(name, make(), quality=1 if name.startswith("loop_") else 2)
            print(name)
