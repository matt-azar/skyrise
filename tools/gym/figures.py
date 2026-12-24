"""The Lapwing Athletic Club's drawings, made of discs, bars and arcs: the badge, the
athletes, the big numerals and stripes that turn corners.

A drawing is a list of [paint, polygon], back to front. tools/floors/gym_graphics.py cuts
them out as flat shapes for walls, and tools/gym/graphics_sheets.py prints them on signs
and posters. Run this file to see them all: python3 tools/gym/figures.py out.png
"""
import math

WHITE, INK = "#f1ece0", "#1c2b4a"
COBALT, SKY, ORANGE, YELLOW, GREEN = "#1f57b8", "#7fb9e0", "#e4572e", "#f2b632", "#3f8f5f"
Points = list[tuple[float, float]]


def disc(x: float, y: float, r: float, sides: int = 48) -> Points:
	return [(x + r * math.cos(math.tau * i / sides), y + r * math.sin(math.tau * i / sides)) for i in range(sides)]


def box(x0: float, y0: float, x1: float, y1: float) -> Points:
	return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def bend(x: float, y: float, r: float, start: float, end: float, steps: int = 0) -> Points:
	"""Points along an arc, in degrees."""
	steps = steps or max(4, round(abs(end - start) / 5))
	return [(x + r * math.cos(math.radians(start + (end - start) * i / steps)), y + r * math.sin(math.radians(start + (end - start) * i / steps))) for i in range(steps + 1)]


def band(x: float, y: float, inner: float, outer: float, start: float, end: float, steps: int = 0) -> Points:
	"""A piece of a ring."""
	if inner <= 0.0:
		return [(x, y)] + bend(x, y, outer, start, end, steps)
	return bend(x, y, outer, start, end, steps) + bend(x, y, inner, end, start, steps)


def ring(x: float, y: float, inner: float, outer: float, sides: int = 72) -> list[Points]:
	"""A whole ring, in halves, because a cut-out cannot have a hole."""
	return [band(x, y, inner, outer, 0, 180, sides // 2), band(x, y, inner, outer, 180, 360, sides // 2)]


def bar(ax: float, ay: float, bx: float, by: float, wide: float, square: bool = False) -> Points:
	"""A bar with round ends."""
	angle = math.degrees(math.atan2(by - ay, bx - ax))
	if square:
		dx, dy = -math.sin(math.radians(angle)) * wide / 2, math.cos(math.radians(angle)) * wide / 2
		return [(ax + dx, ay + dy), (ax - dx, ay - dy), (bx - dx, by - dy), (bx + dx, by + dy)]
	return bend(ax, ay, wide / 2, angle + 90, angle + 270, 12) + bend(bx, by, wide / 2, angle - 90, angle + 90, 12)


def limb(points: Points, wide: float) -> list[Points]:
	return [bar(*a, *b, wide) for a, b in zip(points, points[1:])]


def stripe(path: Points, wide: float, radius: float = 0.0, aside: float = 0.0) -> Points:
	"""A stripe along a path of straight runs. Corners become arcs of `radius`. `aside`
	moves it to the left of the path, so stripes with different values stay side by side."""
	edges: list[Points] = []
	for away in (aside + wide / 2, aside - wide / 2):
		edge: Points = []
		for i, (x, y) in enumerate(path):
			before = _way(path[i - 1], path[i]) if i > 0 else None
			after = _way(path[i], path[i + 1]) if i < len(path) - 1 else None
			if before is None or after is None:
				way = after or before
				edge.append((x - way[1] * away, y + way[0] * away))
				continue
			turn = math.atan2(before[0] * after[1] - before[1] * after[0], before[0] * after[0] + before[1] * after[1])
			left = 1.0 if turn > 0 else -1.0
			cut = radius * math.tan(abs(turn) / 2)
			sx, sy = x - before[0] * cut, y - before[1] * cut
			cx, cy = sx - before[1] * radius * left, sy + before[0] * radius * left
			r = max(radius - away * left, 0.001)
			start = math.degrees(math.atan2(sy - cy, sx - cx))
			edge += bend(cx, cy, r, start, start + math.degrees(turn), max(3, round(abs(math.degrees(turn)) / 5)))
		edges.append(edge)
	return edges[0] + edges[1][::-1]


def _way(a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float]:
	long = math.hypot(b[0] - a[0], b[1] - a[1])
	return ((b[0] - a[0]) / long, (b[1] - a[1]) / long)


def wave(x0: float, x1: float, y: float, high: float, long: float, wide: float, phase: float = 0.0, fine: int = 24) -> Points:
	steps = max(8, round((x1 - x0) / long * fine))
	line = [(x0 + (x1 - x0) * i / steps, y + high * math.sin(math.tau * ((x0 + (x1 - x0) * i / steps) / long + phase))) for i in range(steps + 1)]
	return [(x, v + wide / 2) for x, v in line] + [(x, v - wide / 2) for x, v in reversed(line)]


def clip(shape: Points, x0: float, y0: float, x1: float, y1: float) -> Points:
	"""Cuts a shape to a rectangle. Each side should cross it only once."""
	for axis, limit, sign in ((0, x0, 1), (0, x1, -1), (1, y0, 1), (1, y1, -1)):
		kept: Points = []
		for a, b in zip(shape, shape[1:] + shape[:1]):
			da, db = (a[axis] - limit) * sign, (b[axis] - limit) * sign
			if da >= 0:
				kept.append(a)
			if da * db < 0:
				t = da / (da - db)
				kept.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
		shape = kept
		if len(shape) < 3:
			return []
	return shape


def moved(shapes: list, x: float = 0.0, y: float = 0.0, scale: float = 1.0, flip: bool = False, turn: float = 0.0, paint: str | None = None) -> list:
	"""Shapes or painted shapes, mirrored, turned (degrees), made larger, then moved."""
	c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
	def put(shape: Points) -> Points:
		out = []
		for px, py in shape:
			px = -px if flip else px
			out.append((x + (px * c - py * s) * scale, y + (px * s + py * c) * scale))
		return out
	if shapes and isinstance(shapes[0][0], str):
		return [[paint or color, put(shape)] for color, shape in shapes]
	return [[paint, put(shape)] if paint else put(shape) for shape in shapes]


# --- Athletes, about 1 unit tall, feet near y = 0, middle near x = 0. ---

HEAD, LIMB, BODY = 0.075, 0.082, 0.135
B, A = "body", "accent" # Replaced with paints by figure().


def _runner():
	return [[B, disc(.15, .915, HEAD)], *_p(limb([(.05, .745), (-.05, .47)], BODY)), *_p(limb([(.07, .755), (.22, .60), (.36, .70)], .07)),
		*_p(limb([(.03, .765), (-.17, .73), (-.27, .56)], .07)), *_p(limb([(-.03, .46), (.19, .42), (.17, .15), (.26, .13)], LIMB)), *_p(limb([(-.05, .45), (-.15, .22), (-.42, .24)], LIMB))]


def _shooter():
	return [[A, disc(.20, 1.21, .10)], [B, disc(-.02, .93, HEAD)], *_p(limb([(-.06, .75), (-.06, .47)], BODY)), *_p(limb([(-.02, .765), (.17, .86), (.17, 1.07)], .07)),
		*_p(limb([(-.10, .765), (-.21, .60), (-.12, .47)], .065)), *_p(limb([(-.04, .45), (.10, .27), (-.02, .06)], LIMB)), *_p(limb([(-.08, .45), (-.10, .22), (-.27, .10)], LIMB))]


def _swimmer():
	return [[B, disc(.25, .40, HEAD)], *_p(limb([(.08, .37), (-.42, .25)], BODY)), *_p(limb([(.07, .39), (.23, .62), (.47, .44)], LIMB)),
		[A, wave(-.6, .6, .20, .03, .4, .065)], [A, wave(-.6, .6, .09, .03, .4, .065, .25)], [A, wave(-.6, .6, -.02, .03, .4, .065, .5)]]


def _diver():
	return [[B, disc(.20, .235, HEAD)], *_p(limb([(.13, .43), (-.05, .645)], BODY)), *_p(limb([(.165, .435), (.33, .32), (.48, .05)], .07)), *_p(limb([(-.03, .63), (-.35, 1.0)], .10)),
		[A, wave(-.5, .7, -.05, .03, .4, .065)], [A, wave(-.5, .7, -.16, .03, .4, .065, .25)]]


def _climber():
	return [[B, disc(.0, .92, HEAD)], *_p(limb([(-.03, .74), (.0, .47)], BODY)), *_p(limb([(.0, .76), (.17, .86), (.21, 1.10)], .07)), *_p(limb([(-.05, .75), (-.23, .66), (-.27, .86)], .07)),
		*_p(limb([(.02, .46), (.22, .50), (.20, .24)], LIMB)), *_p(limb([(-.02, .45), (-.11, .24), (-.24, .03)], LIMB)),
		[A, disc(.21, 1.18, .045)], [A, disc(-.27, .94, .045)], [A, disc(.24, .16, .045)], [A, disc(-.27, -.04, .045)], [A, disc(-.40, .40, .035)], [A, disc(.42, .72, .035)]]


def _gymnast():
	rings = [[A, half] for x in (-.44, .44) for half in ring(x, .80, .045, .07, 32)] + [[A, box(x - .012, .87, x + .012, 1.5)] for x in (-.44, .44)]
	return rings + [[B, disc(0, .93, HEAD)], *_p(limb([(0, .75), (0, .48)], BODY)), *_p(limb([(-.44, .77), (0, .77), (.44, .77)], .07)), *_p(limb([(-.026, .45), (-.026, .02)], .075)), *_p(limb([(.026, .45), (.026, .02)], .075))]


def _tumbler():
	return [[B, disc(.02, .20, HEAD)], *_p(limb([(0, .37), (0, .62)], BODY)), *_p(limb([(-.02, .35), (-.16, .20), (-.12, .03)], .07)), *_p(limb([(.02, .35), (.18, .20), (.14, .03)], .07)),
		*_p(limb([(-.02, .64), (-.28, .82), (-.46, 1.02)], LIMB)), *_p(limb([(.02, .64), (.28, .80), (.52, .84)], LIMB))]


def _boxer():
	return [[B, disc(.02, .915, HEAD)], *_p(limb([(-.04, .74), (-.09, .47)], BODY)), *_p(limb([(-.01, .745), (.19, .70), (.37, .76)], .07)), *_p(limb([(-.07, .75), (-.17, .56), (.02, .62)], .07)),
		[A, disc(.42, .775, .075)], [A, disc(.09, .655, .075)], *_p(limb([(-.07, .45), (.14, .28), (.12, .04), (.20, .04)], LIMB)), *_p(limb([(-.10, .45), (-.25, .25), (-.38, .04), (-.30, .04)], LIMB))]


def _bather():
	steam = [[A, moved([wave(0, .46, 0, .035, .23, .05)], x, .36, turn=90)[0]] for x in (.24, .38, .52)]
	return steam + [[B, disc(-.10, .80, HEAD)], *_p(limb([(-.15, .62), (-.17, .33)], BODY)), *_p(limb([(-.17, .30), (.13, .30), (.13, .05), (.21, .05)], LIMB)),
		*_p(limb([(-.13, .63), (-.02, .44), (.13, .43)], .065)), [A, box(-.46, .17, .02, .235)], [A, box(-.40, .01, -.34, .18)], [A, box(-.08, .01, -.02, .18)]]


def _yoga():
	return [[B, disc(0, .80, HEAD)], *_p(limb([(0, .62), (0, .30)], BODY)), *_p(limb([(-.02, .645), (-.22, .42), (-.36, .22)], .065)), *_p(limb([(.02, .645), (.22, .42), (.36, .22)], .065)),
		*_p(limb([(.0, .24), (-.34, .10), (.06, .045)], .08)), *_p(limb([(.0, .24), (.34, .10), (.10, .045)], .08))]


def _tree():
	return [[B, disc(0, .90, HEAD)], *_p(limb([(0, .72), (0, .46)], BODY)), *_p(limb([(-.03, .74), (-.17, .92), (0, 1.12)], .062)), *_p(limb([(.03, .74), (.17, .92), (0, 1.12)], .062)),
		*_p(limb([(-.01, .44), (-.02, .03), (.06, .03)], LIMB)), *_p(limb([(.02, .44), (.24, .34), (.03, .25)], LIMB))]


def _lifter():
	return [[B, disc(0, .86, HEAD)], *_p(limb([(0, .69), (0, .42)], BODY)), *_p(limb([(-.03, .71), (-.20, .80), (-.22, 1.02)], .07)), *_p(limb([(.03, .71), (.20, .80), (.22, 1.02)], .07)),
		*_p(limb([(-.03, .40), (-.17, .22), (-.14, .04), (-.22, .04)], LIMB)), *_p(limb([(.03, .40), (.17, .22), (.14, .04), (.22, .04)], LIMB)),
		[A, bar(-.5, 1.05, .5, 1.05, .035)], *[[A, box(s * x - .025, 1.05 - h, s * x + .025, 1.05 + h)] for s in (-1, 1) for x, h in ((.40, .17), (.33, .12))]]


def _shower():
	return [[B, disc(0, .74, HEAD)], *_p(limb([(0, .57), (0, .36)], BODY)), *_p(limb([(-.02, .58), (-.18, .70), (-.08, .86)], .062)), *_p(limb([(.02, .58), (.16, .42)], .062)), *_p(limb([(-.035, .34), (-.035, .03)], .07)), *_p(limb([(.035, .34), (.035, .03)], .07)),
		[A, bar(-.17, 1.02, .17, 1.02, .055)], *[[A, bar(x * 1.0, .97, x * 1.35, .88, .022)] for x in (-.14, 0, .14)], *[[A, bar(x, y, x * 1.1, y - .10, .022)] for x, y in ((-.24, .78), (.24, .82), (.27, .60), (-.28, .52))]]


def _stairs():
	steps = [(-.45, 0), (.45, 0), (.45, .60), (.27, .60), (.27, .45), (.09, .45), (.09, .30), (-.09, .30), (-.09, .15), (-.27, .15), (-.27, .0)]
	return [[A, steps[1:]], *moved(_runner(), -.10, .30, .62)]


def _arrow():
	return [[B, bar(-.36, .5, .30, .5, .13, True)], [B, [(.02, .86), (.20, .86), (.52, .5), (.20, .14), (.02, .14), (.34, .5)]]]


def _key():
	return [[B, half] for half in ring(-.24, .5, .085, .18, 40)] + [[B, box(-.08, .455, .46, .545)], [B, box(.22, .32, .30, .46)], [B, box(.36, .27, .44, .46)]]


def _bell():
	return [[B, band(0, .30, 0, .36, 0, 180)], [B, box(-.44, .17, .44, .25)], [B, disc(0, .70, .06)], [A, band(0, .30, .46, .52, 40, 80)], [A, band(0, .30, .46, .52, 100, 140)]]


def _porthole():
	return [[A, half] for half in ring(0, .5, .42, .52)] + [[B, shape] for _, shape in moved(_swimmer()[:4], -.02, .25, .62)] + [[A, wave(-.36, .36, .22, .025, .24, .05)]]


def _person(skirt: bool):
	legs = [[B, box(-.075, .0, -.012, .42)], [B, box(.012, .0, .075, .42)]]
	torso = [[B, [(-.09, .72), (.09, .72), (.20, .32), (-.20, .32)]]] if skirt else _p(limb([(0, .66), (0, .42)], .17))
	return [[B, disc(0, .86, .085)], *torso, *legs, *_p(limb([(-.10, .69), (-.22, .42)], .055)), *_p(limb([(.10, .69), (.22, .42)], .055))]


def _wheel():
	return [[B, half] for half in ring(0, .5, .06, .12, 32) + ring(0, .5, .40, .47)] + [[B, bar(math.cos(a) * .1, .5 + math.sin(a) * .1, math.cos(a) * .42, .5 + math.sin(a) * .42, .055, True)] for a in [math.tau * i / 5 for i in range(5)]]


def _p(shapes: list[Points]) -> list:
	return [[B, shape] for shape in shapes]


FIGURES = {
	"runner": _runner, "shooter": _shooter, "swimmer": _swimmer, "diver": _diver, "climber": _climber, "gymnast": _gymnast, "tumbler": _tumbler, "boxer": _boxer,
	"bather": _bather, "yoga": _yoga, "tree": _tree, "lifter": _lifter, "shower": _shower, "stairs": _stairs, "arrow": _arrow, "key": _key, "bell": _bell, "porthole": _porthole,
	"man": lambda: _person(False), "woman": lambda: _person(True), "wheel": _wheel,
}


def figure(name: str, body: str = INK, accent: str = ORANGE, **place) -> list:
	painted = [[body if color == B else accent if color == A else color, shape] for color, shape in FIGURES[name]()]
	return moved(painted, **place)


def bounds(shapes: list) -> tuple[float, float, float, float]:
	xs = [p[0] for _, shape in shapes for p in shape]
	ys = [p[1] for _, shape in shapes for p in shape]
	return min(xs), min(ys), max(xs), max(ys)


def badge(simple: bool = False) -> list:
	"""The lapwing on its round field, radius 1. The simple one is for doors and other small places."""
	drawn: list = [[INK, disc(0, 0, 1, 96)]]
	if not simple:
		drawn += [[WHITE, half] for half in ring(0, 0, .90, .94, 96)]
	drawn.append([SKY, disc(0, 0, .84, 96)])
	# The bird, facing left: ground, legs, body, wing of three bends, dark breast, head and crest.
	drawn += [[YELLOW, [p for p in bend(0, 0, .84, 223, 317, 24)]]]
	drawn += [[ORANGE, bar(-.02, -.30, -.02, -.66, .045)], [ORANGE, bar(.16, -.30, .16, -.66, .045)], [ORANGE, bar(-.02, -.66, -.13, -.66, .045)], [ORANGE, bar(.16, -.66, .05, -.66, .045)]]
	bx, by, r = .06, -.06, .42
	drawn.append([INK, [(.34, -.04), (.74, .10), (.70, -.10), (.30, -.34)]]) # Tail.
	drawn.append([WHITE, disc(bx, by, r, 72)])
	for color, outer in ((GREEN, .42), (COBALT, .32), (INK, .22)):
		drawn.append([color, band(bx + .08, by + .02, 0, outer, -62, 90)])
	drawn[-3][1] = [(min(x, .60), y) for x, y in drawn[-3][1]]
	# The breast: where the body and a second disc overlap.
	drawn.append([INK, _overlap((bx, by, r), (-.38, .14, .40))])
	drawn.append([INK, disc(-.24, .36, .185, 48)])
	drawn.append([INK, bar(-.24, .30, -.17, .14, .27)])
	drawn.append([WHITE, band(-.24, .36, .0, .125, 185, 300)])
	# The swept crest: two crescents that start together on the crown.
	for lift, long in ((0.0, .66), (-.135, .50)):
		x, y = -.27, .505 + lift
		drawn.append([INK, _crescent(x, y, long, lift)])
	drawn.append([ORANGE, [(-.41, .40), (-.60, .325), (-.41, .315)]])
	drawn.append([WHITE, disc(-.29, .405, .036, 24)])
	drawn.append([INK, disc(-.295, .405, .017, 16)])
	return drawn


def _crescent(x: float, y: float, long: float, lift: float) -> Points:
	"""A plume that leaves the head level, sweeps back and flicks up to a point."""
	out, back = [], []
	for i in range(21):
		t = i / 20
		px, py = x + long * t, y + long * (-.10 * math.sin(math.pi * t * .9) + .40 * t * t * (1.0 if lift == 0.0 else .55))
		wide = .075 * (1 - t) ** .8 * (long / .62) ** .5
		out.append((px, py + wide / 2))
		back.append((px, py - wide / 2))
	return out + back[::-1]


def _overlap(a: tuple[float, float, float], b: tuple[float, float, float]) -> Points:
	away = math.hypot(b[0] - a[0], b[1] - a[1])
	way = math.atan2(b[1] - a[1], b[0] - a[0])
	aa = math.degrees(math.acos((away ** 2 + a[2] ** 2 - b[2] ** 2) / (2 * away * a[2])))
	bb = math.degrees(math.acos((away ** 2 + b[2] ** 2 - a[2] ** 2) / (2 * away * b[2])))
	turn = math.degrees(way)
	return bend(*a, turn - aa, turn + aa, 24) + bend(*b, turn + 180 - bb, turn + 180 + bb, 24)[1:-1]


def digits(text: str, wide: float = .2) -> list[Points]:
	"""Numerals 1 unit tall made from rings and bars, each .64 wide except the 1."""
	made: list[Points] = []
	x = 0.0
	r = .30
	for letter in text:
		if letter == "1":
			made.append([(x + .10, 0), (x + .10 + wide, 0), (x + .10 + wide, 1), (x + .10, 1), (x - .10, 1 - wide * .6), (x - .10, 1 - wide * 1.6), (x + .10, 1 - wide)])
			x += .42
			continue
		c = x + r
		if letter == "8":
			made += ring(c, r, r - wide, r) + ring(c, 1 - r * .84, r * .84 - wide * .92, r * .84)
		elif letter == "9":
			made += ring(c, 1 - r, r - wide, r) + [box(c + r - wide, r, c + r, 1 - r), band(c, r, r - wide, r, 205, 360)]
		elif letter == "2":
			made += [band(c, 1 - r, r - wide, r, -35, 180), box(x, 0, x + 2 * r, wide),
				[(c + r * math.cos(math.radians(-35)), 1 - r + r * math.sin(math.radians(-35))), (c + (r - wide) * math.cos(math.radians(-35)), 1 - r + (r - wide) * math.sin(math.radians(-35))), (x, wide), (x + wide * 1.35, wide)]]
		elif letter == "0":
			made += [band(c, 1 - r, r - wide, r, 0, 180), band(c, r, r - wide, r, 180, 360), box(x, r, x + wide, 1 - r), box(x + 2 * r - wide, r, x + 2 * r, 1 - r)]
		x += 2 * r + .06
	return made


def paint(draw, shapes: list, x: float, y: float, scale: float) -> None:
	"""Draws painted shapes with Pillow. (x, y) is where (0, 0) goes, and up is up."""
	for color, shape in shapes:
		if len(shape) > 2:
			draw.polygon([(x + px * scale, y - py * scale) for px, py in shape], fill=color)


if __name__ == "__main__":
	import sys
	from PIL import Image, ImageDraw
	sheet = Image.new("RGB", (3200, 3000), WHITE)
	pen = ImageDraw.Draw(sheet)
	for i, name in enumerate(FIGURES):
		paint(pen, figure(name), 200 + i % 8 * 400, 520 + i // 8 * 560, 320)
	paint(pen, badge(), 500, 2300, 480)
	paint(pen, badge(True), 1200, 2300, 100)
	for i, text in enumerate(("18", "19", "20")):
		paint(pen, [[INK, shape] for shape in digits(text)], 1450 + i * 580, 2700, 460)
	sheet.resize((1600, 1500), Image.LANCZOS).save(sys.argv[1])
