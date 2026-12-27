"""Those who fought and are seen in the cross of Mars (Paradiso 18), on their knees with their arms set
down. They stand eight and a half meters tall in the game, so they have more faces than others."""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import plate
from b13 import _slab
from plate import armor, crown, helm, shoulders


def _spun(outline, n=48, wide=(1, 1)):
    return plate.spun(outline, n, wide)


def _sword(long=1.0, broad=0.032):
    """Point down along -Y, with the guard at 0."""
    n = 26
    ys = np.linspace(0, 1, n)
    rows = []
    for t in ys:
        w = broad * (1 - 0.35 * t) * (1 if t < 0.93 else max((1 - t) / 0.07, 0.02))
        rows.append([(w, -t * long, 0), (w * 0.35, -t * long, 0.010), (0, -t * long, 0.005), (-w * 0.35, -t * long, 0.010), (-w, -t * long, 0), (-w * 0.35, -t * long, -0.010), (0, -t * long, -0.005), (w * 0.35, -t * long, -0.010)])
    p = np.array(rows).reshape(-1, 3)
    f = []
    for i in range(n - 1):
        for k in range(8):
            a, b, c, d = i * 8 + k, i * 8 + (k + 1) % 8, (i + 1) * 8 + (k + 1) % 8, (i + 1) * 8 + k
            f += [[a, b, c], [a, c, d]]
    blade = trimesh.Trimesh(p, f, process=False)
    guard = _slab((-0.13, -0.012, -0.017), (0.13, 0.018, 0.017), 0.008)
    guard.vertices[:, 1] -= np.abs(guard.vertices[:, 0]) ** 2 * 1.4
    grip = _spun([(0.014, 0.01), (0.019, 0.05), (0.017, 0.09), (0.019, 0.13), (0.013, 0.17), (0.0, 0.171)], 20)
    knob = _spun([(0.0, 0.165), (0.03, 0.172), (0.04, 0.195), (0.03, 0.218), (0.0, 0.225)], 24, (1, 0.6))
    return trimesh.util.concatenate([blade, guard, grip, knob])


def _hold(thing, at, down, face=(0, 0, 1)):
    """Puts a thing that points along -Y at a place, pointing along `down`."""
    y = -np.array(down, float) / np.linalg.norm(down)
    x = np.cross(y, face)
    x /= np.linalg.norm(x)
    thing.vertices = thing.vertices @ np.stack([x, y, np.cross(x, y)]) + at
    return thing


def _palm(body, mark, out=0.07):
    wrist = body.at["wrist" + mark]
    return wrist + body.turned["wrist" + mark] @ (body.head("finger3-1" + mark) - body.head("wrist" + mark)) * (out / 0.07)


def sword_planted(body):
    """Point on the ground, both hands on the hilt."""
    at = (_palm(body, ".L") + _palm(body, ".R")) / 2 + [0, -0.17, 0.0]
    return _hold(_sword(at[1] + 0.03, 0.036), at, (0, -1, 0.04))


def sword_down(x=0.0, z=0.75, turned=90.0, long=0.95):
    """Flat on the ground before him."""
    a = np.radians(turned)
    return lambda body: _hold(_sword(long, 0.036), np.array([x, 0.035, z]), (np.sin(a), -0.02, np.cos(a)), (0, 1, 0))


def sword_offered(body):
    a, b = _palm(body, ".L", 0.05), _palm(body, ".R", 0.05)
    middle, way = (a + b) / 2, (a - b) / np.linalg.norm(a - b)
    return _hold(_sword(1.0, 0.036), middle - way * 0.42 + [0, 0.03, 0.01], way, (0, 1, 0))


def sword_raised(body):
    """Held by the blade under the guard, hilt up, so that it is a cross."""
    at = (_palm(body, ".L") + _palm(body, ".R")) / 2
    return _hold(_sword(0.95, 0.034), at + [0, 0.12, 0.0], (0, -1, 0.12))


def club(body):
    """The beam that he fought with, upright beside him with its end on the ground."""
    at = _palm(body, ".R")
    y = np.linspace(0, 1, 30)
    r = 0.028 + 0.05 * y ** 1.6 + 0.012 * np.sin(y * 31) * y
    log = _spun([(0, 0)] + list(zip(r, y * 1.75)) + [(0.06, 1.79), (0, 1.8)], 48)
    a = np.arctan2(log.vertices[:, 0], log.vertices[:, 2])
    log.vertices[:, [0, 2]] *= (1 + 0.1 * np.sin(a * 5 + log.vertices[:, 1] * 7))[:, None]
    for i in range(3): # Iron round the thick end.
        h = 1.3 + i * 0.17
        log = trimesh.util.concatenate([log, _spun([(0.08, h), (0.093, h + 0.005), (0.093, h + 0.035), (0.08, h + 0.04)], 48)])
    log.vertices += [at[0], 0, at[2]]
    return log


def shield_leaning(body):
    """Round, on its edge against his thigh."""
    s = plate.shield()
    a = np.radians(-24)
    s.vertices = s.vertices @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]).T
    b = np.radians(38)
    s.vertices = s.vertices @ np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]]).T
    s.vertices += [0.33, 0.335, 0.2]
    return s


def shield_planted(body):
    s = plate.shield(False)
    at = _palm(body, ".L")
    s.vertices += [at[0] + 0.02, 0.73, at[2] + 0.05]
    return s


# Held before him and not worn.
small_crown = plate.crown_held(lambda body: (_palm(body, ".L", 0.06) + _palm(body, ".R", 0.06)) / 2 + [0, 0.012, 0.03], 10)


def horn(at, turned=0.0, big=1.0, hand=None):
    """At his belt, or in one hand."""
    def make(body):
        t = np.linspace(0, 1, 40)
        path = np.stack([np.sin(t * 1.9) * 0.3 - 0.15, -np.cos(t * 1.9) * 0.16, np.zeros(40)], 1) * big
        r = (0.012 + 0.05 * t ** 1.4 + 0.006 * (np.abs(np.sin(t * 14)) > 0.97)) * big
        way = np.gradient(path, axis=0)
        way /= np.linalg.norm(way, axis=1)[:, None]
        side = np.cross(way, [0, 0, 1])
        a = np.linspace(0, 2 * np.pi, 18, endpoint=False)
        p = (path[:, None] + (side[:, None] * np.cos(a)[None, :, None] + np.array([0, 0, 1.0]) * np.sin(a)[None, :, None]) * r[:, None, None]).reshape(-1, 3)
        f = []
        for i in range(39):
            for k in range(18):
                b, c, d, e = i * 18 + k, i * 18 + (k + 1) % 18, (i + 1) * 18 + (k + 1) % 18, (i + 1) * 18 + k
                f += [[b, c, d], [b, d, e]]
        s, c = np.sin(np.radians(turned)), np.cos(np.radians(turned))
        return trimesh.Trimesh(p @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]).T + (_palm(body, hand) if hand else body.at["spine04"]) + at, f, process=False)
    return make


def one_knee(back, rise=0.24):
    """On the right knee or the left. `rise` is how far the thigh in front goes up: it depends on how long somebody's
    legs are, and with a wrong one the knee behind hangs in the air."""
    front, x = ("l", 1) if back == "r" else ("r", -1)
    return {f"leg_{front}": ((0.2 * x, rise, 1), (0.02 * x, -1, 0.02)), f"leg_{back}": ((-0.14 * x, -1, 0.08), (-0.03 * x, 0.04, -1)), f"foot_{front}": (0.08 * x, -0.12, 1), f"foot_{back}": (0, -0.3, -1)}


BOTH = {"leg_l": ((0.16, -1, 0.22), (0.05, 0.0, -1)), "leg_r": ((-0.16, -1, 0.22), (-0.05, 0.0, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}
ON_HILT = {"arm_l": ((0.5, -0.62, 0.55), (-0.74, 0.02, 0.7)), "arm_r": ((-0.5, -0.62, 0.55), (0.74, 0.06, 0.7)), "hand_l": (-0.75, -0.3, 0.45), "hand_r": (0.75, -0.25, 0.45), "curl_l": 0.75, "curl_r": 0.75}


def knight(pose, body, *add, cloak=None, hair=True, beard=None, faces=26000):
    # The drum in the game ends 0.72 from the middle, and what hangs over its edge falls to the long steps, which rise behind him.
    cloak = {"edge": (0.735, -0.25, 0.265), "kind": "cloak", "length": 1.24, "open": 0.55, "collar": 0.105, "wind": (0, 0, -2.2), **(cloak or {})}
    return {"body": body, "hair": hair, "beard": beard, "pose": pose, "cloth": cloak, "under": [armor(pose), shoulders], "add": list(add), "faces": faces}


_josh = {**one_knee("r"), "bend": (-6, 0, 4), "head": (-16, 0, 0), "arm_r": ((-0.45, 0.85, 0.55), (0.0, 0.9, 0.45)), "hand_r": (0.0, 0.9, 0.1), "curl_r": 0.05, "arm_l": ((0.4, -0.85, 0.35), (-0.55, -0.05, 0.85)), "curl_l": 0.6}
_macc = {**BOTH, "bend": (12, 0, 0), "head": (24, 0, 0), "arm_l": ((0.42, -0.85, 0.3), (-0.75, 0.55, 0.45)), "arm_r": ((-0.42, -0.85, 0.36), (0.75, 0.5, 0.55)), "hand_l": (-0.75, 0.6, 0.1), "hand_r": (0.75, 0.6, 0.15), "curl_l": 0.1, "curl_r": 0.1}
_char = {**one_knee("l", 0.2), **ON_HILT, "bend": (4, 0, 0), "head": (6, 0, 0)}
_orla = {**one_knee("r", 0.26), "bend": (2, 0, 0), "head": (-10, 0, 0), "arm_l": ((0.42, -0.4, 0.8), (-0.68, 0.6, 0.5)), "arm_r": ((-0.42, -0.5, 0.75), (0.68, 0.5, 0.55)), "hand_l": (-0.6, 0.45, 0.5), "hand_r": (0.6, 0.45, 0.5), "curl_l": 0.8, "curl_r": 0.8}
_will = {**BOTH, "bend": (6, 0, 0), "head": (14, 0, 0), "arm_l": ((0.35, -0.75, 0.6), (0.1, 0.15, 1)), "arm_r": ((-0.35, -0.75, 0.6), (-0.1, 0.15, 1)), "hand_l": (-0.1, 0.05, 1), "hand_r": (0.1, 0.05, 1), "curl_l": 0.2, "curl_r": 0.2}
_reno = {**one_knee("l", 0.26), "bend": (8, 8, 0), "head": (4, 6, 0), "arm_r": ((-0.75, -0.35, 0.55), (-0.2, 0.75, 0.6)), "hand_r": (0.1, 0.9, 0.35), "curl_r": 0.9, "arm_l": ((0.35, -0.7, 0.6), (-0.35, -0.45, 0.8)), "curl_l": 0.3}
_godf = {**one_knee("r", 0.14), "bend": (14, 0, 0), "head": (22, 0, 0), "arm_l": ((0.4, -0.75, 0.55), (-0.3, -0.1, 0.95)), "arm_r": ((-0.4, -0.75, 0.55), (0.3, -0.1, 0.95)), "hand_l": (-0.35, 0.05, 0.9), "hand_r": (0.35, 0.05, 0.9), "curl_l": 0.35, "curl_r": 0.35}
_guis = {**one_knee("l"), "bend": (20, 0, 0), "head": (20, -6, 0), "arm_l": ((0.5, -0.7, 0.5), (0.0, 0.12, 1)), "hand_l": (-0.3, 0.1, 0.95), "curl_l": 0.7, "arm_r": ((-0.5, -0.8, 0.35), (0.72, 0.4, 0.55)), "hand_r": (0.75, 0.55, 0.1), "curl_r": 0.15}

FIGURES = {
    # He bade the sun stand still.
    "d91_joshua": knight(_josh, {"old": 0.6, "muscle": 0.3}, horn((0.02, 0.10, 0.02), 25, hand=".L"), sword_down(-0.5, -0.05, 20), beard=0.17, cloak={"length": 1.3}),
    "d91_maccabeus": knight(_macc, {"muscle": 0.7}, shield_leaning, sword_down(-0.42, -0.15, 8), beard=0.06),
    "d91_charlemagne": knight(_char, {"old": 0.7, "weight": 0.2, "height": 1.84}, crown, sword_planted, hair="cropped", beard=0.2, cloak={"length": 1.38, "open": 0.4}),
    "d91_orlando": knight(_orla, {"muscle": 0.6}, sword_raised, horn((-0.235, 0.0, 0.05), -75)),
    "d91_william": knight(_will, {"muscle": 0.5, "old": 0.3}, helm, sword_offered, hair=False),
    "d91_renouard": knight(_reno, {"muscle": 1.0, "weight": 0.5, "height": 1.95}, club, beard=0.08, cloak={"length": 1.2, "open": 0.8}),
    "d91_godfrey": knight(_godf, {"muscle": 0.3}, small_crown, sword_down(-0.42, 0.1, 35), cloak={"length": 1.27}),
    "d91_guiscard": knight(_guis, {"muscle": 0.8, "weight": 0.1}, helm, shield_planted, sword_down(-0.5, -0.2, 8), hair=False),
}
