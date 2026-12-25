"""The Moon's veiled women. The big ones are only seen as reliefs, which tools/finale/d87_faces.py makes from them."""
import numpy as np
import trimesh

from body import triangles

STAND = {"leg_l": ((0.1, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.14), (-0.02, -1, -0.12))}
PRAY = {"arm_l": ((0.16, -1, 0.3), (-0.42, 0.75, 0.62)), "arm_r": ((-0.16, -1, 0.3), (0.42, 0.75, 0.62)), "hand_l": (-0.12, 1, 0.3), "hand_r": (0.12, 1, 0.3), "curl_l": 0.05, "curl_r": 0.05}
CROSSED = {"arm_l": ((0.2, -1, 0.2), (-0.85, 0.42, 0.55)), "arm_r": ((-0.2, -1, 0.2), (0.85, 0.36, 0.62)), "hand_l": (-0.9, 0.5, 0.1), "hand_r": (0.9, 0.5, 0.1), "curl_l": 0.08, "curl_r": 0.08}


def face(shut, smile, **more):
    """Lids lowered by `shut`, a little warmth about the mouth, and what else makes one unlike the next."""
    unit = "expression/units/caucasian/"
    return {unit + "eye-left-closure": shut, unit + "eye-right-closure": shut, unit + "mouth-corner-puller": smile, "head/head-oval": 0.7, "head/head-age-decr": 0.35,
            "mouth/mouth-scale-vert-incr": 0.35, "nose/nose-scale-horiz-decr": 0.45, **{k.replace("__", "/").replace("_", "-"): v for k, v in more.items()}}


def she(shut, smile, height=1.68, old=0.0, **more):
    return {"sex": "female", "height": height, "old": old, "weight": -0.1, "face": face(shut, smile, **more)}


def wimple(body, hem=0.006, edge=0.0125):
    """Linen over the head, the neck and the breast, close about the face. `hem` is its rim, and `edge` how thick it is there."""
    ids = triangles("body")
    rest, high = body.rest * 1.68 / body.height, 1.68
    x, y, z = rest.T
    keep = (y > high - 0.5) & (np.abs(x) < 0.2)
    ids = ids[keep[ids].all(1)]
    used, back = np.unique(ids, return_inverse=True)
    mesh = trimesh.Trimesh(body.posed[used], back.reshape(-1, 3), process=False)
    first = rest[used]
    for _ in range(2):
        first = trimesh.remesh.subdivide(first, mesh.faces)[0]
        mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=False)
    trimesh.smoothing.filter_laplacian(mesh, lamb=0.6, iterations=30) # No ears.
    x, y, z = first.T
    looser = mesh.copy()
    trimesh.smoothing.filter_laplacian(looser, lamb=0.7, iterations=160) # And no sinews.
    share = np.clip((high - 0.21 - y) / 0.05, 0, 1)[:, None]
    mesh.vertices = mesh.vertices * (1 - share) + (looser.vertices + [0, 0, 0.012]) * share
    oval = np.hypot(x / 0.057, (y - high + 0.142) / 0.079)
    around = np.arctan2(x, y - high + 0.142)
    low = np.clip((high - 0.2 - y) / 0.1, 0, 1)
    fold = 0.0035 * np.sin(around * 24 + np.sin(y * 60)) * low + 0.0012 * np.sin(y * 210 + x * 30) * (1 - low)
    rim = hem * np.exp(-((oval - 1.08) / 0.07) ** 2)
    mesh.vertices = mesh.vertices + mesh.vertex_normals * (edge + (0.0125 - edge) * np.clip((oval - 1) / 0.6, 0, 1) + fold * np.clip((oval - 1) / 0.5, 0, 1) + rim)[:, None]
    mesh.update_faces(~((oval < 1) & (z > 0.02))[mesh.faces].any(1))
    mesh.remove_unreferenced_vertices()
    return mesh


def sheer(body):
    """The same, but it goes over into the face without a rim."""
    return wimple(body, 0.0, 0.0015)


GOWN = [{"kind": "cloak", "length": 1.34, "neck": 0.07, "folds": 13, "fine": 190}, {"kind": "shroud", "length": 0.98, "brow": 0.115, "over": True, "fine": 190}]
# The veil over these is drawn by d87_faces.py.
BUST = {"under": [sheer], "cloth": [], "faces": 90000}
WHOLE = {"under": [wimple], "cloth": GOWN, "faces": 16000}

FIGURES = {
    # Large, in the shell. Heads a little turned and bowed.
    "d87_piccarda": {"body": she(0.9, 0.36), "pose": {**STAND, "head": (9, 0, 7)}, **BUST},
    "d87_constance": {"body": she(1.0, 0.24, nose__nose_hump_incr=0.3), "pose": {**STAND, "head": (15, 13, 7)}, **BUST},
    "d87_veiled_a": {"body": she(1.0, 0.25), "pose": {**STAND, "head": (18, -8, -11)}, **BUST},
    "d87_veiled_b": {"body": she(1.0, 0.2, old=0.35), "pose": {**STAND, "head": (7, 14, 10)}, **BUST},
    "d87_veiled_c": {"body": she(1.0, 0.3), "pose": {**STAND, "head": (-9, -8, -8)}, **BUST},
    "d87_veiled_d": {"body": she(1.0, 0.28), "pose": {**STAND, "head": (13, -17, 6)}, **BUST},
    # As large as the player, along the gallery.
    "d87_sister": {"seed": 6, "face": "calm", "body": she(0.4, 0.36, 1.7), "pose": {**STAND, **CROSSED, "head": (8, 0, 4)}, **WHOLE, "faces": 24000},
    "d87_sister_b": {"seed": 17, "face": "calm", "body": she(0.9, 0.15, 1.66), "pose": {**STAND, **PRAY, "head": (14, 8, 3)}, **WHOLE},
    "d87_sister_c": {"seed": 1, "face": "calm", "body": she(0.6, 0.3, 1.72), "pose": {**STAND, "arm_l": ((0.3, -1, 0.25), (0.55, -0.1, 0.9)), "arm_r": ((-0.3, -1, 0.25), (-0.55, -0.1, 0.9)), "head": (-8, -10, -4)}, **WHOLE},
}
