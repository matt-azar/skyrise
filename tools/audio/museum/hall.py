"""Makes the sounds of the museum's hall area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *

def loop_museum_coin_roll():
    t = times(3.0)
    x = band(noise(3.0), 1800, 7000) * (0.55 + 0.45 * np.sin(2 * np.pi * 9 * t)) + 0.25 * np.sin(2 * np.pi * 3150 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * t)) ** 4
    return seamless(x + band(noise(3.0), 200, 600) * 0.6, 0.5)
def museum_coin_drop():
    return room(mix(0.9, *[(at, ring(f, [(1, 1, .3), (2.76, .5, .2), (5.4, .3, .1)], 0.4), v) for at, f, v in ((0, 3400, 1), (.11, 3520, .6), (.19, 3390, .4), (.25, 3450, .25), (.29, 3400, .15))]), 0.5, 0.2)
def museum_press_click():
    return mix(0.25, (0, decay(band(noise(0.12), 300, 2400), 0.03), 1), (0.02, ring(420, [(1, 1, .1), (2.3, .5, .06)], 0.15), 0.5))
def museum_pen():
    parts = [(i * 0.13 + dice.random() * 0.04, shape(band(noise(0.1 + dice.random() * 0.05), 2200, 7500), 0.02, 0.04), 0.5 + dice.random() * 0.5) for i in range(8)]
    return mix(1.3, *parts)
def museum_pen_tick():
    return shape(band(noise(0.08), 2200, 7500), 0.01, 0.05)
def museum_cloth():
    return shape(band(noise(0.45), 200, 2600), 0.08, 0.3)
for f in (loop_museum_coin_roll, museum_coin_drop, museum_press_click, museum_pen, museum_pen_tick, museum_cloth): save(f.__name__, f()); print(f.__name__)
