"""The balloon that is on every liminal floor: its skin, blown a little unevenly, and its knot."""
from parts import *

LATEX = "#b4ae9c r0.25"


def balloon():
    """Around the middle of the whole thing, as game/props/liminal/balloon.gd places it: 0.3 high from the neck to the top."""
    outline = [(0, .150), (.012, .1494), (.027, .1465), (.044, .1395), (.061, .1285), (.077, .1130), (.090, .0945), (.100, .0735), (.1065, .0510), (.1095, .0270), (.1090, .0030), (.1050, -.0205), (.0980, -.0430),
               (.0880, -.0640), (.0755, -.0835), (.0610, -.1005), (.0465, -.1145), (.0330, -.1255), (.0215, -.1335), (.0130, -.1390), (.0080, -.1425), (.0060, -.1450), (.0070, -.1468), (.0085, -.1490), (.0080, -.1512), (.0055, -.1525)]
    skin = lathe(outline, LATEX, sides=36, crease=70)
    bend(skin, lambda p: Vector((p.x * 1.012 + .0025 * max(0, p.y / .15) ** 2, p.y, p.z * .988)))
    # Below the knot the mouth of it flares, with its rolled bead.
    mouth = []
    n, rings = 24, 5
    dots, faces = [], []
    for j in range(rings):
        t = j / (rings - 1)
        for i in range(n):
            a = math.tau * i / n
            ruffle = 1 + .16 * t * math.sin(a * 5 + .6) + .08 * t * math.sin(a * 3)
            radius = (.0045 + .0115 * t ** .8) * ruffle
            dots.append((radius * math.cos(a), -.1515 - .0165 * t + .0020 * t * math.sin(a * 5), radius * math.sin(a) * .7))
    faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(rings - 1) for i in range(n)]
    flare = mesh_of(dots, faces, LATEX, crease=80)
    modify(flare, "SOLIDIFY", thickness=.0008, offset=0)
    lip = tube(dots[-n:] + dots[-n:-n + 1], .0011, LATEX, sides=6, caps=False)
    def stretched(at, c):
        # Thick rubber at the neck and the crown keeps more of its color. Blown thin, it is paler.
        thick = max(math.exp(-((at.y + .150) / .035) ** 2), .55 * math.exp(-((at.y - .152) / .020) ** 2))
        soft = noise.noise(Vector((at.x, at.y, at.z)) / .07) * .035
        tone = c * (1.05 + soft - .34 * thick)
        return Vector((tone.x, tone.y * (1 - .03 * thick), tone.z * (1 - .10 * thick)))
    for one in (skin, flare, lip):
        tint(one, stretched)
    # The string goes round the neck three times and is tied.
    wound = [(.0078 * math.cos(math.tau * i / 10), -.1455 + .0028 * i / 30, .0078 * math.sin(math.tau * i / 10)) for i in range(31)]
    string = [tube(wound, .0011, "#e8e4dc r0.8", sides=5)]
    string.append(tube([(.0075, -.1445, 0), (.0135, -.1450, .004), (.0160, -.1500, .006), (.0150, -.1580, .007), (.0165, -.1640, .009)], .0011, "#e8e4dc r0.8", sides=5, smooth=2))
    shade([skin, flare], reach=.02, strength=.3, rays=10)
    return [skin, flare, lip] + string


if __name__ == "__main__":
    start()
    kept = export("art/models/liminal_balloon/balloon.glb", {"balloon": balloon()})
    if "--look" in sys.argv:
        look("out/look_balloon.png", (.1, .0, .62), (0, 0, 0), (700, 900), 60)
        look("out/look_knot.png", (.05, -.14, .16), (0, -.145, 0), (700, 600), 60)
