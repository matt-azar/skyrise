#!/usr/bin/env python3
"""Burns the wall of fire of 86 and keeps it as moving pictures: art/textures/p86_fire/flames.png.

  tools/finale/p86_fire.py

A slice of hot gas is worked out step by step, with a source along its foot that never stops.
The sheet has 6 by 6 pictures, one after another in rows, which repeat without a jump. Each is
twice as tall as wide, joins itself from side to side, and is how hot the gas is.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.fft import irfft2, rfft2, rfftfreq, fftfreq
from scipy.ndimage import map_coordinates, zoom

ROOT = Path(__file__).resolve().parents[2]
WIDE, TALL = 320, 760 # The upper part is only for the smoke to leave by.
KEPT = 640
FRAMES, FADE, WARM = 36, 14, 110
STEPS = 3
ACROSS = 6


def grid():
    return np.meshgrid(np.arange(TALL, dtype=np.float32), np.arange(WIDE, dtype=np.float32), indexing="ij")


Y, X = grid()
DRAFT = 1.6 + 2.6 * np.clip(Y / 360, 0, 1) # Of the air that the whole fire draws in, which stretches the tongues.
KY, KX = np.meshgrid(fftfreq(TALL) * 2 * np.pi, rfftfreq(WIDE) * 2 * np.pi, indexing="ij")
K2 = np.maximum(KX ** 2 + KY ** 2, 1e-9)


def carry(f, u, v, dt):
    """Moves a field along with the gas, then takes back most of the blur."""
    def back(g, s):
        return map_coordinates(g, [np.clip(Y - s * dt * v, 0, TALL - 1), X - s * dt * u], order=1, mode="grid-wrap")
    a = back(f, 1)
    b = back(a, -1)
    c = a + 0.5 * (f - b) * 0.4
    low = np.minimum(np.minimum(a, np.roll(a, 1, 1)), np.roll(a, 1, 0))
    high = np.maximum(np.maximum(a, np.roll(a, 1, 1)), np.roll(a, 1, 0))
    return np.clip(c, low - 0.02, high + 0.02)


def free(u, v):
    a, b = rfft2(u, workers=2), rfft2(v, workers=2)
    along = (KX * a + KY * b) / K2
    return irfft2(a - KX * along, (TALL, WIDE), workers=2), irfft2(b - KY * along, (TALL, WIDE), workers=2)


def lumps(dice, wide):
    small = dice.random((1, WIDE // wide)).repeat(3, 0)
    small = np.concatenate([small, small[:, :1]], 1)
    x = np.arange(WIDE) / wide
    i = x.astype(int) % (WIDE // wide)
    f = x % 1
    f = f * f * (3 - 2 * f)
    return small[0, i] * (1 - f) + small[0, i + 1] * f


def burn():
    dice = np.random.default_rng(86)
    u, v = np.zeros((TALL, WIDE), np.float32), np.zeros((TALL, WIDE), np.float32)
    heat = np.zeros((TALL, WIDE), np.float32)
    was, now = [lumps(dice, w) for w in (80, 32, 16)], [lumps(dice, w) for w in (80, 32, 16)]
    result, dt, n = [], 1.0, 0
    for frame in range(WARM + FRAMES + FADE):
        for _ in range(STEPS):
            n += 1
            share = (n % 20) / 20
            if share == 0:
                was, now = now, [lumps(dice, w) for w in (80, 32, 16)]
            bed = sum(g * (a * (1 - share) + b * share) for g, a, b in zip((0.5, 0.35, 0.25), was, now))
            bed = np.clip(((bed - bed.mean()) / bed.std() * 0.16 + 0.08) * 3.6, 0, 1)
            foot = np.exp(-(np.maximum(Y - 14, 0) / (9 + 14 * bed ** 2)) ** 2)
            heat = np.maximum(heat, foot * bed)
            v += heat * 0.24 * dt
            # Whirls are kept from dying in the coarse grid.
            curl = (np.roll(v, -1, 1) - np.roll(v, 1, 1) - np.roll(u, -1, 0) + np.roll(u, 1, 0)) * 0.5
            size = np.abs(curl)
            gx, gy = (np.roll(size, -1, 1) - np.roll(size, 1, 1)) * 0.5, (np.roll(size, -1, 0) - np.roll(size, 1, 0)) * 0.5
            far = np.sqrt(gx * gx + gy * gy) + 1e-4
            u += 0.13 * gy / far * curl
            v -= 0.13 * gx / far * curl
            u, v = [0.92 * f + 0.02 * (np.roll(f, 1, 0) + np.roll(f, -1, 0) + np.roll(f, 1, 1) + np.roll(f, -1, 1)) for f in (u, v)]
            u, v = free(u, v)
            sway = sum(a * (1 - share) + b * share for a, b in zip(was, now)) # The bed is uneven, so the gas leaves it at a slant.
            u += np.exp(-((Y - 40) / 40) ** 2) * (np.roll(sway, 60) - sway.mean()) * 0.55
            hold = np.clip(Y / 8, 0, 1) * np.clip((TALL - Y) / 60, 0, 1)
            u, v = u * hold * 0.994, v * np.clip(hold, 0.02, 1) * 0.994
            up = v + DRAFT
            u, v, heat = carry(u, u, up, dt), carry(v, u, up, dt), carry(heat, u, up, dt)
            heat = np.clip(heat * 0.992 - 0.0036, 0, 1.2) * np.clip((TALL - Y) / 100, 0, 1)
        if frame >= WARM:
            result.append(heat[:KEPT][::-1].astype(np.float32))
        if frame % 20 == 0:
            print(frame, round(float(v.max()), 2), round(float(heat.mean()), 3), flush=True)
    frames = np.stack(result)
    for i in range(FADE): # The end runs over into the beginning.
        w = (i + 0.5) / FADE
        w = w * w * (3 - 2 * w)
        frames[i] = frames[i] * w + frames[FRAMES + i] * (1 - w)
    return frames[:FRAMES]


if __name__ == "__main__":
    frames = burn()
    np.save("/tmp/p86/frames.npy", frames)
    wide, tall = 340, 680
    sheet = np.zeros((tall * (FRAMES // ACROSS), wide * ACROSS), np.uint8)
    for i, f in enumerate(frames):
        # Four dots more on each side, so that nothing of the next picture bleeds in.
        f = zoom(np.concatenate([f[:, -5:], f, f[:, :5]], 1), (tall / KEPT, wide / (WIDE + 10)), order=1)[:tall, :wide]
        y, x = i // ACROSS * tall, i % ACROSS * wide
        sheet[y:y + tall, x:x + wide] = (np.clip(f, 0, 1) * 255).astype(np.uint8)
    folder = ROOT / "art/textures/p86_fire"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(folder / "flames.png", optimize=True)
