#!/usr/bin/env python3
"""Makes the sounds of the mail room, the freight halls and the lost and found.

  tools/audio/basement_freight.py                Make whatever is missing
  tools/audio/basement_freight.py freight_horn   Make these again
"""
import sys

from synth import *

SAW = lambda f, seconds, n=8: sum(sine(f * k, seconds) / k for k in range(1, n))


def tick(f=700, loud=1.0):
    return mix(0.12, (0, ring(f, WOOD, 0.1), 0.7 * loud), (0, decay(band(noise(0.04), 1200, 6000), 0.01), 0.7 * loud))


def clank(f=420, seconds=0.5):
    return mix(seconds, (0, ring(f, METAL, seconds, 0.02), 0.8), (0, decay(band(noise(0.08), 300, 4000), 0.03), 1))


def thump(f=85, seconds=0.35):
    return mix(seconds, (0, decay(sine(slide(f * 1.5, f * 0.7, seconds), seconds), seconds * 0.7), 1), (0, decay(band(noise(0.1), 150, 1400), 0.04), 0.8))


def rustle(seconds, low=1800, high=8000, grain=26):
    x = band(noise(seconds), low, high)
    steps = np.repeat(dice.uniform(0.05, 1, int(seconds * grain) + 1), RATE // grain + 1)[: len(x)]
    return shape(x * band(steps, None, 60), 0.02, 0.1)


# The forklift
def freight_forklift_start():
    n = 1.5
    return mix(n, (0, clank(900, 0.2), 0.5), (0.12, clank(300, 0.3), 0.7), (0.2, shape(sine(slide(20, 118, n - 0.2, 0.6), n - 0.2) + 0.5 * sine(slide(40, 236, n - 0.2, 0.6), n - 0.2), 0.05, 0.4), 0.6))


def freight_forklift_stop():
    return mix(1.2, (0, shape(sine(slide(118, 25, 1.1), 1.1) + 0.4 * sine(slide(236, 50, 1.1), 1.1), 0.02, 0.5), 0.6), (0.9, clank(260, 0.3), 0.7))


def loop_freight_forklift():
    n = 3.0
    x = sine(118, n) + 0.5 * sine(236.7, n) + 0.25 * sine(708, n) * (1 + 0.4 * sine(5, n)) + 0.12 * sine(1416, n)
    return seamless(x * (1 + 0.1 * sine(2, n)) + 0.35 * band(noise(n), 200, 1500))


def loop_freight_pump():
    n = 3.0
    return seamless(sum(sine(196 * k, n) / k for k in (1, 2, 3, 5)) * (1 + 0.25 * sine(24, n)) + 0.8 * band(noise(n), 900, 4500))


def freight_horn():
    return shape((SAW(330, 0.7, 10) + SAW(415, 0.7, 10)) * (1 + 0.2 * sine(38, 0.7)), 0.02, 0.12)


def freight_bump():
    return mix(0.7, (0, thump(70), 1), (0.02, clank(240, 0.6), 0.5), (0.13, clank(310, 0.3), 0.25))


def freight_pallet_up():
    return mix(0.8, (0, ring(170, WOOD, 0.3), 1), (0.05, shape(band(noise(0.4), 200, 1200) * (0.6 + 0.4 * sine(31, 0.4)), 0.02, 0.25), 0.5), (0.35, ring(230, WOOD, 0.2), 0.6))


def freight_pallet_down():
    return mix(0.8, (0, thump(75), 1), (0.01, ring(150, WOOD, 0.3), 1), (0.09, ring(190, WOOD, 0.2), 0.6), (0.17, ring(170, WOOD, 0.2), 0.3))


# Things from the shelves
def freight_tear(): return rustle(0.55, 1500, 9000, 70)


def freight_hand_bell():
    x = ring(1760, BELL, 1.2)
    return mix(1.6, (0, x, 1), (0.22, x, 0.8), (0.4, x, 0.9))


def freight_trumpet():
    n = 1.1
    x = sum(sine(233 * k * (1 + 0.004 * sine(5.5, n)), n) * w for k, w in zip(range(1, 11), (0.6, 0.9, 1, 0.9, 0.7, 0.5, 0.4, 0.3, 0.2, 0.1)))
    return shape(x + 0.4 * band(noise(n), 800, 3000) * np.linspace(1, 0, int(n * RATE)) ** 4, 0.06, 0.25)


def freight_accordion():
    n = 2.0
    chord = sum(SAW(f * d, n, 9) for f in (220, 261.6, 329.6) for d in (0.996, 1.004))
    return shape(chord * (0.7 + 0.3 * np.sin(np.linspace(0, np.pi, int(n * RATE)))) + 0.6 * band(noise(n), 400, 2500), 0.2, 0.5)


def freight_drum():
    return mix(0.9, (0, decay(sine(slide(220, 170, 0.5), 0.5), 0.35), 1), (0, decay(band(noise(0.35), 1200, 7000), 0.22), 0.6), (0.3, decay(sine(slide(220, 170, 0.5), 0.5), 0.3), 0.7), (0.3, decay(band(noise(0.35), 1200, 7000), 0.2), 0.5))


def freight_music_box(): # A little tune of our own that does not finish.
    tune = [(0, 76), (1, 79), (2, 83), (3, 81), (4.5, 79), (5, 76), (6, 78), (7, 79), (8, 74), (10, 76), (11, 79), (12, 84), (13, 83), (14.6, 79), (16, 81), (17.4, 78)]
    pin = [(1, 1, 1.5), (3.0, 0.35, 0.5), (5.4, 0.25, 0.25), (8.9, 0.1, 0.1)]
    return room(mix(8.0, *[(0.36 * b * (1 + b * 0.008), ring(hertz(n), pin, 1.7), 0.7) for b, n in tune], *[(0.36 * b * (1 + b * 0.008), ring(hertz(n - 19), pin, 1.4), 0.35) for b, n in tune[::3]]), 0.4, 0.12)


def freight_alarm():
    n = 1.6
    hits = [(i * 0.045, ring(2100 if i % 2 else 2450, BELL, 0.25), 0.7) for i in range(int(n / 0.045))]
    return mix(n + 0.3, *hits)


def freight_type(): return mix(0.18, (0, clank(1300, 0.12), 0.5), (0.0, tick(320), 1))
def freight_receiver(): return mix(0.5, (0, tick(420), 1), (0.08, tick(520), 0.6), (0.1, ring(1900, BELL, 0.4), 0.15))
def freight_shell(): return shape(band(noise(3.2), 200, 1100) * (0.55 + 0.45 * sine(0.42, 3.2)) + 0.4 * band(noise(3.2), 500, 700), 0.6, 1.0)
def freight_squeak(): return mix(0.5, (0, shape(sine(slide(900, 1500, 0.14), 0.14), 0.02, 0.05), 0.8), (0.2, shape(sine(slide(1400, 850, 0.2), 0.2), 0.02, 0.1), 0.6))


def freight_static():
    return shape(band(noise(1.4), 700, 5000) * (0.5 + 0.5 * np.abs(sine(3.1, 1.4))) + 0.25 * sine(slide(600, 1900, 1.4), 1.4), 0.05, 0.3)


def freight_glass(): return mix(0.8, (0, ring(1650, GLASS, 0.7), 1), (0.06, ring(1890, GLASS, 0.5), 0.4))
def freight_ball(): return mix(0.9, *[(t, mix(0.2, (0, decay(sine(slide(260, 150, 0.15), 0.15), 0.1), 1), (0, decay(band(noise(0.03), 300, 2500), 0.01), 0.6)), l) for t, l in ((0, 1), (0.34, 0.6), (0.56, 0.35), (0.7, 0.2))])
def freight_shelf_take(): return mix(0.4, (0, shape(band(noise(0.22), 500, 3500), 0.03, 0.12), 0.6), (0.12, ring(520, METAL, 0.2), 0.18), (0.0, tick(300), 0.4))
def freight_shelf_put(): return mix(0.45, (0, tick(210), 1), (0.01, ring(330, METAL, 0.4), 0.35), (0.08, shape(band(noise(0.12), 500, 3000), 0.01, 0.08), 0.3))


def loop_freight_aisle(): # A very long room, breathing.
    n = 14.0
    air = band(noise(n), 60, 420) * (0.6 + 0.4 * sine(0.14, n)) + 0.2 * band(noise(n), 900, 1800) * (0.5 + 0.5 * sine(0.09, n, 2))
    hum = 0.05 * (sine(60, n) + 0.6 * sine(120, n) + 0.3 * sine(181, n) * (0.5 + 0.5 * sine(0.2, n)))
    return seamless(air + hum, 3.0)


def freight_relay(): return mix(0.3, (0, tick(900), 1), (0.03, tick(500), 0.6))


# The counter and the belts
def freight_shutter():
    return mix(0.95, (0, shape(band(noise(0.8), 250, 3500) * (0.5 + 0.5 * np.sign(sine(26, 0.8))), 0.05, 0.05), 0.6), (0.78, clank(230, 0.17), 1))


def freight_rummage():
    x = [(dice.uniform(0, 2.4), rustle(0.4), 0.4) for _ in range(6)] + [(dice.uniform(0.2, 2.6), tick(dice.uniform(180, 420)), dice.uniform(0.3, 0.9)) for _ in range(9)] + [(1.3, clank(700, 0.3), 0.3)]
    return room(mix(3.2, *x), 0.7, 0.4)


def loop_freight_belt():
    n = 4.0
    rollers = mix(n, *[(i * 0.125, tick(330 + 40 * (i % 3)), 0.35 + 0.15 * (i % 4 == 0)) for i in range(32)])
    return seamless(rollers + 0.7 * band(noise(n), 120, 900) + 0.35 * sine(58, n) + 0.2 * sine(116, n), 0.5)


def freight_arm(): return mix(0.6, (0, shape(band(noise(0.35), 1800, 6500), 0.01, 0.2), 0.5), (0.24, clank(340, 0.35), 0.9))


def freight_chute(): return mix(1.4, (0, shape(band(noise(1.1), 250, 1500) * slide(0.4, 1, 1.1), 0.1, 0.1), 0.6), (1.05, thump(110), 1))
def freight_lever(): return mix(0.35, (0, clank(520, 0.25), 0.7), (0.07, tick(260), 1))
def freight_scale(): return mix(1.0, (0, tick(220), 0.8), (0.03, ring(610, METAL, 0.5), 0.3), *[(0.12 + 0.09 * i, tick(1500), 0.3 - 0.03 * i) for i in range(7)])
def freight_key(): return mix(0.16, (0, tick(780), 1), (0.05, tick(560), 0.5))
def freight_frank(): return mix(1.0, (0, tick(240), 0.6), (0.05, shape(band(noise(0.4), 300, 2200) * (0.6 + 0.4 * sine(35, 0.4)), 0.02, 0.1), 0.6), (0.45, thump(100), 1), (0.62, ring(2600, BELL, 0.35), 0.25))
def freight_stamp(): return mix(0.4, (0, thump(130, 0.2), 1), (0, tick(260), 0.8), (0.16, tick(480), 0.2))


def loop_freight_tape():
    return seamless(band(noise(1.6), 1100, 8000) * (0.45 + 0.55 * np.abs(sine(41, 1.6))) + 0.4 * band(noise(1.6), 300, 900), 0.3)


def freight_string(): return mix(1.1, (0, rustle(0.5, 900, 4500, 50), 0.6), (0.5, rustle(0.3, 900, 4500, 60), 0.8), (0.85, pluck(50, 0.15, 0.8), 0.6))


def freight_write():
    return mix(1.3, *[(i * 0.1 + 0.02 * dice.random(), shape(band(noise(0.07), 2200, 7500), 0.02, 0.02), 0.4 + 0.6 * dice.random()) for i in range(12)])


def freight_carton(): return mix(0.7, (0, rustle(0.4, 350, 3000, 20), 0.9), (0.3, thump(140, 0.25), 0.7))
def freight_thud(): return mix(0.5, (0, thump(95), 1), (0.02, rustle(0.2, 300, 2500), 0.4))


# Pneumatic tubes and the mail
def freight_tube():
    return mix(2.0, (0, clank(480, 0.2), 0.6), (0.08, shape(band(noise(1.8), 400, 3800) * np.linspace(1, 0.05, int(1.8 * RATE)) ** 1.5, 0.05, 0.4), 0.9), (0.08, shape(sine(slide(240, 620, 1.2), 1.2), 0.05, 0.7), 0.25))


def freight_tube_in():
    n = 1.3
    return mix(1.8, (0, shape(band(noise(n), 400, 3800) * np.linspace(0.05, 1, int(n * RATE)) ** 1.6, 0.1, 0.05), 0.8), (0.1, shape(sine(slide(620, 230, 1.2), 1.2), 0.5, 0.05), 0.2), (n - 0.02, thump(120), 1), (n, clank(560, 0.4), 0.5))


def freight_carrier(): return mix(0.45, (0, tick(480), 0.8), (0.03, ring(980, METAL, 0.3), 0.25), (0.16, tick(360), 0.6))


def freight_dial():
    return mix(1.0, (0, shape(band(noise(0.35), 1500, 5000), 0.03, 0.03), 0.3), *[(0.4 + 0.08 * i, tick(1100), 0.8) for i in range(6)])


def freight_ping(): return ring(1320, BELL, 1.0)
def freight_letter(): return mix(0.4, (0, rustle(0.25), 0.6), (0.14, shape(band(noise(0.12), 700, 5000), 0.005, 0.1), 0.9))
def freight_letter_fall(): return mix(3.4, *[(t, ring(f, METAL, 0.12), 0.12) for t, f in ((0.4, 900), (0.9, 780), (1.3, 1020), (1.9, 860), (2.4, 940))], (0.2, shape(band(noise(2.7), 1500, 6000) * (0.4 + 0.6 * np.abs(sine(4.3, 2.7))), 0.8, 0.1), 0.3), (2.95, tick(420), 0.8))
def freight_flap(): return mix(0.5, (0, ring(840, METAL, 0.2), 0.3), (0.12, clank(620, 0.35), 0.7))


# Crates, the hoist, carts and doors
def freight_pry():
    groan = shape(sum(sine(slide(210 * k, 330 * k, 0.6, 1.7), 0.6) / k for k in (1, 2, 3, 4)) * (0.5 + 0.5 * np.sign(sine(slide(45, 90, 0.6), 0.6))), 0.05, 0.05)
    return mix(1.0, (0, tick(300), 0.6), (0.08, band(groan, 150, 3000), 0.5), (0.66, clank(1100, 0.2), 0.5), (0.65, ring(260, WOOD, 0.3), 1))


def freight_pry_off(): return mix(1.4, (0, freight_pry(), 1), (0.85, ring(180, WOOD, 0.3), 1), (0.95, ring(230, WOOD, 0.3), 0.8), (1.08, ring(200, WOOD, 0.3), 0.5))
def freight_knock_wood(): return mix(0.7, (0, ring(200, WOOD, 0.25), 1), (0.2, ring(190, WOOD, 0.25), 0.9), (0.4, ring(205, WOOD, 0.25), 1))
def freight_iron(): return mix(0.8, (0, clank(640, 0.7), 1), (0.09, clank(690, 0.4), 0.3))


def loop_freight_hoist():
    n = 4.0
    return seamless(sine(74, n) + 0.6 * sine(148.6, n) + 0.3 * sine(443, n) + 0.5 * band(noise(n), 150, 1200) + mix(n, *[(i * 0.25, clank(380 + 30 * (i % 2), 0.15), 0.35) for i in range(16)]), 0.5)


def freight_hoist_stop(): return mix(0.9, (0, thump(60), 1), (0.03, clank(210, 0.8), 0.6), (0.3, clank(300, 0.4), 0.2))
def freight_gate(): return mix(1.1, (0, shape(mix(0.8, *[(i * 0.045, ring(dice.uniform(700, 1200), METAL, 0.1), 0.5) for i in range(17)]), 0.05, 0.05), 0.8), (0.82, clank(360, 0.28), 1))
def freight_hop(): return mix(0.4, (0, rustle(0.15, 300, 2000), 0.5), (0.08, thump(80, 0.25), 0.8))


def loop_freight_cart():
    n = 3.0
    rattle = mix(n, *[(dice.uniform(0, n - 0.1), ring(dice.uniform(500, 1500), METAL, 0.08), dice.uniform(0.1, 0.4)) for _ in range(40)])
    squeal = sine(1180, n) * np.maximum(0, sine(1.7, n)) ** 6 * 0.12
    return seamless(1.4 * band(noise(n), 90, 700) + rattle + squeal, 0.5)


def freight_punch(): return mix(0.6, (0, clank(480, 0.3), 1), (0.02, thump(140, 0.2), 0.8), (0.2, ring(2300, BELL, 0.4), 0.4))
def freight_buzz(): return shape(band(SAW(100, 1.0, 20), 200, 4000), 0.01, 0.05)


def freight_door_roll():
    n = 3.0
    slats = mix(n, *[(i * 0.085, clank(dice.uniform(180, 320), 0.2), dice.uniform(0.4, 0.9)) for i in range(34)])
    return slats + 0.8 * shape(band(noise(n), 100, 1500), 0.1, 0.3)


def freight_door_slam(): return room(mix(1.2, (0, thump(55, 0.6), 1), (0, clank(160, 1.0), 0.8), (0.12, clank(210, 0.6), 0.3)), 1.2, 0.35)
def freight_wind_under(): return shape(band(noise(5.0), 250, 900) * (0.4 + 0.6 * np.abs(sine(0.23, 5.0))) + 0.3 * sine(320 + 40 * sine(0.4, 5.0), 5.0) * (0.3 + 0.3 * sine(0.31, 5.0)), 1.2, 1.8)
def freight_pencil(): return mix(0.6, *[(i * 0.13, shape(band(noise(0.1), 1800, 6000), 0.02, 0.03), 0.8) for i in range(4)])
def freight_creak(): return shape(band(sum(sine(slide(260 * k, 190 * k, 0.8), 0.8) / k for k in (1, 2, 3)) * (0.5 + 0.5 * np.sign(sine(slide(38, 18, 0.8), 0.8))), 150, 2500), 0.05, 0.2)
def freight_pour(): return shape(band(noise(1.9), 500, 4000) * (0.6 + 0.4 * np.repeat(dice.uniform(0, 1, 200), RATE // 100)[: int(1.9 * RATE)]) + 0.35 * sine(slide(380, 900, 1.9), 1.9) * np.abs(sine(13, 1.9)), 0.1, 0.25)
def freight_sip(): return mix(0.8, (0, shape(band(noise(0.35), 1200, 5000), 0.1, 0.05), 0.6), (0.5, decay(sine(slide(300, 160, 0.12), 0.12), 0.08), 0.5))


PEAKS = {"loop_freight_aisle": 0.35, "loop_freight_cart": 0.45, "freight_horn": 0.6, "freight_shell": 0.4, "freight_buzz": 0.45, "freight_wind_under": 0.45}


def main():
    made = {k: f for k, f in globals().items() if callable(f) and k.startswith(("freight_", "loop_freight"))}
    for name in sys.argv[1:] or [k for k in made if not (OUT / f"{k}.ogg").exists()]:
        save(name, made[name](), PEAKS.get(name, 0.7))
    rows = OUT.parents[1] / "docs" / "assets.csv"
    text = rows.read_text()
    for name in sorted(made):
        if f"art/sounds/{name}.ogg," not in text:
            text += f"art/sounds/{name}.ogg,Made by tools/audio/basement_freight.py,Made for Skyrise,Skyrise,Own work\n"
    rows.write_text(text)


if __name__ == "__main__":
    main()
