"""Makes the sounds of Marlowe's and The Other Shoe. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def tap(low, high, seconds=0.02):
    return decay(band(noise(0.12), low, high), seconds)


def rustle(seconds, low=1500, high=9000, grains=40):
    return mix(seconds, *[(dice.uniform(0, seconds * 0.85), decay(band(noise(0.08), low, high), dice.uniform(0.01, 0.05)), dice.uniform(0.2, 1)) for _ in range(grains)])


def mall_w15_chime():
    return room(mix(3.4, *[(i * 0.42, vibes(n, 1.6, 0.8), 0.7) for i, n in enumerate((76, 72, 67))]), 1.0, 0.3)


def mall_w15_chime_end():
    return room(mix(2.4, *[(i * 0.36, vibes(n, 1.2, 0.8), 0.6) for i, n in enumerate((67, 76))]), 1.0, 0.3)


def mall_w15_hangers():
    return mix(1.3, *[(0.02 + i * 0.07 * (1 + i * 0.04) + dice.uniform(0, 0.02), mix(0.2, (0, ring(dice.uniform(1500, 2600), METAL, 0.16), 0.35), (0, tap(1500, 7000, 0.01), 0.5)), 1 - i * 0.05) for i in range(13)], (0, rustle(1.0, 500, 3000, 24), 0.25))


def mall_w15_spray():
    return shape(mix(0.55, (0, tap(800, 5000, 0.015), 0.6), (0.03, shape(band(noise(0.32), 3500, 13000), 0.02, 0.2), 0.8), (0.4, tap(600, 3000, 0.01), 0.3)))


def mall_w15_drip():
    x = 0
    return room(mix(0.4, (0, decay(sine(slide(600, 1500, 0.09, 0.5), 0.09), 0.06), 1), (0.05, decay(sine(slide(900, 2100, 0.06, 0.5), 0.06), 0.04), 0.4)), 0.3, 0.15)


def mall_w15_wrap():
    return mix(2.4, (0, rustle(1.5, 1200, 9000, 70), 0.8), (1.45, shape(band(noise(0.3), 2500, 9000), 0.02, 0.1) * np.linspace(0.3, 1, int(0.3 * RATE)), 0.7), (1.8, tap(1000, 6000, 0.03), 0.8), (1.95, rustle(0.4, 2000, 9000, 14), 0.4))


def mall_w15_rip():
    x = band(noise(0.7), 1200, 9000) * (0.4 + 0.6 * (dice.uniform(0, 1, int(0.7 * RATE)) > 0.86).astype(float))
    return mix(1.1, (0, shape(x, 0.02, 0.1), 1), (0.6, rustle(0.45, 1500, 8000, 20), 0.7))


def mall_w15_tape():
    return mix(0.75, (0, shape(band(noise(0.42), 1800, 7000), 0.03, 0.05) * (0.7 + 0.3 * sine(38, 0.42)), 0.6), (0.42, ring(1250, METAL, 0.2), 0.4), (0.42, tap(800, 5000, 0.02), 1))


def mall_w15_till():
    return room(mix(1.5, *[(i * 0.08, tap(1200, 6000, 0.012), 0.5) for i in range(3)], (0.3, ring(1900, BELL, 1.0), 0.8), (0.42, tap(200, 1800, 0.06), 0.9)), 0.4, 0.15)


def mall_w15_slide():
    return mix(0.6, (0, shape(band(noise(0.45), 700, 4000), 0.05, 0.1), 0.5), (0.45, ring(700, METAL, 0.12), 0.4))


def mall_w15_touch(): # The measuring bar meets something.
    return mix(0.3, (0, tap(150, 900, 0.05), 1), (0, tap(1500, 5000, 0.01), 0.25))


def mall_w15_drop(): # One shoe, on the floor above.
    x = mix(0.6, (0, decay(sine(slide(120, 62, 0.3, 0.5), 0.3), 0.2), 1), (0, tap(90, 700, 0.06), 0.9), (0.17, tap(90, 500, 0.04), 0.35), (0.17, decay(sine(80, 0.15), 0.1), 0.3))
    return room(band(x, None, 700), 0.9, 0.35, 900)


def mall_w15_ladder():
    return mix(1.0, (0, shape(band(noise(0.8), 120, 900), 0.1, 0.25), 0.8), *[(i * 0.11, tap(500, 3000, 0.01), 0.3) for i in range(7)], (0.85, tap(150, 1200, 0.04), 0.8))


def mall_w15_box():
    return mix(0.5, (0, shape(band(noise(0.16), 400, 3500), 0.03, 0.08), 0.6), (0.17, tap(150, 1100, 0.05), 0.8), (0.2, rustle(0.25, 2500, 9000, 10), 0.4))


def loop_mall_w15_brushes():
    hum = sum(sine(60 * k, 3.0) * w for k, w in ((1, 0.5), (2, 1), (3, 0.3), (5, 0.25)))
    return seamless(hum * 0.35 + band(noise(3.0), 900, 5000) * (0.35 + 0.15 * sine(11, 3.0)), 0.5)


def loop_mall_w15_xray():
    return seamless(sum(sine(60 * k, 4.0) * w for k, w in ((2, 1), (4, 0.5), (6, 0.4), (10, 0.2))) * 0.6 + band(noise(4.0), 3000, 9000) * 0.12 * (1 + sine(0.5, 4.0)), 1.0)


def loop_mall_w15_snow(): # The music box in the winter window. Our own tune.
    tune = [(0, 84), (1, 79), (1.5, 81), (2, 83), (3, 88), (4, 86), (5, 83), (6, 79), (7, 81), (7.5, 83), (8, 84), (9, 79), (9.5, 76), (10, 77), (11, 81), (12, 79), (13, 77), (13.5, 76), (14, 74), (15, 79),
            (0, 60), (2, 67), (4, 59), (6, 67), (8, 57), (10, 65), (12, 55), (14, 59)]
    def comb(note, seconds, loud):
        return shape(ring(hertz(note), [(1, 1, 1.0), (3.0, 0.25, 0.3), (6.2, 0.18, 0.12), (10, 0.05, 0.05)], 1.6) * loud, 0.001, 0.3)
    return echo_loop(play(comb, [(b, n, 1, 0.8 if n > 70 else 0.45) for b, n in tune], 76, 16), 0.9, 0.2)


# Shoes. Three of each, so they don't sound like a clock.

def mall_w15_step_tap_0(): return room(mix(0.2, (0, ring(2300, METAL, 0.12), 0.5), (0, tap(1500, 9000, 0.012), 1), (0.05, ring(2900, METAL, 0.1), 0.4), (0.05, tap(2000, 9000, 0.01), 0.7)), 0.3, 0.15)
def mall_w15_step_tap_1(): return room(mix(0.2, (0, ring(2500, METAL, 0.12), 0.5), (0, tap(1500, 9000, 0.012), 1), (0.07, ring(2200, METAL, 0.1), 0.35), (0.07, tap(2000, 9000, 0.01), 0.6)), 0.3, 0.15)
def mall_w15_step_tap_2(): return room(mix(0.25, (0, ring(2200, METAL, 0.12), 0.4), (0, tap(1500, 9000, 0.012), 0.8), (0.06, tap(2000, 9000, 0.01), 0.7), (0.11, ring(2700, METAL, 0.1), 0.5), (0.11, tap(2000, 9000, 0.012), 1)), 0.3, 0.15)
def mall_w15_step_heel_0(): return room(mix(0.18, (0, ring(980, WOOD, 0.1), 1), (0, tap(900, 5000, 0.012), 0.7), (0.055, tap(500, 2500, 0.02), 0.35)), 0.4, 0.2)
def mall_w15_step_heel_1(): return room(mix(0.18, (0, ring(1040, WOOD, 0.1), 1), (0, tap(900, 5000, 0.012), 0.7), (0.05, tap(500, 2500, 0.02), 0.3)), 0.4, 0.2)
def mall_w15_step_heel_2(): return room(mix(0.18, (0, ring(930, WOOD, 0.1), 1), (0, tap(900, 5000, 0.012), 0.6), (0.06, tap(500, 2500, 0.02), 0.4)), 0.4, 0.2)
def mall_w15_step_clog_0(): return room(mix(0.25, (0, ring(410, WOOD, 0.16), 1.2), (0, tap(300, 2500, 0.02), 0.5), (0.09, ring(350, WOOD, 0.14), 0.7)), 0.4, 0.2)
def mall_w15_step_clog_1(): return room(mix(0.25, (0, ring(450, WOOD, 0.16), 1.2), (0, tap(300, 2500, 0.02), 0.5), (0.1, ring(380, WOOD, 0.14), 0.6)), 0.4, 0.2)
def mall_w15_step_clog_2(): return room(mix(0.25, (0, ring(385, WOOD, 0.16), 1.2), (0, tap(300, 2500, 0.02), 0.5), (0.08, ring(420, WOOD, 0.14), 0.7)), 0.4, 0.2)


def squeak(a, b, seconds=0.13):
    wobble = slide(a, b, seconds, 0.6) * (1 + 0.02 * sine(40, seconds))
    return shape(sine(wobble, seconds) + 0.5 * sine(wobble * 2, seconds) + 0.3 * sine(wobble * 3, seconds), 0.01, 0.04)


def mall_w15_step_squeak_0(): return mix(0.25, (0.02, squeak(900, 1500), 0.5), (0, tap(200, 1500, 0.03), 0.8))
def mall_w15_step_squeak_1(): return mix(0.25, (0.02, squeak(1300, 1050, 0.1), 0.5), (0, tap(200, 1500, 0.03), 0.8))
def mall_w15_step_squeak_2(): return mix(0.25, (0.03, squeak(1000, 1750, 0.09), 0.5), (0, tap(200, 1500, 0.03), 0.8))


def squelch(pitch):
    bubbles = [(dice.uniform(0.02, 0.2), decay(sine(slide(pitch * dice.uniform(0.6, 1), pitch * dice.uniform(1.4, 2.4), 0.06), 0.06), 0.045), dice.uniform(0.3, 0.8)) for _ in range(7)]
    return mix(0.36, (0, shape(band(noise(0.22), 200, 1600), 0.03, 0.12), 0.7), *bubbles)


def mall_w15_step_wet_0(): return squelch(240)
def mall_w15_step_wet_1(): return squelch(300)
def mall_w15_step_wet_2(): return squelch(210)
def mall_w15_step_soft_0(): return shape(band(noise(0.3), 500, 3200) * np.sin(np.linspace(0, np.pi, int(0.3 * RATE))) ** 2, 0.05, 0.1)
def mall_w15_step_soft_1(): return shape(band(noise(0.26), 600, 3600) * np.sin(np.linspace(0, np.pi, int(0.26 * RATE))) ** 2, 0.05, 0.1)
def mall_w15_step_soft_2(): return shape(band(noise(0.34), 450, 3000) * np.sin(np.linspace(0, np.pi, int(0.34 * RATE))) ** 2, 0.05, 0.1)
def mall_w15_step_stairs_0(): return room(mix(0.2, (0, tap(150, 1400, 0.035), 1), (0.07, tap(400, 3000, 0.015), 0.4)), 0.9, 0.5)
def mall_w15_step_stairs_1(): return room(mix(0.2, (0, tap(170, 1500, 0.035), 1), (0.08, tap(400, 3000, 0.015), 0.35)), 0.9, 0.5)
def mall_w15_step_stairs_2(): return room(mix(0.2, (0, tap(130, 1300, 0.035), 1), (0.06, tap(400, 3000, 0.015), 0.45)), 0.9, 0.5)


# The dancing lesson: a waltz in eight steps, then its ending.

WALTZ = [(60, 64, 67, 76), (60, 67, 72), (64, 67, 72), (55, 62, 65, 74), (59, 65, 67), (62, 65, 67), (57, 60, 64, 72), (59, 62, 67, 71)]


def bar(i):
    notes = WALTZ[i]
    return room(mix(1.3, (0, bass(notes[0] - 12, 0.4, 0.8), 0.5), *[(0, electric_piano(n, 0.5, 0.7), 0.3) for n in notes], (0, electric_piano(notes[-1] + 12, 0.6, 0.8), 0.45)), 0.5, 0.2)


def mall_w15_waltz_0(): return bar(0)
def mall_w15_waltz_1(): return bar(1)
def mall_w15_waltz_2(): return bar(2)
def mall_w15_waltz_3(): return bar(3)
def mall_w15_waltz_4(): return bar(4)
def mall_w15_waltz_5(): return bar(5)


def mall_w15_waltz_end():
    beat = 0.42
    tune = [(0, 76, 2), (2, 74, 1), (3, 72, 2), (5, 74, 1), (6, 76, 1), (7, 79, 1), (8, 77, 1), (9, 72, 3)]
    chords = [(0, (48, 64, 67)), (3, (45, 60, 64)), (6, (43, 62, 65)), (9, (48, 64, 67, 72))]
    parts = [(b * beat, electric_piano(n, l * beat, 0.8), 0.6) for b, n, l in tune]
    for b, notes in chords:
        parts.append((b * beat, bass(notes[0], 0.6, 0.8), 0.5))
        parts += [((b + k) * beat, electric_piano(n, 0.35, 0.5), 0.3) for k in (1, 2) for n in notes[1:]]
    return room(mix(6.0, *parts, (9 * beat, vibes(84, 1.5, 0.6), 0.4)), 0.8, 0.25)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("mall_w15_", "loop_mall_w15_")):
            save(name, make())
            print(name)
