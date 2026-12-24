#!/usr/bin/env python3
"""Makes the sounds of the bumper cars and the Tea Party. Name some to make only those again."""
import sys

from synth import *


def _thud(low, seconds=0.7):
    """A car's rubber skirt meeting another: a deep knock, the body shaking on it, and the pole's twang."""
    boom = decay(sine(slide(low * 1.7, low, 0.3, 0.4), 0.3), 0.16)
    slap = decay(band(noise(0.12), 180, 1500), 0.05)
    shell = ring(dice.uniform(170, 230), METAL, 0.4, 0.05)
    loose = sum(np.concatenate([silence(0.05 + i * dice.uniform(0.028, 0.04)), decay(band(noise(0.05), 1200, 5200), 0.02) * 0.5 ** i, silence(1)])[: int(0.5 * RATE)] for i in range(5))
    return room(mix(seconds, (0, boom, 1.0), (0, slap, 0.7), (0.006, shell, 0.16), (0.01, loose, 0.35), (0.02, ring(dice.uniform(600, 760), METAL, 0.5), 0.05)), 0.6, 0.2)


def pier_bumpers_thud_0():
    return _thud(58)


def pier_bumpers_thud_1():
    return _thud(68)


def pier_bumpers_thud_2():
    return _thud(50)


def pier_bumpers_curb():
    """The rubber curb: duller, with no second car to shake."""
    return room(mix(0.5, (0, decay(sine(slide(90, 46, 0.3, 0.4), 0.3), 0.15), 1), (0, decay(band(noise(0.1), 120, 700), 0.05), 0.6), (0.02, ring(150, METAL, 0.3), 0.1)), 0.5, 0.18)


def pier_bumpers_squeal():
    """A hard tire sliding sideways on steel."""
    n = 0.75
    wander = 1 + np.cumsum(dice.uniform(-1, 1, int(n * RATE))) / 9000
    pitch = slide(1250, 980, n) * np.clip(wander, 0.9, 1.1)
    x = np.tanh(3 * sine(pitch, n)) * 0.4 + sine(pitch * 2.01, n) * 0.25 + band(noise(n), 900, 2600) * 0.8
    chatter = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(slide(47, 29, n)) / RATE)
    return room(shape(band(x * chatter, 700, 5000), 0.04, 0.35), 0.5, 0.2)


def pier_bumpers_spark():
    """A pole jumping on the wire net."""
    pops = [(dice.uniform(0, 0.22) ** 1.2, decay(band(noise(0.03), 2200, 11000), dice.uniform(0.004, 0.014), 0.0005), dice.uniform(0.3, 1)) for _ in range(16)]
    buzz = np.tanh(6 * sine(100, 0.25)) * band(noise(0.25), 1500, 6000)
    return mix(0.45, *pops, (0, decay(buzz, 0.12), 0.7))


def pier_bumpers_power():
    """The big knife switch goes in, and the net starts to sing."""
    hum = np.tanh(4 * sine(120, 1.6)) * 0.3 + sine(240, 1.6) * 0.3
    return room(mix(1.7, (0, ring(410, METAL, 0.3), 0.6), (0.01, decay(band(noise(0.1), 500, 5000), 0.04), 0.9), (0.05, pier_bumpers_spark(), 0.5), (0.08, shape(hum, 0.03, 1.2), 0.35)), 0.8, 0.25)


def pier_bumpers_flip():
    """A number falling over on the scoreboard."""
    return mix(0.16, (0, decay(band(noise(0.05), 900, 5000), 0.016), 0.7), (0.035, ring(820, METAL, 0.12), 0.35), (0.04, decay(band(noise(0.05), 400, 2600), 0.02), 1))


def loop_pier_bumpers_cars():
    """Electric motors under eight cars, heard together: a whine with brushes and hard wheels on plates."""
    t = times(7)
    x = silence(7)
    for f in (92, 118, 131):
        drift = 1 + 0.02 * np.sin(2 * np.pi * t * dice.uniform(0.1, 0.35) + dice.uniform(0, 6))
        x += np.tanh(2.5 * np.sin(2 * np.pi * f * np.cumsum(drift) / RATE)) * 0.18
        x += np.sin(2 * np.pi * f * 7 * np.cumsum(drift) / RATE) * 0.06
    roll = band(noise(7), 60, 260) * (0.7 + 0.3 * np.sin(2 * np.pi * 3.1 * t))
    joints = np.maximum(np.sin(2 * np.pi * 2.3 * t), 0) ** 60 * band(noise(7), 150, 900)
    return seamless(band(x, high=2600) + roll * 0.9 + joints * 0.7)


def loop_pier_bumpers_own():
    """The motor right under the driver."""
    t = times(4)
    pitch = 104 * (1 + 0.006 * np.sin(2 * np.pi * 1.7 * t))
    turn = np.cumsum(pitch) / RATE
    x = np.tanh(3 * np.sin(2 * np.pi * turn)) * 0.3 + np.sin(2 * np.pi * turn * 9) * 0.1 + np.sin(2 * np.pi * turn * 9.07) * 0.08
    return seamless(band(x + band(noise(4), 1500, 4000) * 0.1 * (1 + np.sin(2 * np.pi * turn / 2)) + band(noise(4), 50, 220) * 0.5, 45, 5000))


def _plate(pitch, loud=1.0):
    return ring(pitch, GLASS, 0.35, 0.02) * loud + np.concatenate([decay(band(noise(0.02), 2000, 9000), 0.008) * 0.4, silence(0.35)])[: int(0.35 * RATE)]


def loop_pier_bumpers_dishes():
    """Cups and saucers shivering against each other."""
    taps = [(dice.uniform(0, 6.6), _plate(dice.choice([1150, 1380, 1620, 1900, 2250, 2700]) * dice.uniform(0.97, 1.03)), dice.uniform(0.08, 0.5) ** 1.3) for _ in range(150)]
    return seamless(mix(7, *taps))


def loop_pier_bumpers_table():
    """The turntable: big wooden wheels on a rail, a belt, and a plank that complains once every turn."""
    t = times(9)
    rumble = band(noise(9), 40, 210) * (0.75 + 0.25 * np.sin(2 * np.pi * 1.33 * t))
    knock = np.maximum(np.sin(2 * np.pi * 1.333 * t), 0) ** 40 * band(noise(9), 120, 700)
    belt = np.maximum(np.sin(2 * np.pi * 4 * t), 0) ** 10 * band(noise(9), 500, 1700) * 0.25
    hum = np.tanh(2 * np.sin(2 * np.pi * 49 * t)) * 0.12
    n = 1.3
    creak = np.maximum(np.sin(2 * np.pi * np.cumsum(slide(40, 21, n)) / RATE), 0) ** 12 * noise(n)
    creak = shape(band(creak, 380, 640) + band(creak, 900, 1200) * 0.6, 0.1, 0.4)
    return seamless(rumble + knock * 0.9 + belt + hum + mix(9, (2.2, creak, 0.9), (6.8, creak[::-1], 0.6)))


def pier_bumpers_clink():
    """A cup set on its saucer."""
    return room(mix(0.6, (0, _plate(2150), 1), (0.055, _plate(1720), 0.45), (0.09, _plate(2160), 0.2)), 0.4, 0.15)


def pier_bumpers_pour():
    """Tea into a china cup, rising as it fills."""
    n = 1.7
    stream = band(noise(n), 500, 5200) * (0.5 + 0.5 * band(noise(n), high=18) * 12)
    drops = [(dice.uniform(0.05, 1.5), decay(sine(slide(f, f * 1.5, 0.06), 0.06), 0.03), 0.5) for f in np.linspace(500, 1150, 42) * dice.uniform(0.9, 1.1, 42)]
    return room(mix(n + 0.1, (0, shape(stream, 0.08, 0.3), 0.35), *drops), 0.3, 0.12)


def pier_bumpers_dome():
    """A glass dome lifted off its stand, or put back."""
    return room(mix(1.2, (0, ring(1320, GLASS, 1.0), 0.7), (0.0, decay(band(noise(0.2), 1500, 7000), 0.07), 0.2), (0.012, ring(1995, GLASS, 0.8), 0.3)), 0.5, 0.2)


def pier_bumpers_wheel():
    """The iron wheel in the middle of a cup, pulled round a notch."""
    return mix(0.4, (0, decay(band(noise(0.3), 300, 1500), 0.12, 0.03), 0.7), (0.02, ring(310, METAL, 0.3), 0.15), (0.11, ring(290, METAL, 0.25), 0.1))


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
