class_name AtticPainting
extends Control
## A picture done by a scene painter in a hurry: skies, rooms and posters, made
## of visible brush strokes. Drawn once, then used as a texture.

var kind := ""
var _dice := RandomNumberGenerator.new()


## The texture of a painting. It lives in `keeper` and goes when that goes.
static func texture(keeper: Node, painting: String, pixels: Vector2i) -> ViewportTexture:
	var view := SubViewport.new()
	view.name = "Painting_" + painting
	view.size = pixels
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	keeper.add_child(view)
	var picture := AtticPainting.new()
	picture.kind = painting
	picture.size = pixels
	view.add_child(picture)
	return view.get_texture()


func _draw() -> void:
	_dice.seed = hash(kind)
	match kind:
		"rooftops":
			_sky([Color("22315e"), Color("7a4a72"), Color("e07a3c"), Color("f2b45a")])
			_stars(26, 0.35, Color("f6e7bd"))
			_disc(Vector2(0.78, 0.62), 0.085, Color("f6c25c"))
			_city(0.86, Color("5a3a5c"), Color("f2b45a"), 1.0)
			_city(1.0, Color("2a2746"), Color("ffd98a"), 1.35)
			_tank(Vector2(0.24, 0.74), 0.12)
			_tank(Vector2(0.62, 0.84), 0.08)
		"library":
			_wash([Color("4a2c1e"), Color("6e4228"), Color("3e261a")])
			for row: int in 5:
				_books(0.05 + row * 0.19, 0.155)
			_arch(Vector2(0.5, 1.0), 0.16, 0.72, Color("20182a"), Color("c79a3a"))
			_disc(Vector2(0.5, 0.46), 0.05, Color("f4dca0"))
		"lobby":
			_wash([Color("2f6f73"), Color("3c7f80"), Color("285e62")])
			for i: int in 9:
				_box(i / 9.0 + 0.012, 0.0, 0.088, 1.0, Color("377578") if i % 2 else Color("2b686c"))
			_box(0.0, 0.86, 1.0, 0.14, Color("8a4a26"))
			_box(0.3, 0.2, 0.4, 0.66, Color("b08a45"))
			_box(0.32, 0.23, 0.175, 0.63, Color("d8b264"))
			_box(0.505, 0.23, 0.175, 0.63, Color("d8b264"))
			_box(0.498, 0.23, 0.005, 0.63, Color("3a2a18"))
			for side: float in [0.36, 0.545]:
				_ray(Vector2(side + 0.047, 0.84), 7, 0.24, Color("a87a36"))
			draw_arc(_at(0.5, 0.19), size.y * 0.13, PI, TAU, 32, Color("e2d8c2"), size.y * 0.012)
			draw_line(_at(0.5, 0.19), _at(0.5, 0.19) + Vector2.from_angle(-0.5) * size.y * 0.12, Color("c9652a"), size.y * 0.014)
			_write("45", Vector2(0.62, 0.13), 0.09, Color("e2d8c2"))
		"moon":
			_sky([Color("0b1024"), Color("14213d"), Color("2c3868"), Color("3a4a80")])
			_stars(90, 0.8, Color("fff3d0"))
			_disc(Vector2(0.24, 0.27), 0.13, Color("4a90a0"))
			for i: int in 7:
				_dab(_at(0.18 + 0.02 * i, 0.2 + 0.025 * (i % 4)), 0.05, Color("d9cfb8", 0.6), 0.12)
			_hills(0.72, 0.05, Color("b9b2a0"), Color("d8d0ba"))
			_hills(0.84, 0.04, Color("8f8a80"), Color("b3ac9c"))
			for i: int in 9:
				_crater(Vector2(_dice.randf(), _dice.randf_range(0.8, 0.98)), _dice.randf_range(0.02, 0.05))
		"attic":
			_wash([Color("6a4028"), Color("8a5634"), Color("724630")])
			for i: int in 14:
				_box(i / 14.0, 0.0, 0.066, 1.0, Color("7f4f30").lerp(Color("925e3a"), _dice.randf()))
				draw_line(_at(i / 14.0, 0), _at(i / 14.0, 1), Color("3e2418"), size.x * 0.004)
			_disc(Vector2(0.5, 0.42), 0.3, Color("3e2418"))
			_disc(Vector2(0.5, 0.42), 0.265, Color("1c2a52"))
			_stars_in(Vector2(0.5, 0.42), 0.24, 16)
			_disc(Vector2(0.56, 0.36), 0.075, Color("f4dca0"))
			draw_line(_at(0.5, 0.42) - Vector2(0, size.y * 0.27), _at(0.5, 0.42) + Vector2(0, size.y * 0.27), Color("3e2418"), size.y * 0.022)
			draw_line(_at(0.5, 0.42) - Vector2(size.y * 0.27, 0), _at(0.5, 0.42) + Vector2(size.y * 0.27, 0), Color("3e2418"), size.y * 0.022)
			for side: float in [0.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([_at(side, 0), _at(0.42 if side == 0.0 else 0.58, 0), _at(side, 0.62)]), Color("4a2c1e"))
		"sky_dawn":
			_sky([Color("5a6a9c"), Color("c08a90"), Color("f0b088"), Color("f8dca4")])
			_clouds(7, 0.25, 0.75, Color("f6cdb0"), Color("b88494"))
		"sky_noon":
			_sky([Color("3a78a8"), Color("6aa4c4"), Color("a4ccd4"), Color("dce6da")])
			_clouds(9, 0.2, 0.85, Color("f6f2e6"), Color("a8bcc8"))
		"sky_dusk":
			_sky([Color("1c2650"), Color("6a4478"), Color("d8703c"), Color("f4b454")])
			_clouds(6, 0.3, 0.7, Color("e88c58"), Color("6a4068"))
			_city(1.0, Color("1e1c34"), Color("ffcf7a"), 1.0)
		"sky_storm":
			_sky([Color("23282f"), Color("3e474e"), Color("5c6a6c"), Color("8a9084")])
			_clouds(13, 0.05, 0.75, Color("7c8686"), Color("2c3238"))
			var bolt := PackedVector2Array([_at(0.6, 0.3), _at(0.52, 0.52), _at(0.59, 0.53), _at(0.48, 0.86)])
			draw_polyline(bolt, Color("f8f0cc"), size.x * 0.016, true)
		"sky_night":
			_sky([Color("070b1a"), Color("0e1730"), Color("182448"), Color("26345c")])
			_stars(240, 0.95, Color("fff3d0"))
			_disc(Vector2(0.7, 0.22), 0.075, Color("f1e6c4"))
			_disc(Vector2(0.735, 0.2), 0.066, Color("0c142a"))
		"sky_never":
			# Nobody remembers painting this one: tonight, from this very window.
			_sky([Color("1d2a55"), Color("4c4474"), Color("b4604c"), Color("eaa257")])
			_city(0.92, Color("3a3050"), Color("ffcf7a"), 1.2)
			_box(0.44, 0.3, 0.14, 0.7, Color("171a2c"))
			for row: int in 34:
				for column: int in 4:
					if _dice.randf() < 0.5:
						_box(0.45 + column * 0.031, 0.32 + row * 0.02, 0.02, 0.01, Color("5a4a48"))
			_box(0.481, 0.36, 0.022, 0.012, Color("fff0b0"))
		"poster_attic":
			_wash([Color("1c2a52"), Color("14213d"), Color("101a32")])
			_stars(40, 0.6, Color("f4dca0"))
			_disc(Vector2(0.5, 0.42), 0.17, Color("f4dca0"))
			_smile(Vector2(0.5, 0.42), 0.17)
			_bands(0.7)
			_write("THE ATTIC", Vector2(0.5, 0.1), 0.085, Color("e2d8c2"))
			_write("WINDOW", Vector2(0.5, 0.17), 0.085, Color("e2d8c2"))
			_write("Weekdays at four", Vector2(0.5, 0.95), 0.04, Color("e2d8c2"))
		"poster_news":
			_wash([Color("d9cfb8"), Color("e2d8c2"), Color("d2c7ae")])
			_disc(Vector2(0.5, 0.42), 0.19, Color("c9652a"))
			_box(0.12, 0.44, 0.76, 0.24, Color("dcd2bb"))
			_box(0.12, 0.44, 0.76, 0.012, Color("14213d"))
			_bands(0.6)
			_write("EVENING", Vector2(0.5, 0.1), 0.09, Color("14213d"))
			_write("EDITION", Vector2(0.5, 0.18), 0.09, Color("14213d"))
			_write("Six o'clock. Stay with us.", Vector2(0.5, 0.95), 0.036, Color("14213d"))
		"poster_quiz":
			_wash([Color("2f6f73"), Color("387c80"), Color("285f63")])
			_ray(Vector2(0.5, 0.52), 16, 0.6, Color("c79a3a", 0.55))
			_disc(Vector2(0.5, 0.52), 0.18, Color("e2d8c2"))
			_write("?", Vector2(0.5, 0.57), 0.3, Color("c9652a"))
			_write("SAY WHEN", Vector2(0.5, 0.13), 0.11, Color("e2d8c2"))
			_write("Fridays at eight", Vector2(0.5, 0.95), 0.04, Color("e2d8c2"))


func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size


func _box(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(_at(x, y), _at(w, h)), tint)


func _wash(tints: Array[Color]) -> void:
	_blend(tints)
	for i: int in 160:
		var y := _dice.randf()
		_dab(_at(_dice.randf(), y), _dice.randf_range(0.06, 0.2), _mixed(tints, y).lightened(_dice.randf_range(-0.05, 0.08)), 0.35)


func _sky(tints: Array[Color]) -> void:
	_blend(tints)
	for i: int in 420:
		var y := _dice.randf()
		var tint := _mixed(tints, clampf(y + _dice.randf_range(-0.07, 0.07), 0.0, 1.0))
		_dab(_at(_dice.randf(), y), _dice.randf_range(0.05, 0.22), tint, 0.4)


func _blend(tints: Array[Color]) -> void:
	for i: int in 64:
		draw_rect(Rect2(0, size.y * i / 64.0, size.x, size.y / 64.0 + 1.0), _mixed(tints, i / 63.0))


func _mixed(tints: Array[Color], part: float) -> Color:
	var place := part * (tints.size() - 1)
	var low := mini(floori(place), tints.size() - 2)
	return tints[low].lerp(tints[low + 1], place - low)


## One loaded brush stroke, mostly sideways.
func _dab(at: Vector2, length: float, tint: Color, strength: float) -> void:
	tint.a *= strength
	var tilt := Vector2.from_angle(_dice.randf_range(-0.2, 0.2)) * length * size.x * 0.5
	var bend := Vector2(0, _dice.randf_range(-1, 1) * size.y * 0.008)
	draw_polyline(PackedVector2Array([at - tilt, at + bend, at + tilt]), tint, size.y * _dice.randf_range(0.008, 0.026))


func _stars(count: int, low: float, tint: Color) -> void:
	for i: int in count:
		var at := _at(_dice.randf(), pow(_dice.randf(), 1.4) * low)
		draw_circle(at, size.y * _dice.randf_range(0.0015, 0.0045), Color(tint, _dice.randf_range(0.5, 1.0)))


func _stars_in(middle: Vector2, reach: float, count: int) -> void:
	for i: int in count:
		draw_circle(_at(middle.x, middle.y) + Vector2.from_angle(_dice.randf() * TAU) * reach * size.y * sqrt(_dice.randf()), size.y * 0.005, Color("fff3d0"))


func _disc(at: Vector2, radius: float, tint: Color) -> void:
	draw_circle(_at(at.x, at.y), radius * size.y, tint)


func _clouds(count: int, top: float, low: float, light: Color, shade: Color) -> void:
	for i: int in count:
		var middle := _at(_dice.randf_range(-0.05, 1.05), lerpf(top, low, (i + _dice.randf()) / count))
		var wide := _dice.randf_range(0.12, 0.3) * size.x
		for layer: int in 3:
			for j: int in 16:
				var along := _dice.randf_range(-1, 1)
				var puff := middle + Vector2(along * wide, -(1.0 - along * along) * wide * 0.28 * _dice.randf() + (2 - layer) * wide * 0.07)
				var tint := shade.lerp(light, [0.0, 0.6, 1.0][layer] as float)
				draw_circle(puff, wide * _dice.randf_range(0.08, 0.2) * (1.0 - absf(along) * 0.6), Color(tint, 0.35))


func _city(low: float, tint: Color, lit: Color, grow: float) -> void:
	var x := -0.03
	while x < 1.0:
		var wide := _dice.randf_range(0.04, 0.09)
		var tall := _dice.randf_range(0.1, 0.34) * grow * 0.75
		_box(x, low - tall, wide, tall + 1.0 - low, tint.lightened(_dice.randf_range(0.0, 0.05)))
		if _dice.randf() < 0.35:
			_box(x + wide * 0.3, low - tall - 0.05, wide * 0.4, 0.06, tint)
		for i: int in int(tall * 90.0):
			if _dice.randf() < 0.55:
				_box(x + wide * (0.15 + 0.2 * _dice.randi_range(0, 3)), low - tall + 0.02 + _dice.randf() * tall * 0.95, wide * 0.09, 0.012, Color(lit, _dice.randf_range(0.5, 1.0)))
		x += wide + _dice.randf_range(-0.005, 0.01)


func _tank(at: Vector2, tall: float) -> void:
	var wide := tall * 0.9 * size.y
	var foot := _at(at.x, at.y)
	for side: float in [-0.4, 0.4]:
		draw_line(foot + Vector2(side * wide, 0), foot + Vector2(side * wide * 0.9, -tall * size.y), Color("1c1830"), size.y * 0.008)
	var top := foot - Vector2(0, tall * size.y)
	draw_rect(Rect2(top - Vector2(wide * 0.5, tall * size.y * 0.75), Vector2(wide, tall * size.y * 0.8)), Color("6a3c2c"))
	draw_colored_polygon(PackedVector2Array([top + Vector2(-wide * 0.58, -tall * size.y * 0.72), top + Vector2(0, -tall * size.y * 1.2), top + Vector2(wide * 0.58, -tall * size.y * 0.72)]), Color("3e2430"))


func _books(top: float, tall: float) -> void:
	_box(0, top + tall, 1, 0.022, Color("8a5634"))
	var x := 0.0
	while x < 1.0:
		var wide := _dice.randf_range(0.012, 0.028)
		var high := tall * _dice.randf_range(0.65, 0.98)
		var tint: Color = [Color("a8482c"), Color("2f6f73"), Color("c79a3a"), Color("d9cfb8"), Color("28365e"), Color("6a3a50")][_dice.randi() % 6]
		_box(x, top + tall - high, wide, high, tint.darkened(_dice.randf_range(0.0, 0.3)))
		_box(x + wide * 0.2, top + tall - high * 0.8, wide * 0.6, 0.008, Color("e8d8a8", 0.7))
		x += wide + 0.002


func _arch(foot: Vector2, half: float, tall: float, tint: Color, rim: Color) -> void:
	for step: int in 2:
		var wide := (half + (0.02 if step == 0 else 0.0)) * size.x
		var top := (foot.y - tall) * size.y + wide
		var paint := rim if step == 0 else tint
		draw_circle(Vector2(foot.x * size.x, top), wide, paint)
		draw_rect(Rect2(foot.x * size.x - wide, top, wide * 2, foot.y * size.y - top), paint)


func _hills(low: float, rise: float, tint: Color, light: Color) -> void:
	var line := PackedVector2Array([Vector2(0, size.y)])
	for i: int in 41:
		var x := i / 40.0
		line.append(_at(x, low + rise * (sin(x * 9.0 + low * 30.0) + 0.5 * sin(x * 23.0))))
	line.append(size)
	draw_colored_polygon(line, tint)
	draw_polyline(line.slice(1, 42), light, size.y * 0.02)


func _crater(at: Vector2, wide: float) -> void:
	draw_set_transform(_at(at.x, at.y), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, wide * size.x, Color("dcd4c0"))
	draw_circle(Vector2(0, -wide * size.x * 0.15), wide * size.x * 0.82, Color("77736c"))
	draw_set_transform(Vector2.ZERO)


func _ray(from: Vector2, count: int, reach: float, tint: Color) -> void:
	for i: int in count:
		var way := Vector2.from_angle((-PI + PI * (i + 0.5) / count) if count < 10 else TAU * i / count)
		draw_line(_at(from.x, from.y), _at(from.x, from.y) + way * reach * size.y, tint, size.y * 0.01 if count < 10 else size.y * 0.05)


func _bands(top: float) -> void:
	for i: int in 3:
		var tint: Color = [Color("c9652a"), Color("c79a3a"), Color("2f6f73")][i]
		_box(0, top + i * 0.062, 0.62, 0.05, tint)
		draw_arc(Vector2(size.x * 0.62, (top + 0.186) * size.y), (0.186 - i * 0.062 - 0.025) * size.y, -PI / 2.0, 0.0, 24, tint, 0.05 * size.y)


func _smile(at: Vector2, radius: float) -> void:
	var middle := _at(at.x, at.y)
	var reach := radius * size.y
	for side: float in [-1.0, 1.0]:
		draw_arc(middle + Vector2(side * reach * 0.38, -reach * 0.1), reach * 0.16, 0.2, PI - 0.2, 12, Color("7a4a2a"), reach * 0.05)
	draw_arc(middle + Vector2(0, reach * 0.2), reach * 0.3, 0.3, PI - 0.3, 16, Color("7a4a2a"), reach * 0.05)


func _write(text: String, at: Vector2, tall: float, tint: Color) -> void:
	var font := Lettering.font("round" if text.length() > 2 else "bold")
	var points := roundi(tall * size.y)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, _at(at.x, at.y) - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)
