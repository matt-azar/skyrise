"""Makes the sounds of the museum's globe area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *

def loop_museum_globe():
    x = sine(60, 6.0) * 0.5 + sine(120, 6.0) * 0.35 + sine(180.5, 6.0) * 0.1 + band(noise(6.0), 80, 400) * 0.25
    return seamless(x * (0.92 + 0.08 * sine(0.5, 6.0)), 1.0)
def loop_museum_projector():
    x = band(noise(3.0), 300, 2400) * 0.3 + sine(96, 3.0) * 0.3 + sine(288, 3.0) * 0.12
    return seamless(x * (0.8 + 0.2 * sine(12, 3.0)), 0.5)
def museum_relay():
    return mix(0.35, (0.0, decay(band(noise(0.05), 900, 6000), 0.012), 0.9), (0.012, ring(1300, [(1, 1, 0.06), (2.7, .5, 0.06), (4.1, .3, 0.06)], 0.12), 0.3), (0.05, decay(band(noise(0.05), 500, 3000), 0.02), 0.4))
def museum_peg():
    return room(mix(0.6, (0.0, ring(2900, [(1, 1, 0.06), (2.3, .5, 0.06), (3.9, .25, 0.06)], 0.25), 0.7), (0.09, decay(band(noise(0.06), 700, 5000), 0.02), 0.5), (0.17, ring(3300, [(1, 1, 0.06), (2.6, .4, 0.06)], 0.12), 0.35), (0.23, ring(3300, [(1, 1, 0.06), (2.6, .4, 0.06)], 0.08), 0.18)), 0.5, 0.15)
def museum_crank():
    return mix(0.12, (0.0, decay(band(noise(0.04), 1500, 7000), 0.008), 0.8), (0.004, ring(2100, [(1, 1, 0.06), (2.4, .5, 0.06)], 0.05), 0.35))
def museum_tick():
    return mix(0.1, (0.0, decay(band(noise(0.03), 2000, 8000), 0.005), 0.8), (0.002, ring(3400, [(1, 1, 0.06), (1.9, .4, 0.06)], 0.03), 0.3))
def museum_tap():
    return mix(0.4, *[(t, ring(2500, [(1, 1, 0.06), (2.1, .6, 0.06), (3.6, .3, 0.06)], 0.1), v) for t, v in ((0.0, .8), (0.14, .7))])
for f in (loop_museum_globe, loop_museum_projector, museum_relay, museum_peg, museum_crank, museum_tick, museum_tap):
    save(f.__name__, f())
