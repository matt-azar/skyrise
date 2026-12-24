extends Control
## What is on. Drawn a few times a second for all the sets in the shop.

const NAMES: Array[String] = ["Please Stand By", "The Weather", "The Shopping Channel", "Fish", "Late Movie", "Elevator Finals", "Slow Cooking", "Exercise", "Nothing", "Sign Off"]
const SCREEN := Vector2(320, 240)
const CREAM := Color("f2e2cc")

var channel := 0
var clock := 0.0
var _sold := 0


func _draw() -> void:
	match channel:
		0: _bars()
		1: _weather()
		2: _shopping()
		3: _fish()
		4: _movie()
		5: _finals()
		6: _cooking()
		7: _exercise()
		8: _nothing()
		_: _sign_off()


func _text(words: String, x: float, y: float, points: int, tint := CREAM, font := "sign", middle := true) -> void:
	var face := Lettering.font(font)
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(face, Vector2(x - (wide / 2.0 if middle else 0.0), y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)


func _back(tint: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), tint)


func _bars() -> void:
	for i: int in 7:
		draw_rect(Rect2(i * 46, 0, 46, 170), [Color("d0d0d0"), Color("d0c830"), Color("30c0c0"), Color("30b048"), Color("c040a8"), Color("c83030"), Color("3040b0")][i])
	draw_rect(Rect2(0, 170, 320, 70), Color("16161c"))
	draw_circle(SCREEN / 2.0 + Vector2(0, -10), 56, Color("f0ece0"))
	draw_arc(SCREEN / 2.0 + Vector2(0, -10), 56, 0, TAU, 40, Color("16161c"), 4)
	_text("PLEASE", 160, 98, 26, Color("16161c"), "bold")
	_text("STAND BY", 160, 124, 26, Color("16161c"), "bold")
	_text("OR SIT. IT MAKES NO DIFFERENCE.", 160, 212, 18)


func _weather() -> void:
	_back(Color("1f4a7a"))
	draw_rect(Rect2(110, 20, 100, 200), Color("2f6a9a"))
	for i: int in 9: # The building, by floors.
		draw_line(Vector2(110, 40 + i * 20), Vector2(210, 40 + i * 20), Color("1f4a7a"), 2)
	for item: Array in [["PENTHOUSE  71", 34], ["OFFICES  70", 94], ["HERE  70", 134], ["LOBBY  70", 194]]:
		_text(item[0], 160, float(item[1]) + 2, 17)
	var x := fmod(clock * 14.0, 380.0) - 30.0
	for off: Vector2 in [Vector2(-14, 4), Vector2(0, -4), Vector2(14, 3), Vector2(0, 6)]:
		draw_circle(Vector2(x, 72) + off, 13, Color(0.95, 0.95, 0.98, 0.85))
	draw_rect(Rect2(0, 214, 320, 26), Color("d04030"))
	_text("INDOORS: MORE OF THE SAME      CHANCE OF ELEVATOR 40%", 330 - fmod(clock * 34.0, 760.0), 233, 19, CREAM, "sign", false)


func _shopping() -> void:
	_back(Color("6a3a62"))
	draw_circle(Vector2(112, 110), 78 + sin(clock * 2.0) * 2.0, Color("d86c9c"))
	var tilt := sin(clock * 0.9) * 0.5
	draw_set_transform(Vector2(112, 110), tilt)
	draw_line(Vector2(0, -20), Vector2(0, 60), Color("e8e8f0"), 7)
	draw_circle(Vector2(0, -36), 17, Color("e8e8f0"))
	draw_circle(Vector2(0, -34), 12, Color("b8b8c8"))
	draw_set_transform(Vector2.ZERO)
	_text("THE SPOON", 252, 60, 30, Color("f0b040"), "bold")
	_text("Item 57", 252, 82, 18)
	_text("$19.95", 252, 122, 36, CREAM, "bold")
	_text("ONLY %d LEFT" % (4 - int(clock / 9.0) % 4), 252, 152, 20, Color("ff8fc0"))
	draw_rect(Rect2(0, 200, 320, 40), Color("26282e"))
	_text("EACH SPOON SOLD SEPARATELY", 160, 226, 22)


func _fish() -> void:
	_back(Color("0f4a6a"))
	draw_rect(Rect2(0, 0, 320, 60), Color("1a6a8a"))
	draw_rect(Rect2(0, 206, 320, 34), Color("c8a868"))
	for i: int in 6:
		var x := 30.0 + i * 55.0
		var points := PackedVector2Array()
		for k: int in 7:
			points.append(Vector2(x + sin(clock * 1.2 + k * 0.7 + i) * k * 1.6, 212 - k * (12 + i % 3 * 5)))
		draw_polyline(points, Color("2a8a5a"), 5)
	for i: int in 5:
		var way := 1.0 if i % 2 == 0 else -1.0
		var along := fmod(clock * (13.0 + i * 5.0) + i * 83.0, 400.0) - 40.0
		var at := Vector2(along if way > 0.0 else 320.0 - along, 60 + i * 27 + sin(clock + i) * 6.0)
		var tint: Color = [Color("f0a040"), Color("e86080"), Color("f0e070"), Color("80d0e0"), Color("e07040")][i]
		draw_colored_polygon(PackedVector2Array([at + Vector2(-26 * way, -9), at + Vector2(-12 * way, 0), at + Vector2(-26 * way, 9)]), tint)
		draw_set_transform(at, 0.0, Vector2(1.6, 1))
		draw_circle(Vector2.ZERO, 11, tint)
		draw_set_transform(Vector2.ZERO)
		draw_circle(at + Vector2(9 * way, -2), 2.2, Color.BLACK)
	for i: int in 9:
		draw_arc(Vector2(250 + sin(clock * 2 + i) * 4, 200 - fmod(clock * 22 + i * 25, 200)), 2.5 + i % 3, 0, TAU, 10, Color(1, 1, 1, 0.6), 1)


func _movie() -> void:
	_back(Color("585c60"))
	draw_circle(Vector2(236, 62), 22, Color("d8dadc"))
	for i: int in 12:
		var tall := 50 + (i * 37) % 70
		draw_rect(Rect2(i * 28 - 4, 170 - tall, 24, tall), Color(0.12 + (i % 3) * 0.03, 0.12 + (i % 3) * 0.03, 0.13 + (i % 3) * 0.03))
		for k: int in 5:
			if (i * 5 + k * 3) % 4 != 0:
				draw_rect(Rect2(i * 28 + 1 + (k % 2) * 10, 176 - tall + k * 11, 5, 5), Color("c8caca"))
	draw_rect(Rect2(0, 166, 320, 74), Color("141416"))
	var x := 380.0 - fmod(clock * 40.0, 900.0)
	for i: int in 4:
		draw_rect(Rect2(x + i * 74, 150, 70, 22), Color("2c2e32"))
		for k: int in 5:
			draw_rect(Rect2(x + i * 74 + 6 + k * 13, 154, 8, 8), Color("e8e8e0"))
	draw_rect(Rect2(0, 0, 320, 24), Color.BLACK)
	draw_rect(Rect2(0, 216, 320, 24), Color.BLACK)
	var lines: Array[String] = ["You came back.", "I took the stairs.", "How many?", "All of them.", "", "There's nobody here.", "There never was.", "Then who made the coffee?", "", ""]
	_text(lines[int(clock / 3.2) % lines.size()], 160, 208, 21, Color("f4f4ec"))
	draw_line(Vector2(fmod(clock * 91.0, 320.0), 24), Vector2(fmod(clock * 91.0, 320.0), 216), Color(1, 1, 1, 0.2), 1)


func _finals() -> void:
	_back(Color("1f6a4a"))
	_text("ELEVATOR FINALS", 160, 28, 26, Color("f0b040"), "bold")
	for i: int in 4:
		draw_rect(Rect2(40 + i * 64, 44, 48, 150), Color("154a34"))
		var part := clampf(0.5 + 0.5 * sin(clock * (0.31 + i * 0.07) + i * 1.9), 0.0, 1.0)
		var y := 168.0 - part * 122.0
		draw_line(Vector2(64 + i * 64, 44), Vector2(64 + i * 64, y), Color("0c2c20"), 2)
		draw_rect(Rect2(44 + i * 64, y, 40, 24), Color("e8e4da"))
		draw_line(Vector2(64 + i * 64, y), Vector2(64 + i * 64, y + 24), Color("8a8c94"), 1)
		_text(["OTTO", "GRACE", "NO. 4", "YOU"][i], 64 + i * 64, 212, 19)
	_text("LAP %d OF 900" % (int(clock / 7.0) % 900 + 1), 160, 234, 17, Color("f0b040"))


func _cooking() -> void:
	_back(Color("e8b888"))
	for i: int in 8:
		draw_line(Vector2(i * 46, 0), Vector2(i * 46, 150), Color("d8a070"), 3)
	draw_rect(Rect2(0, 150, 320, 90), Color("8a5a40"))
	draw_rect(Rect2(104, 96, 112, 62), Color("c03a30"))
	draw_rect(Rect2(94, 88, 132, 12), Color("a02a24"))
	for i: int in 5:
		var y := 84.0 - fmod(clock * 16.0 + i * 17.0, 80.0)
		draw_circle(Vector2(126 + i * 18 + sin(clock * 1.5 + i) * 7, y), 7 + (84 - y) * 0.1, Color(1, 1, 1, 0.35 * y / 84.0))
	draw_rect(Rect2(30, 176, 260, 44), Color("f8f4e4"))
	var steps: Array[String] = ["Now we wait.", "Still waiting.", "Do not lift the lid.", "You lifted the lid.", "Start again."]
	_text(steps[int(clock / 5.0) % steps.size()], 160, 206, 25, Color("8a2a24"), "serif_bold")


func _exercise() -> void:
	_back(Color("f0b040").lerp(Color("d86c9c"), 0.5 + 0.5 * sin(clock * 3.0)))
	var beat := sin(clock * 5.0)
	for i: int in 3: # A chair, a lamp and a plant keep time.
		var x := 70.0 + i * 90.0
		var hop := absf(sin(clock * 5.0 + i * 0.4)) * 16.0
		draw_set_transform(Vector2(x, 170 - hop), beat * 0.18)
		if i == 0:
			draw_rect(Rect2(-18, -20, 36, 8), Color("4a2246"))
			draw_rect(Rect2(-18, -58, 7, 40), Color("4a2246"))
			draw_rect(Rect2(-18, -14, 5, 24), Color("4a2246"))
			draw_rect(Rect2(13, -14, 5, 24), Color("4a2246"))
		elif i == 1:
			draw_line(Vector2(0, 10), Vector2(0, -44), Color("1f8a86"), 5)
			draw_rect(Rect2(-16, 6, 32, 5), Color("1f8a86"))
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -40), Vector2(22, -40), Vector2(12, -72), Vector2(-12, -72)]), Color("f8f4e4"))
		else:
			draw_rect(Rect2(-13, -14, 26, 24), Color("c0583a"))
			for k: int in 5:
				draw_line(Vector2(0, -14), Vector2((k - 2) * 13, -54 + absf(k - 2) * 7), Color("2a7a4a"), 6)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 186, 320, 54), Color("4a2246"))
	_text(["AND STRETCH", "AND STAND", "AND STRETCH", "AND BE STILL", "GOOD"][int(clock / 2.5) % 5], 160, 222, 32, CREAM, "bold")


func _nothing() -> void:
	seed(int(clock * 12.0))
	for y: int in 40:
		for x: int in 46:
			var v := randf()
			draw_rect(Rect2(x * 7, y * 6, 7, 6), Color(v, v, v * 1.05) * 0.7)
	randomize()
	if fmod(clock, 23.0) > 21.0: # Not quite nothing.
		_text("ARE YOU STILL THERE?", 160, 128, 24, Color(1, 1, 1, 0.55), "terminal")


func _sign_off() -> void:
	_back(Color("101424"))
	for i: int in 40:
		draw_circle(Vector2((i * 97) % 320, (i * 53) % 150), 0.8 + 0.7 * absf(sin(clock + i)), Color.WHITE)
	draw_rect(Rect2(0, 180, 320, 60), Color("080a12"))
	draw_rect(Rect2(140, 70, 40, 112), Color("080a12"))
	draw_rect(Rect2(156, 94, 6, 7), Color("f0b040")) # One window.
	_text("That is all there is.", 160, 214, 25, CREAM, "serif_bold")
	_text("Good night.", 160, 232, 15, CREAM, "serif_bold")
