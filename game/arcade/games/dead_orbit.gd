extends ArcadeGame
## Drift through what is left of the satellites and break it into smaller
## pieces. Drawn in glowing lines, like a vector screen.

const TURN := 4.2
const THRUST := 190.0
const BULLET_SPEED := 420.0
const RADII: Array[float] = [10.0, 20.0, 36.0]
const POINTS: Array[int] = [100, 50, 20]
const GLOW := Color("7dffb0")

class Wreck:
	var at := Vector2.ZERO
	var motion := Vector2.ZERO
	var turn := 0.0
	var spin := 0.0
	var rank := 2
	var outline: PackedVector2Array

class Probe:
	var at := Vector2.ZERO
	var motion := Vector2.ZERO
	var next_shot := 1.5
	var small := false

var _wrecks: Array[Wreck] = []
var _bullets: Array[Array] = [] # [place, motion, seconds left, hostile]
var _bits: Array[Array] = [] # [from, to, motion, seconds left]
var _probe: Probe
var _probe_in := 20.0
var _at := Vector2.ZERO
var _motion := Vector2.ZERO
var _facing := 0.0
var _lives := 3
var _wave := 0
var _dead := 0.0
var _safe := 0.0
var _next_life := 10000
var _beat := 0.0
var _beat_low := false
var _pushing := false


func _setup() -> void:
	size = Vector2i(400, 300)
	detail = 3
	title = "DEAD ORBIT"
	controls = ["A D  TURN   W  THRUST", "SPACE  FIRE   Q  JUMP"]
	ink = GLOW
	paper = Color("020604")
	par = 18000
	for i: int in 5:
		_add_wreck(Vector2(randf() * 400, randf() * 300), 2)


func _start() -> void:
	_lives = 3
	_wave = 0
	_dead = 0.0
	_next_life = 10000
	_wrecks.clear()
	_bullets.clear()
	_bits.clear()
	_probe = null
	_probe_in = 20.0
	_reset_ship()


func _reset_ship() -> void:
	_at = Vector2(size) / 2.0
	_motion = Vector2.ZERO
	_facing = -PI / 2.0
	_safe = 2.5


func _add_wreck(at: Vector2, rank: int, push := Vector2.ZERO) -> void:
	var wreck := Wreck.new()
	wreck.at = at
	wreck.rank = rank
	wreck.motion = push + Vector2.from_angle(randf() * TAU) * randf_range(14, 34) * (4 - rank) * 0.6
	wreck.spin = randf_range(-1.4, 1.4)
	var corners := 11
	for i: int in corners:
		# Alternate long and short sides look like torn panels, not stones.
		var reach := RADII[rank] * (randf_range(0.85, 1.1) if i % 3 != 0 else randf_range(0.45, 0.75))
		wreck.outline.append(Vector2.from_angle(TAU * i / corners) * reach)
	wreck.outline.append(wreck.outline[0])
	_wrecks.append(wreck)


func _tick() -> void:
	for wreck: Wreck in _wrecks:
		wreck.at = _wrap(wreck.at + wreck.motion * TICK)
		wreck.turn += wreck.spin * TICK
	for i: int in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		bit[0] += bit[2] * TICK
		bit[1] += bit[2] * TICK
		bit[3] -= TICK
		if bit[3] <= 0.0:
			_bits.remove_at(i)
	_move_bullets()
	_move_probe()
	if _dead > 0.0:
		engine = 0.0
		_dead -= TICK
		if _dead <= 0.0:
			if _lives <= 0:
				finish_game()
				return
			_reset_ship()
	else:
		_fly()
	if _wrecks.is_empty() and _probe == null:
		_wave += 1
		for i: int in mini(3 + _wave, 11):
			var spot := Vector2.from_angle(randf() * TAU) * randf_range(150, 210) + _at
			_add_wreck(_wrap(spot), 2)
	_beat -= TICK
	if _beat <= 0.0 and _dead <= 0.0:
		_beat = clampf(0.25 + _wrecks.size() * 0.07, 0.3, 1.0)
		_beat_low = not _beat_low
		sound(ArcadeSound.tone(70 if _beat_low else 62, 45, 0.16, ArcadeSound.Wave.TRIANGLE, 0.9))
	if score >= _next_life:
		_next_life += 10000
		_lives += 1
		sound(ArcadeSound.tune([[660, 660, 0.08], [880, 880, 0.08], [1320, 1320, 0.2]]))


func _fly() -> void:
	_safe = maxf(_safe - TICK, 0.0)
	_facing += stick.x * TURN * TICK
	_pushing = stick.y < -0.3
	engine = 0.45 if _pushing else 0.0
	if _pushing:
		_motion += Vector2.from_angle(_facing) * THRUST * TICK
	_motion = (_motion * (1.0 - 0.35 * TICK)).limit_length(300)
	_at = _wrap(_at + _motion * TICK)
	if fire_tapped and _bullets.filter(func(shot: Array) -> bool: return not shot[3]).size() < 5:
		_bullets.append([_at + Vector2.from_angle(_facing) * 9, Vector2.from_angle(_facing) * BULLET_SPEED + _motion * 0.5, 0.75, false])
		sound(ArcadeSound.tone(1000, 200, 0.12, ArcadeSound.Wave.SQUARE, 0.25))
	if extra_tapped:
		_at = Vector2(randf() * size.x, randf() * size.y)
		_motion = Vector2.ZERO
		_safe = 0.4
		sound(ArcadeSound.tone(200, 2000, 0.25, ArcadeSound.Wave.TRIANGLE, 0.4))
	if _safe > 0.0:
		return
	for wreck: Wreck in _wrecks:
		if wreck.at.distance_to(_at) < RADII[wreck.rank] * 0.85 + 5:
			_break(wreck, false)
			_lose_ship()
			return


func _lose_ship() -> void:
	_lives -= 1
	_dead = 2.4
	_pushing = false
	for i: int in 8:
		_bits.append([_at, _at + Vector2.from_angle(randf() * TAU) * 9, _motion * 0.3 + Vector2.from_angle(randf() * TAU) * 40, 1.8])
	sound(ArcadeSound.tone(500, 30, 1.1, ArcadeSound.Wave.NOISE, 1.0))


func _move_bullets() -> void:
	for i: int in range(_bullets.size() - 1, -1, -1):
		var shot := _bullets[i]
		shot[0] = _wrap(shot[0] + shot[1] * TICK)
		shot[2] -= TICK
		var spent: bool = shot[2] <= 0.0
		if shot[3]:
			if _dead <= 0.0 and _safe <= 0.0 and (shot[0] as Vector2).distance_to(_at) < 8:
				_lose_ship()
				spent = true
		else:
			for wreck: Wreck in _wrecks:
				if wreck.at.distance_to(shot[0]) < RADII[wreck.rank]:
					_break(wreck, true)
					spent = true
					break
			if not spent and _probe != null and _probe.at.distance_to(shot[0]) < 13:
				score += 1000 if _probe.small else 300
				_burst(_probe.at, 10)
				_probe = null
				spent = true
		if spent:
			_bullets.remove_at(i)


func _break(wreck: Wreck, scored: bool) -> void:
	if scored:
		score += POINTS[wreck.rank]
	_wrecks.erase(wreck)
	_burst(wreck.at, 5)
	sound(ArcadeSound.tone(260 + (2 - wreck.rank) * 200, 50, 0.3, ArcadeSound.Wave.NOISE, 0.8))
	if wreck.rank > 0:
		for i: int in 2:
			_add_wreck(wreck.at, wreck.rank - 1, wreck.motion * 0.6)


func _burst(at: Vector2, count: int) -> void:
	for i: int in count:
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append([at, at + way * 3, way * randf_range(30, 90), randf_range(0.3, 0.7)])


func _move_probe() -> void:
	if _probe == null:
		_probe_in -= TICK
		if _probe_in <= 0.0 and _dead <= 0.0:
			_probe_in = randf_range(14, 24)
			_probe = Probe.new()
			_probe.small = score > 8000 and randf() < 0.6
			var side := 1.0 if randf() < 0.5 else -1.0
			_probe.at = Vector2(200 - side * 205, randf_range(40, 260))
			_probe.motion = Vector2(side * (85 if _probe.small else 60), 0)
		return
	_probe.motion.y = sin(clock * 1.7) * 40
	_probe.at += _probe.motion * TICK
	_probe.next_shot -= TICK
	if _probe.next_shot <= 0.0 and _dead <= 0.0:
		_probe.next_shot = 1.0
		var aim := (_at - _probe.at).angle() + randf_range(-1, 1) * (0.15 if _probe.small else 0.6)
		_bullets.append([_probe.at, Vector2.from_angle(aim) * 170, 1.6, true])
		sound(ArcadeSound.tone(500, 900, 0.12, ArcadeSound.Wave.SAW, 0.3))
	if _probe.at.x < -10 or _probe.at.x > size.x + 10:
		_probe = null


func _wrap(at: Vector2) -> Vector2:
	return Vector2(fposmod(at.x, size.x), fposmod(at.y, size.y))


func _glow_line(points: PackedVector2Array, color := GLOW) -> void:
	draw_polyline(points, Color(color, 0.18), 4.0, true)
	draw_polyline(points, color, 1.1, true)


func _paint() -> void:
	_paint_wrecks()
	for shot: Array in _bullets:
		draw_circle(shot[0], 3.2, Color(GLOW, 0.2))
		draw_circle(shot[0], 1.3, Color("ff8a8a") if shot[3] else Color.WHITE)
	for bit: Array in _bits:
		draw_line(bit[0], bit[1], Color(GLOW, minf(bit[3], 1.0)), 1.1, true)
	if _probe != null:
		var s := 0.65 if _probe.small else 1.0
		draw_set_transform(_probe.at, 0.0, Vector2(s, s))
		_glow_line([Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6), Vector2(-6, -6)], Color("ff8a8a"))
		for side: float in [-1.0, 1.0]:
			_glow_line([Vector2(6 * side, 0), Vector2(9 * side, 0), Vector2(9 * side, -5), Vector2(20 * side, -5),
					Vector2(20 * side, 5), Vector2(9 * side, 5), Vector2(9 * side, 0)], Color("ff8a8a"))
		draw_set_transform(Vector2.ZERO)
	if _dead <= 0.0 and (_safe <= 0.0 or fmod(clock, 0.25) < 0.15):
		_paint_ship(_at, _facing)
	text(str(score), Vector2(10, 8), GLOW, 2)
	text("BEST %d" % maxi(table()[0][1], score), Vector2(390, 8), Color(GLOW, 0.6), 1, 1.0)
	for i: int in mini(_lives - (1 if _dead <= 0.0 else 0), 6):
		_paint_ship(Vector2(17 + i * 14, 36), -PI / 2.0)


func _paint_ship(at: Vector2, facing: float) -> void:
	draw_set_transform(at, facing)
	_glow_line([Vector2(9, 0), Vector2(-7, -6), Vector2(-4, 0), Vector2(-7, 6), Vector2(9, 0)], Color.WHITE)
	if _pushing and at == _at and randf() < 0.7:
		_glow_line([Vector2(-6, -3), Vector2(-14, 0), Vector2(-6, 3)], Color("ffb14a"))
	draw_set_transform(Vector2.ZERO)


func _paint_wrecks() -> void:
	for wreck: Wreck in _wrecks:
		draw_set_transform(wreck.at, wreck.turn)
		_glow_line(wreck.outline)
	draw_set_transform(Vector2.ZERO)


func _paint_title() -> void:
	_paint_wrecks()
	draw_rect(Rect2(0, 0, 400, 300), Color(0, 0, 0, 0.45))
