"""Those who fought and are seen in the cross of Mars (Paradiso 18), on their knees with their arms set
down. They stand eight and a half meters tall in the game, so they have more faces than others."""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import body as bodies
from b13 import _placed, _slab, crown


def _bones(*starts):
    """How much each point of the base mesh belongs to bones whose names start so."""
    share = np.zeros(len(bodies.BASE))
    for bone, rows in bodies._WEIGHTS.items():
        if bone.startswith(starts):
            for i, w in rows:
                share[int(i)] += w
    return share


def armor(pose, arms=True, legs=True):
    """Plates that lap over each other along the limbs and round the trunk, on the posed body."""
    def make(body):
        was = {name: at.copy() for name, at in body.at.items()}
        posed = body.pose(pose)
        posed = posed + (was["root"] - body.at["root"])
        body.at = was
        parts = []
        kinds = [(_bones("spine", "root", "pelvis", "breast", "clavicle", "shoulder"), 1, 0.085, 0.016)]
        if legs:
            kinds += [(_bones("upperleg", "lowerleg"), 1, 0.075, 0.013), (_bones("foot", "toe"), 2, 0.045, 0.009)]
        if arms:
            kinds.append((_bones("upperarm", "lowerarm"), 0, 0.06, 0.011))
        ids = bodies.triangles("body")
        for share, axis, wide, thick in kinds:
            mine = ids[(share[ids] > 0.5).all(1)]
            used, back = np.unique(mine, return_inverse=True)
            mesh = trimesh.Trimesh(posed[used], back.reshape(-1, 3), process=False)
            rest = body.rest[used]
            if axis == 1 and wide > 0.08: # The trunk is one smooth shell.
                trimesh.smoothing.filter_taubin(mesh, iterations=30)
            for _ in range(2):
                rest = trimesh.remesh.subdivide(rest, mesh.faces)[0]
                mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=False)
            along = np.abs(rest[:, axis]) / wide
            lame = along - np.floor(along)
            lip = np.exp(-((lame - 0.12) / 0.07) ** 2) * 0.35 # A rolled edge on every plate.
            mesh.vertices = mesh.vertices + mesh.vertex_normals * (thick * (0.55 + 0.75 * (1 - lame) + lip))[:, None]
            parts.append(mesh)
        return trimesh.util.concatenate(parts)
    return make


def shoulders(body):
    """A domed plate on each shoulder, in three laps."""
    parts = []
    for mark, side in ((".L", 1), (".R", -1)):
        for i, (r, low) in enumerate(((0.098, 0.0), (0.09, -0.045), (0.082, -0.085))):
            ball = trimesh.creation.icosphere(4, 1.0)
            ball.update_faces((ball.triangles_center[:, 1] > -0.1))
            ball.remove_unreferenced_vertices()
            p = ball.vertices * [r * 1.02, r * 0.95, r * 1.2]
            head, tail = body.head("upperarm01" + mark), body.head("lowerarm01" + mark)
            way = (tail - head) / np.linalg.norm(tail - head)
            p = p @ bodies._onto(np.array([0.0, 1, 0]), np.array([side * 0.55, 0.85, 0.0])).T
            ball.vertices = _placed(body, "upperarm01" + mark, head + way * (0.02 - low * 1.0) + p + [0, 0.012, 0])
            parts.append(ball)
    return trimesh.util.concatenate(parts)


def _skull(body):
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    skull = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    middle = (skull.min(0) + skull.max(0)) / 2
    return top, middle


def _spun(outline, n=48, wide=(1, 1)):
    outline = np.array(outline, float)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    p = np.stack([np.outer(np.sin(a), outline[:, 0]) * wide[0], np.tile(outline[:, 1], (n, 1)), np.outer(np.cos(a), outline[:, 0]) * wide[1]], -1).reshape(-1, 3)
    m, faces = len(outline), []
    for i in range(n):
        for k in range(m - 1):
            a_, b, c, d = i * m + k, (i + 1) % n * m + k, (i + 1) % n * m + k + 1, i * m + k + 1
            faces += [[a_, b, c], [a_, c, d]]
    return trimesh.Trimesh(p, faces, process=False)


def helmet(body):
    """A pointed helm with a band, four ribs and a plate over the nose."""
    top, middle = _skull(body)
    dome = _spun([(1.13, -0.115), (1.16, -0.11), (1.16, -0.085), (1.1, -0.082), (1.09, -0.05), (1.0, -0.005), (0.82, 0.03), (0.52, 0.06), (0.2, 0.083), (0.05, 0.094), (0.03, 0.115), (0.0, 0.12)], 64, (0.088, 0.108))
    a = np.arctan2(dome.vertices[:, 0], dome.vertices[:, 2])
    rib = np.abs(np.cos(a * 2)) ** 40 * (dome.vertices[:, 1] > -0.08)
    dome.vertices[:, [0, 2]] *= (1 + 0.06 * rib)[:, None]
    dome.vertices += [middle[0], top, middle[2]]
    nose = _slab((middle[0] - 0.013, top - 0.2, middle[2] + 0.118), (middle[0] + 0.013, top - 0.09, middle[2] + 0.13), 0.004)
    whole = trimesh.util.concatenate([dome, nose])
    whole.vertices = _placed(body, "head", whole.vertices)
    return whole


def beard(long=0.2, wide=0.075):
    def make(body):
        top, middle = _skull(body)
        ball = trimesh.creation.icosphere(5, 1.0)
        p = ball.vertices.copy()
        down = np.clip(-p[:, 1], 0, 1)
        around = np.arctan2(p[:, 0], p[:, 2])
        lock = np.sin(around * 13 + down * 5 + np.sin(p[:, 1] * 9) * 1.2)
        p[:, 0] *= wide * (1 - 0.55 * down ** 1.5) * (1 + 0.09 * lock)
        p[:, 2] = p[:, 2] * 0.05 * (1 + 0.12 * lock) + 0.02 * down
        p[:, 1] = np.where(p[:, 1] > 0, p[:, 1] * 0.03, p[:, 1] * long)
        ball.vertices = _placed(body, "head", p + [middle[0], top - 0.195, middle[2] + 0.088])
        return ball
    return make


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
    log = _spun([(0, 0)] + list(zip(r, y * 1.75)) + [(0.06, 1.79), (0, 1.8)], 22)
    a = np.arctan2(log.vertices[:, 0], log.vertices[:, 2])
    log.vertices[:, [0, 2]] *= (1 + 0.1 * np.sin(a * 5 + log.vertices[:, 1] * 7))[:, None]
    for i in range(3): # Iron round the thick end.
        h = 1.3 + i * 0.17
        log = trimesh.util.concatenate([log, _spun([(0.08, h), (0.093, h + 0.005), (0.093, h + 0.035), (0.08, h + 0.04)], 24)])
    log.vertices += [at[0], 0, at[2]]
    return log


def _shield(round_=True):
    """Face along +Z, its middle at 0."""
    ball = trimesh.creation.icosphere(5, 1.0)
    ball.update_faces(ball.triangles_center[:, 2] > 0.0)
    ball.remove_unreferenced_vertices()
    p = ball.vertices
    r = np.hypot(p[:, 0], p[:, 1])
    a = np.arctan2(p[:, 1], p[:, 0])
    if round_:
        high = 0.09 * p[:, 2] + 0.05 * np.exp(-(r / 0.16) ** 2) + 0.018 * np.exp(-((r - 0.93) / 0.05) ** 2) + 0.01 * np.abs(np.cos(a * 4)) ** 20 * (r < 0.86)
        ball.vertices = np.column_stack([p[:, 0] * 0.36, p[:, 1] * 0.36, high])
    else:
        x, y = p[:, 0], p[:, 1]
        taper = np.where(y < 0, np.sqrt(np.clip(1 + y * 0.92, 0, 1)), 1)
        ridge = 0.02 * np.exp(-(x / 0.05) ** 2) + 0.02 * np.exp(-((y - 0.28) / 0.06) ** 2) + 0.018 * np.exp(-((r - 0.94) / 0.05) ** 2)
        ball.vertices = np.column_stack([x * 0.27 * taper, np.where(y < 0, y * 0.72, y * 0.3), 0.1 * p[:, 2] * (1 - x * x) + ridge])
    return ball


def shield_leaning(body):
    """Round, on its edge against his thigh."""
    s = _shield()
    a = np.radians(-24)
    s.vertices = s.vertices @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]).T
    b = np.radians(38)
    s.vertices = s.vertices @ np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]]).T
    s.vertices += [0.42, 0.33, 0.42]
    return s


def shield_planted(body):
    s = _shield(False)
    at = _palm(body, ".L")
    s.vertices += [at[0] + 0.02, 0.73, at[2] + 0.05]
    return s


def small_crown(body):
    """A crown that he holds before him and does not wear."""
    held = crown(body)
    held.vertices = (held.vertices - body.at["head"]) @ body.turned["head"]
    held.vertices -= held.vertices.mean(0)
    return trimesh.Trimesh(held.vertices * 1.05 + (_palm(body, ".L", 0.06) + _palm(body, ".R", 0.06)) / 2 + [0, 0.045, 0.02], held.faces, process=False)


def horn(at, turned=0.0, big=1.0):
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
        return trimesh.Trimesh(p @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]).T + body.at["spine04"] + at, f, process=False)
    return make


# On the right knee, on the left knee, on both.
RIGHT = {"leg_l": ((0.2, -0.22, 1), (0.02, -1, 0.02)), "leg_r": ((-0.14, -1, 0.08), (-0.03, -0.14, -1)), "foot_l": (0.08, -0.12, 1), "foot_r": (0, -0.3, -1)}
LEFT = {"leg_r": ((-0.2, -0.22, 1), (-0.02, -1, 0.02)), "leg_l": ((0.14, -1, 0.08), (0.03, -0.14, -1)), "foot_r": (-0.08, -0.12, 1), "foot_l": (0, -0.3, -1)}
BOTH = {"leg_l": ((0.16, -1, 0.22), (0.05, -0.14, -1)), "leg_r": ((-0.16, -1, 0.22), (-0.05, -0.14, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}
ON_HILT = {"arm_l": ((0.5, -0.62, 0.55), (-0.74, 0.02, 0.7)), "arm_r": ((-0.5, -0.62, 0.55), (0.74, 0.06, 0.7)), "hand_l": (-0.75, -0.3, 0.45), "hand_r": (0.75, -0.25, 0.45), "curl_l": 0.75, "curl_r": 0.75}


def knight(pose, body, *add, cloak=None, hair=True, faces=26000):
    cloak = {"kind": "cloak", "length": 1.35, "open": 0.55, "collar": 0.105, "wind": (0, 0, -2.2), **(cloak or {})}
    return {"body": body, "hair": hair, "pose": pose, "cloth": cloak, "add": [armor(pose), shoulders, *add], "faces": faces}


_josh = {**RIGHT, "bend": (-6, 0, 4), "head": (-16, 0, 0), "arm_r": ((-0.45, 0.85, 0.55), (0.0, 0.9, 0.45)), "hand_r": (0.0, 0.9, 0.1), "curl_r": 0.05, "arm_l": ((0.4, -0.85, 0.35), (-0.55, -0.05, 0.85)), "curl_l": 0.6}
_macc = {**BOTH, "bend": (12, 0, 0), "head": (24, 0, 0), "arm_l": ((0.42, -0.85, 0.3), (-0.75, 0.55, 0.45)), "arm_r": ((-0.42, -0.85, 0.36), (0.75, 0.5, 0.55)), "hand_l": (-0.75, 0.6, 0.1), "hand_r": (0.75, 0.6, 0.15), "curl_l": 0.1, "curl_r": 0.1}
_char = {**LEFT, **ON_HILT, "bend": (4, 0, 0), "head": (6, 0, 0)}
_orla = {**RIGHT, "bend": (2, 0, 0), "head": (-10, 0, 0), "arm_l": ((0.42, -0.4, 0.8), (-0.68, 0.6, 0.5)), "arm_r": ((-0.42, -0.5, 0.75), (0.68, 0.5, 0.55)), "hand_l": (-0.6, 0.45, 0.5), "hand_r": (0.6, 0.45, 0.5), "curl_l": 0.8, "curl_r": 0.8}
_will = {**BOTH, "bend": (6, 0, 0), "head": (14, 0, 0), "arm_l": ((0.35, -0.75, 0.6), (0.1, 0.15, 1)), "arm_r": ((-0.35, -0.75, 0.6), (-0.1, 0.15, 1)), "hand_l": (-0.1, 0.05, 1), "hand_r": (0.1, 0.05, 1), "curl_l": 0.2, "curl_r": 0.2}
_reno = {**LEFT, "bend": (8, 8, 0), "head": (4, 6, 0), "arm_r": ((-0.75, -0.35, 0.55), (-0.2, 0.75, 0.6)), "hand_r": (0.1, 0.9, 0.35), "curl_r": 0.9, "arm_l": ((0.35, -0.7, 0.6), (-0.35, -0.45, 0.8)), "curl_l": 0.3}
_godf = {**RIGHT, "bend": (14, 0, 0), "head": (22, 0, 0), "arm_l": ((0.4, -0.75, 0.55), (-0.3, -0.1, 0.95)), "arm_r": ((-0.4, -0.75, 0.55), (0.3, -0.1, 0.95)), "hand_l": (-0.35, 0.05, 0.9), "hand_r": (0.35, 0.05, 0.9), "curl_l": 0.35, "curl_r": 0.35}
_guis = {**LEFT, "bend": (20, 0, 0), "head": (20, -6, 0), "arm_l": ((0.45, -0.45, 0.78), (0.0, 0.12, 1)), "hand_l": (-0.3, 0.1, 0.95), "curl_l": 0.7, "arm_r": ((-0.5, -0.8, 0.35), (0.72, 0.4, 0.55)), "hand_r": (0.75, 0.55, 0.1), "curl_r": 0.15}

FIGURES = {
    # He bade the sun stand still.
    "d91_joshua": knight(_josh, {"old": 0.6, "muscle": 0.3}, beard(0.24), horn((0.05, 0.0, 0.17), 20), sword_down(-0.1, 0.72, 90), cloak={"length": 1.5}),
    "d91_maccabeus": knight(_macc, {"muscle": 0.7}, beard(0.09), shield_leaning, sword_down(-0.45, 0.35, 8)),
    "d91_charlemagne": knight(_char, {"old": 0.7, "weight": 0.2, "height": 1.84}, crown, beard(0.27, 0.085), sword_planted, cloak={"length": 1.6, "open": 0.4}),
    "d91_orlando": knight(_orla, {"muscle": 0.6}, sword_raised, horn((-0.12, -0.02, 0.18), -30)),
    "d91_william": knight(_will, {"muscle": 0.5, "old": 0.3}, helmet, sword_offered, hair=False),
    "d91_renouard": knight(_reno, {"muscle": 1.0, "weight": 0.5, "height": 1.95}, beard(0.13, 0.085), club, cloak={"length": 1.2, "open": 0.8}),
    "d91_godfrey": knight(_godf, {"muscle": 0.3}, small_crown, sword_down(0.1, 0.9, -90), cloak={"length": 1.45}),
    "d91_guiscard": knight(_guis, {"muscle": 0.8, "weight": 0.1}, helmet, shield_planted, sword_down(-0.5, 0.45, 4), hair=False),
}
