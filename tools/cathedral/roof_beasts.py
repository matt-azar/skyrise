#!/usr/bin/env python3
"""Carves the beasts on the cathedral's roof walk, and the live gulls, bats and owl.

  python3 tools/cathedral/roof_beasts.py [NAME...]     Writes art/models/cathedral/roof_<name>.glb

All are invented. The stone ones sit on the parapet's coping at y = 0 and look toward +Z.
`--look FILE` draws a sheet of them all, to check them without the game.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE)]
from mesh import *
from roof_sculpt import Clay

STONE = "cathedral_carved"


def wavy(scale, deep, y0=-9.0, x=1.0, z=1.0):
    """Shallow scales, cut in rows."""
    return lambda p: np.where(p[..., 1] > y0, deep * np.maximum(np.sin(p[..., 0] * scale * x + np.sin(p[..., 1] * scale) * 1.5) * np.sin(p[..., 1] * scale) * np.cos(p[..., 2] * scale * z), 0), 0)


def base(c, w=0.17, d=0.115):
    """What the beast is cut from: the lump of its own block."""
    c._add("add", lambda p: np.max(np.abs(p - [0, 0.02, 0]) - [w, 0.03, d], axis=-1), 0.015)
    return c


def eyes(c, x, y, z, r=0.022, lid=0.006):
    c.both("ball", (x, y, z), r, soft=0.004)
    c.both("cut_ball", (x * 1.12, y, z + r * 0.92), r * 0.36, soft=0.003)
    return c


def gull():
    """Hunched, with its beak on its chest."""
    c = base(Clay(), 0.13)
    c.ball((0, 0.2, -0.03), (0.125, 0.14, 0.16)).ball((0, 0.17, 0.05), (0.1, 0.12, 0.09))
    c.ball((0, 0.345, 0.05), (0.082, 0.075, 0.085), soft=0.05)
    c.limb([(0, 0.335, 0.12), (0, 0.29, 0.185), (0, 0.255, 0.19)], [0.032, 0.022, 0.012], soft=0.012)
    c.cut_limb([(0, 0.325, 0.16), (0, 0.29, 0.21)], 0.004)
    c.both("limb", [(0.105, 0.29, 0.03), (0.135, 0.19, -0.06), (0.085, 0.1, -0.2)], [0.045, 0.05, 0.02], soft=0.012, flat=(0.7, 1, 1))
    for k in range(4):
        c.both("cut_limb", [(0.165, 0.245 - k * 0.032, 0.02 - k * 0.018), (0.13, 0.13 - k * 0.012, -0.17)], 0.0045)
    c.limb([(0, 0.13, -0.12), (0, 0.08, -0.22)], [0.05, 0.03], flat=(1.6, 0.6, 1))
    eyes(c, 0.058, 0.36, 0.1, 0.016)
    c.both("limb", [(0.03, 0.392, 0.125), (0.085, 0.37, 0.085)], 0.013, soft=0.008) # Its brow. Most of the sulking is here.
    c.both("limb", [(0.04, 0.1, 0.09), (0.045, 0.05, 0.12)], [0.015, 0.02], soft=0.01)
    return c, (-0.2, 0, -0.27), (0.2, 0.46, 0.24)


def mason():
    """A seal who is a mason, with a cloth round its jaw and a flipper to its cheek."""
    c = base(Clay(), 0.17)
    c.ball((0, 0.17, -0.02), (0.15, 0.17, 0.125)).ball((0, 0.33, 0.0), (0.105, 0.12, 0.1), soft=0.07)
    c.ball((0.0, 0.46, 0.03), (0.105, 0.1, 0.105), soft=0.04)
    c.ball((0.085, 0.42, 0.055), (0.05, 0.055, 0.055), soft=0.03) # The bad side
    c.both("ball", (0.03, 0.43, 0.125), (0.038, 0.03, 0.035), soft=0.012).ball((0, 0.462, 0.14), (0.018, 0.013, 0.014), soft=0.006)
    c.cut_limb([(-0.045, 0.4, 0.14), (0, 0.392, 0.155), (0.04, 0.4, 0.14)], 0.007)
    c.both("cut_limb", [(0.03, 0.487, 0.128), (0.05, 0.495, 0.118), (0.068, 0.483, 0.1)], 0.006) # Shut tight
    a = np.linspace(0, math.tau, 25)
    c.limb([(0.118 * math.sin(t), 0.468 + 0.122 * math.cos(t), 0.02 + 0.02 * math.cos(t)) for t in a], 0.019, soft=0.004, flat=(1, 1, 1.5))
    c.limb([(0, 0.59, 0.04), (0.06, 0.655, 0.03), (0.075, 0.6, 0.03), (0, 0.59, 0.04), (-0.06, 0.65, 0.03), (-0.08, 0.605, 0.03), (0, 0.59, 0.04)], 0.013, soft=0.004)
    c.limb([(0.13, 0.27, 0.0), (0.185, 0.33, 0.06), (0.125, 0.41, 0.085)], [0.045, 0.036, 0.034], soft=0.015)
    c.limb([(-0.12, 0.27, 0.02), (-0.165, 0.18, 0.08), (-0.12, 0.13, 0.13)], [0.045, 0.036, 0.034], soft=0.015)
    c.limb([(-0.17, 0.115, 0.135), (0.03, 0.15, 0.14)], 0.013, soft=0.004) # The mallet
    c.limb([(0.03, 0.15, 0.14), (0.115, 0.165, 0.14)], [0.036, 0.046], soft=0.003)
    c.limb([(0, 0.24, 0.105), (0, 0.06, 0.125)], [0.075, 0.1], soft=0.012, flat=(1, 1, 0.3)) # The apron
    c.both("limb", [(0.05, 0.05, 0.1), (0.1, 0.03, 0.15)], [0.03, 0.035], soft=0.01, flat=(1.3, 0.6, 1))
    return c, (-0.25, 0, -0.17), (0.25, 0.7, 0.21)


def angler():
    """A deep-sea fish with its lamp, and all its teeth."""
    c = base(Clay(), 0.17)
    c.ball((0, 0.21, -0.02), (0.165, 0.175, 0.15))
    c.cut_ball((0, 0.17, 0.14), (0.13, 0.075, 0.12), soft=0.012)
    c.limb([(-0.135, 0.19, 0.085), (-0.08, 0.118, 0.135), (0, 0.1, 0.15), (0.08, 0.118, 0.135), (0.135, 0.19, 0.085)], 0.02, soft=0.01)
    c.limb([(-0.13, 0.215, 0.085), (-0.07, 0.262, 0.125), (0, 0.272, 0.135), (0.07, 0.262, 0.125), (0.13, 0.215, 0.085)], 0.017, soft=0.01)
    for k, x in enumerate(np.linspace(-0.1, 0.1, 7)):
        z = 0.142 - 1.9 * x * x * 1.6
        low = 0.112 + 2.0 * x * x
        c.limb([(x, low, z), (x * 0.95, low + 0.052 + 0.012 * (k % 2), z + 0.004)], [0.0105, 0.003], soft=0.003)
        if k % 2:
            c.limb([(x, 0.262 - 1.5 * x * x, z - 0.01), (x, 0.212 - x * x, z)], [0.0105, 0.003], soft=0.003)
    eyes(c, 0.088, 0.3, 0.09, 0.03)
    c.limb([(0, 0.37, 0.0), (0, 0.48, 0.02), (0, 0.53, 0.1), (0, 0.49, 0.17)], [0.022, 0.015, 0.012, 0.012], soft=0.015)
    c.both("limb", [(0.15, 0.18, -0.02), (0.235, 0.24, -0.06), (0.24, 0.13, -0.09)], [0.03, 0.022, 0.014], soft=0.015)
    for k in range(5):
        c.limb([(0, 0.34 - k * 0.028, -0.06 - k * 0.028), (0, 0.4 - k * 0.04, -0.1 - k * 0.032)], [0.022, 0.008], soft=0.012)
    c.rough(wavy(62, 0.004, 0.2))
    return c, (-0.27, 0, -0.27), (0.27, 0.56, 0.2)


def crab():
    """Holding up a small boat, as if it had been asked to mind it."""
    c = base(Clay(), 0.17)
    c.ball((0, 0.12, 0), (0.17, 0.075, 0.12)).ball((0, 0.15, -0.01), (0.13, 0.06, 0.09))
    c.both("limb", [(0.035, 0.17, 0.09), (0.045, 0.235, 0.115)], [0.012, 0.01], soft=0.008)
    c.both("ball", (0.046, 0.245, 0.118), 0.02, soft=0.004)
    c.cut_limb([(-0.05, 0.115, 0.125), (0, 0.105, 0.135), (0.05, 0.115, 0.125)], 0.006)
    c.both("limb", [(0.14, 0.13, 0.05), (0.225, 0.2, 0.07), (0.185, 0.3, 0.07)], [0.028, 0.032, 0.03], soft=0.01)
    c.both("ball", (0.17, 0.345, 0.07), (0.052, 0.07, 0.036), soft=0.012)
    c.both("cut_limb", [(0.12, 0.41, 0.07), (0.16, 0.345, 0.07)], [0.022, 0.006])
    for k in range(3):
        z = 0.045 - k * 0.06
        c.both("limb", [(0.14, 0.11, z), (0.22, 0.145 - k * 0.01, z - 0.01), (0.215, 0.02, z - 0.02)], [0.017, 0.015, 0.009], soft=0.008)
    hull = [(-0.15, 0.435, 0.06), (-0.08, 0.4, 0.065), (0, 0.39, 0.07), (0.08, 0.4, 0.065), (0.15, 0.435, 0.06)]
    c.limb(hull, [0.012, 0.036, 0.045, 0.036, 0.012], soft=0.006)
    c.cut_ball((0, 0.445, 0.067), (0.12, 0.03, 0.03), soft=0.004)
    c.limb([(0, 0.4, 0.067), (0, 0.55, 0.067)], [0.009, 0.007], soft=0.004)
    c.limb([(0, 0.53, 0.067), (0.055, 0.46, 0.075), (0.0, 0.455, 0.07)], [0.006, 0.011, 0.008], soft=0.02)
    return c, (-0.27, 0, -0.17), (0.27, 0.57, 0.19)


def octopus():
    """Reading. Two arms hold the book and one keeps the place."""
    c = base(Clay(), 0.17)
    c.ball((0, 0.4, -0.035), (0.115, 0.14, 0.12)).ball((0, 0.24, 0.0), (0.1, 0.1, 0.09), soft=0.06)
    eyes(c, 0.064, 0.305, 0.07, 0.026)
    c.both("limb", [(0.03, 0.345, 0.1), (0.075, 0.352, 0.085), (0.1, 0.33, 0.05)], 0.012, soft=0.008)
    for s in (1, -1):
        for k, (x, z, up) in enumerate(((0.17, 0.09, 0.05), (0.22, -0.01, 0.07), (0.16, -0.11, 0.05))):
            c.limb([(s * 0.05, 0.19, z * 0.4), (s * x * 0.75, 0.12 + up, z * 0.9), (s * x, 0.045, z), (s * (x + 0.045), 0.05, z + 0.03), (s * (x + 0.035), 0.085, z + 0.045), (s * (x + 0.005), 0.085, z + 0.04)], [0.045, 0.034, 0.026, 0.019, 0.014, 0.008], soft=0.012)
        c.limb([(s * 0.06, 0.2, 0.05), (s * 0.13, 0.16, 0.12), (s * 0.105, 0.115, 0.175), (s * 0.075, 0.135, 0.19)], [0.04, 0.028, 0.02, 0.012], soft=0.012)
        tilt = turn(-58, 0, s * 12)
        c._add("add", lambda p, t=tilt, s=s: np.max(np.abs((p - [s * 0.05, 0.14, 0.15]) @ t) - [0.052, 0.07, 0.013], axis=-1), 0.003)
    c.cut_limb([(0, 0.19, 0.14), (0, 0.12, 0.19)], 0.005)
    c.rough(lambda p: np.where(p[..., 1] > 0.42, -0.0035 * np.maximum(np.sin(p[..., 0] * 90) * np.sin(p[..., 1] * 80) * np.sin(p[..., 2] * 85), 0), 0))
    return c, (-0.29, 0, -0.17), (0.29, 0.56, 0.24)


def walrus():
    """Asleep, on its own arms."""
    c = base(Clay(), 0.19)
    c.ball((0, 0.16, -0.05), (0.18, 0.15, 0.13)).ball((0, 0.2, 0.05), (0.115, 0.115, 0.11), soft=0.05)
    c.both("ball", (0.045, 0.17, 0.14), (0.055, 0.045, 0.045), soft=0.015).ball((0, 0.21, 0.15), (0.03, 0.02, 0.022), soft=0.01)
    c.both("limb", [(0.05, 0.145, 0.16), (0.058, 0.09, 0.175), (0.05, 0.045, 0.17)], [0.018, 0.014, 0.006], soft=0.004)
    c.both("cut_limb", [(0.05, 0.245, 0.137), (0.075, 0.238, 0.118), (0.095, 0.245, 0.09)], 0.006)
    c.both("limb", [(0.15, 0.13, 0.0), (0.18, 0.07, 0.1), (0.09, 0.05, 0.15)], [0.05, 0.042, 0.034], soft=0.012)
    for k in range(3):
        c.both("cut_limb", [(0.06 + k * 0.024, 0.09, 0.165 - k * 0.01), (0.07 + k * 0.026, 0.045, 0.19 - k * 0.01)], 0.004)
        c.both("cut_ball", (0.035 + 0.02 * (k % 2), 0.155 + k * 0.014, 0.186 - k * 0.003), 0.005, soft=0.002)
    for k in range(3):
        c.limb([(-0.13, 0.25 - k * 0.05, -0.09 - k * 0.03), (0, 0.302 - k * 0.055, -0.1 - k * 0.035), (0.13, 0.25 - k * 0.05, -0.09 - k * 0.03)], 0.012, soft=0.025)
    return c, (-0.25, 0, -0.2), (0.25, 0.36, 0.22)


def catfish():
    """A cat as far as the waist."""
    c = base(Clay(), 0.15)
    c.ball((0, 0.16, -0.01), (0.1, 0.13, 0.1)).ball((0, 0.31, 0.03), (0.08, 0.075, 0.075), soft=0.04)
    c.both("limb", [(0.05, 0.36, 0.02), (0.068, 0.43, 0.01)], [0.03, 0.005], soft=0.01, flat=(1, 1, 0.55))
    c.both("ball", (0.022, 0.29, 0.095), (0.026, 0.02, 0.022), soft=0.008).ball((0, 0.31, 0.108), (0.011, 0.008, 0.008), soft=0.003)
    eyes(c, 0.036, 0.33, 0.09, 0.0175)
    c.both("limb", [(0.05, 0.18, 0.07), (0.05, 0.07, 0.095), (0.05, 0.045, 0.125)], [0.032, 0.024, 0.028], soft=0.01)
    c.limb([(0, 0.1, -0.06), (0.1, 0.07, -0.1), (0.2, 0.09, -0.06), (0.235, 0.2, -0.03), (0.2, 0.28, -0.02)], [0.085, 0.07, 0.05, 0.032, 0.02], soft=0.02)
    c.limb([(0.2, 0.27, -0.02), (0.135, 0.35, -0.02)], [0.018, 0.03], soft=0.01, flat=(1, 1, 0.45)).limb([(0.2, 0.27, -0.02), (0.265, 0.36, -0.02)], [0.018, 0.03], soft=0.01, flat=(1, 1, 0.45))
    c.rough(lambda p: np.where((p[..., 0] > 0.06) & (p[..., 2] < 0.0), 0.004 * np.sin(p[..., 1] * 110 + 2 * np.sin(p[..., 0] * 110)), 0))
    return c, (-0.17, 0, -0.2), (0.32, 0.45, 0.17)


def spout():
    """The gargoyle that drains the roof: a neck out from the wall at z = 0, and an open mouth at the end."""
    c = Clay()
    c._add("add", lambda p: np.max(np.abs(p - [0, 0.02, 0.0]) - [0.17, 0.2, 0.06], axis=-1), 0.01)
    c.limb([(0, 0.0, 0.0), (0, 0.06, 0.2), (0, 0.09, 0.4), (0, 0.075, 0.55)], [0.13, 0.115, 0.095, 0.1], soft=0.03)
    c.ball((0, 0.09, 0.6), (0.105, 0.1, 0.13), soft=0.04)
    c.limb([(0, 0.125, 0.66), (0, 0.14, 0.78), (0, 0.17, 0.83)], [0.062, 0.042, 0.022], soft=0.03, flat=(1.3, 1, 1)) # Upper jaw
    c.limb([(0, 0.03, 0.64), (0, -0.035, 0.76), (0, -0.035, 0.8)], [0.06, 0.04, 0.03], soft=0.02, flat=(1.3, 0.8, 1))
    c.cut_limb([(0, 0.055, 0.88), (0, 0.055, 0.7), (0, 0.055, 0.52)], [0.055, 0.04, 0.026], soft=0.01)
    eyes(c, 0.078, 0.155, 0.63, 0.027)
    c.both("limb", [(0.06, 0.2, 0.655), (0.1, 0.19, 0.61), (0.12, 0.215, 0.52), (0.13, 0.26, 0.45)], [0.013, 0.018, 0.016, 0.005], soft=0.01) # Brows run back into horns
    c.both("limb", [(0.085, 0.08, 0.53), (0.17, 0.13, 0.44), (0.19, 0.05, 0.4), (0.15, 0.0, 0.43)], [0.022, 0.017, 0.012, 0.01], soft=0.02) # Gills
    c.both("limb", [(0.09, 0.0, 0.12), (0.18, -0.04, 0.2), (0.16, -0.13, 0.28)], [0.04, 0.03, 0.012], soft=0.02)
    for k in range(7):
        z = 0.1 + k * 0.066
        y = 0.13 + 0.06 * min(1, k / 3)
        c.limb([(0, y, z), (0, y + 0.085 - 0.004 * k, z - 0.035)], [0.026, 0.006], soft=0.012, flat=(0.6, 1, 1))
    for x in (-0.042, 0.042):
        c.limb([(x, 0.11, 0.8), (x * 0.9, 0.07, 0.805)], [0.011, 0.003], soft=0.003).limb([(x, -0.01, 0.765), (x * 0.9, 0.032, 0.775)], [0.011, 0.003], soft=0.003)
    c.rough(lambda p: np.where((p[..., 2] > 0.09) & (p[..., 2] < 0.5) & (np.abs(p[..., 1] - 0.06) < 0.13), -0.005 * np.maximum(np.sin(p[..., 2] * 62 + 1.6 * np.sin(p[..., 1] * 62)), 0), 0))
    return c, (-0.24, -0.2, -0.02), (0.24, 0.31, 0.88)


def flying_gull():
    """A live one, standing. Its head is a part of its own so that it can turn."""
    m = Mesh()
    c = Clay()
    c.ball((0, 0.17, -0.02), (0.062, 0.062, 0.13)).ball((0, 0.19, 0.06), (0.055, 0.06, 0.06), soft=0.04)
    c.limb([(0, 0.21, 0.07), (0, 0.262, 0.09)], [0.042, 0.032], soft=0.03)
    c.into(m, "cathedral_roof_white", (-0.09, 0.08, -0.18), (0.09, 0.3, 0.14), 0.016)
    w = Clay()
    w.both("limb", [(0.05, 0.205, 0.05), (0.06, 0.19, -0.06), (0.022, 0.17, -0.22)], [0.022, 0.034, 0.008], soft=0.01, flat=(0.6, 1, 1))
    w.into(m, "cathedral_roof_gray", (-0.09, 0.12, -0.24), (0.09, 0.24, 0.09), 0.015)
    t = Clay()
    t.limb([(0, 0.172, -0.19), (0, 0.166, -0.27)], [0.016, 0.006], flat=(1.4, 0.7, 1))
    t.into(m, "cathedral_roof_dark", (-0.04, 0.14, -0.3), (0.04, 0.2, -0.15), 0.01)
    for s in (-1, 1):
        m.tube([(s * 0.026, 0.12, 0.0), (s * 0.028, 0.06, -0.012), (s * 0.028, 0.006, 0.0)], 0.005, "cathedral_roof_yellow", 5)
        m.slab(Polygon([(-0.004, -0.012), (0.004, -0.012), (0.026, 0.04), (0, 0.05), (-0.026, 0.04)]), 0.005, "cathedral_roof_yellow", at=(s * 0.028, 0.003, 0.0), basis=np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0.0]]))
    return m


def flying_gull_head():
    """About the top of its neck."""
    m = Mesh()
    c = Clay()
    c.ball((0, 0.022, 0.012), (0.036, 0.034, 0.045)).limb([(0, -0.02, -0.005), (0, 0.015, 0.0)], [0.031, 0.03])
    c.into(m, "cathedral_roof_white", (-0.05, -0.05, -0.05), (0.05, 0.07, 0.07), 0.0095)
    b = Clay()
    b.limb([(0, 0.018, 0.05), (0, 0.016, 0.085), (0, 0.006, 0.101)], [0.0115, 0.0085, 0.004])
    b.into(m, "cathedral_roof_yellow", (-0.02, -0.01, 0.03), (0.02, 0.04, 0.115), 0.006)
    for s in (-1, 1):
        m.ball(0.0058, (s * 0.0315, 0.03, 0.026), "cathedral_roof_dark", 8)
    return m


def bat():
    """Hanging from y = 0, shut like an umbrella."""
    m = Mesh()
    c = Clay()
    c.ball((0, -0.075, 0), (0.021, 0.04, 0.018)).ball((0, -0.122, 0.004), (0.014, 0.016, 0.015), soft=0.01)
    c.both("limb", [(0.008, -0.13, 0.002), (0.014, -0.15, 0.0)], [0.007, 0.002], soft=0.004)
    c.both("limb", [(0.012, -0.012, 0), (0.024, -0.055, 0.008), (0.012, -0.112, 0.014)], [0.006, 0.012, 0.004], soft=0.006, flat=(1, 1, 0.8))
    c.both("limb", [(0.006, 0.0, 0), (0.008, -0.045, 0)], 0.003, soft=0.004)
    c.into(m, "cathedral_roof_bat", (-0.04, -0.16, -0.03), (0.04, 0.005, 0.03), 0.0065)
    return m


def owl():
    m = Mesh()
    c = Clay()
    c.ball((0, 0.13, 0), (0.085, 0.13, 0.075)).both("limb", [(0.07, 0.2, 0.0), (0.085, 0.12, -0.01), (0.05, 0.03, -0.03)], [0.03, 0.035, 0.012], soft=0.01)
    c.into(m, "cathedral_roof_owl", (-0.13, -0.01, -0.1), (0.13, 0.28, 0.1), 0.0125)
    f = Clay()
    f.ball((0, 0.12, 0.022), (0.062, 0.1, 0.062))
    f.into(m, "cathedral_roof_pale", (-0.08, 0.0, -0.05), (0.08, 0.24, 0.1), 0.0125)
    return m


def owl_head():
    m = Mesh()
    c = Clay()
    c.ball((0, 0.05, 0), (0.078, 0.066, 0.066))
    c.into(m, "cathedral_roof_owl", (-0.1, -0.03, -0.09), (0.1, 0.13, 0.08), 0.0115)
    f = Clay()
    f.both("ball", (0.03, 0.052, 0.045), (0.04, 0.044, 0.024), soft=0.004)
    f.into(m, "cathedral_roof_pale", (-0.09, -0.01, 0.0), (0.09, 0.11, 0.08), 0.009)
    for s in (-1, 1):
        m.ball(0.0125, (s * 0.029, 0.058, 0.062), "cathedral_roof_dark", 10)
    m.tube([(0, 0.05, 0.066), (0, 0.032, 0.076), (0, 0.022, 0.071)], [0.007, 0.006, 0.002], "cathedral_roof_dark", 6)
    return m


BEASTS = {"gull": gull, "mason": mason, "angler": angler, "crab": crab, "octopus": octopus, "walrus": walrus, "catfish": catfish, "spout": spout}
LIVE = {"live_gull": flying_gull, "live_gull_head": flying_gull_head, "bat": bat, "owl": owl, "owl_head": owl_head}


def beast(name):
    c, low, high = BEASTS[name]()
    return c.into(Mesh(), STONE, low, high, 0.0145 if name != "spout" else 0.0165)


if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = args.pop(args.index("--look") + 1) if "--look" in args else None
    args = [a for a in args if a != "--look"]
    made = {name: beast(name) if name in BEASTS else LIVE[name]() for name in args or [*BEASTS, *LIVE]}
    for name, m in made.items():
        write(f"roof_{name}", {f"roof_{name}": m}, bake=3 if name in LIVE else 2, texel=0.05)
    if sheet:
        from roof_look import draw
        draw(made, sheet)
