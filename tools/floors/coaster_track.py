"""The line of The Nor'easter: where its rails run, how they bank, and whether the ride is safe.

pier_coaster.py builds the timber from this and writes data/amusement_park/coaster.json, which
the train follows. Run it by itself to see speeds, forces and clearances.

A place is [x, y, z] on the plan, where y is the top of the rails above level 35's floor.
"""
import math

import numpy as np
from scipy.interpolate import BSpline
from scipy.ndimage import gaussian_filter1d

G = 9.81
STEP = 0.25 # Metres between samples.
CARS, SPACING = 3, 2.1
WEST, EAST, HOME = -18.55, -11.7, -13.95 # Lanes: the lift, the first drop, and the station.
WELL = (-19.85, -14.85, -10.4, 14.85)
STRIKER = (-12.6, 10.4, -10.4, 14.85, 8.5) # The high striker's place, and how tall it is.
SIDE, OVER, UNDER = 1.2, 2.2, 0.5 # What the train, its riders' arms and the track take up.
LIFT, PUSH, CREEP = 1.05, 1.7, 1.0 # Metres a second on the chain, leaving, and coming in.
ROLL, AIR = 0.024, 0.005 # Losses: a share of gravity, and for each (m/s)^2.
CREST = 14.35
GRIP, TRIM, TRIM_TO = 4.6, 5.0, 5.5 # How hard the brakes hold, in m/s2, and the speed the first ones leave.
BRAKES = {"chain": LIFT, "push": PUSH, "creep": CREEP, "grip": GRIP, "hold": TRIM, "hold_to": TRIM_TO, "roll": ROLL, "air": AIR}


def turn(cx, cz, rx, rz, a0, a1, y0, y1, n):
    """Control points round a bend, by compass angle: 0 is north, 90 east."""
    out = []
    for i in range(n + 1):
        t = i / n
        a = math.radians(a0 + (a1 - a0) * t)
        out.append([cx + rx * math.sin(a), y0 + (y1 - y0) * t, cz - rz * math.cos(a)])
    return out


def control():
    m, r = (WEST + EAST) / 2, (EAST - WEST) / 2
    low, lr = (WEST + HOME) / 2, (HOME - WEST) / 2
    k = 1.055 # A smooth curve runs inside its control points.
    p = [[HOME, 0.62, z] for z in np.linspace(-1.0, 9.4, 8)]
    p += turn(low, 11.0, lr * k, lr * k, 115, 245, 0.62, 0.66, 4)
    # The lift
    slope = (CREST - 0.7) / 18.3
    p += [[WEST, 0.7, 10.2]]
    p += [[WEST, 0.7 + slope * (8.7 - z), z] for z in np.linspace(8.7, -9.6, 11)]
    p += turn(m, -10.6, r * k, 3.05 * k, -68, 68, CREST - 0.05, 13.55, 4)
    # The first drop, past the galleries and over the station
    p += [[EAST, y, z] for z, y in ((-9.4, 12.6), (-7.5, 10.9), (-5.6, 8.7), (-3.7, 6.6), (-1.7, 5.2), (0.4, 4.45), (2.6, 4.55), (4.7, 5.65), (6.6, 7.55), (8.3, 9.4), (9.7, 10.4))]
    p += turn(m, 10.3, r * k, 3.2 * k, 112, 245, 10.8, 10.6, 5)
    # Down between the lift and the station, and up under the lift
    p += [[-17.9, 10.1, 8.3], [-16.7, 9.1, 6.5], [-15.6, 7.5, 4.5], [-14.95, 5.8, 2.4], [-15.05, 4.65, 0.3], [-16.05, 4.2, -1.7], [-17.4, 4.85, -3.7], [-18.25, 6.6, -5.7], [-18.55, 8.4, -7.6]]
    # Round and round, down to the brakes
    p += turn(m, -10.5, r * k, 3.08 * k, -80, 92, 9.3, 7.5, 6)
    p += turn(m, -10.4, r * k, 3.2 * k, 122, 238, 6.4, 4.9, 4)
    p += turn(m, -10.4, r * k, 3.14 * k, 267, 445, 4.55, 2.5, 6)
    p += [[-11.77, 2.1, -9.0], [-11.9, 1.7, -7.3], [-12.4, 1.25, -5.7], [-13.1, 0.95, -4.3], [-13.75, 0.72, -2.8]]
    return np.array(p)


def spline(points, degree=4):
    n = len(points)
    wrapped = np.vstack([points, points[:degree]])
    curve = BSpline(np.arange(n + 2 * degree + 1) - degree, wrapped, degree)
    u = np.linspace(0, n, 24000, endpoint=False)
    path = curve(u)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([path, path[:1]]), axis=0), axis=1))])
    count = round(s[-1] / STEP)
    want = np.arange(count) * s[-1] / count
    return np.column_stack([np.interp(want, s, np.append(path[:, i], path[0, i])) for i in range(3)]), s[-1]


class Track:
    def __init__(self):
        self.at, self.length = spline(control())
        n = self.n = len(self.at)
        self.step = self.length / n
        # Start in the middle of where the train stands.
        self.at = np.roll(self.at, -int(np.argmin(np.linalg.norm(self.at - [HOME, 0.62, 7.9], axis=1))), axis=0)
        self.along = np.roll(self.at, -1, 0) - np.roll(self.at, 1, 0)
        self.along /= np.linalg.norm(self.along, axis=1)[:, None]
        self.bend = gaussian_filter1d((np.roll(self.along, -1, 0) - np.roll(self.along, 1, 0)) / (2 * self.step), 1.0, axis=0, mode="wrap")
        x, y, z = self.at.T
        i = np.arange(n)
        on_lift = (x < WEST + 0.06) & (self.along[:, 2] < -0.5) & (y < CREST - 0.12) & (z < 9.6) & (i < n // 3)
        self.lift = (int(i[on_lift][0]), int(i[on_lift][-1]) + round((CARS - 1) * SPACING / self.step)) # Until the last car is over.
        self.brake = (n - round(13.5 / self.step), n - round(1.0 / self.step))
        self.trim = (n - round(23.0 / self.step), n - round(20.0 / self.step))
        self.speeds()
        self.banks()

    def pull(self, i):
        """Mean climb of the whole train with its front at sample i."""
        cars = [round(c * SPACING / self.step) for c in range(CARS)]
        return sum(self.along[(i - c) % self.n][1] for c in cars) / CARS

    def speeds(self):
        """The same sums as the train's script, one sample at a time."""
        v, out, clock = 0.3, [], 0.0
        for i in range(self.n):
            a = -G * self.pull(i) - G * ROLL * np.sign(v) - AIR * v * v
            nxt = math.sqrt(max(v * v + 2 * a * self.step, 0.01))
            if i < self.lift[0]:
                nxt = min(v + 0.1, PUSH)
            elif i < self.lift[1]:
                nxt = max(LIFT, min(nxt, LIFT))
            elif self.brake[0] <= i:
                nxt = max(min(nxt, math.sqrt(max(v * v - 2 * GRIP * self.step, 0))), CREEP)
            elif self.trim[0] <= i < self.trim[1]:
                nxt = max(min(nxt, math.sqrt(max(v * v - 2 * TRIM * self.step, 0))), TRIM_TO)
            clock += self.step / ((v + nxt) / 2)
            v = nxt
            out.append(v)
        self.v, self.seconds = np.array(out), clock

    def banks(self):
        flat = np.array([0, 1.0, 0])
        right = np.cross(self.along, flat)
        right /= np.linalg.norm(right, axis=1)[:, None]
        up = np.cross(right, self.along)
        force = self.bend * (self.v ** 2)[:, None] + G * flat # What the seat pushes back with.
        side, lift = (force * right).sum(1), (force * up).sum(1)
        bank = np.arctan2(side, np.maximum(lift, 5.0)) * 0.86
        i = np.arange(self.n)
        bank[(i <= self.lift[1]) | (i > self.brake[0] + round(4 / self.step))] = 0
        bank = gaussian_filter1d(np.clip(bank, -math.radians(58), math.radians(58)), 1.1 / self.step, mode="wrap")
        self.bank = bank # Positive leans to the right.
        self.up = up * np.cos(bank)[:, None] + right * np.sin(bank)[:, None]
        self.right = right * np.cos(bank)[:, None] - up * np.sin(bank)[:, None]
        force /= G
        self.g_up, self.g_side = (force * self.up).sum(1), (force * self.right).sum(1)

    def corners(self, i):
        """The outline of what must stay clear around the train at a sample."""
        return [self.at[i] + self.right[i] * a + self.up[i] * b for a in (-SIDE, -SIDE / 2, 0, SIDE / 2, SIDE) for b in (-UNDER, 0.4, 1.3, OVER)]

    def check(self):
        """Complains about anything a train or its riders would hit."""
        bad = []
        box = np.array([self.corners(i) for i in range(self.n)])
        for i in range(self.n):
            lo, hi = box[i].min(0), box[i].max(0)
            over = max(WELL[0] - lo[0], hi[0] - WELL[2], WELL[1] - lo[2], hi[2] - WELL[3], hi[1] - 17.1)
            if over > 0.02:
                bad.append(("wall", i, round(over, 2), self.at[i].round(1).tolist()))
            hits = (box[i][:, 0] > STRIKER[0]) & (box[i][:, 2] > STRIKER[1]) & (box[i][:, 1] < STRIKER[4])
            if hits.any():
                bad.append(("striker", i, self.at[i].round(1).tolist()))
        for i in range(0, self.n, 2):
            away = box - self.at[i]
            a, b, c = (away * self.right[i]).sum(2), (away * self.up[i]).sum(2), (away * self.along[i]).sum(2)
            inside = ((abs(a) < SIDE) & (b > -UNDER) & (b < OVER) & (abs(c) < 0.3)).any(1)
            for j in np.flatnonzero(inside):
                if min((i - j) % self.n, (j - i) % self.n) * self.step > 4:
                    bad.append(("track", i, int(j), self.at[i].round(1).tolist(), self.at[j].round(1).tolist()))
        return bad


if __name__ == "__main__":
    t = Track()
    print(f"length {t.length:.0f} m, {t.seconds:.0f} s, lift {t.lift} brake {t.brake}, n {t.n}")
    print(f"up {t.g_up.min():.2f}..{t.g_up.max():.2f} g, side {t.g_side.min():.2f}..{t.g_side.max():.2f}, fastest {t.v.max():.1f}, slowest after lift {t.v[t.lift[1]:].min():.1f}")
    for i in range(0, t.n, 10):
        r = 1 / max(np.linalg.norm(t.bend[i]), 1e-3)
        print(i, t.at[i].round(1).tolist(), f"v {t.v[i]:.1f} r {r:.1f} up {t.g_up[i]:.1f} side {t.g_side[i]:.1f} bank {math.degrees(t.bank[i]):.0f} slope {math.degrees(math.asin(t.along[i][1])):.0f}")
    seen = {}
    for b in t.check():
        seen.setdefault((b[0], b[1] // 8), b)
    for b in seen.values():
        print(b)
