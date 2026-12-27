extends ArcadeGame
## A fixed shooter. Moths come out of the dark for the last lit lamp, settle in
## rows, then dive. Their dust feeds the lamp, and a full lamp burns bright.

enum Flight {WAITING, ARRIVING, ROOSTING, DIVING, RETURNING}

const COLUMNS := 8
const ROWS := 4
const SLOT := Vector2(22, 19)
const ROOST_TOP := 44.0
const FLOOR_Y := 296.0
const SPEED := 2.2
const SHOT_SPEED := 6.0
const FULL := 24
const BRIGHT_SECONDS := 6.0
## By row: points while roosting, and hits to bring down. Diving pays double.
const POINTS: Array[int] = [150, 80, 80, 50]
const HITS: Array[int] = [2, 1, 1, 1]

const LAMP := [
	".......", "......W", ".....WY", ".....WY", "....gWY", "....gwW", "...ggww", "..gkggw",
	".gwkggg", "ggwkkgg", "g.g..gg",
]
const MOTH_OPEN := [
	"..x....", "...x..x", "xx..xxx", "xyyxxky", "xyyyxxx", ".xyyxxx", "..xx.xx", ".xy..xx", ".x....x",
]
const MOTH_SHUT := [
	"...x...", "....x.x", "....xxx", "...xxky", "...yxxx", "..xyxxx", "..xy.xx", "..xx.xx", "...x..x",
]
const WINGS: Array[String] = ["RY", "Pp", "CB", "Nn"]

class Moth:
	var row := 0
	var column := 0
	var at := Vector2(-40, -40)
	var flight := Flight.WAITING
	var path: Curve2D
	var along := 0.0
	var delay := 0.0
	var hits := 1
	var next_shot := 0.0
	var tilt := 0.0

var _lamp: ImageTexture
var _open: Array[ImageTexture] = []
var _shut: Array[ImageTexture] = []
var _moths: Array[Moth] = []
var _shots: Array[Vector2] = []
var _sparks: Array[Vector4] = [] # Enemy shots: place and motion.
var _dust: Array[Vector2] = []
var _puffs: Array[Vector3] = [] # Place and age.
var _stars: Array[Vector3] = []
var _x := 120.0
var _lives := 3
var _wave := 0
var _light := 0
var _bright := 0.0
var _cooldown := 0.0
var _gone := 0.0 # Seconds until the lamp comes back.
var _safe := 0.0
var _dive_in := 0.0
var _notice := 0.0
var _swarm := false
var _caught := 0
var _haul := "" # What the last swarm was worth.
var _extra_life := 20000


func _setup() -> void:
	size = Vector2i(240, 320)
	title = "MOTH HOUR"
	controls = ["A D  MOVE", "SPACE  FIRE"]
	ink = Color("ffe16b")
	paper = Color("080713")
	par = 24000
	_lamp = PixelArt.texture(PixelArt.mirrored(LAMP))
	for wings: String in WINGS:
		_open.append(_moth_texture(MOTH_OPEN, wings))
		_shut.append(_moth_texture(MOTH_SHUT, wings))
	for i: int in 60:
		_stars.append(Vector3(randf() * size.x, randf() * size.y, randf_range(0.15, 0.7)))


func _moth_texture(rows: Array, wings: String) -> ImageTexture:
	var colored := PixelArt.mirrored(rows).map(func(row: String) -> String:
			return row.replace("y", wings[1]).replace("x", wings[0]))
	return PixelArt.texture(colored)


func _start() -> void:
	_x = size.x / 2.0
	_lives = 3
	_wave = 0
	_light = 0
	_bright = 0.0
	_gone = 0.0
	_safe = 0.0
	_extra_life = 20000
	_shots.clear()
	_sparks.clear()
	_dust.clear()
	_puffs.clear()
	_next_wave()


func _next_wave() -> void:
	_wave += 1
	_notice = 2.0
	_swarm = _wave % 4 == 0
	_caught = 0
	if _wave % 4 != 1 or _wave == 1:
		_haul = ""
	_moths.clear()
	_dive_in = 4.0
	var group := 0
	for start: int in range(0, COLUMNS * ROWS, 8):
		var path := _swarm_path(group) if _swarm else _entry_path(group)
		for i: int in 8:
			var number := start + i
			var moth := Moth.new()
			moth.row = number / COLUMNS
			moth.column = number % COLUMNS
			moth.hits = 1 if _swarm else HITS[moth.row]
			moth.path = path
			moth.delay = 1.6 + group * 2.1 + i * 0.13
			moth.next_shot = randf_range(0.5, 2.0)
			_moths.append(moth)
		group += 1
	sound(ArcadeSound.tune([[330, 330, 0.1], [440, 440, 0.1], [523, 523, 0.1], [659, 659, 0.25]],
			ArcadeSound.Wave.TRIANGLE, 0.6))


func _entry_path(group: int) -> Curve2D:
	var side := 1.0 if group % 2 == 0 else -1.0
	var place := func(x: float, y: float) -> Vector2: return Vector2(120 + side * x, y)
	var path := Curve2D.new()
	if group < 2:
		path.add_point(place.call(30, -16), Vector2.ZERO, Vector2(0, 60))
		path.add_point(place.call(-80, 170), Vector2(side * 50, -40), Vector2(side * -30, 40))
		path.add_point(place.call(-60, 225), Vector2(side * -30, 0), Vector2(side * 40, 0))
		path.add_point(place.call(-20, 170), Vector2(0, 40), Vector2(0, -40))
	else:
		path.add_point(place.call(136, 250), Vector2.ZERO, Vector2(side * -60, 0))
		path.add_point(place.call(20, 190), Vector2(side * 40, 30), Vector2(side * -40, -30))
		path.add_point(place.call(-50, 160), Vector2(0, 40), Vector2(0, -40))
		path.add_point(place.call(0, 130), Vector2(side * -40, 0), Vector2(side * 30, 0))
	return path


func _swarm_path(group: int) -> Curve2D:
	var side := 1.0 if group % 2 == 0 else -1.0
	var path := Curve2D.new()
	var low := 200.0 + 15.0 * group
	path.add_point(Vector2(120 + side * 136, 40 + group * 25), Vector2.ZERO, Vector2(side * -80, 0))
	path.add_point(Vector2(120 - side * 70, low), Vector2(0, -70), Vector2(0, 50))
	path.add_point(Vector2(120 + side * 40, low - 20), Vector2(0, 50), Vector2(0, -80))
	path.add_point(Vector2(120 - side * 136, 60), Vector2(side * 60, 0), Vector2.ZERO)
	return path


func _roost(moth: Moth) -> Vector2:
	var sway := sin(clock * 1.1) * 14.0
	var breath := 1.0 + sin(clock * 1.7) * 0.05
	return Vector2(120 + sway + (moth.column - (COLUMNS - 1) / 2.0) * SLOT.x * breath,
			ROOST_TOP + moth.row * SLOT.y * breath)


func _tick() -> void:
	_notice -= TICK
	_bright = maxf(_bright - TICK, 0.0)
	_safe = maxf(_safe - TICK, 0.0)
	_cooldown -= TICK
	if _gone > 0.0:
		_gone -= TICK
		if _gone <= 0.0:
			if _lives <= 0:
				finish_game()
				return
			_safe = 2.0
			_x = size.x / 2.0
	else:
		_x = clampf(_x + stick.x * SPEED, 10, size.x - 10)
		if fire and _cooldown <= 0.0 and _shots.size() < (9 if _bright > 0.0 else 3):
			_shoot()
	_move_shots()
	_move_moths()
	_move_sparks()
	_move_dust()
	for i: int in range(_puffs.size() - 1, -1, -1):
		_puffs[i].z += TICK
		if _puffs[i].z > 0.4:
			_puffs.remove_at(i)
	if _moths.is_empty() and _dust.is_empty() and _gone <= 0.0:
		if _swarm:
			var bonus := _caught * 100 + (3000 if _caught == COLUMNS * ROWS else 0)
			score += bonus
			_haul = "CAUGHT %d OF %d  +%d" % [_caught, COLUMNS * ROWS, bonus]
		_next_wave()
	if score >= _extra_life:
		_extra_life += 40000
		_lives += 1
		sound(ArcadeSound.tune([[660, 660, 0.08], [880, 880, 0.08], [1320, 1320, 0.2]]))


func _shoot() -> void:
	_cooldown = 0.13 if _bright > 0.0 else 0.2
	_shots.append(Vector2(_x, FLOOR_Y - 8))
	if _bright > 0.0:
		_shots.append(Vector2(_x - 9, FLOOR_Y - 2))
		_shots.append(Vector2(_x + 9, FLOOR_Y - 2))
	sound(ArcadeSound.tone(1300, 500, 0.09, ArcadeSound.Wave.SQUARE, 0.25))


func _move_shots() -> void:
	for i: int in range(_shots.size() - 1, -1, -1):
		_shots[i].y -= SHOT_SPEED
		if _shots[i].y < -8:
			_shots.remove_at(i)
			continue
		for moth: Moth in _moths:
			if moth.flight != Flight.WAITING and absf(moth.at.x - _shots[i].x) < 8 \
					and absf(moth.at.y - _shots[i].y) < 8:
				_shots.remove_at(i)
				_hit(moth)
				break


func _hit(moth: Moth) -> void:
	moth.hits -= 1
	if moth.hits > 0:
		sound(ArcadeSound.tone(300, 420, 0.08, ArcadeSound.Wave.TRIANGLE, 0.5))
		return
	var points := POINTS[moth.row]
	if moth.flight != Flight.ROOSTING:
		points *= 2
	score += points
	_caught += 1
	_puffs.append(Vector3(moth.at.x, moth.at.y, 0))
	if not _swarm and randf() < 0.6:
		_dust.append(moth.at)
	_moths.erase(moth)
	sound(ArcadeSound.tone(700, 90, 0.18, ArcadeSound.Wave.NOISE, 0.7))


func _move_moths() -> void:
	var pace := 1.0 + minf(_wave, 12) * 0.06
	var settled := true
	for moth: Moth in _moths.duplicate():
		match moth.flight:
			Flight.WAITING:
				settled = false
				moth.delay -= TICK
				if moth.delay <= 0.0:
					moth.flight = Flight.ARRIVING
			Flight.ARRIVING:
				settled = false
				moth.along += 2.5 * pace
				if moth.along >= moth.path.get_baked_length():
					if _swarm:
						_moths.erase(moth)
						continue
					moth.flight = Flight.RETURNING
				else:
					_fly_to(moth, moth.path.sample_baked(moth.along))
			Flight.RETURNING:
				settled = false
				var home := _roost(moth)
				_fly_to(moth, moth.at.move_toward(home, 2.6 * pace))
				if moth.at.distance_to(home) < 2.0:
					moth.flight = Flight.ROOSTING
			Flight.ROOSTING:
				moth.at = _roost(moth)
				moth.tilt = 0.0
			Flight.DIVING:
				moth.along += TICK
				var chase := clampf(_x - moth.at.x, -1.0, 1.0) * 0.9
				var weave := sin(moth.along * 5.0 + moth.column) * 1.9
				_fly_to(moth, moth.at + Vector2((chase + weave) * pace, 1.9 * pace))
				moth.next_shot -= TICK
				if moth.next_shot <= 0.0 and moth.at.y < 220:
					moth.next_shot = randf_range(0.9, 1.8) / pace
					_spark(moth.at)
				if moth.at.y > size.y + 12:
					moth.at = Vector2(_roost(moth).x, -14)
					moth.flight = Flight.RETURNING
		if moth.flight != Flight.WAITING and moth.at.distance_to(Vector2(_x, FLOOR_Y)) < 11:
			moth.hits = 1
			if _lose_lamp():
				_hit(moth)
	if _swarm or _gone > 0.0:
		return
	_dive_in -= TICK
	# The last few never rest.
	if _dive_in <= 0.0 and (settled or _moths.size() < 8):
		_dive_in = randf_range(0.7, 2.0) / pace
		var resting := _moths.filter(func(moth: Moth) -> bool: return moth.flight == Flight.ROOSTING)
		for i: int in mini(1 + _wave / 3, resting.size()):
			var moth: Moth = resting.pick_random()
			moth.flight = Flight.DIVING
			moth.along = 0.0
			moth.next_shot = 0.5
		if not resting.is_empty():
			sound(ArcadeSound.tone(900, 260, 0.5, ArcadeSound.Wave.TRIANGLE, 0.4))


func _fly_to(moth: Moth, place: Vector2) -> void:
	var way := place - moth.at
	if way.length() > 0.3 and moth.at.x > -30:
		moth.tilt = lerpf(moth.tilt, clampf(way.x * 0.25, -0.7, 0.7), 0.2)
	moth.at = place


func _spark(from: Vector2) -> void:
	var way := (Vector2(_x, FLOOR_Y) - from).normalized() * (1.7 + minf(_wave, 10) * 0.09)
	_sparks.append(Vector4(from.x, from.y, way.x, way.y))


func _move_sparks() -> void:
	for i: int in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[i]
		spark += Vector4(spark.z, spark.w, 0, 0)
		_sparks[i] = spark
		if spark.y > size.y or spark.x < 0 or spark.x > size.x:
			_sparks.remove_at(i)
		elif Vector2(spark.x, spark.y).distance_to(Vector2(_x, FLOOR_Y + 1)) < 6 and _lose_lamp():
			return # Losing the lamp clears every spark.


func _move_dust() -> void:
	for i: int in range(_dust.size() - 1, -1, -1):
		_dust[i] += Vector2(sin(clock * 4.0 + i) * 0.4, 1.0)
		if _gone <= 0.0 and _dust[i].distance_to(Vector2(_x, FLOOR_Y)) < 14:
			_dust.remove_at(i)
			score += 10
			_light += 1
			sound(ArcadeSound.tone(1000 + _light * 30, 1200 + _light * 30, 0.05, ArcadeSound.Wave.TRIANGLE, 0.4))
			if _light >= FULL:
				_light = 0
				_bright = BRIGHT_SECONDS
				sound(ArcadeSound.tone(200, 1400, 0.6, ArcadeSound.Wave.SAW, 0.4))
		elif _dust[i].y > size.y:
			_dust.remove_at(i)


## Returns false while nothing can hurt the lamp.
func _lose_lamp() -> bool:
	if _gone > 0.0 or _safe > 0.0:
		return false
	_lives -= 1
	_gone = 2.0
	_bright = 0.0
	_puffs.append(Vector3(_x, FLOOR_Y, -0.3))
	_sparks.clear()
	sound(ArcadeSound.tone(400, 40, 0.9, ArcadeSound.Wave.NOISE, 0.9))
	return true


func _paint() -> void:
	_paint_sky()
	if _gone <= 0.0:
		_paint_glow(Vector2(_x, FLOOR_Y - 6), 0.9 if _bright > 0.0 else 0.45)
	for speck: Vector2 in _dust:
		draw_rect(Rect2(speck.floor(), Vector2(2, 2)), Color("ffe16b") if fmod(clock, 0.2) < 0.1 else Color.WHITE)
	for moth: Moth in _moths:
		if moth.flight == Flight.WAITING:
			continue
		var flap := fmod(clock * (9.0 if moth.flight != Flight.ROOSTING else 3.0) + moth.column * 0.3, 1.0) < 0.5
		var picture := _open[moth.row] if flap else _shut[moth.row]
		var tint := Color(1.6, 1.6, 1.6) if moth.row == 0 and moth.hits == 1 else Color.WHITE
		draw_set_transform(moth.at.round(), snappedf(moth.tilt, 0.2))
		draw_texture(picture, Vector2(-7, -4), tint)
	draw_set_transform(Vector2.ZERO)
	for shot: Vector2 in _shots:
		draw_rect(Rect2(shot.round() - Vector2(1, 4), Vector2(2, 7)), Color("fff6c8"))
	for spark: Vector4 in _sparks:
		draw_rect(Rect2(roundf(spark.x) - 1, roundf(spark.y) - 1, 3, 3), Color("ff4d5e"))
		draw_rect(Rect2(roundf(spark.x), roundf(spark.y), 1, 1), Color.WHITE)
	for puff: Vector3 in _puffs:
		var age := (puff.z + 0.3) / 0.7
		for i: int in 8:
			var away := Vector2.from_angle(i * TAU / 8 + 0.3) * age * 16
			draw_rect(Rect2((Vector2(puff.x, puff.y) + away).round(), Vector2(2, 2)),
					Color(1, 0.8, 0.5, 1.0 - age))
	if _gone <= 0.0 and (_safe <= 0.0 or fmod(clock, 0.2) < 0.1):
		draw_texture(_lamp, Vector2(roundf(_x) - 7, FLOOR_Y - 6))
	_paint_status()


func _paint_status() -> void:
	text(str(score), Vector2(6, 5), Color.WHITE)
	text("BEST %d" % maxi(table()[0][1], score), Vector2(size.x - 6, 5), Color("ff6fd0"), 1, 1.0)
	for i: int in mini(_lives - (1 if _gone <= 0.0 else 0), 5):
		draw_texture(_lamp, Vector2(6 + i * 17, size.y - 13))
	var meter := Rect2(size.x - 76, size.y - 10, 70, 5)
	draw_rect(meter, Color("2a2740"))
	var share := _bright / BRIGHT_SECONDS if _bright > 0.0 else float(_light) / FULL
	draw_rect(Rect2(meter.position, Vector2(roundf(70 * share), 5)), Color("ffe16b") if _bright <= 0.0 else Color.WHITE)
	if _notice > 0.0:
		text("SWARM" if _swarm else "NIGHT %d" % _wave, Vector2(120, 150), ink, 2, 0.5)
		if _swarm:
			text("CATCH THEM ALL", Vector2(120, 172), Color.WHITE, 1, 0.5)
		elif not _haul.is_empty():
			text(_haul, Vector2(120, 172), Color.WHITE, 1, 0.5)


func _paint_sky() -> void:
	for star: Vector3 in _stars:
		var y := fposmod(star.y + clock * star.z * 12.0, size.y)
		draw_rect(Rect2(floorf(star.x), floorf(y), 1, 1), Color(0.6, 0.65, 1.0, star.z))


func _paint_glow(at: Vector2, strength: float) -> void:
	var tip := at + Vector2(0, -4)
	for ring: int in 3:
		var wide := 26.0 + ring * 20.0
		var tall := 120.0 + ring * 50.0
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-wide, -tall), tip + Vector2(wide, -tall)]),
				Color(1.0, 0.9, 0.5, 0.06 * strength))


func _paint_title() -> void:
	_paint_sky()
	_paint_glow(Vector2(120, 250), 1.0)
	draw_texture_rect(_lamp, Rect2(106, 240, 28, 22), false)
	for i: int in 4:
		draw_texture_rect((_open if i % 2 == 0 else _shut)[i], Rect2(38 + i * 44, 84 + (i % 2) * 6, 28, 18), false)
