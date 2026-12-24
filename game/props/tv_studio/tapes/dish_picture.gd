class_name DishPicture
extends TapeArt
## What the satellite receiver picks up. The console sets `showing` and `strength`.

## Where each signal is: degrees east of north, and above the horizon.
const SIGNALS: Dictionary[String, Dictionary] = {
	"card": {"at": [-62, 24], "short": "CARD", "title": "A test card, very far off", "log": "Test card. Their star is higher up than ours."},
	"noon": {"at": [-34, 58], "short": "NOON", "title": "Weather, from somewhere at noon", "log": "Weather loop. It is noon there. It says so every hour."},
	"numbers": {"at": [-12, 34], "short": "NUMBERS", "title": "A woman reading numbers", "log": "Numbers. Floors, by the sound of it."},
	"elevator": {"at": [6, 71], "short": "ELEVATOR", "title": "The inside of an elevator", "log": "An elevator, empty. It stops at every floor."},
	"chess": {"at": [27, 44], "short": "CHESS", "title": "A chess game, no players", "log": "Chess. One side is waiting for the other."},
	"stars": {"at": [51, 63], "short": "STARS", "title": "Stars, passing slowly", "log": "Stars. The camera is moving. I think it is coming here."},
	"cook": {"at": [66, 30], "short": "SUPPER", "title": "A cooking program with nobody cooking", "log": "Supper is nearly ready. Table for one."},
	"tower": {"at": [38, 12], "short": "TOWER", "title": "A tall building at dusk", "log": "A tower with one window lit. Forty-sixth floor, north side."},
}
const WIDTH := 7.5 # How many degrees off a signal can still be heard.
const MOVES: Array[String] = ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5", "c2c3", "g8f6", "d2d3", "d7d6", "e1g1", "e8g8", "b1d2", "a7a6", "c4b3", "c5a7",
		"h2h3", "h7h6", "f1e1", "f8e8", "d2f1", "c8e6", "b3e6", "e8e6"]
const PACE := 3.5
const NUMBERS: Array[String] = ["4 5", "4 6", "3 0", "5 9", "4 5", "1 3", "4 5", "0 0"]

var showing := ""
var strength := 0.0


static func strength_at(id: String, bearing: float, height: float) -> float:
	var at: Array = SIGNALS[id].at
	var away := Vector2((bearing - at[0]) * cos(deg_to_rad(height)), height - at[1]).length()
	return smoothstep(WIDTH, 1.2, away)


func _draw() -> void:
	fill(INK)
	if strength > 0.02:
		var roll := (1.0 - strength) * 40.0
		draw_set_transform(Vector2(sin(clock * 21.0) * roll * 0.4, sin(clock * 3.0) * roll))
		match showing:
			"card": _card()
			"noon": _noon()
			"numbers": _numbers()
			"elevator": _elevator()
			"chess": _chess()
			"stars": _stars()
			"cook": _cook()
			"tower": _tower()
		draw_set_transform(Vector2.ZERO)
	snow(lerpf(1.0, 0.05, smoothstep(0.05, 0.95, strength)))


func _card() -> void:
	fill(Color("#8a9088"))
	for i: int in 13:
		draw_line(Vector2(i * 40, 0), Vector2(i * 40, 270), Color("#c8ccc0"), 1.5)
		draw_line(Vector2(0, i * 40 - 5), Vector2(480, i * 40 - 5), Color("#c8ccc0"), 1.5)
	draw_circle(Vector2(240, 135), 112, Color("#c8ccc0"))
	const BANDS: Array[Color] = [Color("#d8d0a0"), Color("#80a8a8"), Color("#809868"), Color("#a07890"), Color("#a06050"), Color("#505880")]
	for i: int in 6:
		draw_rect(Rect2(144 + i * 32, 72, 32, 56), BANDS[i])
	draw_rect(Rect2(138, 128, 204, 34), INK)
	words("MERIDIAN", Vector2(240, 153), 24, CREAM, "sign")
	for i: int in 24:
		draw_rect(Rect2(150 + i * 7.5, 168, 1.0 + (24 - i) * 0.2, 30), INK)
	draw_circle(Vector2(240, 52), 11, ORANGE)
	words("PLEASE REPLY", Vector2(240, 220), 15, INK, "sign")


func _noon() -> void:
	blend(FRAME, [Color("#58a8e0"), Color("#c8e4f0")])
	draw_colored_polygon([Vector2(60, 90), Vector2(170, 60), Vector2(290, 84), Vector2(400, 66), Vector2(426, 150), Vector2(330, 206), Vector2(190, 192), Vector2(80, 180)], Color("#c8b870"))
	const TOWNS: Array[Array] = [["ANSEL", 130, 104], ["PORT DARIO", 236, 142], ["LOWER VANE", 350, 116], ["SAINT OLL", 176, 172]]
	for i: int in TOWNS.size():
		var at := Vector2(TOWNS[i][1], TOWNS[i][2])
		draw_circle(at, 10, Color("#ffd840"))
		for ray: int in 8:
			var way := Vector2.RIGHT.rotated(TAU * ray / 8.0 + clock * 0.4)
			draw_line(at + way * 13, at + way * 18, Color("#ffd840"), 2)
		words(TOWNS[i][0], at + Vector2(0, 30), 11, INK, "sign")
	draw_rect(Rect2(0, 222, 480, 48), Color("#1c5a88"))
	words("NOON. CLEAR.", Vector2(110, 252), 20, Color.WHITE, "bold")
	words("NEXT HOUR: NOON", Vector2(350, 252), 16, Color("#ffe890"), "bold")
	dial(Vector2(440, 34), 22, 12, 0.0, Color.WHITE)


func _numbers() -> void:
	fill(Color("#0e1a14"))
	for i: int in 48:
		var high := 12.0 + 60.0 * absf(sin(clock * 7.0 + i * 0.7)) * absf(sin(clock * 0.9 + i * 0.13))
		draw_rect(Rect2(i * 10 + 1, 78 - high / 2.0, 7, high), Color("#3a7a54"))
	words(NUMBERS[int(clock / 3.0) % NUMBERS.size()], Vector2(240, 196), 74, Color("#b8ffd0"), "terminal")
	words("GROUP %d" % (45 + int(clock / 24.0)), Vector2(240, 242), 16, Color("#5aa878"), "terminal")


func _elevator() -> void:
	fill(Color("#584a3a"))
	draw_colored_polygon([Vector2(0, 0), Vector2(130, 40), Vector2(130, 214), Vector2(0, 270)], Color("#6a5844"))
	draw_colored_polygon([Vector2(480, 0), Vector2(350, 40), Vector2(350, 214), Vector2(480, 270)], Color("#4e4234"))
	draw_colored_polygon([Vector2(0, 0), Vector2(480, 0), Vector2(350, 40), Vector2(130, 40)], Color("#c8bc98"))
	draw_colored_polygon([Vector2(0, 270), Vector2(480, 270), Vector2(350, 214), Vector2(130, 214)], Color("#2e2822"))
	var span := fmod(clock, 9.0)
	var open := smoothstep(4.0, 5.0, span) * (1.0 - smoothstep(7.4, 8.4, span))
	draw_rect(Rect2(150, 56, 180, 158), Color("#f0e0b0") if open > 0.0 else INK)
	if open > 0.0:
		draw_rect(Rect2(170, 150, 140, 64), Color("#a89468"))
	for side: float in [0.0, 1.0]:
		var wide := 90.0 * (1.0 - open)
		draw_rect(Rect2(150 if side == 0.0 else 330 - wide, 56, wide, 158), Color("#8a8478"))
	draw_rect(Rect2(214, 18, 52, 20), INK)
	words(str(30 + int(clock / 9.0) % 17), Vector2(240, 34), 17, Color("#ff8a3a"), "terminal")
	draw_rect(Rect2(376, 104, 24, 60), Color("#b8a880"))
	for i: int in 10:
		draw_circle(Vector2(382 + (i % 2) * 12, 112 + (i / 2) * 11), 3, Color("#fff0b0") if i == int(clock / 9.0) % 10 else Color("#6a6048"))


func _chess() -> void:
	fill(Color("#2a2018"))
	var pieces := _board_after(mini(int(clock / PACE) % (MOVES.size() + 12), MOVES.size()))
	const SIDE := 29.0
	var corner := Vector2(124, 14)
	for y: int in 8:
		for x: int in 8:
			var cell := Rect2(corner + Vector2(x, y) * SIDE, Vector2.ONE * SIDE)
			draw_rect(cell, Color("#d8c8a0") if (x + y) % 2 == 0 else Color("#7a5638"))
			var piece: String = pieces[y * 8 + x]
			if piece == ".":
				continue
			var white := piece == piece.to_upper()
			draw_circle(cell.get_center() + Vector2(1, 2), 11, Color(0, 0, 0, 0.35))
			draw_circle(cell.get_center(), 11, CREAM if white else INK)
			draw_arc(cell.get_center(), 11, 0, TAU, 24, INK if white else CREAM, 1.2)
			words(piece.to_upper() if piece.to_upper() != "P" else "o", cell.get_center() + Vector2(0, 5.5), 15, INK if white else CREAM, "serif_bold")
	var done := mini(int(clock / PACE) % (MOVES.size() + 12), MOVES.size())
	words("LAST", Vector2(62, 110), 13, MUSTARD, "typed")
	words(MOVES[done - 1] if done > 0 else "-", Vector2(62, 134), 22, CREAM, "typed")
	words("TO MOVE", Vector2(420, 110), 13, MUSTARD, "typed")
	words("YOU" if done == MOVES.size() else "WHITE" if done % 2 == 0 else "BLACK", Vector2(420, 134), 20, CREAM, "typed")


static func _board_after(count: int) -> Array[String]:
	var cells: Array[String] = []
	for row: String in ["rnbqkbnr", "pppppppp", "........", "........", "........", "........", "PPPPPPPP", "RNBQKBNR"]:
		for letter: String in row:
			cells.append(letter)
	for i: int in count:
		var move := MOVES[i]
		_move(cells, move)
		if move == "e1g1":
			_move(cells, "h1f1")
		elif move == "e8g8":
			_move(cells, "h8f8")
	return cells


static func _move(cells: Array[String], move: String) -> void:
	var from := (8 - move[1].to_int()) * 8 + move.unicode_at(0) - 97
	var to := (8 - move[3].to_int()) * 8 + move.unicode_at(2) - 97
	cells[to] = cells[from]
	cells[from] = "."


func _stars() -> void:
	fill(Color("#020308"))
	for i: int in 150:
		var depth := fposmod(float(i * 37 % 150) / 150.0 - clock * 0.018, 1.0)
		var way := Vector2.RIGHT.rotated(i * 2.399) * (20.0 + float(i * 53 % 97) * 1.4)
		var at := Vector2(240, 135) + way / maxf(depth, 0.06)
		if FRAME.has_point(at):
			draw_circle(at, lerpf(2.2, 0.4, depth), Color(0.9, 0.93, 1.0, 1.0 - depth * 0.8))
	draw_circle(Vector2(240, 135), 2.5 + 0.6 * sin(clock), ORANGE)


func _cook() -> void:
	fill(Color("#d8b878"))
	for i: int in 13:
		for j: int in 4:
			draw_rect(Rect2(i * 38, j * 38, 36, 36), Color("#e8d0a0") if (i + j) % 2 else Color("#d8a860"))
	draw_rect(Rect2(300, 20, 120, 84), Color("#40567a"))
	draw_rect(Rect2(300, 20, 120, 84), CREAM, false, 5)
	draw_rect(Rect2(0, 170, 480, 100), Color("#8a5a34"))
	draw_rect(Rect2(0, 164, 480, 10), CREAM)
	draw_rect(Rect2(90, 116, 92, 48), Color("#b04a28")) # A pot at a simmer.
	draw_rect(Rect2(78, 124, 116, 6), Color("#7a2f18"))
	var lid := absf(sin(clock * 9.0)) * 2.5
	draw_rect(Rect2(86, 108 - lid, 100, 8), Color("#d06a3a"))
	draw_circle(Vector2(136, 105 - lid), 5, INK)
	for i: int in 6:
		var rise := fposmod(clock * 22.0 + i * 16.0, 96.0)
		draw_circle(Vector2(136 + sin(clock * 1.2 + i * 1.7) * (8 + rise * 0.15), 100 - rise), 7.0 + rise * 0.09, Color(1, 1, 1, 0.22 * (1.0 - rise / 96.0)))
	# A knife goes on chopping by itself.
	var chop := absf(sin(clock * 5.5)) if fmod(clock, 9.0) < 5.0 else 0.0
	draw_rect(Rect2(232, 154, 150, 10), Color("#c89860"))
	for i: int in 7:
		draw_circle(Vector2(250 + i * 8, 150), 5, Color("#e07a2c"))
	draw_colored_polygon([Vector2(300, 148 - chop * 16), Vector2(352, 142 - chop * 22), Vector2(352, 154 - chop * 18), Vector2(304, 153 - chop * 14)], Color("#dfe4e6"))
	draw_rect(Rect2(352, 142 - chop * 22, 36, 9), INK)
	words("NOW STIR", Vector2(240, 226), 24, CREAM, "script")
	words("Serves one. Serves you right.", Vector2(240, 250), 13, CREAM, "serif")


func _tower() -> void:
	blend(FRAME, DUSK)
	skyline(270, 90, Color("#2a2540"), 77, 0.03)
	draw_colored_polygon([Vector2(196, 270), Vector2(206, 40), Vector2(276, 40), Vector2(286, 270)], INK)
	draw_rect(Rect2(238, 12, 4, 30), INK)
	for row: int in 27:
		for column: int in 6:
			draw_rect(Rect2(212 + column * 10, 48 + row * 8, 6, 4), Color("#171a26"))
	var glow := 1.0 if fmod(clock, 13.0) > 0.4 else 0.2 # Somebody passes the lamp.
	draw_rect(Rect2(242, 96, 6, 4), Color(Color("#ffd890"), glow))
	draw_circle(Vector2(245, 98), 8, Color(1.0, 0.75, 0.4, 0.15 * glow))
	words("LIVE", Vector2(446, 26), 15, Color("#ff5a3a"), "bold")
