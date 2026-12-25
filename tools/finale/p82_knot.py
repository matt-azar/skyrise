#!/usr/bin/env python3
"""The knot of 82, tied and undone by letting rope fall for real.

Seven ropes are wound through one another round a middle and drawn tight. Then each is hauled out by its loose
end, one after another, while the rest hang, slip and settle. What the ropes do on the way goes to
data/finale/p82_knot.bin, which P82Knot plays as far as the player has pulled:

  int32: ropes, points in each, pictures of each haul, points of the sling
  float32: spacing, thickness (half), and for each rope the direction of its loose end in degrees
  int16 / 4000 m: for haul 0 to 6, for each picture, for each rope from the haul's number on: its points; then the sling's

Points are counted from the loose end, and places from the middle of the knot. Behind the hands the rope goes
straight on; the game lays it in coils instead.
"""
import struct
import sys
from pathlib import Path

import numba
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
ROPES, POINTS, SPACE, R = 7, 130, 0.15, 0.14
SLING = 90
PICTURES = 40
MIDDLE = 3.5 # Its height over the floor.
HAND = np.array([3.3, 1.2 - MIDDLE]) # How far out the hands are, and how high.
TOP = 6.2 # The ring in the brow, above the middle.
WAYS = np.arange(ROPES) * 360 / ROPES # From the south by the west, as the player goes round.


def way(degrees):
    a = np.radians(degrees)
    return np.array([-np.sin(a), 0, np.cos(a)])


@numba.njit(cache=True)
def relax(x, w, chain, r, space, pairs, count, rounds, floor):
    for _ in range(rounds):
        for i in range(len(x) - 1):
            for step, rest, stiff, least in ((1, space, 1.0, False), (2, space * 1.86, 0.5, True), (4, space * 3.0, 0.25, True)):
                j = i + step
                if j >= len(x) or chain[i] != chain[j]:
                    continue
                d = x[j] - x[i]
                far = np.sqrt((d * d).sum()) + 1e-9
                if least and far > rest:
                    continue
                total = w[i] + w[j]
                if total == 0:
                    continue
                push = d * (stiff * (far - rest) / far / total)
                x[i] += push * w[i]
                x[j] -= push * w[j]
        for k in range(count):
            i, j = pairs[k, 0], pairs[k, 1]
            d = x[j] - x[i]
            far = np.sqrt((d * d).sum()) + 1e-9
            if far < 2 * r:
                total = w[i] + w[j]
                if total == 0:
                    continue
                push = d * (0.6 * (far - 2 * r) / far / total)
                x[i] += push * w[i]
                x[j] -= push * w[j]
        for i in range(len(x)):
            if x[i, 1] < floor + r and w[i] > 0:
                x[i, 1] = floor + r


@numba.njit(cache=True)
def near(x, chain, reach, pairs):
    n = 0
    for i in range(len(x)):
        for j in range(i + 1, len(x)):
            if chain[i] == chain[j] and j - i < 5:
                continue
            d0 = x[i, 0] - x[j, 0]
            d1 = x[i, 1] - x[j, 1]
            d2 = x[i, 2] - x[j, 2]
            if d0 * d0 + d1 * d1 + d2 * d2 < reach * reach and n < len(pairs):
                pairs[n, 0], pairs[n, 1] = i, j
                n += 1
    return n


def wind(i, dice):
    """One rope, from its loose end into the knot and round."""
    out = way(WAYS[i])
    size = [2.15, 2.05, 1.95, 1.8, 1.6, 1.35, 1.0][i]
    axis = np.array([[0.2, 1, 0.3], [1, 0.25, 0.5], [0.4, 0.1, 1], [1, 0.8, -0.7], [-0.7, 0.8, 0.8], [0.8, -0.2, -0.9], [0.1, 1, -0.2]][i], float)
    axis /= np.linalg.norm(axis)
    first = out * 0.75 + np.array([0, -0.66, 0]) # It leaves the ball low down on its own side.
    first -= axis * (first @ axis)
    first /= np.linalg.norm(first)
    second = np.cross(axis, first)
    fine, path = 1200, []
    for t in np.linspace(0, 1, fine):
        a = t * 2 * np.pi * 2.6
        shrink = size * (1 - 0.26 * t) * (1 + 0.15 * np.sin(a * 1.5 + i * 2.1))
        path.append((first * np.cos(a) + second * np.sin(a)) * shrink + axis * (0.42 * np.sin(a * 1.5 + i) + 0.5 * (t - 0.5)))
    start = path[0]
    tail = [out * 2.75 + np.array([0, -MIDDLE + R, 0]) + np.cross(out, [0, 1, 0]) * 0.5, out * 2.45 + np.array([0, -MIDDLE + R + 0.05, 0]), out * 2.2 + np.array([0, -2.6, 0]), out * 1.95 + np.array([0, -1.7, 0]), start]
    whole = np.array(tail + path[1:])
    long_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(whole, axis=0), axis=1))])
    at = np.arange(POINTS) * SPACE
    at = at * min(1, long_[-1] / at[-1])
    return np.column_stack([np.interp(at, long_, whole[:, k]) for k in range(3)])


def sling():
    """The bight that holds it all: down from the ring, under the heart and up again."""
    a = np.linspace(0, 1, 400)
    path = np.array([[0.5 * np.sin(np.pi * t) * np.cos(np.pi * 2 * t) * 1.2, TOP - (TOP + 0.55) * np.sin(np.pi * t) ** 0.7, 0.55 * np.cos(np.pi * t) * np.sin(np.pi * t)] for t in a])
    long_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    at = np.linspace(0, long_[-1], SLING)
    return np.column_stack([np.interp(at, long_, path[:, k]) for k in range(3)])


def main():
    dice = np.random.default_rng(82)
    x = np.concatenate([wind(i, dice) for i in range(ROPES)] + [sling()])
    chain = np.concatenate([np.full(POINTS, i) for i in range(ROPES)] + [np.full(SLING, ROPES)])
    n = len(x)
    x += dice.normal(0, 0.004, x.shape)
    w = np.ones(n)
    first = ROPES * POINTS
    w[first] = w[-1] = 0
    ends = np.arange(ROPES) * POINTS
    w[ends] = 0 # Each loose end lies on the floor on its own side.
    pairs = np.zeros((400000, 2), np.int64)
    vel = np.zeros_like(x)
    depth, hold = np.linalg.norm(x, axis=1), np.ones(n)

    def step(r, pull, gravity, damp, count, rounds=10):
        """Moves everything on. `pull` draws the ball together, less for whatever hangs out of it."""
        nonlocal x, vel
        before = x.copy()
        force = np.zeros_like(x)
        force[:, 1] -= gravity
        far = np.linalg.norm(x, axis=1, keepdims=True)
        ball = (far < 2.7) & (chain[:, None] < ROPES)
        # Each part keeps to its own depth in the ball, so that it stays wide and open.
        force += np.where(ball, -x / np.maximum(far, 0.3) * pull * hold[:, None] * (far - depth[:, None]) + np.array([0, gravity if pull > 0 else 0, 0]), 0)
        vel = (vel + force / 60) * damp
        x = x + vel / 60 * w[:, None]
        relax(x, w, chain, r, SPACE, pairs, count, rounds, -MIDDLE)
        vel = (x - before) * 60

    # Thin at first, so that the ropes find their way past one another, and then thicker and tighter.
    for t in range(1400):
        if t % 5 == 0:
            count = near(x, chain, 2 * R + 0.12, pairs)
        step(R * min(1, 0.25 + t / 800), 9.0, 1.0, 0.9, count)
    size = np.linalg.norm(x[:ROPES * POINTS], axis=1)
    print("tied:", np.percentile(size, [10, 50, 80, 90, 97]).round(2), "pairs", count)
    out = [struct.pack("<4i", ROPES, POINTS, PICTURES, SLING), np.array([SPACE, R, *WAYS], "<f4").tobytes()]
    tail = np.arange(POINTS) * SPACE
    for i in range(ROPES):
        mine = np.arange(i * POINTS, (i + 1) * POINTS)
        side = way(WAYS[i])
        hand = side * HAND[0] + np.array([0, HAND[1], 0])
        from_ = x[mine[0]].copy()
        lift, whole = 40, POINTS * SPACE + 0.6
        steps = 700
        kept = []
        hold[mine] = 0.12
        depth *= 0.98
        def keep():
            kept.append(np.concatenate([x[i * POINTS:].copy()]))
        keep()
        for t in range(steps):
            if t % 4 == 0:
                count = near(x, chain, 2 * R + 0.16, pairs)
            if t < lift:
                x[mine[0]] = from_ + (hand - from_) * (t + 1) / lift
            else:
                drawn = whole * (t + 1 - lift) / (steps - lift)
                gone = tail <= drawn
                w[mine[gone]] = 0
                x[mine[gone]] = hand + side * (drawn - tail[gone])[:, None]
                vel[mine[gone]] = 0
            last = i == ROPES - 1
            step(R, 0.0 if last and t > 300 else 9.0, 4.0, 0.92, count, 14)
            if t >= lift and (t + 1 - lift) % ((steps - lift) // (PICTURES - 1)) == 0 and len(kept) < PICTURES:
                keep()
        while len(kept) < PICTURES:
            keep()
        out.append(np.clip(np.round(np.array(kept) * 4000 / 1), -32767 * 1, 32767).astype("<i2").tobytes() if np.abs(kept).max() < 8 else pack(kept))
        # Out of the way of the others from now on.
        x[mine] = [0, -200 - i * 30, 0] + np.column_stack([np.zeros(POINTS), np.zeros(POINTS), tail])
        w[mine] = 0
        rest = x[(i + 1) * POINTS:first]
        if len(rest):
            print(f"haul {i}: the rest reaches", np.percentile(np.linalg.norm(rest, axis=1), [50, 90, 98]).round(2), "sag", rest.mean(0).round(2))
    path = ROOT / "data/finale/p82_knot.bin"
    path.write_bytes(b"".join(out))
    print(path.stat().st_size // 1024, "KB")


def pack(kept):
    """What lies beyond 8 m is behind the hands, and the game doesn't look at it."""
    return np.round(np.clip(np.array(kept), -8, 8) * 4000).astype("<i2").tobytes()


if __name__ == "__main__":
    main()
