class_name ShopScenes
## Pictures for the shop's paper goods: maps, postcards, charts and the
## stereoscope's slides. Each is drawn into a box, in code.

const SEA := Color("12464e")
const PAPER := Color("efe8d2")

static var _box: Rect2
static var _on: CanvasItem


static func draw(on: CanvasItem, id: String, box: Rect2) -> void:
	_on = on
	_box = box
	match id:
		"map_5":
			_map(5)
		"map_4":
			_map(4)
		"card_tower":
			_sky("f0b878", "4a7f8c")
			_sea(0.72, "1c4c58", "0b2a34")
			for i: int in 11: # The rest of the city, low and pale.
				var tall := 0.1 + 0.12 * absf(sin(i * 2.7))
				_fill(Rect2(i * 0.095 - 0.02, 0.72 - tall, 0.075, tall), "7f9a98")
			_animal("tower", Rect2(0.3, 0.08, 0.4, 0.68))
			_title("THE FIFTH FLOOR", "f7eeda")
		"card_whale":
			_sky("0f5a6c", "06222e")
			_rays()
			_animal("whale", Rect2(0.08, 0.12, 0.84, 0.66), "0a2f3a")
			_animal("whale", Rect2(0.08, 0.1, 0.84, 0.66))
			_title("THE BONE ROOM", "f7eeda")
		"card_octopus":
			_sky("e6d3a4", "d8b878")
			_animal("octopus", Rect2(0.2, 0.03, 0.6, 0.78))
			_title("PROSPERA SAYS HELLO", "7a2f1c")
		"card_ocean":
			_sky("2f97a6", "0c3b52")
			_rays()
			for i: int in 26:
				var turn := i * 0.55
				_animal("sardine", Rect2(0.5 + cos(turn) * (0.12 + i * 0.012) - 0.05, 0.4 + sin(turn) * (0.1 + i * 0.008) - 0.05, 0.1, 0.1), "cfe8e6")
			_animal("sand_tiger", Rect2(0.02, 0.46, 0.46, 0.3))
			_title("FULL FATHOM", "f7eeda")
		"card_reef":
			_sky("4fc0bc", "157a90")
			for i: int in 9:
				_circle(Vector2(0.05 + i * 0.115, 0.86 + 0.03 * sin(i * 2.0)), 0.11, ["e0668a", "f0a040", "8a5fb0", "e8d070"][i % 4])
			_animal("yellow_tang", Rect2(0.1, 0.12, 0.34, 0.4))
			_animal("clownfish", Rect2(0.55, 0.32, 0.3, 0.34))
			_animal("moorish_idol", Rect2(0.55, 0.02, 0.32, 0.36))
			_title("FROM THE REEF", "f7eeda")
		"card_well":
			_sky("16323a", "0b1c22")
			for i: int in 7:
				_oval(Vector2(0.5, 0.42), Vector2(0.4 - i * 0.055, 0.3 - i * 0.042), Color("1f5560").darkened(i * 0.14).to_html(false))
			_title("THE WELL (ACTUAL SIZE)", "cfe0d8")
		"chart_harbor":
			_chart()
		"chart_well":
			_well_chart()
		"scene_beach":
			_sky("e9d2a0", "9cc0b8")
			_circle(Vector2(0.7, 0.24), 0.07, "f7ecc8")
			_sea(0.52, "4f8f94", "2f6f78")
			_wave_land(0.74, "d8bf8a")
			for x: float in [0.2, 0.32]: # Two chairs, facing the water.
				_line([Vector2(x, 0.86), Vector2(x + 0.05, 0.7)], 0.008, "6a4a30")
				_line([Vector2(x - 0.02, 0.7), Vector2(x + 0.03, 0.82), Vector2(x + 0.1, 0.8)], 0.016, "b0402c")
		"scene_pier":
			_sky("8fb0b4", "d8cfae")
			_sea(0.5, "3f727a", "1f4a54")
			for i: int in 7:
				var x := 0.08 + i * 0.13
				_line([Vector2(x, 0.46), Vector2(x, 0.92 - i * 0.05)], 0.02 - i * 0.002, "3a3026")
			_line([Vector2(-0.02, 0.46), Vector2(0.92, 0.45)], 0.03, "4a3e30")
			_line([Vector2(0.84, 0.44), Vector2(0.84, 0.36)], 0.014, "1c1a18")
			_circle(Vector2(0.84, 0.345), 0.013, "1c1a18")
		"scene_wreck":
			_sky("2a7480", "0a2c38")
			_rays()
			_wave_land(0.78, "54705c")
			_poly([Vector2(0.18, 0.8), Vector2(0.12, 0.56), Vector2(0.34, 0.62), Vector2(0.72, 0.66), Vector2(0.82, 0.6), Vector2(0.74, 0.83)], "1a2c2c")
			for i: int in 3:
				_line([Vector2(0.3 + i * 0.16, 0.64), Vector2(0.24 + i * 0.17, 0.22 + i * 0.06)], 0.012, "1a2c2c")
			for i: int in 5:
				_circle(Vector2(0.28 + i * 0.09, 0.72), 0.013, "f2c878" if i == 3 else "0a1618")
			_animal("menhaden", Rect2(0.6, 0.2, 0.12, 0.1), "9fc4bc")
			_animal("menhaden", Rect2(0.7, 0.27, 0.12, 0.1), "9fc4bc")
		"scene_deep":
			_sky("05161e", "010406")
			for i: int in 40:
				_circle(Vector2(fmod(i * 0.377, 1.0), fmod(i * 0.619, 1.0)), 0.0022, "6fa8a4")
			_animal("anglerfish", Rect2(0.3, 0.2, 0.44, 0.6))
			for i: int in 6:
				_oval(Vector2(0.385, 0.345), Vector2.ONE * (0.09 - i * 0.013), "8ff0cc", 0.07)
		"scene_room": # The viewer itself, in this shop, with somebody at it.
			_sky("9db4a8", "7f9a90")
			_fill(Rect2(0, 0.52, 1, 0.24), "2c6a5c")
			_fill(Rect2(0, 0.515, 1, 0.012), "c8924a")
			_fill(Rect2(0, 0.76, 1, 0.24), "a8a898")
			for x: float in [0.06, 0.72]:
				_fill(Rect2(x, 0.12, 0.22, 0.36), "f3e6c0")
				_line([Vector2(x + 0.11, 0.12), Vector2(x + 0.11, 0.48)], 0.012, "4a3424")
			_line([Vector2(0.5, 0.9), Vector2(0.5, 0.62)], 0.022, "c8924a")
			_fill(Rect2(0.455, 0.55, 0.09, 0.08), "5a3822")
			_line([Vector2(0.6, 0.92), Vector2(0.605, 0.72)], 0.055, "1a2226")
			_line([Vector2(0.605, 0.74), Vector2(0.59, 0.62)], 0.085, "1a2226")
			_circle(Vector2(0.568, 0.555), 0.036, "1a2226")


# --- Drawing by parts of the box ---

static func _at(point: Vector2) -> Vector2:
	return _box.position + point * _box.size


static func _fill(rect: Rect2, color: String) -> void:
	_on.draw_rect(Rect2(_at(rect.position), rect.size * _box.size), Color(color))


static func _sky(top: String, bottom: String) -> void:
	var steps := 48
	for i: int in steps:
		_on.draw_rect(Rect2(_at(Vector2(0, float(i) / steps)), Vector2(_box.size.x, _box.size.y / steps + 1.0)), Color(top).lerp(Color(bottom), float(i) / (steps - 1)))


static func _sea(from: float, near: String, far: String) -> void:
	for i: int in 14:
		var y := from + (1.0 - from) * i / 14.0
		var points := PackedVector2Array()
		for j: int in 41:
			points.append(_at(Vector2(j / 40.0, y + 0.006 * sin(j * 0.9 + i * 1.7) * (0.4 + i * 0.1))))
		points.append(_at(Vector2(1, 1)))
		points.append(_at(Vector2(0, 1)))
		_on.draw_colored_polygon(points, Color(near).lerp(Color(far), i / 13.0))


static func _wave_land(from: float, color: String) -> void:
	var points := PackedVector2Array()
	for j: int in 41:
		points.append(_at(Vector2(j / 40.0, from + 0.025 * sin(j * 0.17) + 0.008 * sin(j * 0.8))))
	points.append(_at(Vector2(1, 1)))
	points.append(_at(Vector2(0, 1)))
	_on.draw_colored_polygon(points, Color(color))


static func _rays() -> void:
	for i: int in 5:
		var x := 0.12 + i * 0.19
		_on.draw_colored_polygon(PackedVector2Array([_at(Vector2(x, 0)), _at(Vector2(x + 0.07, 0)), _at(Vector2(x - 0.02 + i * 0.02, 0.9)), _at(Vector2(x - 0.16 + i * 0.02, 0.9))]), Color(1, 1, 0.85, 0.06))


static func _poly(points: Array[Vector2], color: String) -> void:
	var placed := PackedVector2Array()
	for point: Vector2 in points:
		placed.append(_at(point))
	_on.draw_colored_polygon(placed, Color(color))


static func _line(points: Array[Vector2], thick: float, color: String) -> void:
	var placed := PackedVector2Array()
	for point: Vector2 in points:
		placed.append(_at(point))
	_on.draw_polyline(placed, Color(color), thick * _box.size.x)


static func _circle(at: Vector2, radius: float, color: String) -> void:
	_on.draw_circle(_at(at), radius * _box.size.x, Color(color))


static func _oval(at: Vector2, half: Vector2, color: String, alpha := 1.0) -> void:
	var points := PackedVector2Array()
	for i: int in 48:
		points.append(_at(at + Vector2(cos(TAU * i / 48.0) * half.x, sin(TAU * i / 48.0) * half.y)))
	_on.draw_colored_polygon(points, Color(Color(color), alpha))


static func _animal(id: String, rect: Rect2, flat := "") -> void:
	SeaPictures.draw(_on, id, Rect2(_at(rect.position), rect.size * _box.size), Color(flat) if not flat.is_empty() else Color.TRANSPARENT)


static func _title(text: String, color: String) -> void:
	ShopPrint.write(_on, text, _at(Vector2(0.5, 0.84)), roundi(_box.size.y * 0.105), Color(color), "deco", true)


static func _words(text: String, at: Vector2, size: float, color: String, font := "sign", center := true) -> void:
	ShopPrint.write(_on, text, _at(at), roundi(size * _box.size.x), Color(color), font, center)


# --- Maps ---

## The floor plan. Rooms are [name, west, north, east, south, color, depth].
static func _map(level: int) -> void:
	var rooms: Array = [
		["Shallows", -20, -15, -8, -5, "a9d3c4", "1 m"], ["Reef", -20, -5, -8, 1.6, "6fb8b0", "10 m"], ["Harbor", -20, 1.6, -8, 15, "7fae98", "5 m"],
		["Bone Room", -8, -15, 8, -5, "d8cfae", ""], ["Surface", -8, 1.3, 8, 6.8, "cfe3d6", "0 m"], ["Open Ocean", -8, 6.8, 8, 15, "2f7f92", ""],
		["The Well", 8, -15, 20, -5, "33545a", ""], ["Staff", 8, -5, 20, 1.6, "c9c4b4", ""], ["Shop and Cafe", 8, 1.6, 20, 15, "e6cf9c", "0 m"],
	] if level == 5 else [
		["Pump Room", -20, -15, -8, -5, "c9c4b4", "staff"], ["Holdfast", -20, -5, -8, 1.6, "4a7f62", "30 m"], ["Twilight", -20, 1.6, -8, 15, "2c5a78", "200 m"],
		["Midnight", -8, -15, 8, -5, "16283a", "1,000 m"], ["Blue Hour", -8, 1.3, 8, 6.8, "3f7f9a", "30 m"], ["Open Ocean", -8, 6.8, 8, 15, "2f7f92", ""],
		["Undertow", 8, -15, 20, -5, "22444c", ""], ["Listening Room", 8, -5, 20, 1.6, "557a80", ""], ["Tide Room", 8, 1.6, 20, 15, "7fa8a4", "rising"],
	]
	var wide := _box.size.x * 0.86
	var unit := wide / 40.0
	var middle := _box.position + Vector2(_box.size.x / 2.0, _box.size.y * 0.3 + 15.0 * unit)
	for room: Array in rooms:
		var rect := Rect2(middle + Vector2(room[1], room[2]) * unit, Vector2(room[3] - room[1], room[4] - room[2]) * unit)
		_on.draw_rect(rect, Color(String(room[5])))
		_on.draw_rect(rect, SeaPictures.INK, false, 4.0)
		var ink := PAPER if Color(String(room[5])).get_luminance() < 0.3 else SeaPictures.INK
		var points := 25 if String(room[0]).length() < 12 else 21
		ShopPrint.write(_on, room[0], rect.get_center() - Vector2(0, 26 if not String(room[6]).is_empty() else 14), points, ink, "sign", true)
		if not String(room[6]).is_empty():
			ShopPrint.write(_on, room[6], rect.get_center() + Vector2(0, 4), 20, Color(ink, 0.8), "sign_light", true)
	var core := Rect2(middle + Vector2(-4, -5) * unit, Vector2(8, 6.3) * unit)
	_on.draw_rect(core, Color("8f8c80"))
	_on.draw_rect(core, SeaPictures.INK, false, 4.0)
	ShopPrint.write(_on, "Elevator", core.get_center() - Vector2(0, 14), 21, PAPER, "sign", true)
	if level == 5:
		_dash(middle + Vector2(-5, 5.9) * unit, middle + Vector2(1, 5.9) * unit)
		_dash(middle + Vector2(18.7, 4.5) * unit, middle + Vector2(18.7, 10.5) * unit)
		_on.draw_circle(middle + Vector2(3, 3) * unit, 9, Color("b0402c"))
		ShopPrint.write(_on, "You are here", middle + Vector2(3.6, 2.2) * unit, 19, Color("b0402c"), "sign")
	else:
		_dash(middle + Vector2(-8, 11.8) * unit, middle + Vector2(8, 11.8) * unit)
		_on.draw_circle(middle + Vector2(14, -10) * unit, 9, Color("b0402c"))
		ShopPrint.write(_on, "You are here", middle + Vector2(10.2, -9.3) * unit, 19, Color("f0a088"), "sign")


## Stairs and tunnels.
static func _dash(from: Vector2, to: Vector2) -> void:
	var steps := 12
	var side := (to - from).normalized().orthogonal() * 9.0
	for i: int in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		_on.draw_line(at - side, at + side, Color("d9b46a"), 4.0)


static func _chart() -> void:
	_on.draw_rect(_box, Color("dfe4cf"))
	for i: int in 13:
		_line([Vector2(i / 12.0, 0), Vector2(i / 12.0, 1)], 0.0012, "b8c4b0")
		_line([Vector2(0, i / 12.0), Vector2(1, i / 12.0)], 0.0012, "b8c4b0")
	_poly([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.2, 0.2), Vector2(0.13, 0.42), Vector2(0.17, 0.62), Vector2(0.08, 0.8), Vector2(0, 0.86)], "e8d6a0")
	_poly([Vector2(0.44, 0), Vector2(0.66, 0), Vector2(0.64, 0.24), Vector2(0.57, 0.5), Vector2(0.5, 0.64), Vector2(0.44, 0.56), Vector2(0.42, 0.28)], "e8d6a0")
	_poly([Vector2(0.86, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.62, 1), Vector2(0.68, 0.8), Vector2(0.76, 0.6), Vector2(0.8, 0.3)], "e8d6a0")
	for i: int in 90:
		var at := Vector2(fmod(i * 0.3819 + 0.03, 1.0), fmod(i * 0.2361 + 0.05, 1.0))
		var wet := (at.x > 0.26 and at.x < 0.4) or (at.x > 0.68 and at.x < 0.76 and at.y < 0.5) or (at.y > 0.7 and at.x > 0.2 and at.x < 0.6)
		if wet:
			_words(str(6 + (i * 7) % 23), at, 0.014, "2c4a52", "serif")
	_animal("tower", Rect2(0.49, 0.3, 0.06, 0.12), "7a2f1c")
	_words("5 fathoms", Vector2(0.53, 0.425), 0.017, "b0402c", "hand")
	_line([Vector2(0.5, 0.62), Vector2(0.42, 0.72), Vector2(0.44, 0.84), Vector2(0.36, 0.93)], 0.003, "b0402c")
	_words("goes on", Vector2(0.4, 0.94), 0.02, "b0402c", "hand")
	_words("NEW YORK HARBOR", Vector2(0.42, 0.75), 0.034, "1c3a42", "serif_bold")
	for i: int in 8:
		var way := Vector2.from_angle(TAU * i / 8.0) * (0.055 if i % 2 == 0 else 0.03)
		_line([Vector2(0.9, 0.88), Vector2(0.9, 0.88) + Vector2(way.x, way.y * _box.size.x / _box.size.y)], 0.003, "1c3a42")


static func _well_chart() -> void:
	_on.draw_rect(_box, Color("1c3f66"))
	for i: int in 21:
		_line([Vector2(i / 20.0, 0), Vector2(i / 20.0, 1)], 0.0008, "3a5f86")
	for i: int in 29:
		_line([Vector2(0, i / 28.0), Vector2(1, i / 28.0)], 0.0008, "3a5f86")
	_words("THE WELL, SECTION", Vector2(0.5, 0.03), 0.046, "ffffff")
	_line([Vector2(0.08, 0.16), Vector2(0.36, 0.16), Vector2(0.36, 1.0)], 0.004, "dce8f2")
	_line([Vector2(0.92, 0.16), Vector2(0.64, 0.16), Vector2(0.64, 1.0)], 0.004, "dce8f2")
	for i: int in 9:
		var y := 0.2 + i * 0.088
		_line([Vector2(0.64, y), Vector2(0.67, y)], 0.003, "dce8f2")
		_words(["0", "10 m", "20 m", "46 m", "120 m", "300 m", "see sheet 2", "see sheet 3", "see sheet 2"][i], Vector2(0.69, y - 0.014), 0.024, "dce8f2", "sign_light", false)
	_line([Vector2(0.38, 0.215), Vector2(0.44, 0.205), Vector2(0.5, 0.215), Vector2(0.56, 0.205), Vector2(0.62, 0.215)], 0.003, "8fd0e8")
	_line([Vector2(0.5, 0.05 + 0.1), Vector2(0.5, 0.34)], 0.002, "dce8f2")
	_oval(Vector2(0.5, 0.37), Vector2(0.05, 0.035), "dce8f2")
	_words("bell", Vector2(0.42, 0.35), 0.024, "dce8f2", "sign_light")
	_words("Measured twice.\nThe second time\nit was further.", Vector2(0.09, 0.62), 0.03, "ffd27a", "hand", false)
