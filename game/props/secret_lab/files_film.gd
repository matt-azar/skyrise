class_name LabFilesFilm
extends Control
## "You and the Article", a film for new staff, drawn as it plays. The shots and their
## timing are in data/secret_lab/files_film.json. `LabFilesScreen` shows it.

const SIZE := Vector2(640, 480)
const DATA := "res://data/secret_lab/files_film.json"
const K := Color(0.07, 0.07, 0.07)
const D := Color(0.2, 0.2, 0.2)
const M := Color(0.42, 0.42, 0.42)
const L := Color(0.68, 0.68, 0.68)
const W := Color(0.94, 0.94, 0.94)
const ROWS := 3
const SEATS := 4

## {id, line, from, voice, until}: when a shot starts, when it is spoken over, and when it ends.
static var _shots: Array[Dictionary] = []

## Seconds into the film.
var at := 0.0
## The chair the person watching is in, counted as the floor's ids are, or -1 for the best
## chair and -2 for nobody sitting.
var sitting := -2

var _s := 0.0 # Seconds into the shot
var _u := 0.0 # How far through it, 0 to 1


static func shots() -> Array[Dictionary]:
	if _shots.is_empty():
		var time := 0.0
		for shot: Dictionary in Building.read_json(DATA).shots:
			var line := String(shot.get("line", ""))
			var long := float(shot.get("seconds", 0.0))
			if not line.is_empty():
				var path := Voice.RECORDINGS + line + ".ogg"
				long = float(shot.before) + float(shot.after) + ((load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 5.0)
			_shots.append({"id": String(shot.id), "line": line, "from": time, "voice": time + float(shot.get("before", 0.0)), "until": time + long})
			time += long
	return _shots


static func length() -> float:
	return float(shots()[-1].until)


static func shot_at(time: float) -> int:
	var all := shots()
	for i: int in all.size():
		if time < float(all[i].until):
			return i
	return all.size() - 1


func _init() -> void:
	size = SIZE


func show_at(time: float) -> void:
	at = time
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, SIZE), K)
	if at >= length():
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(1, 1, 1)) # No film left in the gate.
		return
	var shot := shots()[shot_at(at)]
	_s = at - float(shot.from)
	_u = _s / (float(shot.until) - float(shot.from))
	call("_shot_" + String(shot.id))


# ---- Parts

func _words(text: String, y: float, points: int, color := W, font := "sign", x := 0.0, wide := SIZE.x) -> void:
	draw_string(Lettering.font(font), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, wide, points, color)


func _fade(from: float, long := 0.5) -> float:
	return clampf((_s - from) / long, 0.0, 1.0)


func _ellipse(middle: Vector2, across: Vector2, color: Color, count := 40) -> void:
	draw_colored_polygon(_oval(middle, across, count), color)


func _oval(middle: Vector2, across: Vector2, count := 40, from := 0.0, to := TAU) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in count:
		var a := lerpf(from, to, float(i) / (count if is_equal_approx(to - from, TAU) else count - 1))
		points.append(middle + Vector2(cos(a) * across.x, sin(a) * across.y))
	return points


func _slope(top: Color, low: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(SIZE.x, 0), SIZE, Vector2(0, SIZE.y)]), PackedColorArray([top, top, low, low]))


## A round fade of light.
func _glow(middle: Vector2, reach: float, strength: float) -> void:
	for i: int in 7:
		draw_circle(middle, reach * (1.0 - i / 7.5), Color(1, 1, 1, strength * 0.16))


## Printed dots, as in a magazine.
func _dots(area: Rect2, color: Color, step := 9.0) -> void:
	var rows := int(area.size.y / step)
	for j: int in rows:
		var r := step * 0.42 * (1.0 - float(j) / rows)
		for i: int in int(area.size.x / step):
			draw_circle(area.position + Vector2((i + 0.5 * (j % 2)) * step, j * step), r, color)


func _lines(points: PackedVector2Array, color: Color, wide := 2.5) -> void:
	draw_polyline(points, color, wide, true)


## Walter, or one of the others: a man made of a few shapes. `reach` is where his near hand is.
func _man(feet: Vector2, tall: float, suit := D, hat := true, reach := Vector2.INF, blink := true) -> void:
	var u := tall / 100.0
	draw_colored_polygon(PackedVector2Array([feet + Vector2(-13, -42) * u, feet + Vector2(-3, 0) * u, feet + Vector2(-12, 0) * u, feet + Vector2(-16, -42) * u]), suit.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([feet + Vector2(2, -42) * u, feet + Vector2(14, -42) * u, feet + Vector2(13, 0) * u, feet + Vector2(4, 0) * u]), suit.darkened(0.25))
	for x: float in [-10.0, 9.0]:
		_ellipse(feet + Vector2(x + 2, -1) * u, Vector2(8, 3) * u, K, 12)
	draw_colored_polygon(PackedVector2Array([feet + Vector2(-19, -76) * u, feet + Vector2(19, -76) * u, feet + Vector2(15, -36) * u, feet + Vector2(-17, -36) * u]), suit)
	draw_colored_polygon(PackedVector2Array([feet + Vector2(-5, -76) * u, feet + Vector2(7, -76) * u, feet + Vector2(1, -58) * u]), W)
	draw_colored_polygon(PackedVector2Array([feet + Vector2(-1, -75) * u, feet + Vector2(3, -75) * u, feet + Vector2(3.5, -60) * u, feet + Vector2(1, -56) * u, feet + Vector2(-1.5, -60) * u]), K)
	var head := feet + Vector2(1, -87) * u
	_ellipse(head, Vector2(9, 11) * u, W, 24)
	_ellipse(head + Vector2(10, 1) * u, Vector2(4, 2.4) * u, W, 12) # His nose goes first.
	var shut := blink and fmod(_s, 2.7) < 0.14
	if shut:
		draw_line(head + Vector2(1, -2) * u, head + Vector2(6, -2) * u, K, 1.4 * u)
	else:
		draw_circle(head + Vector2(4, -2) * u, 1.5 * u, K)
	draw_line(head + Vector2(3, 6) * u, head + Vector2(8, 5.4) * u, K, 1.1 * u)
	if hat:
		_ellipse(head + Vector2(0, -8) * u, Vector2(16, 2.8) * u, K, 20)
		draw_colored_polygon(PackedVector2Array([head + Vector2(-9, -8) * u, head + Vector2(-8, -19) * u, head + Vector2(0, -17) * u, head + Vector2(8, -19.5) * u, head + Vector2(9, -8) * u]), K)
		draw_line(head + Vector2(-9, -10) * u, head + Vector2(9, -10) * u, L, 1.6 * u)
	var shoulder := feet + Vector2(-13, -71) * u
	var hand := reach if reach.is_finite() else feet + Vector2(-19, -36) * u
	var elbow := (shoulder + hand) / 2.0 + Vector2(-7, 7) * u
	draw_polyline(PackedVector2Array([shoulder, elbow, hand]), suit.lightened(0.14), 7.0 * u, true)
	draw_circle(elbow, 3.5 * u, suit.lightened(0.14))
	draw_circle(hand, 3.8 * u, W)


## The Article, `wide` dots across, standing on its legs, with its door open.
func _article(middle: Vector2, wide: float, light := 1.0, open := true) -> void:
	var u := wide / 200.0
	for x: float in [-52.0, 0.0, 52.0]:
		draw_line(middle + Vector2(x * 0.7, 12) * u, middle + Vector2(x, 44) * u, M, 3.0 * u, true)
		_ellipse(middle + Vector2(x, 45) * u, Vector2(8, 2.4) * u, M, 12)
	draw_colored_polygon(_oval(middle, Vector2(100, 20) * u, 40, 0, PI), L.darkened(0.45))
	draw_colored_polygon(_oval(middle, Vector2(100, 26) * u, 40, PI, TAU), L)
	draw_colored_polygon(_oval(middle + Vector2(-8, -4) * u, Vector2(74, 17) * u, 30, PI, TAU), L.lightened(0.45))
	draw_colored_polygon(_oval(middle + Vector2(0, -20) * u, Vector2(32, 13) * u, 24, PI, TAU), L.lightened(0.2))
	draw_line(middle + Vector2(-100, 0) * u, middle + Vector2(100, 0) * u, D, 1.6 * u, true)
	if open:
		draw_colored_polygon(PackedVector2Array([middle + Vector2(-9, 8) * u, middle + Vector2(9, 8) * u, middle + Vector2(15, 45) * u, middle + Vector2(-15, 45) * u]), L.lightened(0.2))
		draw_rect(Rect2(middle + Vector2(-8, -11) * u, Vector2(16, 20) * u), Color(1, 1, 1))
		_glow(middle + Vector2(0, 4) * u, 34 * u * (1.0 + 0.04 * sin(_s * 5.0)), light)


## A folding chair, from behind or from the front.
func _chair(feet: Vector2, tall: float, color: Color, front := false) -> void:
	var u := tall / 40.0
	for x: float in [-9.0, 9.0]:
		_lines(PackedVector2Array([feet + Vector2(x * 1.1, 0) * u, feet + Vector2(x, -20) * u, feet + Vector2(x * 0.92, -40) * u]), color, 1.6 * u)
	draw_rect(Rect2(feet + Vector2(-9, -39) * u, Vector2(18, 9) * u), color)
	draw_colored_polygon(PackedVector2Array([feet + Vector2(-9, -20) * u, feet + Vector2(9, -20) * u, feet + Vector2(11, -14 if front else -23) * u, feet + Vector2(-11, -14 if front else -23) * u]), color.lightened(0.15))


## Somebody, or the light that comes round the edge of somebody.
func _somebody(seat: Vector2, u: float, strength: float) -> void:
	var edge := PackedVector2Array()
	edge.append_array(_oval(seat + Vector2(0, -50) * u, Vector2(8, 10) * u, 18, PI * 0.8, PI * 2.2))
	edge.append_array(PackedVector2Array([seat + Vector2(17, -33) * u, seat + Vector2(19, -14) * u]))
	edge.insert(0, seat + Vector2(-17, -33) * u)
	edge.insert(0, seat + Vector2(-19, -14) * u)
	draw_colored_polygon(edge, Color(K, 0.9 * strength))
	draw_polyline(edge, Color(1, 1, 1, 0.75 * strength), 1.6, true)


func _cross(middle: Vector2, reach: float, grown: float) -> void:
	if grown <= 0.0:
		return
	var r := reach * (1.6 - 0.6 * minf(grown, 1.0))
	for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		draw_line(middle - way * r, middle + way * r, K, 15)
		draw_line(middle - way * r, middle + way * r, W, 8)


# ---- Shots

func _shot_leader() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), M)
	var middle := SIZE / 2
	var turn := fmod(_s, 1.2) / 1.2
	if turn > 0.01:
		var wedge := PackedVector2Array([middle])
		for i: int in 25:
			var a := -PI / 2 + TAU * turn * i / 24.0
			wedge.append(middle + Vector2(cos(a), sin(a)) * 420)
		if wedge.size() > 2 and turn < 0.98:
			draw_colored_polygon(wedge, D)
	for r: float in [190.0, 168.0]:
		draw_arc(middle, r, 0, TAU, 60, W, 4, true)
	draw_line(Vector2(0, middle.y), Vector2(SIZE.x, middle.y), K, 2)
	draw_line(Vector2(middle.x, 0), Vector2(middle.x, SIZE.y), K, 2)
	_words(str(3 - mini(int(_s / 1.2), 2)), middle.y + 74, 210, W, "bold")


func _shot_title() -> void:
	_slope(M, D)
	var middle := Vector2(320, 210)
	for i: int in 12:
		var a := i * TAU / 12.0 + _s * 0.06
		draw_colored_polygon(PackedVector2Array([middle, middle + Vector2(cos(a), sin(a)) * 600, middle + Vector2(cos(a + 0.26), sin(a + 0.26)) * 600]), Color(1, 1, 1, 0.07))
	_dots(Rect2(0, 0, 640, 200), Color(0, 0, 0, 0.12))
	if _s < 2.0:
		_words("WEIGHTS AND MEASURES, ANNEX", 220, 38, Color(W, _fade(0.2)), "sign")
		_words("presents", 268, 34, Color(W, _fade(0.5)), "script")
		return
	_article(Vector2(320, 118), 190, 0.6)
	draw_rect(Rect2(60, 208, 520, 150), K)
	draw_rect(Rect2(68, 216, 504, 134), W, false, 2.5)
	_words("YOU AND", 262, 40, L, "bold")
	_words("THE ARTICLE", 330, 66, W, "bold")
	_words("A film for new staff", 410, 34, Color(W, _fade(3.0)), "script")


func _shot_walter() -> void:
	_slope(L, M)
	_dots(Rect2(0, 0, 640, 260), Color(1, 1, 1, 0.22))
	draw_rect(Rect2(0, 372, 640, 108), D)
	for i: int in 3: # Pictures of nothing much, hung straight
		draw_rect(Rect2(40 + i * 66, 90, 48, 62), W)
		draw_rect(Rect2(46 + i * 66, 96, 36, 50), M)
	_man(Vector2(330, 420), 250, D, true, Vector2(266, 306))
	draw_rect(Rect2(170, 312, 330, 16), K)
	draw_rect(Rect2(182, 328, 306, 100), D.lightened(0.12))
	draw_rect(Rect2(214, 296, 70, 16), W) # Forms
	draw_rect(Rect2(218, 282, 70, 14), L.lightened(0.2))
	draw_rect(Rect2(212, 270, 70, 12), W)
	if _s > 3.4:
		var up := _fade(3.4, 0.3)
		var bubble := Vector2(476, 128)
		for i: int in 3:
			draw_circle(Vector2(384, 196).lerp(bubble, 0.2 + i * 0.16), 4.0 + i * 3.0, Color(W, up))
		_ellipse(bubble, Vector2(66, 54) * (0.7 + 0.3 * up), Color(W, up))
		_words("?", 158, 88, Color(K, up), "bold", 410, 132)
	if _s > 5.0:
		_cross(Vector2(476, 128), 46, _fade(5.0, 0.12))


func _shot_article() -> void:
	_slope(K, D)
	draw_colored_polygon(PackedVector2Array([Vector2(280, 0), Vector2(360, 0), Vector2(610, 400), Vector2(30, 400)]), Color(1, 1, 1, 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(300, 0), Vector2(340, 0), Vector2(520, 400), Vector2(120, 400)]), Color(1, 1, 1, 0.1))
	_ellipse(Vector2(320, 392), Vector2(290, 34), M)
	_article(Vector2(320, 292), 330 + 60 * _u, 1.0)
	_man(Vector2(82, 424), 118, K.lightened(0.1), true, Vector2(66, 366))
	_man(Vector2(566, 430), 122, K.lightened(0.1))
	draw_rect(Rect2(0, 0, 640, 26), K)
	_words("THE ARTICLE", 78, 46, Color(W, _fade(1.2)), "sign")


func _shot_polish() -> void:
	_slope(M, D)
	var hull := _oval(Vector2(320, 560), Vector2(470, 330), 50, PI, TAU)
	draw_colored_polygon(hull, L)
	draw_colored_polygon(_oval(Vector2(300, 566), Vector2(400, 290), 50, PI * 1.08, PI * 1.8), L.lightened(0.35))
	for i: int in 9:
		var a := PI * (1.12 + i * 0.095)
		draw_circle(Vector2(320, 560) + Vector2(cos(a) * 446, sin(a) * 306), 3, M)
	var rub := Vector2(sin(_s * 5.0) * 34, cos(_s * 5.0) * 10)
	var cloth := Vector2(210, 268) + rub
	_man(Vector2(112, 430), 250, D, true, cloth)
	draw_colored_polygon(PackedVector2Array([cloth + Vector2(-18, -8), cloth + Vector2(16, -13), cloth + Vector2(26, 8), cloth + Vector2(4, 16), cloth + Vector2(-22, 11)]), W)
	var from := _fade(3.6, 0.8) # Another cloth, with nobody on the end of it
	if from > 0.0:
		var late := Vector2(-sin(_s * 5.0 - 0.7) * 34, cos(_s * 5.0 - 0.7) * 10)
		var other := Vector2(452, 262) + late
		draw_colored_polygon(PackedVector2Array([other + Vector2(-18, -8), other + Vector2(16, -13), other + Vector2(26, 8), other + Vector2(4, 16), other + Vector2(-22, 11)]), Color(W, from))
	if _s < 2.6:
		_cross(Vector2(320, 120), 40, _fade(0.3, 0.15))
	for i: int in 2:
		var spark := 10.0 + 9.0 * absf(sin(_s * 3.0 + i * 2.0))
		var place: Vector2 = [Vector2(330, 246), Vector2(392, 262)][i]
		draw_line(place - Vector2(spark, 0), place + Vector2(spark, 0), Color.WHITE, 2)
		draw_line(place - Vector2(0, spark), place + Vector2(0, spark), Color.WHITE, 2)


func _shot_measure() -> void:
	_slope(L, L.darkened(0.2))
	for i: int in 2:
		var left := 24.0 + i * 304.0
		var on := _fade(0.6 + i * 1.7, 0.3)
		draw_rect(Rect2(left, 40, 288, 390), Color(W, 0.35 + 0.65 * on))
		draw_rect(Rect2(left, 40, 288, 52), Color(K, 0.4 + 0.6 * on))
		_words(["MONDAY", "FRIDAY"][i], 78, 32, W, "sign", left, 288)
		if on <= 0.0:
			continue
		var wide := 210.0 + i * 24.0
		_article(Vector2(left + 144, 200), wide, 0.4)
		var y := 278.0
		draw_line(Vector2(left + 144 - wide / 2, y), Vector2(left + 144 + wide / 2, y), K, 3)
		for k: int in 17:
			draw_line(Vector2(left + 144 - wide / 2 + wide * k / 16.0, y), Vector2(left + 144 - wide / 2 + wide * k / 16.0, y + (12 if k % 4 == 0 else 7)), K, 2)
		_words(["31 ft 6 in", "31 ft 6 in, happier"][i], 336, 34 if i == 0 else 27, K, "typed", left, 288)
	if _s > 5.0:
		draw_rect(Rect2(110, 362, 420, 54), K)
		_words("DO NOT COMPARE THEM", 400, 34, W, "sign")


func _shot_porch() -> void:
	_slope(Color(0.05, 0.05, 0.05), Color(0.16, 0.16, 0.16))
	for i: int in 34:
		draw_circle(Vector2(fmod(i * 137.5, 640), fmod(i * 61.8, 210)), 1.0 + (i % 3) * 0.5, Color(1, 1, 1, 0.5 + 0.3 * sin(_s * 2.0 + i)))
	draw_circle(Vector2(540, 74), 26, W)
	draw_circle(Vector2(551, 68), 24, Color(0.07, 0.07, 0.07))
	for house: Array in [[-20.0, 0.8, false], [150.0, 0.85, false], [470.0, 0.86, false], [600.0, 0.8, false]]:
		_house(Vector2(house[0], 372), house[1], false)
	draw_rect(Rect2(0, 372, 640, 108), Color(0.1, 0.1, 0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(312, 372), Vector2(340, 372), Vector2(430, 480), Vector2(210, 480)]), Color(0.32, 0.32, 0.32))
	_house(Vector2(322, 374), 1.25, _s > 1.6)
	if _s > 4.3:
		_words("PROJECT PORCHLIGHT", 446, 36, Color(W, _fade(4.3)), "sign")


func _house(foot: Vector2, u: float, lit: bool) -> void:
	var wall := Color(0.13, 0.13, 0.13) if not lit else Color(0.24, 0.24, 0.24)
	draw_rect(Rect2(foot + Vector2(-60, -88) * u, Vector2(120, 88) * u), wall)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-72, -86) * u, foot + Vector2(0, -142) * u, foot + Vector2(72, -86) * u]), wall.darkened(0.35))
	for x: float in [-44.0, 22.0]:
		draw_rect(Rect2(foot + Vector2(x, -66) * u, Vector2(22, 26) * u), K)
	draw_rect(Rect2(foot + Vector2(-11, -44) * u, Vector2(20, 44) * u), K if not lit else Color(0.5, 0.5, 0.5))
	if lit:
		var bulb := foot + Vector2(17, -50) * u
		_glow(bulb, 118 * u * (1.0 + 0.015 * sin(_s * 11.0)), 0.8)
		draw_circle(bulb, 4.5 * u, Color.WHITE)
		for i: int in 3: # Moths
			var a := _s * (2.4 + i * 0.7) + i * 2.0
			draw_circle(bulb + Vector2(cos(a) * (13 + i * 4), sin(a * 1.3) * 9) * u, 1.8, W)


func _shot_ready() -> void:
	_slope(L, M)
	if _s < 5.0:
		var count := 1 if _s < 2.4 else clampi(int((_s - 2.4) * 28.0), 1, 40)
		if count == 1:
			_ellipse(Vector2(320, 392), Vector2(120, 16), D)
			_chair(Vector2(320, 392), 250, K, true)
		else:
			for i: int in count:
				_chair(Vector2(62 + (i % 8) * 74, 128 + i / 8 * 76), 60, K if (i * 5) % 7 else W, true)
		return
	draw_rect(Rect2(80, 110, 480, 270), D)
	draw_rect(Rect2(80, 110, 480, 270), K, false, 6)
	for i: int in 24:
		var place := Vector2(128 + (i % 8) * 55, 168 + i / 8 * 74)
		var down := fmod(_s * 3.0 + i * 0.37, 3.0) < 0.5
		draw_circle(place + Vector2(0, 5), 20, K)
		draw_circle(place + Vector2(0, 5 if down else 0), 18, Color.WHITE if down else L)
	_words("BUTTONS (24)", 430, 32, K, "typed")


func _shot_rules() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), D)
	for i: int in 3:
		var left := 16.0 + i * 206.0
		draw_rect(Rect2(left, 66, 196, 316), [L, L.lightened(0.15), L][i])
		_dots(Rect2(left, 66, 196, 110), Color(0, 0, 0, 0.12), 10)
		var feet := Vector2(left + 98, 362)
		var reach: Vector2 = [Vector2(left + 58, 134 + 12 * sin(_s * 9.0)), Vector2(left + 88, 152), Vector2(left + 30, 238)][i]
		_man(feet, 236, D, i != 0, reach)
		if i == 2:
			_pie(Vector2(left + 34, 222), 28)
		_words(["WAVE", "SALUTE", "PIE"][i], 424, 34, W, "sign", left, 196)
		_cross(Vector2(left + 98, 214), 70, _fade([1.7, 2.7, 4.2][i], 0.12))


func _pie(at_: Vector2, r: float) -> void:
	_ellipse(at_ + Vector2(0, r * 0.25), Vector2(r * 1.2, r * 0.3), K, 20)
	draw_colored_polygon(_oval(at_ + Vector2(0, r * 0.15), Vector2(r, r * 0.55), 20, PI, TAU), W)
	for i: int in 3:
		var x := (i - 1) * r * 0.45
		_lines(PackedVector2Array([at_ + Vector2(x, -r * 0.5), at_ + Vector2(x + 4 * sin(_s * 4.0 + i), -r * 0.85), at_ + Vector2(x, -r * 1.2)]), W, 2)


func _shot_home() -> void:
	_slope(Color(0.12, 0.12, 0.12), Color(0.3, 0.3, 0.3))
	draw_rect(Rect2(150, 60, 340, 340), K)
	for i: int in 48:
		var out := 0.7 + fmod(i * 0.618, 1.0) * 4.4
		var lit := _s < out
		draw_rect(Rect2(170 + (i % 8) * 38, 78 + i / 8 * 42, 24, 26), Color(0.95, 0.95, 0.95) if lit else Color(0.13, 0.13, 0.13))
	draw_rect(Rect2(296, 340, 48, 60), Color.WHITE)
	_glow(Vector2(320, 370), 80, 0.7)
	draw_rect(Rect2(0, 400, 640, 80), D)
	draw_colored_polygon(PackedVector2Array([Vector2(296, 400), Vector2(344, 400), Vector2(380, 480), Vector2(260, 480)]), Color(1, 1, 1, 0.55))
	for i: int in 7:
		var x := 340.0 + maxf(0.0, _s * 62.0 - i * 40.0)
		if _s * 62.0 > i * 40.0:
			_man(Vector2(x, 446 + (i % 2) * 6 - absf(sin(_s * 7.0 + i)) * 3), 74, Color(0.1, 0.1, 0.1), true, Vector2.INF, false)


func _shot_card() -> void:
	if _s < 0.16:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color.WHITE)
		return
	if _s < 0.5:
		_words("REEL 4 HEAD", 250, 60, L, "hand")
		return
	_words("LAST REEL", 200, 40, Color(L, _fade(0.7)), "typed")
	_words("For the Visitor", 280, 66, Color(W, _fade(1.3)), "script")


func _shot_hello() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(290, 0), Vector2(350, 0), Vector2(470, 398), Vector2(170, 398)]), Color(1, 1, 1, 0.1))
	_ellipse(Vector2(320, 398), Vector2(150, 24), M)
	_ellipse(Vector2(320, 398), Vector2(104, 15), L)
	_chair(Vector2(320, 400), 170 + 26 * _u, Color(0.16, 0.16, 0.16), true)


## An elevator nobody is in. `open` runs from 0 to 1.
func _elevator(open: float, light: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.2, 0.2, 0.2))
	draw_rect(Rect2(0, 400, 640, 80), Color(0.12, 0.12, 0.12))
	draw_rect(Rect2(196, 92, 248, 312), Color(0.09, 0.09, 0.09))
	draw_rect(Rect2(212, 106, 216, 298), Color(light, light, light) * 0.86)
	draw_colored_polygon(PackedVector2Array([Vector2(212, 404), Vector2(428, 404), Vector2(392, 372), Vector2(248, 372)]), Color(light, light, light) * 0.5)
	draw_rect(Rect2(248, 120, 144, 252), Color(light, light, light))
	draw_rect(Rect2(256, 250, 128, 5), Color(0.4, 0.4, 0.4) * light)
	for side: float in [-1.0, 1.0]:
		var x := 320.0 + side * 54.0 + side * 104.0 * open
		var door := Rect2(x - 54, 106, 108, 298).intersection(Rect2(212, 106, 216, 298))
		if door.size.x > 0.5:
			draw_rect(door, Color(0.4, 0.4, 0.4))
			draw_rect(door, Color(0.1, 0.1, 0.1), false, 2)
	if open > 0.02:
		draw_colored_polygon(PackedVector2Array([Vector2(320 - 108 * open, 404), Vector2(320 + 108 * open, 404), Vector2(320 + 190 * open, 480), Vector2(320 - 190 * open, 480)]), Color(1, 1, 1, 0.35 * light))
	draw_arc(Vector2(320, 88), 44, PI, TAU, 24, W, 3, true)


func _shot_elevator() -> void:
	_elevator(smoothstep(0.0, 1.0, _fade(2.2, 2.6)), 1.0)
	var a := lerpf(PI * 1.04, PI * 1.62, smoothstep(0.0, 1.0, _fade(0.0, 2.2)))
	draw_line(Vector2(320, 88), Vector2(320, 88) + Vector2(cos(a), sin(a)) * 38, W, 4, true)
	_words("51", 34, 30, Color(W, _fade(2.2, 0.2)), "sign")


## The briefing room from the back, with this picture on its screen, and so on.
func _room_from_behind(depth: int, near: Transform2D) -> void:
	draw_set_transform_matrix(near)
	draw_rect(Rect2(0, 0, 640, 480), Color(0.13, 0.13, 0.13))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 480), Vector2(120, 320), Vector2(520, 320), Vector2(640, 480)]), Color(0.24, 0.24, 0.24))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(120, 60), Vector2(520, 60), Vector2(640, 0)]), Color(0.08, 0.08, 0.08))
	draw_rect(Rect2(120, 60, 400, 260), Color(0.17, 0.17, 0.17))
	var screen := Rect2(220, 92, 200, 150)
	draw_rect(screen.grow(5), K)
	draw_rect(screen, W)
	if depth > 0:
		_room_from_behind(depth - 1, near * Transform2D(0.0, Vector2.ONE * screen.size.x / 640.0, 0.0, screen.position))
		draw_set_transform_matrix(near)
	var best := sitting if sitting >= 0 else 1
	for row: int in ROWS:
		var big := 58.0 + row * 24.0
		for i: int in SEATS:
			var feet := Vector2(320 + [-1.95, -1.05, 1.05, 1.95][i] * (62 + row * 24), 340 + row * 52)
			if sitting != -2 and row * SEATS + i == best:
				_somebody(feet, big / 40.0, clampf(_u * 1.8 - 0.2, 0.0, 1.0))
			_chair(feet, big, Color(0.09, 0.09, 0.09))
	if sitting == -2:
		_somebody(Vector2(320, 512), 3.0, clampf(_u * 1.8 - 0.2, 0.0, 1.0))


func _shot_room() -> void:
	var grow := lerpf(1.0, 1.5, smoothstep(0.0, 1.0, _u))
	_room_from_behind(3, Transform2D(0.0, Vector2.ONE * grow, 0.0, Vector2(320, 167) * (1.0 - grow)))
	draw_set_transform(Vector2.ZERO)


## The same room from the screen, looking back at the projector.
func _shot_nobody() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(110, 90, 420, 230), Color(0.15, 0.15, 0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 480), Vector2(110, 320), Vector2(530, 320), Vector2(640, 480)]), Color(0.2, 0.2, 0.2))
	# A door at the back, which was shut
	var ajar := smoothstep(0.0, 1.0, _fade(3.4, 4.0))
	draw_rect(Rect2(440, 178, 58, 142), K)
	draw_rect(Rect2(440, 178, 58, 142), Color(0.34, 0.34, 0.34).lerp(Color(0.95, 0.95, 0.95), minf(ajar * 3.0, 1.0)))
	draw_rect(Rect2(440, 178, 58 - 24 * ajar, 142), Color(0.27, 0.27, 0.27))
	draw_circle(Vector2(490 - 24 * ajar, 252), 2.5, L)
	for row: int in ROWS:
		var big := 54.0 + row * 24.0
		for i: int in SEATS:
			_chair(Vector2(320 + [-1.95, -1.05, 1.05, 1.95][i] * (56 + row * 26), 336 + row * 54), big, Color(0.05, 0.05, 0.05), true)
	var lens := Vector2(320, 262)
	var flick := 1.0 + 0.1 * sin(_s * 40.0)
	draw_colored_polygon(PackedVector2Array([lens, Vector2(-300, -240), Vector2(940, -240)]), Color(1, 1, 1, 0.05))
	draw_colored_polygon(PackedVector2Array([lens, Vector2(-300, 720), Vector2(940, 720)]), Color(1, 1, 1, 0.035))
	_glow(lens, 120 * flick, 0.8)
	draw_circle(lens, 11 * flick, Color.WHITE)


func _shot_time() -> void:
	_slope(Color(0.1, 0.1, 0.1), Color(0.2, 0.2, 0.2))
	for i: int in 9:
		draw_rect(Rect2(0, i * 56, 640, 50), Color(0.17, 0.17, 0.17))
	draw_rect(Rect2(400, 40, 240, 440), Color(0.26, 0.26, 0.26))
	draw_rect(Rect2(424, 64, 216, 416), Color(0.12, 0.12, 0.12))
	var bulb := Vector2(250, 220)
	_glow(bulb, 250 * (1.0 + 0.012 * sin(_s * 9.0)), 0.8)
	draw_rect(Rect2(232, 120, 36, 14), K)
	draw_line(Vector2(250, 80), Vector2(250, 124), K, 8)
	draw_colored_polygon(PackedVector2Array([Vector2(196, 172), Vector2(232, 132), Vector2(268, 132), Vector2(304, 172)]), K)
	draw_circle(bulb, 36, Color.WHITE)
	draw_polyline(PackedVector2Array([Vector2(206, 172), Vector2(214, 262), Vector2(286, 262), Vector2(294, 172)]), K, 5, true)
	for i: int in 5:
		var a := _s * (1.9 + i * 0.5) + i * 1.7
		var moth := bulb + Vector2(cos(a) * (64 + i * 13), sin(a * 1.4) * (44 + i * 6))
		var beat := absf(sin(_s * 26.0 + i))
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([moth, moth + Vector2(side * 11 * beat - 1, -8), moth + Vector2(side * 9 * beat, 5)]), Color(0.85, 0.85, 0.85))


func _shot_last() -> void:
	var from := lerpf(1.0, 1.22, _u)
	draw_set_transform(Vector2(320, 260) * (1.0 - from), 0.0, Vector2.ONE * from)
	var light := 1.0 if _u < 0.86 else 0.0 if _u > 0.9 else 0.4
	_elevator(1.0 - 0.45 * smoothstep(0.0, 1.0, _fade(5.4, 2.2)), light)
	draw_set_transform(Vector2.ZERO)


func _shot_end() -> void:
	_words("THE END", 236, 84, Color(W, _fade(0.3)), "bold")
	draw_line(Vector2(240, 270), Vector2(400, 270), Color(W, _fade(0.6)), 2)
	_words("Please rewind.", 322, 34, Color(L, _fade(1.4)), "script")
