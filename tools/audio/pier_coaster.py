#!/usr/bin/env python3
"""Makes the sounds of The Nor'easter. Name some to make only those again."""
import sys

from synth import *


def loop_pier_coaster_roar():
    """Steel wheels on strapped wood: a rumble, a rattle, and a knock at every joint."""
    s = 6
    t = times(s)
    rumble = band(noise(s), 45, 210) * 1.5 + band(noise(s), 210, 900) * 0.55
    knocks = np.zeros(len(t))
    for i in range(s * 9): # Loops evenly
        at = int((i / 9 + dice.uniform(-0.012, 0.012)) * RATE) % len(t)
        hit = decay(band(noise(0.09), 120, 1500), 0.05) * dice.uniform(0.6, 1.3) + ring(dice.uniform(160, 240), WOOD, 0.09) * 0.5
        n = min(len(hit), len(t) - at)
        knocks[at:at + n] += hit[:n]
    rattle = band(noise(s), 1800, 5200) * np.maximum(np.sin(2 * np.pi * 18 * t), 0) ** 6 * 0.22
    return seamless(np.tanh((rumble + knocks * 1.1 + rattle) * 0.9) * (1 + 0.12 * np.sin(2 * np.pi * t / 3)))


def loop_pier_coaster_chain():
    """The dog dropping over the ratchet, link after link, with the chain dragging in its trough."""
    s = 5
    t = times(s)
    out = band(noise(s), 500, 2600) * 0.06 + np.tanh(np.sin(2 * np.pi * 52 * t) * 2) * 0.08
    for i in range(int(s * 4)):
        at = int((i / 4 + dice.uniform(-0.01, 0.01)) * RATE) % len(t)
        hit = ring(dice.uniform(410, 450), METAL, 0.2) * 0.35 + ring(130, WOOD, 0.2) * 0.9 + mix(0.2, (0.045, ring(620, METAL, 0.12), 0.18)) + decay(band(noise(0.2), 700, 5000), 0.02) * 0.6
        n = min(len(hit), len(t) - at)
        out[at:at + n] += hit[:n]
    return seamless(out)


def loop_pier_coaster_wind():
    s = 7
    t = times(s)
    gust = 1 + 0.25 * np.sin(2 * np.pi * t * 2 / s) + 0.15 * np.sin(2 * np.pi * t * 5 / s + 1)
    return seamless((band(noise(s), 160, 700) * 0.9 + band(noise(s), 700, 2400) * 0.35) * gust)


def _groan(pitch, seconds):
    slips = 1 + np.cumsum(dice.uniform(-1, 1, int(seconds * RATE))) / 700
    rate = slide(26, 12, seconds) * np.clip(slips, 0.5, 1.6)
    teeth = np.maximum(np.sin(2 * np.pi * np.cumsum(rate) / RATE), 0) ** 10
    body = band(teeth * noise(seconds), pitch * 0.75, pitch * 1.3) + 0.6 * band(teeth * noise(seconds), pitch * 2.1, pitch * 2.8)
    return shape(body, 0.04, 0.2)


def pier_coaster_creak_0():
    return room(_groan(260, 0.9), 0.8, 0.3)


def pier_coaster_creak_1():
    return room(mix(1.2, (0, _groan(190, 0.7), 1), (0.5, ring(210, WOOD, 0.15), 0.6)), 0.8, 0.3)


def pier_coaster_creak_2():
    return room(mix(0.9, (0, ring(240, WOOD, 0.14), 0.8), (0.12, _groan(340, 0.6), 0.9)), 0.8, 0.3)


def pier_coaster_bar():
    """A lap bar going over its ratchet and dropping home."""
    clicks = [(i * 0.055, ring(1500 - i * 60, METAL, 0.05), 0.3) for i in range(5)]
    return room(mix(0.8, *clicks, (0.3, ring(280, METAL, 0.3), 0.7), (0.3, ring(120, WOOD, 0.2), 1.0), (0.36, ring(900, METAL, 0.1), 0.25)), 0.4, 0.15)


def pier_coaster_dog():
    """The chain takes hold of the train, or lets it go."""
    return room(mix(0.9, (0, ring(190, METAL, 0.4), 0.8), (0, ring(95, WOOD, 0.3), 1.2), (0.09, ring(310, METAL, 0.3), 0.5), (0.2, ring(260, METAL, 0.25), 0.25)), 0.6, 0.2)


def pier_coaster_lever():
    return room(mix(0.6, (0, ring(1100, METAL, 0.06), 0.3), (0.05, band(noise(0.18), 300, 1600) * np.linspace(0.2, 0.5, int(0.18 * RATE)), 0.5), (0.24, ring(340, METAL, 0.25), 0.8), (0.24, ring(150, WOOD, 0.15), 0.8)), 0.4, 0.15)


def pier_coaster_release():
    """Brake shoes letting go, and the first turn of the wheels."""
    sigh = shape(band(noise(0.7), 900, 6000), 0.01, 0.6) * np.linspace(1, 0.05, int(0.7 * RATE)) ** 2
    return room(mix(1.6, (0, ring(170, METAL, 0.3), 0.7), (0.03, sigh, 0.5), (0.45, _groan(300, 0.9), 0.6)), 0.6, 0.2)


def pier_coaster_brake():
    """Wooden shoes on steel fins: a bark, a long squeal and a shudder."""
    s = 2.6
    t = times(s)
    chatter = 0.6 + 0.4 * np.maximum(np.sin(2 * np.pi * np.cumsum(slide(46, 18, s)) / RATE), 0)
    wobble = 1 + 0.012 * np.sin(2 * np.pi * 7 * t)
    squeal = (sine(slide(1240, 1080, s) * wobble, s) + 0.5 * sine(slide(2490, 2165, s) * wobble, s)) * chatter * np.linspace(0.35, 0.9, len(t))
    rub = band(noise(s), 300, 2400) * chatter
    return room(shape(squeal * 0.22 + rub * 0.8, 0.03, 0.5), 0.9, 0.25)


def pier_coaster_flash():
    return room(mix(0.7, (0, ring(2100, METAL, 0.04), 0.4), (0.02, decay(band(noise(0.4), 700, 9000), 0.18, 0.004), 1)), 0.5, 0.2)


def pier_coaster_print():
    """Rollers, a thump, and a card dropping into the slot."""
    whirr = np.tanh(sine(slide(92, 120, 0.9), 0.9) * 3) * 0.2 + band(noise(0.9), 600, 3000) * 0.15
    return room(mix(1.5, (0, ring(420, METAL, 0.1), 0.4), (0.1, shape(whirr, 0.05, 0.1), 1), (1.05, ring(170, WOOD, 0.15), 0.8), (1.14, decay(band(noise(0.1), 900, 5000), 0.05), 0.5)), 0.3, 0.12)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
