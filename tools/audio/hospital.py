#!/usr/bin/env python3
"""Makes the sounds the whole hospital shares: tools/audio/hospital.py"""
from synth import *

def loop_hospital_clock():
    tick = decay(band(noise(0.05), 1800, 6000), 0.02) * 0.5 + ring(2100, WOOD, 0.05) * 0.3
    return mix(2.0, (0.0, tick, 0.8), (0.5, tick, 0.5), (1.0, tick, 0.8), (1.5, tick, 0.5))

def hospital_clock_step():
    return mix(0.25, (0, decay(band(noise(0.12), 900, 4000), 0.04), 0.6), (0.05, ring(1300, METAL, 0.15), 0.25))

def hospital_chime():
    return mix(1.8, (0, ring(659, [(1, 1, 0.9), (2, 0.25, 0.5), (3.0, 0.08, 0.2)], 1.4), 0.5), (0.45, ring(523, [(1, 1, 1.0), (2, 0.25, 0.5), (3.0, 0.08, 0.2)], 1.3), 0.5))

save("loop_hospital_clock", loop_hospital_clock(), 0.35)
save("hospital_clock_step", hospital_clock_step(), 0.4)
save("hospital_chime", hospital_chime(), 0.5)
