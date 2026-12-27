extends ArcadeGame
## A race against the clock down an avenue where the cars have no drivers.
##
## The road is a list of flat strips, each drawn from its near edge to its far
## edge with simple perspective, far strips first.

const STRIP := 200.0
const VIEW := 90 # Strips drawn.
const HALF_ROAD := 2000.0
const EYE := 950.0
const LENS := 0.9
const TOP_SPEED := 11500.0
const STAGE := 1500 # Strips between checkpoints.
const CAR_Z := EYE * LENS # How far ahead of the eye the player's car sits.
const LANES: Array[float] = [-0.66, 0.0, 0.66]
const CARS := 26

enum Place {AVENUE, PARK, BRIDGE, TUNNEL}

const CAR := [
	"......kkkkkkk", ".....kwwwwwww", "....kwbbbbbbb", "....wbbbbbbbb", "...xxxxxxxxxx", ".xxxxxxxxxxxx",
	"xxxxxxxxxxxxx", "xRRRxxxxxxxxx", "xRYRxxxxWWWWW", "xxxxxxxxWkWkW", "ggggggggggggg", "kkkkkkkkkkkkk",
	"kkkk.........", "kkkk.........",
]
const TREE := [
	"....nn....", "..nnnnnn..", ".nnkknnkn.", "nnnnnknnnn", "nknnnnnnkn", ".nnnknnnn.", "..nnnnnn..",
	"....kk....", "....kk....", "....kk....", "....kk....",
]
const LAMP := [
	"gggggg", "YYYg.g", ".....g", ".....g", ".....g", ".....g", ".....g", ".....g", ".....g", ".....g", ".....g",
	".....g", "....gg",
]
const FIGURE := [".kk.", ".kk.", "kkkk", "kkkk", "kkkk", "kkkk", ".kk.", ".kk.", ".kk."]

class Strip:
	var bend := 0.0
	var rise := 0.0 # Height of the near edge.
	var place := Place.AVENUE
	var left := 0.0 # Building heights.
	var right := 0.0
	var things: Array = [] # [texture, side in half roads, width]
	var gate := false

class Car:
	var z := 0.0
	var x := 0.0
	var speed := 0.0
	var picture: ImageTexture
	var passed := false

var _strips: Array[Strip] = []
var _first := 0 # Number of the strip at the front of the list.
var _cars: Array[Car] = []
var _paints: Array[ImageTexture] = []
var _mine: ImageTexture
var _tree: ImageTexture
var _lamp: ImageTexture
var _lamp_left: ImageTexture
var _figure: ImageTexture
var _skyline: PackedFloat32Array = []
var _at := 0.0 # Distance along the road.
var _x := 0.0
var _speed := 0.0
var _time := 0.0
var _stage := 1
var _height := 0.0
var _turn := 0.0
var _sky := 0.0
var _notice := ""
var _notice_for := 0.0
var _spin := 0.0
var _beeped := 0
var _road := RandomNumberGenerator.new()
var _bend_left := 0
var _bend := 0.0
var _hill := 0.0
var _hill_left := 0
var _slope := 0.0


func _setup() -> void:
	size = Vector2i(320, 240)
	title = "EMPTY AVENUE"
	controls = ["A D  STEER", "W  GAS   S  BRAKE"]
	ink = Color("ffb14a")
	paper = Color("141a35")
	par = 90000
	_mine = _car_texture("R")
	for paint: String in ["Y", "Y", "w", "b", "k", "G"]:
		_paints.append(_car_texture(paint))
	_tree = PixelArt.texture(TREE.map(func(row: String) -> String: return row.replace("n", "V")))
	_lamp = PixelArt.texture(LAMP)
	_lamp_left = PixelArt.texture(LAMP.map(func(row: String) -> String: return row.reverse()))
	_figure = PixelArt.texture(FIGURE)
	for i: int in 64:
		_skyline.append(randf_range(8, 46))


func _car_texture(paint: String) -> ImageTexture:
	var rows := CAR.map(func(row: String) -> String: return row.replace("x", paint))
	return PixelArt.texture(PixelArt.mirrored(rows))


func _start() -> void:
	_road.randomize()
	_strips.clear()
	_cars.clear()
	_first = 0
	_at = 0.0
	_x = 0.0
	_speed = 0.0
	_time = 40.0
	_stage = 1
	_height = 0.0
	_bend_left = 120
	_hill_left = 160
	_bend = 0.0
	_hill = 0.0
	_slope = 0.0
	_spin = 0.0
	_beeped = 0
	while _strips.size() < VIEW + 10:
		_lay_strip()
	for i: int in CARS:
		_add_car(STRIP * (30 + i * 9))
	_say("GO!")


func _say(words: String) -> void:
	_notice = words
	_notice_for = 2.2


func _place_at(number: int) -> Place:
	var order: Array[Place] = [Place.AVENUE, Place.PARK, Place.AVENUE, Place.BRIDGE, Place.AVENUE, Place.TUNNEL]
	return order[number / (STAGE / 2) % order.size()]


func _lay_strip() -> void:
	var number := _first + _strips.size()
	var strip := Strip.new()
	strip.place = _place_at(number)
	strip.gate = number > 0 and number % STAGE == 0
	if _bend_left <= 0:
		_bend_left = _road.randi_range(50, 170)
		var sharp := 2.0 + minf(number / float(STAGE), 6.0) * 0.5
		_bend = _road.randf_range(-sharp, sharp) if _road.randf() < 0.75 else 0.0
	if _hill_left <= 0:
		_hill_left = _road.randi_range(50, 140)
		_hill = _road.randf_range(-45, 45) if strip.place != Place.TUNNEL else 0.0
	_bend_left -= 1
	_hill_left -= 1
	var before: Strip = _strips.back() if not _strips.is_empty() else null
	strip.bend = lerpf(before.bend, _bend, 0.06) if before != null else 0.0
	_slope = lerpf(_slope, _hill - _height * 0.004, 0.05)
	_height += _slope
	strip.rise = _height
	match strip.place:
		Place.AVENUE:
			var block := number / 14
			strip.left = 0.0 if block % 6 == 0 else 2600.0 + hash(block * 7) % 9000
			strip.right = 0.0 if block % 6 == 0 else 2600.0 + hash(block * 13 + 5) % 9000
			if number % 14 == 0:
				strip.things.append([_lamp, -1.18, 700.0])
				strip.things.append([_lamp_left, 1.18, 700.0])
			if number > STAGE and hash(number) % 331 == 0:
				strip.things.append([_figure, 1.3, 260.0])
		Place.PARK:
			if number % 3 == 0:
				var side := -1.0 if hash(number) % 2 == 0 else 1.0
				strip.things.append([_tree, side * (1.5 + (hash(number * 3) % 100) / 40.0), 1700.0])
			if number % 24 == 0:
				strip.things.append([_lamp, -1.18, 700.0])
	_strips.append(strip)


func _add_car(z: float) -> void:
	var car := Car.new()
	car.z = z
	car.x = LANES.pick_random()
	car.speed = TOP_SPEED * randf_range(0.28, 0.55)
	car.picture = _paints.pick_random()
	_cars.append(car)


func _strip_at(z: float) -> Strip:
	return _strips[clampi(int(z / STRIP) - _first, 0, _strips.size() - 1)]


func _tick() -> void:
	_notice_for -= TICK
	_time -= TICK
	var strip := _strip_at(_at + CAR_Z)
	var share := _speed / TOP_SPEED
	if _time > 0.0:
		if fire or stick.y < -0.2:
			_speed += TOP_SPEED * TICK * (0.42 - 0.3 * share)
		elif stick.y > 0.2:
			_speed -= TOP_SPEED * TICK * 1.1
		else:
			_speed -= TOP_SPEED * TICK * 0.18
		_turn = lerpf(_turn, stick.x, 0.18)
	else:
		_speed -= TOP_SPEED * TICK * 0.5
		_turn = lerpf(_turn, 0.0, 0.2)
		if _speed <= 0.0:
			finish_game()
			return
	_spin = move_toward(_spin, 0.0, TICK * 1.6)
	_x += _turn * TICK * 2.3 * minf(share * 2.0, 1.0)
	_x -= strip.bend * share * share * TICK * 0.42
	if absf(_x) > 0.92:
		if strip.place == Place.BRIDGE or strip.place == Place.TUNNEL or absf(_x) > 1.15:
			if _speed > TOP_SPEED * 0.35:
				sound(ArcadeSound.tone(300, 120, 0.12, ArcadeSound.Wave.NOISE, 0.5))
			_speed = minf(_speed, TOP_SPEED * 0.55)
			_x = clampf(_x, -1.15, 1.15)
		_speed -= TOP_SPEED * TICK * 0.45 if _speed > TOP_SPEED * 0.3 else 0.0
	_speed = clampf(_speed, 0.0, TOP_SPEED)
	var before := int(_at / STRIP)
	_at += _speed * TICK
	_sky += strip.bend * share * TICK * 10.0
	engine = 0.6 + share * 1.9
	var now := int(_at / STRIP)
	score += (now - before) * 10
	while _first < now:
		_strips.pop_front()
		_first += 1
		_lay_strip()
	if now / STAGE > before / STAGE:
		_stage += 1
		# The car may still roll over the line after the time is up.
		_time = maxf(_time, 0.0)
		var bonus := int(_time) * 100
		score += bonus
		_time += maxf(33.0 - _stage * 0.8, 24.0)
		_beeped = 0
		_say("CHECKPOINT  +%d" % bonus)
		sound(ArcadeSound.tune([[523, 523, 0.1], [659, 659, 0.1], [784, 784, 0.1], [1047, 1047, 0.3]]))
	if _time < 10.0 and _time > 0.0 and _beeped != int(_time) + 1:
		_beeped = int(_time) + 1
		sound(ArcadeSound.tone(880, 880, 0.1, ArcadeSound.Wave.SQUARE, 0.4))
	_move_cars()


func _move_cars() -> void:
	var nose := _at + CAR_Z
	for car: Car in _cars:
		car.z += car.speed * TICK
		var gap := car.z - nose
		if not car.passed and gap < -200:
			car.passed = true
			if _speed > car.speed:
				score += 100
		if gap < -1500 or gap > STRIP * 250:
			# Send it round to the far end, out of sight.
			car.z = _at + STRIP * (VIEW + randf_range(5, 120))
			car.x = LANES.pick_random()
			car.passed = false
		elif gap > -100 and gap < 420 and absf(car.x - _x) < 0.36 and _speed > car.speed:
			_speed = car.speed * 0.45
			_x += signf(_x - car.x + 0.001) * 0.12
			_spin = 1.0
			car.z += 500
			sound(ArcadeSound.tone(500, 60, 0.45, ArcadeSound.Wave.NOISE, 0.9))


func _paint() -> void:
	_paint_sky_and_city()
	var base := int(_at / STRIP)
	var part := fposmod(_at, STRIP) / STRIP
	var here := _strips[0]
	var ahead := _strips[1]
	var under := _strip_at(_at + CAR_Z)
	var eye_y := EYE + lerpf(here.rise, ahead.rise, part)
	# Walk outwards once to find every edge, then draw back to front.
	var edges: Array[Vector3] = [] # Screen place, and dots a road unit.
	var drift := 0.0
	var push := -here.bend * part
	for i: int in VIEW + 1:
		var z := maxf((i - part) * STRIP, 40.0)
		var scale_here := LENS / z
		edges.append(Vector3(
				160.0 + scale_here * (drift - _x * HALF_ROAD) * 160.0,
				112.0 - scale_here * (_strips[i].rise - eye_y) * 160.0,
				scale_here * 160.0))
		drift += push
		push += _strips[i].bend
	for i: int in range(VIEW - 1, -1, -1):
		_paint_strip(_strips[i], base + i, edges[i], edges[i + 1], float(i) / VIEW)
		for car: Car in _cars:
			if int(car.z / STRIP) == base + i and car.z > _at + CAR_Z * 0.7:
				var along := fposmod(car.z, STRIP) / STRIP
				var spot := edges[i].lerp(edges[i + 1], along)
				_paint_thing(car.picture, spot, car.x, 900.0)
	_paint_my_car(under)
	_paint_dash()


func _paint_strip(strip: Strip, number: int, near: Vector3, far: Vector3, away: float) -> void:
	var haze := Color("141a35") if strip.place != Place.TUNNEL else Color("05060c")
	var fade := away * away
	var light := number / 4 % 2 == 0
	var ground := Color("1a2236")
	if strip.place == Place.PARK:
		ground = Color("14261f") if light else Color("162b22")
	elif strip.place == Place.BRIDGE:
		ground = Color("0c1a30") if light else Color("0e1e36")
	var top := minf(near.y, far.y)
	draw_rect(Rect2(0, top, 320, maxf(near.y, far.y) - top + 1.0), ground.lerp(haze, fade))
	if strip.place == Place.AVENUE:
		_paint_slab(near, far, -1.4, 1.4, Color("39405a").lerp(haze, fade))
	_paint_slab(near, far, -1.06, 1.06, (Color("8a8fa6") if light else Color("5b6078")).lerp(haze, fade))
	_paint_slab(near, far, -1.0, 1.0, (Color("2b3044") if light else Color("272c3f")).lerp(haze, fade))
	if number / 3 % 3 == 0:
		for lane: float in [-0.33, 0.33]:
			_paint_slab(near, far, lane - 0.012, lane + 0.012, Color("d8d3b0").lerp(haze, fade))
	match strip.place:
		Place.AVENUE:
			_paint_wall(near, far, -1.4, strip.left, number, haze, fade)
			_paint_wall(near, far, 1.4, strip.right, number, haze, fade)
		Place.TUNNEL:
			var tile := (Color("6a6450") if light else Color("5b5645")).lerp(haze, fade)
			for side: float in [-1.12, 1.12]:
				_paint_side(near, far, side, 0.0, 2300.0, tile)
			_paint_roof(near, far, 2300.0, Color("16161c").lerp(haze, fade))
			if number % 6 == 0:
				for side: float in [-1.1, 1.1]:
					_paint_side(near, far, side, 1700.0, 1900.0, Color("ffd98a").lerp(haze, fade))
		Place.BRIDGE:
			var steel := Color("55607e").lerp(haze, fade)
			for side: float in [-1.1, 1.1]:
				_paint_side(near, far, side, 0.0, 260.0, steel)
				var cable := 500.0 + 3800.0 * absf(fposmod(number, 160.0) / 80.0 - 1.0) ** 2
				_paint_side(near, far, side, cable, cable + 90.0, steel)
				if number % 8 == 0:
					var foot := Vector2(near.x + side * HALF_ROAD * near.z, near.y)
					draw_line(foot, foot - Vector2(0, cable * near.z), steel)
	if strip.gate:
		for side: float in [-1.1, 1.1]:
			var foot := Vector2(near.x + side * HALF_ROAD * near.z, near.y)
			draw_rect(Rect2(foot - Vector2(40, 2600) * near.z, Vector2(80, 2600) * near.z), Color("ff9a3c"))
		var beam := Rect2(near.x - 1.1 * HALF_ROAD * near.z, near.y - 2600 * near.z,
				2.2 * HALF_ROAD * near.z, 500 * near.z)
		draw_rect(beam, Color("ff9a3c"))
		text("CHECKPOINT", beam.get_center() - Vector2(0, 160 * near.z), Color("141a35"), 45 * near.z, 0.5)
	for thing: Array in strip.things:
		_paint_thing(thing[0], near, thing[1], thing[2])


func _paint_slab(near: Vector3, far: Vector3, left: float, right: float, color: Color) -> void:
	_quad(Vector2(near.x + left * HALF_ROAD * near.z, near.y), Vector2(near.x + right * HALF_ROAD * near.z, near.y),
			Vector2(far.x + right * HALF_ROAD * far.z, far.y), Vector2(far.x + left * HALF_ROAD * far.z, far.y), color)


func _paint_side(near: Vector3, far: Vector3, side: float, low: float, high: float, color: Color) -> void:
	var a := near.x + side * HALF_ROAD * near.z
	var b := far.x + side * HALF_ROAD * far.z
	_quad(Vector2(a, near.y - low * near.z), Vector2(b, far.y - low * far.z),
			Vector2(b, far.y - high * far.z), Vector2(a, near.y - high * near.z), color)


func _paint_roof(near: Vector3, far: Vector3, high: float, color: Color) -> void:
	var y := far.y - high * far.z
	draw_rect(Rect2(0, minf(y, near.y - high * near.z), 320, absf(near.y - high * near.z - y) + 1.0), color)


func _paint_wall(near: Vector3, far: Vector3, side: float, high: float, number: int, haze: Color, fade: float) -> void:
	if high <= 0.0:
		return
	var tone := 0.75 + (hash(number / 14 * 31 + int(side * 10)) % 100) / 220.0
	var stone := Color(0.17 * tone, 0.18 * tone, 0.27 * tone)
	_paint_side(near, far, side, 0.0, high, stone.lerp(haze, fade))
	# Every few strips a column of windows, a few of them lit.
	if number % 2 == 0 and fade < 0.5:
		for storey: int in range(1, int(minf(high, 6000.0) / 700.0)):
			var lit := hash(number * 97 + storey * 13 + int(side * 100)) % 11 == 0
			var pane := Color("ffd98a") if lit else stone.darkened(0.45)
			_paint_side(near, far, side, storey * 700.0, storey * 700.0 + 380.0, pane.lerp(haze, fade))


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	# Slivers thinner than a dot cannot be cut into triangles.
	if absf((c - a).cross(d - b)) > 0.05:
		draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([color, color, color, color]),
				PackedVector2Array())


func _paint_thing(picture: Texture2D, spot: Vector3, side: float, wide: float) -> void:
	var width := wide * spot.z
	if width < 1.0 or width > 700.0:
		return
	var tall := width * picture.get_height() / picture.get_width()
	draw_texture_rect(picture, Rect2(spot.x + side * HALF_ROAD * spot.z - width / 2.0, spot.y - tall, width, tall), false)


func _paint_sky_and_city() -> void:
	for band: int in 6:
		draw_rect(Rect2(0, 60 + band * 9, 320, 60), Color("2f3d68").lerp(Color("141a35"), 1.0 - band / 5.0))
	for i: int in _skyline.size():
		var x := fposmod(i * 12.0 - _sky, _skyline.size() * 12.0) - 12.0
		draw_rect(Rect2(floorf(x), 116 - _skyline[i], 12, 60), Color("1c2444"))
		if i % 3 == 0:
			draw_rect(Rect2(floorf(x) + 4, 122 - _skyline[i], 1, 1), Color("ffd98a"))


func _paint_my_car(strip: Strip) -> void:
	var shake := randf_range(-0.6, 0.6) * _speed / TOP_SPEED if absf(_x) > 0.92 else 0.0
	var width := 900.0 * LENS / CAR_Z * 160.0
	var tall := width * _mine.get_height() / _mine.get_width()
	var y := 112.0 + EYE * LENS / CAR_Z * 160.0 + shake
	y = minf(y, 222.0)
	draw_set_transform(Vector2(160, y), _turn * 0.05 + sin(_spin * 14.0) * _spin * 0.25)
	draw_rect(Rect2(-width / 2, -3, width, 4), Color(0, 0, 0, 0.4))
	draw_texture_rect(_mine, Rect2(-width / 2 + _turn * 3.0, -tall, width, tall), false,
			Color(0.75, 0.75, 0.85) if strip.place == Place.TUNNEL else Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _paint_dash() -> void:
	draw_rect(Rect2(0, 0, 320, 17), Color(0, 0, 0, 0.55))
	text(str(score), Vector2(6, 5))
	var low := _time < 10.0 and fmod(_time, 0.5) < 0.25
	text("%02d" % ceili(maxf(_time, 0.0)), Vector2(160, 2), Color("ff4d5e") if low else ink, 2, 0.5)
	text("%d MPH" % int(_speed / TOP_SPEED * 120), Vector2(314, 5), Color.WHITE, 1, 1.0)
	text("STAGE %d" % _stage, Vector2(6, 21), Color("a9b0c0"))
	# How far it is to the next checkpoint.
	var road := Rect2(80, 23, 160, 3)
	draw_rect(road.grow(1), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(road.position, Vector2(road.size.x * fposmod(_at / STRIP / STAGE, 1.0), 3)), ink)
	draw_rect(Rect2(road.end.x, road.position.y - 3, 2, 9), Color.WHITE)
	if _notice_for > 0.0:
		text(_notice, Vector2(160, 60), ink, 2 if _notice.length() < 14 else 1, 0.5)
	if _time <= 0.0:
		text("TIME UP", Vector2(160, 80), Color("ff4d5e"), 3, 0.5)


func _paint_title() -> void:
	_sky = clock * 6.0
	_paint_sky_and_city()
	draw_rect(Rect2(0, 128, 320, 112), Color("1a2236"))
	_quad(Vector2(-60, 240), Vector2(380, 240), Vector2(168, 128), Vector2(152, 128), Color("2b3044"))
	draw_rect(Rect2(60, 84, 200, 156), Color(0.04, 0.05, 0.1, 0.7))
