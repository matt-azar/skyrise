extends RefCounted
## Draws the pictures of the top floor's shops: tape covers, trailers, travel
## posters and views from a window seat. Everything is painted from shapes, so
## a picture can also move. `on` draws, `a` is the area, `p` the colors and `t`
## the seconds. `s` slides the layers apart, for a feeling of depth.
##
## Colors in a look: sky top, sky bottom, middle, dark, bright.

const LOOKS: Dictionary[String, Array] = {
	"dusk": ["3a1c5c", "ff8a6a", "8a3a72", "1c1030", "ffd86a"],
	"neon": ["12082c", "7a1f8a", "2a4ab8", "0a0618", "58f0e4"],
	"blood": ["12060c", "6a1420", "3a0c18", "080306", "ff5a3c"],
	"ice": ["123a5c", "a8e0ec", "5a9cc0", "0c2238", "ffffff"],
	"sand": ["d86a3c", "ffd890", "b8583a", "3c1a1c", "fff0b8"],
	"pine": ["0e2a34", "7ab89a", "1f5a4c", "06161a", "ffe08a"],
	"candy": ["ff9ac0", "ffe6b0", "58c8c8", "5a2462", "fff8e8"],
	"sepia": ["5a4430", "e8cf9a", "9a7448", "261a10", "fff0cc"],
	"acid": ["0c2414", "8ad84a", "2c7a3c", "040e08", "f4ff7a"],
	"night": ["060a1e", "2c3c7a", "16204a", "03040c", "ffe9a0"],
	"noon": ["2a86c8", "c8f0f0", "3aa088", "123a4a", "fff4b0"],
	"plain": ["dcd6c4", "f6f2e4", "8aa8b4", "2a3440", "e0785c"],
}

const TEAL := Color("1f8a86")


static func look(id: String) -> PackedColorArray:
	var colors := PackedColorArray()
	for code: String in LOOKS[id]:
		colors.append(Color(code))
	return colors


# Small helpers ------------------------------------------------------------

static func at(a: Rect2, u: float, v: float) -> Vector2:
	return a.position + Vector2(u, v) * a.size


static func shade(on: CanvasItem, a: Rect2, top: Color, bottom: Color) -> void:
	on.draw_polygon(PackedVector2Array([a.position, a.position + Vector2(a.size.x, 0), a.end, a.position + Vector2(0, a.size.y)]),
			PackedColorArray([top, top, bottom, bottom]))


static func poly(on: CanvasItem, a: Rect2, points: Array, color: Color) -> void:
	var made := PackedVector2Array()
	for i: int in range(0, points.size(), 2):
		made.append(at(a, points[i], points[i + 1]))
	on.draw_colored_polygon(made, color)


static func slab(on: CanvasItem, a: Rect2, x: float, y: float, w: float, h: float, color: Color) -> void:
	on.draw_rect(Rect2(at(a, x, y), Vector2(w, h) * a.size), color)


static func oval(on: CanvasItem, middle: Vector2, radius: Vector2, color: Color, turn := 0.0) -> void:
	var points := PackedVector2Array()
	for i: int in 28:
		points.append(middle + (Vector2(cos(TAU * i / 28), sin(TAU * i / 28)) * radius).rotated(turn))
	on.draw_colored_polygon(points, color)


## The ground's outline, from a wave, filled down to the bottom.
static func hills(on: CanvasItem, a: Rect2, y: float, tall: float, waves: float, phase: float, color: Color, jag := 0.0) -> void:
	var points := PackedVector2Array([a.end, Vector2(a.position.x, a.end.y)])
	for i: int in 41:
		var u := i / 40.0
		var bump := sin(u * waves * TAU + phase) * 0.6 + sin(u * waves * 2.3 * TAU + phase * 1.7) * 0.4
		if jag > 0.0:
			bump = lerpf(bump, absf(fposmod(u * waves + phase * 0.16, 1.0) - 0.5) * 4.0 - 1.0, jag)
		points.append(at(a, u, y - bump * tall))
	on.draw_colored_polygon(points, color)


static func stars_in(on: CanvasItem, a: Rect2, count: int, low: float, color: Color, t: float, drift := 0.0) -> void:
	for i: int in count:
		var u := fposmod(sin(i * 12.9898) * 43758.5453 + t * drift * (1.0 + i % 3), 1.0)
		var v := fposmod(sin(i * 78.233) * 24634.6345, 1.0) * low
		var one := a.size.x * (0.0022 + 0.0022 * (i % 3))
		on.draw_circle(at(a, u, v), one, Color(color, 0.45 + 0.5 * absf(sin(t * 1.3 + i))))


static func sun(on: CanvasItem, a: Rect2, u: float, v: float, r: float, color: Color, striped := true, behind := Color.BLACK) -> void:
	var one := minf(a.size.x, a.size.y) * r
	var middle := at(a, u, v)
	for i: int in 4:
		on.draw_circle(middle, one * (1.6 - i * 0.14), Color(color, 0.07))
	on.draw_circle(middle, one, color)
	if striped:
		for i: int in 5:
			var y := middle.y + one * (0.05 + i * 0.19)
			var half := sqrt(maxf(one * one - (y - middle.y) * (y - middle.y), 0.0)) + one * 0.02
			on.draw_rect(Rect2(middle.x - half, y, half * 2, one * (0.03 + i * 0.022)), behind)


static func pine(on: CanvasItem, foot: Vector2, tall: float, color: Color) -> void:
	for i: int in 3:
		var y := foot.y - tall * (0.12 + i * 0.26)
		var half := tall * (0.27 - i * 0.065)
		on.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - half, y), Vector2(foot.x + half, y), Vector2(foot.x, y - tall * 0.4)]), color)
	on.draw_rect(Rect2(foot.x - tall * 0.03, foot.y - tall * 0.14, tall * 0.06, tall * 0.16), color)


static func palm(on: CanvasItem, foot: Vector2, tall: float, color: Color, t: float) -> void:
	var points := PackedVector2Array()
	for i: int in 9:
		points.append(foot + Vector2(sin(i / 8.0 * 1.3) * tall * 0.22, -tall * i / 8.0))
	on.draw_polyline(points, color, tall * 0.055, true)
	var top := points[8]
	for i: int in 7:
		var way := -PI * 0.02 - PI * 0.96 * i / 6.0
		var leaf := PackedVector2Array()
		for side: float in [-1.0, 1.0]:
			for j: int in 7:
				var k := j / 6.0 if side < 0 else 1.0 - j / 6.0
				var along := top + Vector2(cos(way), sin(way) * 0.55) * tall * 0.46 * k + Vector2(0, tall * 0.34 * k * k + sin(t * 1.4 + i) * tall * 0.02 * k)
				leaf.append(along + Vector2(0, side * tall * 0.035 * sin(k * PI) + 0.01 * side))
		if not Geometry2D.triangulate_polygon(leaf).is_empty():
			on.draw_colored_polygon(leaf, color)


static func skyline(on: CanvasItem, a: Rect2, base: float, tall: float, seed_: int, color: Color, lit: Color, shift: float, lights := 0.4) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_
	var u := -0.1 + shift
	while u < 1.1:
		var w := random.randf_range(0.055, 0.12)
		var h := random.randf_range(0.35, 1.0) * tall
		slab(on, a, u, base - h, w + 0.002, h + 0.02, color)
		if random.randf() < 0.35:
			slab(on, a, u + w * 0.45, base - h - tall * 0.14, w * 0.08, tall * 0.15, color)
		if lit.a > 0.0:
			var rows := int(h / 0.028)
			for row: int in rows:
				for column: int in 4:
					if random.randf() < lights * 0.5:
						slab(on, a, u + w * (0.14 + column * 0.2), base - h + 0.014 + row * 0.028, w * 0.11, 0.012, Color(lit, 0.85))
		u += w


# Places -------------------------------------------------------------------

static func scene(on: CanvasItem, kind: String, a: Rect2, p: PackedColorArray, t := 0.0, s := Vector2.ZERO) -> void:
	shade(on, a, p[0], p[1])
	match kind:
		"city":
			sun(on, a, 0.5 + s.x * 0.01, 0.42, 0.24, p[4], true, p[0].lerp(p[1], 0.5))
			skyline(on, a, 0.86, 0.34, 4, p[2], Color(0, 0, 0, 0), s.x * 0.02)
			skyline(on, a, 0.96, 0.4, 9, p[3].lerp(p[2], 0.25), p[4], s.x * 0.05)
			slab(on, a, 0, 0.93, 1, 0.07, p[3])
		"tower": # This building.
			stars_in(on, a, 40, 0.6, p[4], t)
			skyline(on, a, 1.0, 0.36, 5, p[2], Color(p[4], 0.5), s.x * 0.02, 0.2)
			var x := 0.36 + s.x * 0.05
			slab(on, a, x, 0.2, 0.28, 0.82, p[3])
			slab(on, a, x + 0.05, 0.13, 0.18, 0.08, p[3])
			slab(on, a, x + 0.137, 0.02, 0.006, 0.12, p[3])
			on.draw_circle(at(a, x + 0.14, 0.02), a.size.x * 0.008, Color(1, 0.2, 0.15, 0.4 + 0.6 * absf(sin(t * 1.5))))
			for row: int in 26:
				for column: int in 7:
					var here := row == 9 and column == 4
					slab(on, a, x + 0.022 + column * 0.0355, 0.225 + row * 0.03, 0.022, 0.016,
							p[4] * 1.4 if here else p[2].lerp(p[3], 0.35 + 0.3 * absf(sin(row * 3.1 + column * 7.7))))
			on.draw_circle(at(a, x + 0.175, 0.503), a.size.x * 0.05, Color(p[4], 0.1))
			skyline(on, a, 1.02, 0.14, 12, p[3].darkened(0.4), Color(0, 0, 0, 0), s.x * 0.12)
		"space":
			shade(on, a, p[3], p[0])
			stars_in(on, a, 90, 1.0, Color.WHITE, t, 0.004)
			var middle := at(a, 0.7 + s.x * 0.03, 0.3)
			var r := minf(a.size.x, a.size.y) * 0.2
			on.draw_circle(middle, r * 1.25, Color(p[1], 0.12))
			on.draw_circle(middle, r, p[1])
			for i: int in 4:
				oval(on, middle + Vector2(0, r * (-0.5 + i * 0.32)), Vector2(r * sqrt(1.0 - pow(-0.5 + i * 0.32, 2)) * 0.98, r * 0.06), Color(p[2], 0.55))
			var ring := PackedVector2Array()
			for i: int in 41:
				ring.append(middle + (Vector2(cos(TAU * i / 40), sin(TAU * i / 40) * 0.24) * r * 1.75).rotated(-0.35))
			on.draw_polyline(ring, Color(p[4], 0.8), r * 0.07, true)
			on.draw_circle(middle + Vector2(0, -r * 0.4).rotated(-0.3), r * 0.62, Color(p[1], 0.0))
			on.draw_circle(at(a, 0.2 + s.x * 0.06, 0.62), r * 0.22, p[2])
		"moon":
			shade(on, a, p[3], p[0])
			stars_in(on, a, 70, 0.7, Color.WHITE, t)
			var home := at(a, 0.68 + s.x * 0.015, 0.24)
			var big := minf(a.size.x, a.size.y) * 0.13
			on.draw_circle(home, big * 1.2, Color(0.5, 0.8, 1.0, 0.15))
			on.draw_circle(home, big, Color("2f7fc0"))
			oval(on, home + Vector2(-big * 0.3, -big * 0.2), Vector2(big * 0.42, big * 0.28), Color("5aa868"), 0.5)
			oval(on, home + Vector2(big * 0.3, big * 0.4), Vector2(big * 0.35, big * 0.2), Color("5aa868"), -0.4)
			hills(on, a, 0.66, 0.05, 1.4, 0.8 + s.x * 0.1, p[2].lerp(Color("9a9aa4"), 0.55))
			hills(on, a, 0.76, 0.03, 1.0, 2.6 + s.x * 0.3, Color("c8c6c0"))
			for i: int in 9:
				var u := fposmod(i * 0.37 + 0.08, 1.0)
				var v := 0.8 + fposmod(i * 0.61, 1.0) * 0.17
				var w := a.size.x * (0.02 + 0.05 * fposmod(i * 0.29, 1.0)) * (v - 0.4) * 2.0
				oval(on, at(a, u + s.x * (v - 0.7) * 0.4, v), Vector2(w, w * 0.28), Color("8f8d8c"))
				oval(on, at(a, u + s.x * (v - 0.7) * 0.4, v + 0.004), Vector2(w * 0.86, w * 0.2), Color("a9a7a4"))
		"forest":
			sun(on, a, 0.62 + s.x * 0.01, 0.3, 0.13, p[4], false)
			for layer: int in 4:
				var color := p[1].lerp(p[2], 0.35 + layer * 0.22) if layer < 3 else p[3]
				var y := 0.66 + layer * 0.1
				hills(on, a, y, 0.02, 1.3 + layer * 0.4, layer * 2.0 + s.x * 0.1 * layer, color)
				for i: int in 12 - layer * 2:
					var u := fposmod(i / (12.0 - layer * 2) + 0.05 * sin(i * 9.1 + layer) + s.x * 0.02 * (layer + 1), 1.0)
					pine(on, at(a, u, y + 0.03), a.size.y * (0.2 + layer * 0.075) * (0.75 + 0.3 * absf(sin(i * 5.7 + layer))), color)
		"sea":
			sun(on, a, 0.5 + s.x * 0.01, 0.46, 0.2, p[4], true, p[0].lerp(p[1], 0.55))
			slab(on, a, 0, 0.56, 1, 0.44, p[2])
			for i: int in 16:
				var v := 0.575 + pow(i / 16.0, 1.6) * 0.42
				var wide := 0.05 + 0.18 * fposmod(i * 0.43, 1.0)
				slab(on, a, 0.5 - wide + sin(t * 0.8 + i * 1.9) * 0.03, v, wide * 2, 0.004 + i * 0.0007, Color(p[4], 0.65 - i * 0.02))
			hills(on, a, 0.965, 0.008, 3.0, t + s.x, p[3])
		"island":
			sun(on, a, 0.7 + s.x * 0.01, 0.3, 0.13, p[4], false)
			for i: int in 4:
				cloud(on, at(a, fposmod(0.15 + i * 0.3 + t * 0.004, 1.2) - 0.1, 0.12 + 0.08 * (i % 2)), a.size.x * 0.07, Color(1, 1, 1, 0.55))
			slab(on, a, 0, 0.6, 1, 0.4, p[2])
			for i: int in 14:
				slab(on, a, fposmod(i * 0.37 + sin(t * 0.5 + i) * 0.02, 1.0) - 0.05, 0.62 + i * 0.026, 0.12, 0.004, Color(1, 1, 1, 0.3))
			var isle := at(a, 0.42 + s.x * 0.04, 0.7)
			oval(on, isle + Vector2(0, a.size.x * 0.02), Vector2(a.size.x * 0.33, a.size.x * 0.06), Color(1, 1, 1, 0.35))
			oval(on, isle, Vector2(a.size.x * 0.29, a.size.x * 0.05), p[1].lerp(Color("ffe6a8"), 0.7))
			palm(on, isle + Vector2(-a.size.x * 0.05, 0), a.size.x * 0.4, p[3], t)
			palm(on, isle + Vector2(a.size.x * 0.1, a.size.x * 0.01), a.size.x * 0.28, p[3], t + 1.0)
		"desert":
			sun(on, a, 0.33 + s.x * 0.01, 0.34, 0.15, p[4], false)
			poly(on, a, [0.55, 0.62, 0.6, 0.4, 0.64, 0.38, 0.82, 0.38, 0.86, 0.42, 0.92, 0.64], p[2].lerp(p[1], 0.25))
			poly(on, a, [0.02, 0.64, 0.07, 0.5, 0.2, 0.5, 0.25, 0.64], p[2].lerp(p[1], 0.4))
			hills(on, a, 0.66, 0.03, 1.2, 1.0 + s.x * 0.1, p[2])
			hills(on, a, 0.8, 0.04, 0.8, 4.0 + s.x * 0.3, p[2].lerp(p[3], 0.45))
			hills(on, a, 0.93, 0.03, 1.1, 2.2 + s.x * 0.6, p[3])
			var foot := at(a, 0.2 + s.x * 0.07, 0.86)
			var one := a.size.x * 0.03
			for bar: Rect2 in [Rect2(-0.5, -6, 1, 6.4), Rect2(-2.4, -3.4, 2, 0.9), Rect2(-2.4, -4.8, 0.9, 1.6), Rect2(0.4, -2.6, 2.1, 0.9), Rect2(1.6, -4.4, 0.9, 2)]:
				on.draw_rect(Rect2(foot + bar.position * one, bar.size * one), p[3])
		"corridor", "office":
			var end := at(a, 0.5 + s.x * 0.03, 0.46 + s.y * 0.02)
			slab(on, a, 0, 0, 1, 1, p[3])
			for i: int in 9: # Bays of the corridor, coming nearer.
				var near := pow(2.0, 9 - i + fposmod(t * 0.35, 1.0)) / 512.0
				var far := near * 0.5
				var color := p[2].lerp(p[3], 0.25 + 0.5 * (i % 2)).lerp(p[1], clampf(0.32 - near * 0.3, 0, 1))
				for side: float in [-1.0, 1.0]:
					on.draw_colored_polygon(PackedVector2Array([end + Vector2(side * near, -near * 0.9) * a.size, end + Vector2(side * far, -far * 0.9) * a.size,
							end + Vector2(side * far, far * 1.05) * a.size, end + Vector2(side * near, near * 1.05) * a.size]), color)
					if i % 2 == 0: # A door in every other one.
						var from := far * 1.2
						var to := far * 1.7
						on.draw_colored_polygon(PackedVector2Array([end + Vector2(side * to, -to * 0.45) * a.size, end + Vector2(side * from, -from * 0.45) * a.size,
								end + Vector2(side * from, from * 1.05) * a.size, end + Vector2(side * to, to * 1.05) * a.size]), p[3].lerp(p[1], 0.12))
				on.draw_colored_polygon(PackedVector2Array([end + Vector2(-near, near * 1.05) * a.size, end + Vector2(near, near * 1.05) * a.size,
						end + Vector2(far, far * 1.05) * a.size, end + Vector2(-far, far * 1.05) * a.size]), color.darkened(0.3))
				on.draw_colored_polygon(PackedVector2Array([end + Vector2(-near * 0.35, -near * 0.9) * a.size, end + Vector2(near * 0.35, -near * 0.9) * a.size,
						end + Vector2(far * 0.4, -far * 0.9 * 1.25) * a.size, end + Vector2(-far * 0.4, -far * 0.9 * 1.25) * a.size]), Color(p[4], 0.85 if kind == "office" or i % 3 == 0 else 0.15))
			slab(on, Rect2(end - a.size * 0.012, a.size * 0.024), 0, 0, 1, 1.1, p[4])
		"kitchen":
			for i: int in 9:
				slab(on, a, 0, i * 0.075, 1, 0.003, Color(p[3], 0.25))
				slab(on, a, i * 0.125 + s.x * 0.01, 0, 0.004, 0.7, Color(p[3], 0.25))
			slab(on, a, 0.6 + s.x * 0.01, 0.12, 0.28, 0.3, p[3])
			shade(on, Rect2(at(a, 0.615 + s.x * 0.01, 0.135), a.size * Vector2(0.25, 0.27)), p[4], p[1])
			slab(on, a, 0.735 + s.x * 0.01, 0.12, 0.012, 0.3, p[3])
			slab(on, a, 0.05, 0.1, 0.36, 0.24, p[2])
			slab(on, a, 0.225, 0.1, 0.006, 0.24, p[3])
			slab(on, a, 0, 0.68, 1, 0.035, p[4].lerp(p[2], 0.4))
			slab(on, a, 0, 0.715, 1, 0.285, p[2])
			for i: int in 5:
				slab(on, a, i * 0.22 + s.x * 0.03, 0.75, 0.2, 0.22, p[2].darkened(0.18))
				slab(on, a, i * 0.22 + 0.08 + s.x * 0.03, 0.78, 0.04, 0.01, p[4])
		"gym":
			for i: int in 5:
				poly(on, a, [i * 0.22 - 0.1, 0.0, i * 0.22 + 0.01, 0.0, i * 0.22 + 0.32, 0.7, i * 0.22 + 0.21, 0.7], [p[4], p[2], p[3], p[4], p[2]][i])
			slab(on, a, 0, 0.7, 1, 0.3, p[2].lerp(p[4], 0.25))
			for i: int in 7:
				var u := (i - 3) * 0.16
				poly(on, a, [0.5 + u, 0.7, 0.505 + u, 0.7, 0.51 + u * 2.2, 1.0, 0.495 + u * 2.2, 1.0], Color(p[3], 0.4))
		"disco":
			shade(on, a, p[3], p[0])
			var ball := at(a, 0.5, 0.2)
			for i: int in 12:
				var way := TAU * i / 12.0 + t * 0.5
				var wide := 0.07
				on.draw_colored_polygon(PackedVector2Array([ball, ball + Vector2(cos(way - wide), sin(way - wide)) * a.size.length(), ball + Vector2(cos(way + wide), sin(way + wide)) * a.size.length()]),
						Color([p[1], p[4], p[2]][i % 3], 0.28))
			for row: int in 6:
				var y0 := 0.66 + 0.34 * pow(row / 6.0, 1.5)
				var y1 := 0.66 + 0.34 * pow((row + 1) / 6.0, 1.5)
				for column: int in range(-5, 5):
					var c: Color = [p[1], p[2], p[4]][(row * 2 + column + 20 + int(t * 2.0)) % 3]
					if (row + column) % 2 == 0:
						c = c.darkened(0.6)
					var k0 := 0.12 * (1.0 + (y0 - 0.66) * 7.0)
					var k1 := 0.12 * (1.0 + (y1 - 0.66) * 7.0)
					poly(on, a, [0.5 + column * k0, y0, 0.5 + (column + 1) * k0, y0, 0.5 + (column + 1) * k1, y1, 0.5 + column * k1, y1], c)
			var r := minf(a.size.x, a.size.y) * 0.1
			on.draw_line(ball, at(a, 0.5, 0), p[1], r * 0.08)
			on.draw_circle(ball, r, p[1].lerp(Color.WHITE, 0.4))
			for i: int in 24:
				var u := fposmod(i * 0.618 + t * 0.1, 1.0) * 2.0 - 1.0
				var v := (i % 7 - 3) / 3.5
				if u * u + v * v < 0.9:
					on.draw_rect(Rect2(ball + Vector2(u, v) * r, Vector2.ONE * r * 0.16), [p[4], Color.WHITE, p[2]][i % 3])
		"road":
			sun(on, a, 0.5 + s.x * 0.01, 0.5, 0.2, p[4], true, p[1])
			hills(on, a, 0.58, 0.05, 1.7, 1.0, p[2].lerp(p[1], 0.3), 0.7)
			slab(on, a, 0, 0.6, 1, 0.4, p[2].lerp(p[3], 0.5))
			poly(on, a, [0.485, 0.6, 0.515, 0.6, 0.86, 1.0, 0.14, 1.0], p[3])
			for i: int in 7:
				var near := pow(fposmod(i / 7.0 + t * 0.3, 1.0), 2.4)
				var next := pow(fposmod(i / 7.0 + t * 0.3, 1.0) + 0.05, 2.4)
				if near > 0.0001 and next <= 1.05:
					poly(on, a, [0.5 - 0.022 * near, 0.6 + 0.4 * near, 0.5 + 0.022 * near, 0.6 + 0.4 * near, 0.5 + 0.022 * next, 0.6 + 0.4 * next, 0.5 - 0.022 * next, 0.6 + 0.4 * next], p[4])
				for side: float in [-1.0, 1.0]:
					var foot := at(a, 0.5 + side * (0.03 + 0.5 * near), 0.6 + 0.4 * near)
					on.draw_line(foot, foot - Vector2(0, a.size.y * 0.2 * near), p[3], a.size.x * 0.012 * near + 0.5)
		"castle":
			sun(on, a, 0.68 + s.x * 0.01, 0.24, 0.14, p[4], false)
			for i: int in 5:
				cloud(on, at(a, fposmod(i * 0.27 + t * 0.01, 1.2) - 0.1, 0.2 + 0.05 * (i % 3)), a.size.x * 0.08, Color(p[3], 0.45))
			hills(on, a, 0.72, 0.08, 0.5, 5.0, p[2])
			var x := 0.3 + s.x * 0.03
			for part: Array in [[0.0, 0.42, 0.09, 0.3], [0.09, 0.52, 0.2, 0.2], [0.15, 0.32, 0.08, 0.4], [0.29, 0.45, 0.09, 0.28]]:
				slab(on, a, x + part[0], part[1], part[2], part[3], p[3])
				for i: int in 3:
					slab(on, a, x + part[0] + part[2] * (i * 0.4), part[1] - 0.018, part[2] * 0.2, 0.02, p[3])
			for cone: float in [0.045, 0.19, 0.335]:
				var top: float = 0.42 if cone < 0.1 else (0.32 if cone < 0.3 else 0.45)
				poly(on, a, [x + cone - 0.055, top, x + cone + 0.055, top, x + cone, top - 0.13], p[3])
			for lit: Array in [[0.035, 0.5], [0.18, 0.4], [0.325, 0.52], [0.13, 0.6]]:
				slab(on, a, x + lit[0], lit[1], 0.018, 0.03, p[4])
			hills(on, a, 0.88, 0.05, 1.3, 1.0 + s.x * 0.4, p[3])
		"mountains":
			sun(on, a, 0.3 + s.x * 0.01, 0.28, 0.12, p[4], false)
			for layer: int in 3:
				var color := p[1].lerp(p[2], 0.45 + layer * 0.27)
				var y := 0.55 + layer * 0.13
				var tall := 0.16 - layer * 0.03
				var waves := 1.6 + layer * 0.7
				for i: int in 4 + layer * 2:
					var u := (i + 0.5) / (4.0 + layer * 2) + 0.04 * sin(i * 7.0 + layer) + s.x * 0.02 * (layer + 1)
					var top := y - tall * (0.75 + 0.5 * absf(sin(i * 3.3 + layer * 2)))
					var half := 0.75 / waves / 2.0 + 0.05
					poly(on, a, [u - half, y + 0.16, u, top, u + half, y + 0.16], color)
					var k := 0.26
					poly(on, a, [u - half * k, lerpf(top, y + 0.16, k), u, top, u + half * k, lerpf(top, y + 0.16, k), u + half * k * 0.35, lerpf(top, y + 0.16, k * 0.75), u - half * k * 0.2, lerpf(top, y + 0.16, k * 1.2)], Color(1, 1, 1, 0.9 - layer * 0.12))
				slab(on, a, 0, y + 0.15, 1, 1.0 - y - 0.15, color)
			for i: int in 9:
				pine(on, at(a, i / 8.0 + s.x * 0.08, 1.0), a.size.y * (0.12 + 0.05 * absf(sin(i * 4.0))), p[3])
		"ice":
			for band: int in 3: # The northern lights.
				var points := PackedVector2Array()
				var colors := PackedColorArray()
				for i: int in 25:
					points.append(at(a, i / 24.0, 0.2 + band * 0.07 + 0.06 * sin(i * 0.35 + band * 2.0 + t * 0.4)))
				for i: int in 24:
					on.draw_polygon(PackedVector2Array([points[i], points[i + 1], points[i + 1] - Vector2(0, a.size.y * 0.16), points[i] - Vector2(0, a.size.y * 0.16)]),
							PackedColorArray([Color(0.5, 1, 0.75, 0.32), Color(0.5, 1, 0.75, 0.32), Color(0.4, 0.8, 1, 0), Color(0.4, 0.8, 1, 0)]))
			slab(on, a, 0, 0.66, 1, 0.34, p[2])
			for berg: Array in [[0.24, 0.24, 0.36], [0.74, 0.17, 0.25], [0.5, 0.1, 0.12]]:
				var u: float = berg[0] + s.x * 0.05 * float(berg[1]) * 4.0
				var w: float = berg[1]
				var h: float = berg[2]
				poly(on, a, [u - w, 0.68, u - w * 0.7, 0.68 - h * 0.6, u - w * 0.2, 0.68 - h, u + w * 0.3, 0.68 - h * 0.7, u + w, 0.68], p[4])
				poly(on, a, [u - w * 0.2, 0.68 - h, u + w * 0.3, 0.68 - h * 0.7, u + w, 0.68, u + w * 0.1, 0.68], p[1])
				poly(on, a, [u - w * 0.8, 0.69, u + w * 0.8, 0.69, u + w * 0.1, 0.69 + h * 0.35], Color(p[4], 0.2))
			for i: int in 8:
				slab(on, a, fposmod(i * 0.31 + sin(t * 0.4 + i) * 0.02, 1.0), 0.72 + i * 0.033, 0.14, 0.004, Color(1, 1, 1, 0.4))
		"canal":
			sun(on, a, 0.5, 0.2, 0.1, p[4], false)
			for i: int in 6:
				var u := i * 0.18 - 0.05 + s.x * 0.02
				var top := 0.3 + 0.08 * absf(sin(i * 2.7))
				var color: Color = [p[2], p[4].lerp(p[2], 0.3), p[1].darkened(0.15), p[2].lightened(0.2), p[0].lightened(0.25), p[4].darkened(0.15)][i]
				slab(on, a, u, top, 0.17, 0.72 - top, color)
				poly(on, a, [u - 0.01, top, u + 0.18, top, u + 0.085, top - 0.09], p[3])
				for row: int in 3:
					for column: int in 2:
						slab(on, a, u + 0.03 + column * 0.075, top + 0.05 + row * 0.09, 0.035, 0.05, p[4] if (i * 5 + row * 3 + column) % 4 == 0 else p[3])
				slab(on, a, u, 0.72, 0.17, 0.72 - top, Color(color, 0.35))
			slab(on, a, 0, 0.7, 1, 0.02, p[3])
			slab(on, a, 0, 0.72, 1, 0.28, Color(p[0], 0.6))
			for i: int in 12:
				slab(on, a, fposmod(i * 0.23, 1.0) + sin(t + i) * 0.01, 0.74 + i * 0.021, 0.1, 0.003, Color(p[4], 0.5))
			var boat := at(a, 0.55 + s.x * 0.08 + sin(t * 0.3) * 0.02, 0.84)
			var b := a.size.x * 0.17
			on.draw_colored_polygon(PackedVector2Array([boat + Vector2(-b, -b * 0.3), boat + Vector2(-b * 0.7, 0), boat + Vector2(b * 0.7, 0), boat + Vector2(b, -b * 0.42), boat + Vector2(b * 0.6, -b * 0.15), boat + Vector2(-b * 0.7, -b * 0.15)]), p[3])
		"under":
			for i: int in 5:
				poly(on, a, [i * 0.22 + 0.02 * sin(t * 0.4 + i), 0, i * 0.22 + 0.08, 0, i * 0.3 + 0.05, 1.0, i * 0.3 - 0.16, 1.0], Color(p[4], 0.09))
			hills(on, a, 0.78, 0.04, 1.2, 1.0 + s.x * 0.2, p[2])
			for i: int in 8:
				var weed := PackedVector2Array()
				var foot := at(a, fposmod(i * 0.29 + 0.05, 1.0) + s.x * 0.05, 0.95)
				for j: int in 9:
					weed.append(foot + Vector2(sin(j * 0.7 + t * 1.2 + i) * a.size.x * 0.018, -a.size.y * (0.15 + 0.15 * fposmod(i * 0.37, 1.0)) * j / 8.0))
				on.draw_polyline(weed, p[3], a.size.x * 0.02, true)
			hills(on, a, 0.93, 0.03, 0.9, 3.0 + s.x * 0.5, p[3])
			for i: int in 14:
				on.draw_arc(at(a, fposmod(i * 0.618, 1.0) + sin(t + i) * 0.01, 1.0 - fposmod(i * 0.33 + t * 0.06, 1.0)), a.size.x * (0.006 + 0.008 * (i % 3)), 0, TAU, 14, Color(1, 1, 1, 0.6), 1.5, true)
		"clouds":
			sun(on, a, 0.7, 0.3, 0.12, p[4], false)
			for layer: int in 4:
				for i: int in 5:
					cloud(on, at(a, fposmod(i * 0.27 + layer * 0.13 - t * 0.02 * (layer + 1), 1.4) - 0.2, 0.52 + layer * 0.15 + 0.03 * sin(i * 3.0)),
							a.size.x * (0.09 + layer * 0.05), Color.WHITE.lerp(p[1], 0.5 - layer * 0.14))
		_: # meadow
			sun(on, a, 0.3 + s.x * 0.01, 0.26, 0.12, p[4], false)
			for i: int in 3:
				cloud(on, at(a, fposmod(0.2 + i * 0.35 + t * 0.005, 1.2) - 0.1, 0.14 + 0.1 * (i % 2)), a.size.x * 0.08, Color(1, 1, 1, 0.75))
			hills(on, a, 0.6, 0.05, 0.9, 0.5, p[2].lerp(p[1], 0.35))
			hills(on, a, 0.7, 0.06, 0.7, 3.0 + s.x * 0.1, p[2])
			hills(on, a, 0.84, 0.03, 0.9, 1.2 + s.x * 0.3, p[2].darkened(0.25))
			for i: int in 34:
				var v := 0.84 + fposmod(i * 0.7548, 1.0) * 0.15
				on.draw_circle(at(a, fposmod(i * 0.618, 1.0) + s.x * 0.1 * (v - 0.6), v), a.size.x * 0.011 * (v - 0.3) * 1.6, [p[4], Color("ff8fb0"), Color.WHITE][i % 3])


static func cloud(on: CanvasItem, middle: Vector2, r: float, color: Color) -> void:
	for puff: Vector3 in [Vector3(-1.1, 0.1, 0.55), Vector3(-0.4, -0.25, 0.75), Vector3(0.45, -0.1, 0.65), Vector3(1.15, 0.15, 0.45)]:
		oval(on, middle + Vector2(puff.x, puff.y) * r, Vector2(puff.z, puff.z * 0.62) * r, color)


# Stars of the show ----------------------------------------------------------

## A thing about `r` tall each way from `c`. `t` makes it move.
static func star(on: CanvasItem, kind: String, c: Vector2, r: float, p: PackedColorArray, t := 0.0) -> void:
	var dark := p[3]
	var light := p[4]
	var body := p[1].lerp(p[4], 0.35)
	var bob := sin(t * 3.0) * r * 0.04
	c.y += bob
	match kind:
		"snail":
			_blob(on, c, r, [-1.05, 0.62, -0.95, 0.4, 0.55, 0.42, 0.72, -0.3, 0.95, -0.36, 1.08, -0.1, 1.0, 0.45, 0.8, 0.66], body)
			on.draw_circle(c + Vector2(-0.15, -0.05) * r, r * 0.62, dark)
			for i: int in 3:
				on.draw_arc(c + Vector2(-0.15, -0.05) * r, r * (0.52 - i * 0.17), i * 1.2, i * 1.2 + 5.2, 28, [p[1], light, p[1]][i], r * 0.08, true)
			for x: float in [0.8, 1.02]:
				on.draw_line(c + Vector2(x - 0.02, -0.3) * r, c + Vector2(x + 0.05, -0.72 + 0.04 * sin(t * 4 + x)) * r, body, r * 0.05, true)
				on.draw_circle(c + Vector2(x + 0.05, -0.74 + 0.04 * sin(t * 4 + x)) * r, r * 0.09, Color.WHITE)
				on.draw_circle(c + Vector2(x + 0.08, -0.73 + 0.04 * sin(t * 4 + x)) * r, r * 0.045, dark)
		"toaster":
			for x: float in [-0.35, 0.15]:
				_slab(on, c, r, x, -0.85 - 0.12 * absf(sin(t * 2.0 + x)), 0.42, 0.5, Color("d89a50"), 0.1)
				_slab(on, c, r, x + 0.05, -0.8 - 0.12 * absf(sin(t * 2.0 + x)), 0.32, 0.4, Color("f4d49a"), 0.08)
			_slab(on, c, r, -0.8, -0.45, 1.6, 1.05, dark, 0.24)
			_slab(on, c, r, -0.74, -0.4, 1.48, 0.92, body, 0.2)
			_eyes(on, c + Vector2(0, -0.05) * r, r * 0.9, dark)
			on.draw_arc(c + Vector2(0, 0.14) * r, r * 0.22, 0.3, PI - 0.3, 14, dark, r * 0.05, true)
			_slab(on, c, r, 0.78, -0.2, 0.18, 0.12, light, 0.05)
		"moth":
			var flap := 0.75 + 0.25 * sin(t * 9.0)
			for side: float in [-1.0, 1.0]:
				_blob(on, c, r, [0, -0.2, side * 1.05 * flap, -0.8, side * 1.15 * flap, -0.35, side * 0.75 * flap, 0.1, 0, 0.15], body)
				_blob(on, c, r, [0, 0.05, side * 0.75 * flap, 0.1, side * 0.7 * flap, 0.6, side * 0.4 * flap, 0.72, 0, 0.35], body.darkened(0.2))
				on.draw_circle(c + Vector2(side * 0.68 * flap, -0.36) * r, r * 0.17, dark)
				on.draw_circle(c + Vector2(side * 0.68 * flap, -0.36) * r, r * 0.09, light)
				on.draw_line(c + Vector2(side * 0.05, -0.45) * r, c + Vector2(side * 0.32, -0.92) * r, dark, r * 0.04, true)
			oval(on, c + Vector2(0, 0.05) * r, Vector2(0.14, 0.6) * r, dark)
		"face_moon":
			on.draw_circle(c, r * 0.95, light)
			on.draw_circle(c + Vector2(0.3, -0.5) * r, r * 0.14, light.darkened(0.12))
			on.draw_circle(c + Vector2(-0.6, 0.35) * r, r * 0.1, light.darkened(0.12))
			_eyes(on, c + Vector2(0, -0.12) * r, r * 1.2, dark)
			on.draw_arc(c + Vector2(0, 0.15) * r, r * 0.38, 0.35, PI - 0.35, 18, dark, r * 0.06, true)
		"mop":
			on.draw_line(c + Vector2(0.5, -1.0) * r, c + Vector2(0, 0.05) * r, Color("c89058"), r * 0.1, true)
			for i: int in 11:
				var x := -0.55 + i * 0.11
				on.draw_line(c + Vector2(0, 0.0) * r, c + Vector2(x * 1.35 + 0.06 * sin(t * 4 + i), 0.85 - absf(x) * 0.25) * r, [Color.WHITE, body][i % 2], r * 0.12, true)
			_eyes(on, c + Vector2(0, 0.35) * r, r * 0.9, dark)
		"robot":
			on.draw_line(c + Vector2(0, -0.8) * r, c + Vector2(0, -1.02) * r, dark, r * 0.05)
			on.draw_circle(c + Vector2(0, -1.04) * r, r * 0.08, Color(1, 0.3, 0.2) if fmod(t, 1.0) < 0.5 else light)
			_slab(on, c, r, -0.42, -0.82, 0.84, 0.62, dark, 0.12)
			_slab(on, c, r, -0.36, -0.76, 0.72, 0.5, body, 0.08)
			for x: float in [-0.18, 0.18]:
				on.draw_circle(c + Vector2(x, -0.54) * r, r * 0.1, light)
				on.draw_circle(c + Vector2(x, -0.54) * r, r * 0.045, dark)
			_slab(on, c, r, -0.18, -0.38, 0.36, 0.05, dark)
			_slab(on, c, r, -0.55, -0.14, 1.1, 0.8, dark, 0.1)
			_slab(on, c, r, -0.48, -0.08, 0.96, 0.66, body.darkened(0.12), 0.08)
			for i: int in 3:
				on.draw_circle(c + Vector2(-0.24 + i * 0.24, 0.12) * r, r * 0.07, [light, Color("ff5a4a"), TEAL][(i + int(t * 2.0)) % 3])
			for side: float in [-1.0, 1.0]:
				on.draw_line(c + Vector2(side * 0.55, 0.0) * r, c + Vector2(side * 0.9, 0.35 - 0.3 * sin(t * 3.0) * side) * r, dark, r * 0.12, true)
				_slab(on, c, r, side * 0.28 - 0.1, 0.66, 0.2, 0.3, dark)
		"cat":
			_blob(on, c, r, [-0.6, 0.9, -0.55, 0.2, -0.3, -0.1, 0.3, -0.1, 0.55, 0.2, 0.6, 0.9], dark)
			_blob(on, c, r, [-0.55, -0.35, -0.6, -1.0, -0.22, -0.72, 0.22, -0.72, 0.6, -1.0, 0.55, -0.35, 0.3, 0.02, -0.3, 0.02], dark)
			on.draw_arc(c + Vector2(0.72, 0.5) * r, r * 0.3, 1.4 + 0.2 * sin(t * 2), 4.9, 16, dark, r * 0.12, true)
			for x: float in [-0.24, 0.24]:
				oval(on, c + Vector2(x, -0.42) * r, Vector2(0.13, 0.13 if fmod(t, 3.0) > 0.15 else 0.02) * r, light)
				oval(on, c + Vector2(x, -0.42) * r, Vector2(0.035, 0.11 if fmod(t, 3.0) > 0.15 else 0.02) * r, dark)
			_blob(on, c, r, [-0.05, -0.25, 0.05, -0.25, 0, -0.18], Color("ff9ab0"))
			_slab(on, c, r, -0.32, -0.02, 0.64, 0.09, Color("ff5a7a"))
			on.draw_circle(c + Vector2(0, 0.11) * r, r * 0.08, light)
		"eye":
			var lid := 1.0 if fmod(t, 4.0) > 0.18 else 0.08
			for i: int in 9:
				var way := -PI * (0.12 + 0.76 * i / 8.0)
				on.draw_line(c + Vector2(cos(way) * 0.95, sin(way) * 0.5) * r, c + Vector2(cos(way) * 1.15, sin(way) * 0.85) * r, dark, r * 0.05, true)
			oval(on, c, Vector2(1.05, 0.62 * lid) * r, dark)
			oval(on, c, Vector2(0.96, 0.53 * lid) * r, Color("fbf6ea"))
			if lid > 0.5:
				var look_at := Vector2(sin(t * 0.9) * 0.25, 0) * r
				on.draw_circle(c + look_at, r * 0.4, p[2])
				on.draw_circle(c + look_at, r * 0.21, dark)
				on.draw_circle(c + look_at + Vector2(-0.12, -0.14) * r, r * 0.09, Color.WHITE)
		"phone":
			var shake := sin(t * 40.0) * 0.03 if fmod(t, 2.0) < 1.0 else 0.0
			_blob(on, c, r, [-0.75, 0.75, -0.5, -0.15, 0.5, -0.15, 0.75, 0.75], body)
			on.draw_circle(c + Vector2(0, 0.32) * r, r * 0.32, dark)
			for i: int in 9:
				var way := TAU * i / 10.0 - 0.6
				on.draw_circle(c + Vector2(cos(way) * 0.23, 0.32 + sin(way) * 0.23) * r, r * 0.05, light)
			_slab(on, c + Vector2(shake, 0) * r, r, -0.85, -0.5, 1.7, 0.24, body.darkened(0.15), 0.12)
			for x: float in [-0.88, 0.5]:
				_slab(on, c + Vector2(shake, 0) * r, r, x, -0.52, 0.38, 0.46, body.darkened(0.15), 0.1)
		"car":
			_blob(on, c, r, [-1.1, 0.3, -1.05, -0.02, -0.6, -0.08, -0.35, -0.42, 0.35, -0.42, 0.62, -0.06, 1.08, 0.05, 1.12, 0.3], body)
			_blob(on, c, r, [-0.5, -0.08, -0.3, -0.35, -0.02, -0.35, -0.02, -0.08], dark)
			_blob(on, c, r, [0.04, -0.08, 0.04, -0.35, 0.3, -0.35, 0.5, -0.08], dark)
			for x: float in [-0.65, 0.65]:
				on.draw_circle(c + Vector2(x, 0.32) * r, r * 0.23, dark)
				on.draw_circle(c + Vector2(x, 0.32) * r, r * 0.11, light)
				on.draw_line(c + Vector2(x, 0.32) * r, c + Vector2(x, 0.32) * r + Vector2(cos(t * 14), sin(t * 14)) * r * 0.11, dark, r * 0.03)
			_blob(on, c, r, [1.1, 0.02, 1.1, 0.14, 1.9, 0.36, 1.9, -0.1], Color(light, 0.3))
		"lamp":
			_blob(on, c, r, [-0.95, 0.95, -0.42, -0.2, 0.42, -0.2, 0.95, 0.95], Color(light, 0.22 + 0.06 * sin(t * 13.0)))
			_slab(on, c, r, -0.05, -0.2, 0.1, 1.1, dark)
			_slab(on, c, r, -0.35, 0.86, 0.7, 0.1, dark, 0.04)
			_blob(on, c, r, [-0.5, -0.15, -0.28, -0.85, 0.28, -0.85, 0.5, -0.15], light)
			_eyes(on, c + Vector2(0, -0.48) * r, r * 0.7, dark)
		"fish":
			for i: int in 3:
				var at_ := c + Vector2([0.0, -0.75, 0.7][i], [0.0, -0.62, 0.62][i]) * r + Vector2(sin(t * 1.4 + i * 2) * 0.12, 0) * r
				var k: float = r * [0.75, 0.34, 0.38][i]
				var wag := sin(t * 7 + i) * 0.12
				_blob(on, at_, k, [-0.65, 0, -1.15, -0.45 + wag, -1.0, wag, -1.15, 0.45 + wag], [light, p[2], body][i])
				oval(on, at_, Vector2(0.85, 0.5) * k, [body, light, p[2]][i])
				on.draw_circle(at_ + Vector2(0.45, -0.12) * k, k * 0.15, Color.WHITE)
				on.draw_circle(at_ + Vector2(0.49, -0.12) * k, k * 0.08, dark)
		"ghost":
			var hem := PackedVector2Array()
			for i: int in 17:
				hem.append(c + Vector2(cos(PI + PI * i / 16.0) * 0.6, -0.3 + sin(PI + PI * i / 16.0) * 0.65) * r)
			for i: int in 9:
				hem.append(c + Vector2(0.6 - i * 0.15, 0.85 + (0.12 if i % 2 == 0 else -0.05) + 0.03 * sin(t * 4 + i)) * r)
			on.draw_colored_polygon(hem, Color(1, 1, 1, 0.92))
			for x: float in [-0.2, 0.2]:
				oval(on, c + Vector2(x, -0.32) * r, Vector2(0.09, 0.15) * r, dark)
			oval(on, c + Vector2(0, 0.05) * r, Vector2(0.1, 0.14) * r, dark)
		"elevator":
			_slab(on, c, r, -0.85, -1.0, 1.7, 2.0, dark)
			var open := 0.32 + 0.28 * sin(t * 0.8)
			_slab(on, c, r, -0.68, -0.72, 1.36, 1.68, light)
			_slab(on, c, r, -0.68, -0.72, 0.68 * (1.0 - open), 1.68, body.darkened(0.15))
			_slab(on, c, r, 0.68 * open, -0.72, 0.68 * (1.0 - open), 1.68, body.darkened(0.15))
			_blob(on, c, r, [-0.12, -0.8, 0.12, -0.8, 0, -0.94], Color("ff5a3c"))
		"goose":
			oval(on, c + Vector2(-0.15, 0.35) * r, Vector2(0.72, 0.42) * r, Color("f4f0e6"))
			_blob(on, c, r, [-0.75, 0.2, -1.1, 0.0, -0.7, 0.45], Color("f4f0e6"))
			on.draw_polyline(PackedVector2Array([c + Vector2(0.3, 0.25) * r, c + Vector2(0.5, -0.1) * r, c + Vector2(0.42, -0.6) * r]), Color("f4f0e6"), r * 0.24, true)
			on.draw_circle(c + Vector2(0.44, -0.66) * r, r * 0.2, Color("f4f0e6"))
			_blob(on, c, r, [0.6, -0.74, 1.0, -0.62 - 0.05 * sin(t * 8), 0.6, -0.54], Color("ff9a3c"))
			on.draw_circle(c + Vector2(0.5, -0.72) * r, r * 0.05, dark)
			on.draw_line(c + Vector2(0.38, -0.84) * r, c + Vector2(0.58, -0.76) * r, dark, r * 0.05, true)
			on.draw_arc(c + Vector2(-0.2, 0.28) * r, r * 0.36, 0.2, 2.6, 14, Color("c8c0b0"), r * 0.05, true)
			for x: float in [-0.2, 0.1]:
				on.draw_line(c + Vector2(x, 0.72) * r, c + Vector2(x + 0.1 * sin(t * 6 + x * 10), 1.0) * r, Color("ff9a3c"), r * 0.07, true)
		"couch":
			_slab(on, c, r, -0.85, -0.5, 1.7, 0.75, body.darkened(0.18), 0.18)
			_slab(on, c, r, -1.1, -0.15, 0.36, 0.8, body, 0.14)
			_slab(on, c, r, 0.74, -0.15, 0.36, 0.8, body, 0.14)
			for x: float in [-0.76, 0.02]:
				_slab(on, c, r, x, 0.1, 0.74, 0.3, body.lightened(0.12), 0.08)
			_slab(on, c, r, -0.8, 0.4, 1.6, 0.25, body.darkened(0.1))
			_eyes(on, c + Vector2(0, -0.18) * r, r * 0.9, dark)
			for i: int in 6:
				_blob(on, c, r, [-0.7 + i * 0.24, 0.4, -0.5 + i * 0.24, 0.4, -0.6 + i * 0.24, 0.55], Color.WHITE)
		"heart":
			var k := r * (0.95 + 0.07 * sin(t * 5.0))
			var points := PackedVector2Array()
			for i: int in 40:
				var way := TAU * i / 40.0
				points.append(c + Vector2(16 * pow(sin(way), 3), -(13 * cos(way) - 5 * cos(2 * way) - 2 * cos(3 * way) - cos(4 * way))) / 17.0 * k)
			on.draw_colored_polygon(points, Color("e8385c"))
			oval(on, c + Vector2(-0.4, -0.38) * k, Vector2(0.2, 0.12) * k, Color(1, 1, 1, 0.55), -0.6)
		"crown", "potato":
			oval(on, c + Vector2(0, 0.25) * r, Vector2(0.62, 0.72) * r, Color("c8965a"))
			for i: int in 5:
				on.draw_circle(c + Vector2(0.4 * sin(i * 2.4), 0.3 + 0.35 * cos(i * 1.9)) * r, r * 0.045, Color("8a5f34"))
			_eyes(on, c + Vector2(0, 0.08) * r, r, dark)
			on.draw_arc(c + Vector2(0, 0.35) * r, r * 0.2, 0.2, PI - 0.2, 12, dark, r * 0.05, true)
			_blob(on, c, r, [-0.48, -0.28, -0.6, -0.92, -0.27, -0.62, 0, -1.02, 0.27, -0.62, 0.6, -0.92, 0.48, -0.28], Color("ffc93a"))
			for x: float in [-0.25, 0.0, 0.25]:
				on.draw_circle(c + Vector2(x, -0.4) * r, r * 0.06, [Color("e8385c"), TEAL][int(absf(x) * 4)])
		"sock":
			for i: int in 2:
				var o := c + Vector2(-0.35 + i * 0.65, -0.05 + i * 0.12 + 0.05 * sin(t * 3 + i * 2)) * r
				var color: Color = [body, light][i]
				_blob(on, o, r * 0.85, [-0.28, -0.95, 0.22, -0.95, 0.22, 0.15, 0.62, 0.42, 0.55, 0.78, 0.1, 0.85, -0.26, 0.55], color)
				for j: int in 3:
					_slab(on, o, r * 0.85, -0.28, -0.85 + j * 0.2, 0.5, 0.09, p[2])
				if i == 1:
					_eyes(on, o + Vector2(-0.02, -0.08) * r, r * 0.55, dark)
		"vacuum":
			on.draw_polyline(PackedVector2Array([c + Vector2(-0.4, 0.55) * r, c + Vector2(0.35, -0.7) * r, c + Vector2(0.6, -0.95) * r]), dark, r * 0.1, true)
			_blob(on, c, r, [-0.3, 0.35, 0.05, -0.55, 0.42, -0.4, 0.2, 0.55], body)
			_slab(on, c, r, -0.85, 0.5, 1.15, 0.34, dark, 0.12)
			_slab(on, c, r, -0.8, 0.55, 1.05, 0.14, light, 0.05)
			_eyes(on, c + Vector2(-0.3, 0.62) * r, r * 0.75, Color.WHITE)
		"cactus":
			_slab(on, c, r, -0.25, -0.9, 0.5, 1.45, Color("3a9a5c"), 0.25)
			for side: float in [-1.0, 1.0]:
				_slab(on, c, r, side * 0.42 - 0.3, -0.05 - side * 0.12, 0.6, 0.24, Color("3a9a5c"), 0.1)
				_slab(on, c, r, side * 0.6 - 0.12, -0.55 - side * 0.12, 0.24, 0.7, Color("3a9a5c"), 0.12)
			_eyes(on, c + Vector2(0, -0.5) * r, r * 0.6, dark)
			_blob(on, c, r, [-0.45, 0.5, 0.45, 0.5, 0.34, 1.0, -0.34, 1.0], Color("d86a3c"))
			_blob(on, c, r, [-0.6, -0.82, 0.6, -0.82, 0.3, -0.9, 0.24, -1.12, -0.24, -1.12, -0.3, -0.9], Color("8a5a34"))
		"chair":
			for x: float in [-0.5, 0.4]:
				_slab(on, c, r, x, 0.1, 0.1, 0.9, dark)
			_slab(on, c, r, -0.5, -0.95, 0.1, 1.1, dark)
			_slab(on, c, r, 0.4, -0.95, 0.1, 1.1, dark)
			_slab(on, c, r, -0.5, -0.9, 1.0, 0.45, body, 0.08)
			_slab(on, c, r, -0.6, 0.08, 1.2, 0.18, light, 0.06)
		"clipboard":
			_slab(on, c, r, -0.65, -0.85, 1.3, 1.75, Color("a8703c"), 0.08)
			_slab(on, c, r, -0.55, -0.68, 1.1, 1.5, Color("fbf6ea"))
			for i: int in 6:
				_slab(on, c, r, -0.4, -0.45 + i * 0.2, 0.8 if i % 3 != 2 else 0.45, 0.05, dark)
				if t > 0.0 and fmod(t, 7.0) > i:
					on.draw_line(c + Vector2(-0.5, -0.44 + i * 0.2) * r, c + Vector2(-0.44, -0.38 + i * 0.2) * r, TEAL, r * 0.04)
			_slab(on, c, r, -0.25, -0.98, 0.5, 0.2, Color("8a9098"), 0.06)
		"boot": # Aerobics: a figure made of lines, legs going.
			var kick := sin(t * 5.0)
			var hip := c + Vector2(0, 0.15) * r
			on.draw_circle(c + Vector2(0, -0.78) * r, r * 0.2, light)
			_slab(on, c, r, -0.21, -0.86, 0.42, 0.08, Color("ff4f8f"))
			on.draw_line(c + Vector2(0, -0.55) * r, hip, Color("ff4f8f"), r * 0.3, true)
			for side: float in [-1.0, 1.0]:
				var hand := c + Vector2(side * 0.55, -0.75 + 0.45 * side * kick) * r
				on.draw_polyline(PackedVector2Array([c + Vector2(side * 0.12, -0.45) * r, c + Vector2(side * 0.5, -0.3) * r, hand]), light, r * 0.11, true)
				var foot := hip + Vector2(side * (0.3 + 0.45 * maxf(kick * side, 0.0)), 0.8 - 0.5 * maxf(kick * side, 0.0)) * r
				on.draw_line(hip, foot, p[2], r * 0.17, true)
				on.draw_line(foot, foot + Vector2(side * 0.18, 0) * r, Color.WHITE, r * 0.13, true)
		"knee":
			_slab(on, c, r, -0.05, 0.2, 0.95, 0.75, Color("c89858"))
			_slab(on, c, r, 0.35, 0.2, 0.15, 0.75, Color("e8d0a0"))
			on.draw_circle(c + Vector2(-0.35, -0.75) * r, r * 0.2, light)
			on.draw_polyline(PackedVector2Array([c + Vector2(-0.38, -0.5) * r, c + Vector2(-0.6, 0.15 + 0.05 * sin(t * 2)) * r, c + Vector2(-0.2, 0.45) * r, c + Vector2(-0.45, 0.95) * r]), dark, r * 0.22, true)
			on.draw_polyline(PackedVector2Array([c + Vector2(-0.38, -0.4) * r, c + Vector2(0.0, -0.05) * r, c + Vector2(0.15, 0.3) * r]), body, r * 0.12, true)
		"ladder":
			for x: float in [-0.35, 0.3]:
				on.draw_line(c + Vector2(x - 0.1, 1.0) * r, c + Vector2(x + 0.1, -1.0) * r, Color("c89858"), r * 0.1, true)
			for i: int in 6:
				on.draw_line(c + Vector2(-0.38 + i * 0.025, 0.75 - i * 0.3) * r, c + Vector2(0.28 + i * 0.025, 0.75 - i * 0.3) * r, Color("e0b878"), r * 0.08, true)
			oval(on, c + Vector2(0.62, 0.88) * r, Vector2(0.4, 0.12) * r, body)
		"grout":
			for row: int in 4:
				for column: int in 4:
					_slab(on, c, r, -0.94 + column * 0.48, -0.94 + row * 0.48, 0.42, 0.42, [body, light, p[2]][(row * 3 + column * 2 + int(t)) % 3], 0.03)
		"glenda": # Two cups of soup.
			for side: float in [-1.0, 1.0]:
				var o := c + Vector2(side * 0.48, 0.2) * r
				_blob(on, o, r, [-0.42, -0.2, 0.42, -0.2, 0.28, 0.35, -0.28, 0.35], light)
				oval(on, o + Vector2(0, -0.2) * r, Vector2(0.42, 0.1) * r, Color("e0703c"))
				for i: int in 2:
					var steam := PackedVector2Array()
					for j: int in 8:
						steam.append(o + Vector2(-0.12 + i * 0.24 + 0.06 * sin(j * 1.1 + t * 3 + i), -0.3 - j * 0.09) * r)
					on.draw_polyline(steam, Color(1, 1, 1, 0.5), r * 0.04, true)
		"forklift":
			_slab(on, c, r, -0.7, -0.05, 0.95, 0.55, Color("f0a020"), 0.06)
			_slab(on, c, r, -0.6, -0.8, 0.08, 0.8, dark)
			_slab(on, c, r, 0.12, -0.8, 0.08, 0.8, dark)
			_slab(on, c, r, -0.65, -0.86, 0.9, 0.1, dark)
			_slab(on, c, r, 0.34, -0.95, 0.1, 1.55, dark)
			var lift := 0.35 - 0.55 * absf(sin(t * 0.9))
			_slab(on, c, r, 0.4, lift, 0.7, 0.07, dark)
			_slab(on, c, r, 0.5, lift - 0.42, 0.5, 0.42, Color("c89858"))
			for x: float in [-0.45, 0.1]:
				on.draw_circle(c + Vector2(x, 0.58) * r, r * 0.22, dark)
				on.draw_circle(c + Vector2(x, 0.58) * r, r * 0.09, body)
		"rocket":
			var flame := 0.3 + 0.1 * sin(t * 30.0)
			_blob(on, c, r, [-0.2, 0.6, 0.2, 0.6, 0, 0.7 + flame], Color("ff9a3c"))
			_blob(on, c, r, [-0.3, 0.1, -0.65, 0.65, -0.25, 0.55], Color("e8385c"))
			_blob(on, c, r, [0.3, 0.1, 0.65, 0.65, 0.25, 0.55], Color("e8385c"))
			_blob(on, c, r, [0, -1.05, 0.22, -0.7, 0.32, -0.2, 0.25, 0.6, -0.25, 0.6, -0.32, -0.2, -0.22, -0.7], Color("f4f0e6"))
			on.draw_circle(c + Vector2(0, -0.3) * r, r * 0.17, dark)
			on.draw_circle(c + Vector2(0, -0.3) * r, r * 0.12, light)
		"canoe":
			_blob(on, c, r, [-1.15, -0.25, -0.8, 0.3, 0.8, 0.3, 1.15, -0.25, 0.75, 0.0, -0.75, 0.0], body)
			on.draw_line(c + Vector2(-0.3, -0.75) * r, c + Vector2(0.45, 0.6) * r, Color("c89858"), r * 0.07, true)
			_eyes(on, c + Vector2(0.45, 0.14) * r, r * 0.6, dark)
		"badge":
			_blob(on, c, r, _burst(5, 1.0, 0.48), Color("ffc93a"))
			on.draw_circle(c, r * 0.3, Color("d89a20"))
			_eyes(on, c, r * 0.55, dark)
		"mailbox":
			_slab(on, c, r, -0.08, 0.2, 0.16, 0.8, Color("8a5a34"))
			_slab(on, c, r, -0.6, -0.5, 1.2, 0.75, Color("4aa8c8"), 0.3)
			_slab(on, c, r, -0.6, -0.05, 1.2, 0.3, Color("4aa8c8"))
			_slab(on, c, r, 0.55, -0.7, 0.08, 0.5, Color("e8385c"))
			_slab(on, c, r, 0.6, -0.7, 0.28, 0.2, Color("e8385c"))
			_eyes(on, c + Vector2(-0.05, -0.15) * r, r * 0.8, dark)
			on.draw_arc(c + Vector2(-0.05, 0.0) * r, r * 0.14, 0.2, PI - 0.2, 10, dark, r * 0.05, true)
		"dragon":
			_blob(on, c, r, [-0.3, 0.9, -0.65, 0.3, -0.3, -0.25, -0.35, -0.8, 0.2, -0.95, 0.75, -0.6, 0.75, -0.35, 0.2, -0.32, 0.35, 0.2, 0.4, 0.9], Color("58b86a"))
			for i: int in 5:
				_blob(on, c, r, [-0.36 - 0.06 * i, -0.7 + i * 0.28, -0.62 - 0.05 * i, -0.62 + i * 0.28, -0.36 - 0.05 * i, -0.48 + i * 0.28], Color("ffc93a"))
			on.draw_circle(c + Vector2(0.15, -0.7) * r, r * 0.1, Color.WHITE)
			on.draw_circle(c + Vector2(0.18, -0.7) * r, r * 0.05, dark)
			_slab(on, c, r, 0.02, -0.76, 0.3, 0.03, dark)
			_blob(on, c, r, [0.78, -0.5, 1.15 + 0.1 * sin(t * 20), -0.6, 1.25, -0.42, 1.1, -0.3], Color("ff9a3c"))
			_slab(on, c, r, 0.3, 0.1, 0.55, 0.4, Color("fbf6ea"))
			for i: int in 3:
				_slab(on, c, r, 0.36, 0.17 + i * 0.1, 0.4, 0.03, dark)
		"lighthouse":
			for side: float in [-1.0, 1.0]:
				var swing := sin(t * 0.9) * 0.4
				_blob(on, c, r, [0, -0.72, side * 1.7, -0.95 + swing * side, side * 1.7, -0.45 + swing * side], Color(light, 0.35))
			_blob(on, c, r, [-0.24, -0.5, 0.24, -0.5, 0.38, 1.0, -0.38, 1.0], Color("f4f0e6"))
			for i: int in 3:
				var y := -0.25 + i * 0.44
				var half := 0.24 + (y + 0.5) / 1.5 * 0.14
				_slab(on, c, r, -half, y, half * 2, 0.2, Color("e8385c"))
			_slab(on, c, r, -0.18, -0.85, 0.36, 0.35, light)
			_blob(on, c, r, [-0.26, -0.84, 0.26, -0.84, 0, -1.08], dark)
		"suitcase":
			_slab(on, c, r, -0.25, -0.72, 0.5, 0.3, dark, 0.1)
			_slab(on, c, r, -0.16, -0.62, 0.32, 0.25, p[1], 0.06)
			_slab(on, c, r, -0.9, -0.48, 1.8, 1.2, Color("b8583a"), 0.12)
			for x: float in [-0.6, 0.48]:
				_slab(on, c, r, x, -0.48, 0.12, 1.2, Color("7a3420"))
			on.draw_circle(c + Vector2(-0.15, 0.1) * r, r * 0.2, light)
			_slab(on, c, r, 0.08, 0.2, 0.32, 0.25, TEAL)
		_:
			on.draw_circle(c, r * 0.8, light)


static func _burst(points: int, big: float, small: float) -> Array:
	var made := []
	for i: int in points * 2:
		var way := TAU * i / (points * 2.0) - PI / 2.0
		var r := big if i % 2 == 0 else small
		made.append_array([cos(way) * r, sin(way) * r])
	return made


static func _blob(on: CanvasItem, c: Vector2, r: float, points: Array, color: Color) -> void:
	var made := PackedVector2Array()
	for i: int in range(0, points.size(), 2):
		made.append(c + Vector2(points[i], points[i + 1]) * r)
	if not Geometry2D.triangulate_polygon(made).is_empty():
		on.draw_colored_polygon(made, color)


static func _slab(on: CanvasItem, c: Vector2, r: float, x: float, y: float, w: float, h: float, color: Color, corner := 0.0) -> void:
	if corner <= 0.0:
		on.draw_rect(Rect2(c + Vector2(x, y) * r, Vector2(w, h) * r), color)
		return
	var points := PackedVector2Array()
	corner = minf(corner, minf(w, h) * 0.499)
	for i: int in 4:
		var middle := Vector2(x + (w - corner if i in [0, 3] else corner), y + (h - corner if i in [0, 1] else corner))
		for j: int in 5:
			var way := PI / 2.0 * (i + j / 4.0)
			points.append(c + (middle + Vector2(cos(way), sin(way)) * corner) * r)
	on.draw_colored_polygon(points, color)


static func _eyes(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	for x: float in [-0.2, 0.2]:
		on.draw_circle(c + Vector2(x, 0) * r, r * 0.13, Color.WHITE)
		on.draw_circle(c + Vector2(x * 0.85, 0.02) * r, r * 0.07, color if color != Color.WHITE else Color("181420"))


# Words ----------------------------------------------------------------------

static func write(on: CanvasItem, text: String, font_id: String, points: float, middle: Vector2, color: Color, wide := 0.0) -> void:
	var font := Lettering.font(font_id)
	var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	var size := points
	if wide > 0.0 and long * size / 100.0 > wide:
		size = wide / long * 100.0
	on.draw_set_transform(middle, 0.0, Vector2.ONE * size / 64.0)
	on.draw_string(font, Vector2(-long * 0.32, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, color)
	on.draw_set_transform(Vector2.ZERO)


## Breaks words into at most `most` lines of even length.
static func break_lines(text: String, most: int) -> PackedStringArray:
	var words := text.split(" ")
	var best := PackedStringArray([text])
	for count: int in range(2, mini(most, words.size()) + 1):
		var target := text.length() / float(count)
		var lines := PackedStringArray()
		var line := ""
		for word: String in words:
			if not line.is_empty() and line.length() + word.length() * 0.6 > target and lines.size() < count - 1:
				lines.append(line)
				line = word
			else:
				line = word if line.is_empty() else line + " " + word
		lines.append(line)
		var longest := 0
		var before := 0
		for one: String in lines:
			longest = maxi(longest, one.length())
		for one: String in best:
			before = maxi(before, one.length())
		if longest < before * 0.8:
			best = lines
	return best


## A title in a few lines, each as wide as it can be. Gives back its bottom.
static func headline(on: CanvasItem, text: String, font_id: String, a: Rect2, color: Color, shadow: Color, most := 3, big := 0.24) -> float:
	var lines := break_lines(text, most)
	var y := a.position.y
	var font := Lettering.font(font_id)
	var widest := 1.0
	for line: String in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0)
	var size := minf(a.size.x / widest, a.size.x * big)
	size = minf(size, a.size.y / lines.size())
	for line: String in lines:
		var middle := Vector2(a.get_center().x, y + size * 0.5)
		if shadow.a > 0.0:
			write(on, line, font_id, size, middle + Vector2.ONE * size * 0.06, shadow)
		write(on, line, font_id, size, middle, color)
		y += size * 0.96
	return y


## Text over several lines, broken to fit.
static func paragraph(on: CanvasItem, text: String, font_id: String, points: float, a: Rect2, color: Color, centered := true) -> void:
	var font := Lettering.font(font_id)
	on.draw_set_transform(a.position, 0.0, Vector2.ONE * points / 48.0)
	on.draw_multiline_string(font, Vector2(0, 40), text, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, a.size.x * 48.0 / points, 48, -1, color)
	on.draw_set_transform(Vector2.ZERO)


# Covers and posters -----------------------------------------------------------

static func cover(on: CanvasItem, tape: Dictionary, a: Rect2, poster := false) -> void:
	var p := look(tape.look)
	var w := a.size.x
	var font: String = tape.get("font", "bold")
	var c := a.get_center()
	match String(tape.get("form", "tall")):
		"plain": # Training tapes: no money for a picture.
			on.draw_rect(a, Color("ece6d4"))
			on.draw_rect(Rect2(a.position, Vector2(w, a.size.y * 0.13)), p[2])
			write(on, "VIDEO TRAINING LIBRARY", "sign", w * 0.066, a.position + Vector2(w * 0.5, a.size.y * 0.065), Color.WHITE, w * 0.9)
			var bottom := headline(on, tape.title, "bold", Rect2(at(a, 0.07, 0.17), a.size * Vector2(0.86, 0.26)), p[3], Color(0, 0, 0, 0), 3, 0.2)
			on.draw_rect(Rect2(a.position + Vector2(w * 0.07, bottom - a.position.y + w * 0.03), Vector2(w * 0.86, w * 0.02)), p[4])
			star(on, tape.star, at(a, 0.5, 0.66), w * 0.27, p, 0.6)
			write(on, tape.tagline, "sign_light", w * 0.052, at(a, 0.5, 0.92), p[3], w * 0.88)
		"frame": # A romance, or something else with a border.
			var window := Rect2(at(a, 0.09, 0.3), a.size * Vector2(0.82, 0.54))
			scene(on, tape.scene, window, p, 0.6)
			star(on, tape.star, window.position + window.size * Vector2(0.5, 0.6), w * 0.24, p, 0.6)
			_mask(on, a, window, p[4])
			on.draw_rect(a.grow(-w * 0.03), p[3], false, w * 0.008)
			on.draw_rect(window, p[3], false, w * 0.008)
			headline(on, tape.title, font, Rect2(at(a, 0.08, 0.055), a.size * Vector2(0.84, 0.23)), p[3], Color(0, 0, 0, 0), 3, 0.23)
			write(on, tape.tagline, "script" if font == "script" else "serif", w * 0.07, at(a, 0.5, 0.905), p[3], w * 0.84)
		"band": # Loud: a slanted band with the name.
			scene(on, tape.scene, a, p, 0.6)
			star(on, tape.star, at(a, 0.5, 0.33), w * 0.38, p, 0.6)
			on.draw_colored_polygon(PackedVector2Array([at(a, 0, 0.66), at(a, 1, 0.56), at(a, 1, 0.86), at(a, 0, 0.93)]), p[3])
			on.draw_colored_polygon(PackedVector2Array([at(a, 0, 0.645), at(a, 1, 0.545), at(a, 1, 0.565), at(a, 0, 0.665)]), p[4])
			headline(on, tape.title, font, Rect2(at(a, 0.07, 0.655), a.size * Vector2(0.86, 0.21)), p[4], Color(0, 0, 0, 0), 2, 0.26)
			on.draw_rect(Rect2(at(a, 0, 0.93), a.size * Vector2(1, 0.07)), p[4])
			write(on, tape.tagline, "sign", w * 0.05, at(a, 0.5, 0.963), p[3], w * 0.92)
		_:
			scene(on, tape.scene, a, p, 0.6)
			star(on, tape.star, at(a, 0.5, 0.62), w * 0.36, p, 0.6)
			shade(on, Rect2(a.position, a.size * Vector2(1, 0.42)), Color(p[3], 0.85), Color(p[3], 0.0))
			headline(on, tape.title, font, Rect2(at(a, 0.06, 0.045), a.size * Vector2(0.88, 0.3)), p[4], Color(p[3], 0.9), 3, 0.27)
			shade(on, Rect2(at(a, 0, 0.8), a.size * Vector2(1, 0.2)), Color(p[3], 0.0), p[3])
			write(on, tape.tagline, "serif", w * 0.062, at(a, 0.5, 0.925), Color("fbf3df"), w * 0.9)
	if not poster:
		var chip := Rect2(at(a, 0.0, 0.0), Vector2(w * 0.24, w * 0.075))
		on.draw_rect(chip, Color("d8242c"))
		write(on, "RENTAL", "sign", w * 0.052, chip.get_center(), Color.WHITE)


## Paints over whatever stuck out of a window in the picture.
static func _mask(on: CanvasItem, a: Rect2, window: Rect2, color: Color) -> void:
	on.draw_rect(Rect2(a.position, Vector2(a.size.x, window.position.y - a.position.y)), color)
	on.draw_rect(Rect2(a.position, Vector2(window.position.x - a.position.x, a.size.y)), color)
	on.draw_rect(Rect2(window.end.x, a.position.y, a.end.x - window.end.x, a.size.y), color)
	on.draw_rect(Rect2(a.position.x, window.end.y, a.size.x, a.end.y - window.end.y), color)


static func travel_poster(on: CanvasItem, place: Dictionary, a: Rect2) -> void:
	var p := look(place.look)
	var w := a.size.x
	var window := a.grow(-w * 0.045)
	window.size.y -= a.size.y * 0.17
	scene(on, place.scene, window, p, 1.2)
	_mask(on, a, window, Color("f6ecd4"))
	write(on, place.name, place.get("font", "deco"), w * 0.13, Vector2(a.get_center().x, window.end.y + a.size.y * 0.065), p[0].darkened(0.25), w * 0.88)
	write(on, place.line, "serif", w * 0.052, Vector2(a.get_center().x, window.end.y + a.size.y * 0.135), Color("3a2a2c"), w * 0.88)


# Hair -----------------------------------------------------------------------

## A page of the salon's style book. The model has no face, so as not to put
## anybody off.
static func hairdo(on: CanvasItem, style: Dictionary, a: Rect2) -> void:
	var p := look(style.look)
	var w := a.size.x
	shade(on, a, p[1], p[1].lerp(p[2], 0.55))
	for i: int in 5: # Shapes left over from the year it was printed.
		var spot := at(a, fposmod(i * 0.43 + 0.1, 1.0), fposmod(i * 0.29 + 0.08, 0.7))
		if i % 2 == 0:
			on.draw_arc(spot, w * 0.09, 0, TAU, 24, Color(p[4], 0.7), w * 0.018, true)
		else:
			on.draw_polyline(PackedVector2Array([spot, spot + Vector2(0.05, 0.03) * w, spot + Vector2(0.1, 0) * w, spot + Vector2(0.15, 0.03) * w]), Color(p[0], 0.7), w * 0.018, true)
	var c := at(a, 0.5, 0.45)
	var r := w * 0.2
	var hair := Color(String(style.color))
	var shine := hair.lightened(0.28)
	var skin := Color("e8b898")
	# What hangs behind the head.
	match String(style.form):
		"big":
			for i: int in 15:
				var way := PI * 0.86 + PI * 1.28 * i / 14.0
				oval(on, c + Vector2(cos(way) * 1.25, sin(way) * 1.15 + 0.15) * r, Vector2(0.72, 0.72) * r, hair.darkened(0.1 * (i % 2)))
		"long":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.15, -0.4) * r, c + Vector2(1.15, -0.4) * r, c + Vector2(1.35, 3.0) * r, c + Vector2(-1.35, 3.0) * r]), hair)
		"mullet":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, 0.1) * r, c + Vector2(0.95, 0.1) * r, c + Vector2(1.25, 2.3) * r, c + Vector2(0.6, 2.05) * r, c + Vector2(0, 2.35) * r, c + Vector2(-0.6, 2.05) * r, c + Vector2(-1.25, 2.3) * r]), hair)
		"curls":
			for i: int in 22:
				oval(on, c + Vector2(cos(i * 2.4) * 1.25, sin(i * 2.4) * 1.05 - 0.25) * r * sqrt((i + 3) / 25.0), Vector2(0.42, 0.42) * r, hair)
		"bangs", "wave":
			oval(on, c + Vector2(0, 0.15) * r, Vector2(1.35, 1.4) * r, hair.darkened(0.12))
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, 0.7) * r, c + Vector2(0.4, 0.7) * r, c + Vector2(0.45, 1.6) * r, c + Vector2(-0.45, 1.6) * r]), skin.darkened(0.18))
	oval(on, c + Vector2(0, 2.65) * r, Vector2(2.0, 1.3) * r, p[0])
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, 1.36) * r, c + Vector2(0.42, 1.36) * r, c + Vector2(0, 2.0) * r]), skin)
	oval(on, c + Vector2(0, 0.05) * r, Vector2(0.82, 1.08) * r, skin)
	oval(on, c + Vector2(-0.25, 0.3) * r, Vector2(0.22, 0.4) * r, Color(1, 1, 1, 0.12))
	for side: float in [-1.0, 1.0]:
		on.draw_arc(c + Vector2(side * 0.86, 1.0) * r, r * 0.13, 0, TAU, 14, p[4], r * 0.06, true)
	match String(style.form):
		"big", "long", "mullet":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, 0.2) * r, c + Vector2(-1.0, -0.6) * r, c + Vector2(-0.55, -1.15) * r, c + Vector2(0.2, -1.25) * r, c + Vector2(0.85, -0.9) * r, c + Vector2(1.0, 0.2) * r, c + Vector2(0.75, -0.3) * r, c + Vector2(0.1, -0.62) * r, c + Vector2(-0.6, -0.35) * r]), hair)
		"helmet":
			oval(on, c + Vector2(0, -0.55) * r, Vector2(1.12, 0.92) * r, hair)
			for side: float in [-1.0, 1.0]:
				oval(on, c + Vector2(side * 0.92, 0.1) * r, Vector2(0.28, 0.72) * r, hair)
		"fountain":
			for i: int in 17:
				var way := -PI * 0.5 + (i - 8) * 0.17
				var points := PackedVector2Array()
				for j: int in 9:
					var k := j / 8.0
					points.append(c + (Vector2(cos(way) * k * 1.9, -0.75 + sin(way) * k * 1.7 + k * k * k * 1.5 * absf(cos(way)) * 1.3)) * r)
				on.draw_polyline(points, hair if i % 3 else shine, r * 0.13, true)
			oval(on, c + Vector2(0, -0.72) * r, Vector2(0.78, 0.42) * r, hair)
			_slab(on, c, r, -0.28, -1.2, 0.56, 0.18, p[4], 0.05)
		"bangs":
			oval(on, c + Vector2(0, -0.8) * r, Vector2(0.95, 0.4) * r, hair)
			for i: int in 9:
				on.draw_arc(c + Vector2(-0.72 + i * 0.18, -0.95) * r, r * (0.42 + 0.1 * (i % 2)), PI * 0.45, PI * 1.5, 14, hair if i % 2 else shine, r * 0.12, true)
		"wave":
			for i: int in 6:
				oval(on, c + Vector2(-0.75 + i * 0.3, -0.85 - 0.18 * sin(i * 0.9)) * r, Vector2(0.42, 0.34) * r, hair if i % 2 else hair.darkened(0.08), -0.5)
			for side: float in [-1.0, 1.0]:
				on.draw_arc(c + Vector2(side * 1.12, 1.0) * r, r * 0.3, 0 if side < 0 else PI * 0.2, PI * 1.3, 14, hair, r * 0.2, true)
		"curls":
			for i: int in 9:
				on.draw_arc(c + Vector2(-0.75 + i * 0.19, -0.85 + 0.1 * (i % 2)) * r, r * 0.17, 0, TAU, 14, hair if i % 2 else shine, r * 0.12, true)
		"cone":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.15) * r, c + Vector2(-0.35, -2.15) * r, c + Vector2(0, -2.35) * r, c + Vector2(0.35, -2.15) * r, c + Vector2(0.9, -0.15) * r, c + Vector2(0, -0.65) * r]), hair)
			for i: int in 6:
				on.draw_arc(c + Vector2(0, -1.0 - i * 0.24) * r, r * (0.75 - i * 0.09), PI * 0.2, PI * 0.8, 12, shine, r * 0.05, true)
		"none":
			oval(on, c + Vector2(-0.25, -0.6) * r, Vector2(0.25, 0.14) * r, Color(1, 1, 1, 0.5), -0.5)
	if style.form in ["big", "helmet", "long", "mullet", "wave"]:
		on.draw_arc(c + Vector2(-0.05, -0.35) * r, r * 0.85, PI * 1.15, PI * 1.6, 16, shine, r * 0.07, true)
	on.draw_rect(Rect2(at(a, 0, 0.8), a.size * Vector2(1, 0.2)), p[3])
	write(on, style.name, "bold", w * 0.13, at(a, 0.5, 0.862), p[4], w * 0.86)
	write(on, style.line, "serif", w * 0.05, at(a, 0.5, 0.94), Color("fbf3df"), w * 0.9)


## Where one picture of a sheet is, for a mesh's UVs.
static func cell(number: int, columns: int, rows: int) -> Rect2:
	return Rect2(float(number % columns) / columns, float(number / columns) / rows, 1.0 / columns, 1.0 / rows)
