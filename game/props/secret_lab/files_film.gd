class_name LabFilesFilm
extends Control
## "Procedures for New Staff", a training film of 1962, drawn as it plays. The shots and their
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


func _lines(points: PackedVector2Array, color: Color, wide := 2.5) -> void:
	draw_polyline(points, color, wide, true)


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
	_slope(D, K)
	for i: int in 9: # A ruled sheet, very faint
		draw_line(Vector2(80 * i, 0), Vector2(80 * i, 480), Color(1, 1, 1, 0.05), 1)
		draw_line(Vector2(0, 60 * i), Vector2(640, 60 * i), Color(1, 1, 1, 0.05), 1)
	var first := 1.0 - _fade(2.9, 0.4)
	if first > 0.0:
		_words("WEIGHTS AND MEASURES, ANNEX", 250, 36, Color(W, first * _fade(0.2)))
		return
	if _s > 6.2: # As the voice names them
		for i: int in 4:
			_words(["1. Arrival", "2. Security", "3. The daily measurement", "4. Closing the floor"][i], 150 + i * 64, 34, Color(W, _fade(6.2 + i * 1.3)), "typed")
		return
	var on := _fade(3.3, 0.6) * (1.0 - _fade(5.8, 0.4))
	draw_rect(Rect2(70, 130, 500, 200), Color(W, on), false, 2)
	draw_rect(Rect2(78, 138, 484, 184), Color(L, on), false, 1)
	_words("PROCEDURES", 214, 62, Color(W, on), "bold")
	_words("FOR NEW STAFF", 270, 40, Color(W, on))
	_words("1962", 306, 22, Color(L, on), "typed")
	_words("Film No. 1", 382, 24, Color(L, on), "typed")


## Somebody in a suit or a white coat, looking `way`. Hands are where they are told.
func _person(feet: Vector2, tall: float, way: float, white: bool, near := Vector2.INF, far := Vector2.INF) -> void:
	var u := tall / 100.0
	var coat := Color(0.86, 0.86, 0.86) if white else Color(0.25, 0.25, 0.25)
	var dark := Color(0.17, 0.17, 0.17)
	var skin := Color(0.76, 0.76, 0.76)
	var at := func(across: float, up: float) -> Vector2: return feet + Vector2(across * way, -up) * u
	_ellipse(feet + Vector2(0, 0.5) * u, Vector2(17, 2.4) * u, Color(0, 0, 0, 0.35), 20)
	var far_hand: Vector2 = far if far.is_finite() else at.call(7.0, 44.0)
	_arm(at.call(5.0, 78.0), far_hand, coat.darkened(0.3), skin.darkened(0.2), u, way)
	for leg: Array in [[-1.0, -6.5], [3.0, 5.0]]:
		draw_colored_polygon(PackedVector2Array([at.call(leg[0] - 5.0, 48.0), at.call(leg[0] + 4.5, 48.0), at.call(leg[1] + 2.6, 3.0), at.call(leg[1] - 2.6, 3.0)]), dark.darkened(0.25 if leg[0] > 0.0 else 0.0))
		draw_colored_polygon(PackedVector2Array([at.call(leg[1] - 3.0, 3.4), at.call(leg[1] + 3.0, 3.4), at.call(leg[1] + 8.0, 0.0), at.call(leg[1] - 3.0, 0.0)]), K)
	draw_colored_polygon(PackedVector2Array([at.call(-2.2, 86.0), at.call(3.0, 86.0), at.call(3.4, 78.0), at.call(-2.8, 78.0)]), skin.darkened(0.18)) # Neck
	var hem := 33.0 if white else 45.0
	draw_colored_polygon(PackedVector2Array([at.call(-3.6, 82.0), at.call(3.8, 82.0), at.call(9.0, 78.0), at.call(8.6, 62.0), at.call(8.0, hem), at.call(-8.6, hem), at.call(-8.6, 62.0), at.call(-9.8, 76.0)]), coat)
	draw_colored_polygon(PackedVector2Array([at.call(1.0, 82.0), at.call(4.4, 81.6), at.call(6.6, 70.0)]), W if not white else dark)
	draw_line(at.call(6.4, 70.0), at.call(6.8, hem), coat.darkened(0.3), 0.8 * u)
	var head: Vector2 = at.call(1.2, 91.5)
	_ellipse(head, Vector2(5.0, 6.8) * u, skin, 24)
	draw_colored_polygon(PackedVector2Array([at.call(5.6, 93.0), at.call(7.6, 90.4), at.call(5.4, 89.8)]), skin)
	draw_colored_polygon(PackedVector2Array([at.call(6.0, 95.4), at.call(4.6, 98.4), at.call(0.8, 99.6), at.call(-3.4, 98.2), at.call(-5.0, 94.0), at.call(-4.4, 88.6), at.call(-2.4, 88.0), at.call(-1.6, 93.4), at.call(2.0, 95.6)]), K) # Hair
	draw_circle(at.call(4.2, 92.4), 0.65 * u, K)
	draw_line(at.call(3.8, 86.9), at.call(5.8, 87.0), Color(0.4, 0.4, 0.4), 0.7 * u)
	var hand: Vector2 = near if near.is_finite() else at.call(-7.0, 43.0)
	_arm(at.call(-5.0, 77.0), hand, coat.lightened(0.06) if white else coat.lightened(0.1), skin, u, way)


func _arm(shoulder: Vector2, hand: Vector2, sleeve: Color, skin: Color, u: float, way: float) -> void:
	var line := hand - shoulder
	var bend := sqrt(maxf(pow(18.0 * u, 2) - pow(line.length() / 2.0, 2), 0.0))
	var elbow := shoulder + line / 2.0 + Vector2(-line.y, line.x).normalized() * bend * way
	if elbow.y < shoulder.y + 4.0 * u:
		elbow = shoulder + line / 2.0 + Vector2(0, bend)
	draw_circle(hand, 2.3 * u, skin)
	draw_polyline(PackedVector2Array([shoulder, elbow, elbow.lerp(hand, 0.9)]), sleeve, 5.6 * u, true)
	draw_circle(shoulder, 2.8 * u, sleeve)
	draw_circle(elbow, 2.8 * u, sleeve)


func _clock(middle: Vector2, r: float, hour: float) -> void:
	draw_circle(middle, r * 1.1, K)
	draw_circle(middle, r, W)
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(middle + way * r * 0.82, middle + way * r * 0.94, K, r * (0.06 if i % 3 == 0 else 0.03))
	draw_line(middle, middle + Vector2.from_angle(TAU * hour / 12.0 - PI / 2) * r * 0.52, K, r * 0.08, true)
	draw_line(middle, middle + Vector2.from_angle(TAU * fmod(hour, 1.0) - PI / 2) * r * 0.8, K, r * 0.05, true)
	draw_circle(middle, r * 0.07, K)


func _shot_arrive() -> void:
	var open := smoothstep(0.0, 1.0, _fade(1.4, 2.0))
	_elevator(open, 1.0)
	_words("51", 34, 26, W)
	_clock(Vector2(108, 170), 38, 7.0 + 50.0 / 60.0)
	draw_rect(Rect2(486, 150, 104, 60), W)
	_words("ANNEX", 178, 22, K, "sign", 486, 104)
	_words("Sign in", 200, 15, K, "typed", 486, 104)
	if open > 0.9:
		var out := smoothstep(0.0, 1.0, _fade(3.6, 2.6))
		var feet := Vector2(lerpf(316, 400, out), lerpf(386, 452, out))
		_person(feet, lerpf(218, 286, out), 1.0, false)
		draw_rect(Rect2(feet + Vector2(-46, -122) * lerpf(0.76, 1.0, out), Vector2(46, 34) * lerpf(0.76, 1.0, out)), K) # A briefcase
	else:
		var x := [212.0, 428.0]
		for side: int in 2: # The doors again, over whoever is behind them
			var wide := 108.0 * (1.0 - open)
			draw_rect(Rect2(x[side] - (0.0 if side == 0 else wide), 106, wide, 298), Color(0.4, 0.4, 0.4))


## The front desk, with or without the two of them.
func _front(staffed: bool) -> void:
	_slope(L, Color(0.52, 0.52, 0.52))
	draw_rect(Rect2(0, 0, 640, 26), Color(0.3, 0.3, 0.3))
	for x: float in [120.0, 400.0]:
		draw_rect(Rect2(x, 18, 130, 12), Color.WHITE)
		_glow(Vector2(x + 65, 30), 120, 0.22)
	draw_rect(Rect2(0, 376, 640, 104), D)
	draw_rect(Rect2(60, 78, 130, 298), Color(0.38, 0.38, 0.38)) # The way through to the floor
	draw_rect(Rect2(68, 86, 114, 290), Color(0.8, 0.8, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(68, 376), Vector2(182, 376), Vector2(158, 330), Vector2(92, 330)]), M)
	draw_rect(Rect2(92, 118, 66, 212), W)
	draw_rect(Rect2(420, 90, 150, 78), W)
	draw_rect(Rect2(420, 90, 150, 78), K, false, 2)
	_words("WEIGHTS AND", 122, 20, K, "sign", 420, 150)
	_words("MEASURES", 148, 20, K, "sign", 420, 150)
	if staffed:
		_person(Vector2(488, 398), 236, -1.0, false, Vector2(422, 282), Vector2(410, 286))
	draw_rect(Rect2(330, 292, 290, 12), K)
	draw_rect(Rect2(342, 304, 266, 126), Color(0.33, 0.33, 0.33))
	for i: int in 3:
		draw_rect(Rect2(354 + i * 84, 316, 74, 102), Color(0.39, 0.39, 0.39))
	draw_colored_polygon(PackedVector2Array([Vector2(372, 292), Vector2(384, 280), Vector2(452, 280), Vector2(446, 292)]), W) # The register
	draw_line(Vector2(412, 280), Vector2(410, 292), M, 2)
	draw_line(Vector2(566, 292), Vector2(566, 252), K, 4)
	draw_colored_polygon(PackedVector2Array([Vector2(536, 254), Vector2(596, 254), Vector2(582, 232), Vector2(550, 232)]), K)
	_glow(Vector2(566, 262), 46, 0.4)


func _shot_security() -> void:
	if _u < 0.52:
		_front(true)
		var there := smoothstep(0.0, 1.0, _fade(0.2, 1.8))
		var badge := Vector2(336, 236).lerp(Vector2(372, 220), _fade(2.0, 0.5))
		_person(Vector2(lerpf(190, 280, there), 436), 262, 1.0, false, badge if there >= 1.0 else Vector2.INF)
		if there >= 1.0:
			draw_rect(Rect2(badge + Vector2(-2, -18), Vector2(26, 34)), W)
			draw_rect(Rect2(badge + Vector2(3, -13), Vector2(12, 13)), M)
		return
	_sheet("REGISTER", ["NAME", "IN", "OUT"], [170.0, 396.0, 508.0])
	var written := (_u - 0.52) * (float(shots()[shot_at(at)].until) - float(shots()[shot_at(at)].from))
	for i: int in 3:
		_write(["E. Crane", "P. Rourke", "I. Halasz"][i], Vector2(100, 214 + i * 52), 99.0)
		_write(["7:30", "7:35", "7:44"][i], Vector2(368, 214 + i * 52), 99.0)
	_write("J. Marsh", Vector2(100, 370), written * 5.0 - 1.0)
	_write("7:50", Vector2(368, 370), written * 5.0 - 13.0)


## A form on a dark desk, with a heading over each column.
func _sheet(heading: String, columns: Array, across: Array) -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), D)
	draw_rect(Rect2(52, 34, 552, 460), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(44, 26, 552, 470), Color(0.9, 0.9, 0.9))
	_words(heading, 88, 34, K, "typed")
	draw_line(Vector2(80, 108), Vector2(560, 108), K, 2)
	for i: int in columns.size():
		_words(columns[i], 146, 20, D, "typed", across[i] - 100, 200)
	for i: int in 6:
		draw_line(Vector2(80, 172 + i * 52), Vector2(560, 172 + i * 52), M, 1)
	for i: int in range(1, across.size()):
		var x := (float(across[i - 1]) + float(across[i])) / 2 + (40.0 if i == 1 else 0.0)
		draw_line(Vector2(x, 118), Vector2(x, 432), M, 1)


## Handwriting, as far as it has got.
func _write(words: String, from: Vector2, letters: float) -> void:
	var shown := words.left(clampi(int(letters), 0, words.length()))
	draw_string(Lettering.font("hand"), from, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, K)
	if letters > 0.0 and letters < words.length() + 2.0:
		var tip := from + Vector2(Lettering.font("hand").get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 3, -4 + 3 * sin(_s * 22.0))
		draw_line(tip, tip + Vector2(74, -104), K, 9, true)
		draw_line(tip, tip + Vector2(9, -13), M, 4, true)


func _shot_tray() -> void:
	_slope(M, D)
	draw_colored_polygon(PackedVector2Array([Vector2(120, 190), Vector2(520, 190), Vector2(590, 420), Vector2(50, 420)]), Color(0.32, 0.32, 0.32))
	draw_colored_polygon(PackedVector2Array([Vector2(146, 206), Vector2(494, 206), Vector2(552, 398), Vector2(88, 398)]), Color(0.72, 0.72, 0.72))
	draw_colored_polygon(PackedVector2Array([Vector2(146, 206), Vector2(494, 206), Vector2(500, 224), Vector2(140, 224)]), Color(0.45, 0.45, 0.45))
	draw_rect(Rect2(200, 96, 240, 52), W)
	_words("METAL OBJECTS", 132, 30, K)
	var falls := func(when: float) -> float: return -260.0 * (1.0 - smoothstep(0.0, 1.0, _fade(when, 0.5)))
	var watch := Vector2(226, 312 + float(falls.call(0.8)))
	draw_polyline(PackedVector2Array([watch + Vector2(-6, -72), watch + Vector2(0, -30), watch, watch + Vector2(2, 30), watch + Vector2(-4, 74)]), K, 22, true)
	_clock(watch, 26, 7.0 + 52.0 / 60.0)
	var keys := Vector2(338, 296 + float(falls.call(2.0)))
	draw_arc(keys, 17, 0, TAU, 24, D, 5, true)
	for a: float in [0.6, 1.3, 2.1]:
		var way := Vector2.from_angle(a)
		draw_line(keys + way * 18, keys + way * 78, Color(0.34, 0.34, 0.34), 8, true)
		draw_circle(keys + way * 27, 12, Color(0.34, 0.34, 0.34))
		draw_line(keys + way * 66, keys + way * 66 + way.orthogonal() * 11, Color(0.34, 0.34, 0.34), 6)
	for i: int in 4:
		var coin := Vector2(436 + (i % 2) * 34, 288 + i * 22 + float(falls.call(3.1 + i * 0.12)))
		_ellipse(coin + Vector2(2, 3), Vector2(18, 11), Color(0.4, 0.4, 0.4), 20)
		_ellipse(coin, Vector2(18, 11), Color(0.88, 0.88, 0.88), 20)
		_ellipse(coin, Vector2(13, 7.5), Color(0.72, 0.72, 0.72), 20)


## The hangar, with the Article under its lamps.
func _hangar(wide: float) -> void:
	_slope(Color(0.13, 0.13, 0.13), Color(0.3, 0.3, 0.3))
	for i: int in 7: # Roof beams
		draw_rect(Rect2(0, 18 + i * i * 2.0, 640, 5), Color(0.08, 0.08, 0.08))
	for i: int in 5:
		draw_rect(Rect2(60 + i * 128, 118, 8, 258), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(0, 376, 640, 104), Color(0.34, 0.34, 0.34))
	for x: float in [130.0, 320.0, 510.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 20, 62), Vector2(x + 20, 62), Vector2(x + 150, 398), Vector2(x - 150, 398)]), Color(1, 1, 1, 0.07))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 48), Vector2(x + 12, 48), Vector2(x + 24, 64), Vector2(x - 24, 64)]), K)
		_ellipse(Vector2(x, 64), Vector2(22, 4), Color.WHITE, 20)
	_ellipse(Vector2(320, 398), Vector2(wide * 0.62, 26), Color(0.48, 0.48, 0.48))
	_ellipse(Vector2(320, 398), Vector2(wide * 0.42, 13), Color(0.2, 0.2, 0.2))
	_article(Vector2(320, 398 - wide * 0.225), wide, 0.5)


func _shot_article() -> void:
	_hangar(330.0 + 50.0 * _u)
	_words("THE ARTICLE", 450, 34, Color(W, _fade(1.0) * (1.0 - _fade(5.0))))


func _shot_measure() -> void:
	_hangar(330.0)
	var out := _fade(1.6, 1.6)
	var y := 330.0
	draw_line(Vector2(155, y), Vector2(lerpf(155, 485, out), y), W, 3)
	for k: int in 32:
		var x := 155.0 + 330.0 * k / 31.0
		if x <= lerpf(155, 485, out):
			draw_line(Vector2(x, y), Vector2(x, y + (9 if k % 5 == 0 else 5)), W, 1.5)
	_person(Vector2(112, 430), 178, 1.0, true, Vector2(155, y), Vector2(153, y + 4))
	_person(Vector2(lerpf(214, 530, out), 430), 178, -1.0, true, Vector2(lerpf(155, 485, out) + 6, y), Vector2(lerpf(155, 485, out) + 8, y + 4))
	for i: int in 2:
		var on := _fade([3.6, 6.2][i], 0.3)
		var x: float = [155.0, 485.0][i]
		draw_line(Vector2(x, 306), Vector2(x, 252), Color(W, on), 2)
		_words(["NORTH", "SOUTH"][i], 244, 20, Color(W, on), "sign", x - 80, 160)


func _shot_record() -> void:
	_sheet("DAILY SHEET", ["DATE", "TIME", "WIDTH"], [160.0, 310.0, 470.0])
	for i: int in 2:
		var on := _s * 5.0 - 2.0 - i * 19.0
		_write("Mar 12", Vector2(92, 214 + i * 52), on)
		_write(["8:15", "8:20"][i], Vector2(272, 214 + i * 52), on - 6.0)
		_write("31 ft 0 in", Vector2(396, 214 + i * 52), on - 10.0)


func _shot_close() -> void:
	_slope(L, Color(0.5, 0.5, 0.5))
	_clock(Vector2(116, 112), 52, 18.0)
	draw_rect(Rect2(0, 410, 640, 70), D)
	draw_rect(Rect2(250, 50, 340, 360), Color(0.3, 0.3, 0.3))
	draw_rect(Rect2(262, 62, 316, 348), Color(0.2, 0.2, 0.2))
	for i: int in 3:
		draw_rect(Rect2(262, 168 + i * 112, 316, 10), Color(0.4, 0.4, 0.4))
		_words(["BALANCES", "METERS", "TAPES"][i], 192 + i * 112, 14, L, "typed", 270, 110)
	for i: int in 3: # Balances
		var foot := Vector2(312 + i * 92, 168)
		draw_rect(Rect2(foot + Vector2(-26, -8), Vector2(52, 8)), L)
		draw_line(foot + Vector2(0, -8), foot + Vector2(0, -62), L, 4)
		draw_line(foot + Vector2(-28, -58), foot + Vector2(28, -58), L, 3)
		for side: float in [-28.0, 28.0]:
			draw_line(foot + Vector2(side, -58), foot + Vector2(side, -34), M, 1.5)
			_ellipse(foot + Vector2(side, -32), Vector2(12, 3), L, 16)
	for i: int in 3: # Meters
		var in_ := 1.0 if i != 1 else smoothstep(0.0, 1.0, _fade(1.4, 1.2))
		var box := Rect2(280 + i * 98 - (1.0 - in_) * 150, 214 + (1.0 - in_) * 26, 78, 66)
		draw_rect(box, Color(0.62, 0.62, 0.62))
		draw_rect(Rect2(box.position + Vector2(9, 8), Vector2(60, 32)), W)
		draw_line(box.position + Vector2(39, 38), box.position + Vector2(24, 14), K, 2, true)
		for k: int in 3:
			draw_circle(box.position + Vector2(18 + k * 21, 53), 5, K)
	for i: int in 4: # Tapes
		draw_circle(Vector2(304 + i * 74, 368), 24, L)
		draw_circle(Vector2(304 + i * 74, 368), 17, Color(0.5, 0.5, 0.5))
		draw_circle(Vector2(304 + i * 74, 368), 5, K)
	var hand := Vector2(300 + 78 * smoothstep(0.0, 1.0, _fade(1.4, 1.2)) - 72 * (1.0 - _fade(1.4, 1.2)), 262)
	if _s > 3.0:
		hand = hand.lerp(Vector2(153, 323), smoothstep(0.0, 1.0, _fade(3.0, 0.8)))
	_person(Vector2(174, 452), 300, 1.0, true, hand)


## The passage, and its lamps.
func _passage() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.6, 0.6, 0.6))
	var end := Rect2(262, 172, 116, 128)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(640, 0), end.position + Vector2(end.size.x, 0), end.position]), Color(0.78, 0.78, 0.78))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 480), Vector2(640, 480), end.end, end.position + Vector2(0, end.size.y)]), Color(0.36, 0.36, 0.36))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, end.position, end.position + Vector2(0, end.size.y), Vector2(0, 480)]), Color(0.55, 0.55, 0.55))
	draw_rect(end, Color(0.7, 0.7, 0.7))
	draw_rect(Rect2(296, 196, 48, 104), Color(0.42, 0.42, 0.42)) # The elevator
	draw_line(Vector2(320, 196), Vector2(320, 300), K, 1.5)
	for i: int in 4:
		var a := pow(0.56, i)
		var b := pow(0.56, i + 0.45)
		var lay := func(k: float, side: float) -> Vector2: return Vector2(320 + side * lerpf(12, 66, k), lerpf(172, 8, k))
		draw_colored_polygon(PackedVector2Array([lay.call(a, -1.0), lay.call(a, 1.0), lay.call(b, 1.0), lay.call(b, -1.0)]), Color.WHITE)
		for side: float in [-1.0, 1.0]: # Doors, open, with light in the rooms
			var c := pow(0.6, i + 0.2)
			var d := pow(0.6, i + 0.75)
			var near := 320 + side * lerpf(58, 320, c)
			var far := 320 + side * lerpf(58, 320, d)
			draw_colored_polygon(PackedVector2Array([Vector2(near, lerpf(300, 480, c)), Vector2(near, lerpf(200, 92, c)), Vector2(far, lerpf(200, 92, d)), Vector2(far, lerpf(300, 480, d))]), Color(0.95, 0.95, 0.95))
			draw_colored_polygon(PackedVector2Array([Vector2(near, lerpf(300, 480, c)), Vector2(far, lerpf(300, 480, d)), Vector2(lerpf(far, 320, 0.35), lerpf(300, 480, d)), Vector2(lerpf(near, 320, 0.3), lerpf(300, 480, c))]), Color(1, 1, 1, 0.25))


func _shot_lights() -> void:
	_passage()
	var gone := clampf(_u * 1.15, 0.0, 1.0)
	var feet := Vector2(lerpf(352, 324, gone), lerpf(452, 306, gone) - 2.0 * absf(sin(_s * 6.0)))
	var u := lerpf(2.68, 0.74, gone)
	_person(feet, u * 100.0, -1.0, false)
	_ellipse(feet + Vector2(-0.6, -92.6) * u, Vector2(5.6, 7.2) * u, K, 24) # Seen from behind
	draw_colored_polygon(PackedVector2Array([feet + Vector2(4, -82) * u, feet + Vector2(-4, -82) * u, feet + Vector2(-9, -78) * u, feet + Vector2(-8, -60) * u, feet + Vector2(4, -60) * u]), Color(0.25, 0.25, 0.25))


# The rooms afterward, with no words.

func _shot_empty_desk() -> void:
	var grow := lerpf(1.0, 1.05, _u)
	draw_set_transform(SIZE / 2 * (1.0 - grow), 0.0, Vector2.ONE * grow)
	_front(false)


func _shot_empty_hangar() -> void:
	_hangar(330.0)


func _shot_empty_room() -> void:
	var grow := lerpf(1.0, 1.08, _u)
	draw_set_transform(Vector2(320, 200) * (1.0 - grow), 0.0, Vector2.ONE * grow)
	draw_rect(Rect2(0, 0, 640, 480), Color(0.55, 0.55, 0.55))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 480), Vector2(120, 320), Vector2(520, 320), Vector2(640, 480)]), Color(0.42, 0.42, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(120, 60), Vector2(520, 60), Vector2(640, 0)]), Color(0.7, 0.7, 0.7))
	for i: int in 3:
		draw_colored_polygon(PackedVector2Array([Vector2(170 + i * 110, 48), Vector2(250 + i * 110 - i * 10, 48), Vector2(250 + i * 122 - i * 10, 28), Vector2(150 + i * 116, 28)]), Color.WHITE)
	draw_rect(Rect2(120, 60, 400, 260), Color(0.64, 0.64, 0.64))
	draw_rect(Rect2(215, 87, 210, 160), K)
	draw_rect(Rect2(220, 92, 200, 150), Color(0.9, 0.9, 0.9))
	for row: int in ROWS:
		for i: int in SEATS:
			_chair(Vector2(320 + [-1.95, -1.05, 1.05, 1.95][i] * (62 + row * 24), 340 + row * 52), 58.0 + row * 24.0, Color(0.2, 0.2, 0.2))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, _fade(5.4, 1.5)))


## The elevator on this floor. `open` runs from 0 to 1.
func _elevator(open: float, light: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.58, 0.58, 0.58))
	draw_rect(Rect2(0, 400, 640, 80), Color(0.3, 0.3, 0.3))
	draw_rect(Rect2(196, 92, 248, 312), Color(0.16, 0.16, 0.16))
	draw_rect(Rect2(212, 106, 216, 298), Color(light, light, light) * 0.86)
	draw_colored_polygon(PackedVector2Array([Vector2(212, 404), Vector2(428, 404), Vector2(392, 372), Vector2(248, 372)]), Color(light, light, light) * 0.5)
	draw_rect(Rect2(248, 120, 144, 252), Color(light, light, light) * 0.94)
	draw_rect(Rect2(256, 250, 128, 5), Color(0.4, 0.4, 0.4) * light)
	for side: float in [-1.0, 1.0]:
		var x := 320.0 + side * 54.0 + side * 104.0 * open
		var door := Rect2(x - 54, 106, 108, 298).intersection(Rect2(212, 106, 216, 298))
		if door.size.x > 0.5:
			draw_rect(door, Color(0.4, 0.4, 0.4))
			draw_rect(door, Color(0.1, 0.1, 0.1), false, 2)
	draw_arc(Vector2(320, 88), 44, PI, TAU, 24, W, 3, true)
	draw_line(Vector2(320, 88), Vector2(320, 88) + Vector2.from_angle(lerpf(PI * 1.5, PI * 1.62, _fade(0.0, 1.2))) * 38, W, 4, true)
