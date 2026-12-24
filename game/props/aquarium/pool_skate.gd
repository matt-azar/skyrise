class_name PoolSkate
extends Node3D
## A little skate in the touch pool. It glides, naps on the sand, comes up under
## a hand that keeps still and leaves one that does not.

enum Mood { GLIDE, NAP, CURIOUS, FLEE }

const CRUISE := 0.17
const DASH := 0.95
const TINTS: Array[String] = ["#ffffff", "#d8d0c4", "#fff0d8"]
## The larger stones and the anemones: x, z and size.
const ROCKS: Array[Vector3] = [
	Vector3(-1.45, -0.62, 0.17), Vector3(1.5, -0.55, 0.19), Vector3(0.25, -0.83, 0.16), Vector3(-1.55, 0.6, 0.12), Vector3(1.35, 0.68, 0.13),
	Vector3(-1.2, -0.75, 0.11), Vector3(1.2, -0.72, 0.12), Vector3(0.0, -0.7, 0.1), Vector3(1.72, 0.02, 0.1), Vector3(-1.7, -0.2, 0.1), Vector3(-1.36, 0.42, 0.06),
]

var mood := Mood.GLIDE
var heading := 0.0

var _pool: PoolTouch
var _skin: ShaderMaterial
var _speed := CRUISE
var _beat := 0.0
var _left := 4.0
var _wander := 0.0
var _number := 0
var _bank := 0.0
var _seen_enough := 0.0


func _init(pool: PoolTouch, number: int) -> void:
	_pool = pool
	_number = number
	_skin = pool.wet(PoolTouch.WET, {"flap": 0.03, "color": Color(TINTS[number])})
	pool.add_child(self)
	PoolModels.add(self, "skate", _skin)
	scale = Vector3.ONE * [1.0, 0.86, 1.12][number]
	position = Vector3([-0.4, 1.1, -1.1][number], 0.4, [-0.4, 0.05, 0.1][number])
	heading = number * 2.1
	_left = 3.0 + number * 4.0
	_beat = number * 2.0


func swim(delta: float) -> void:
	var at := Vector2(position.x, position.z)
	var hand := Vector2(_pool.hand_at.x, _pool.hand_at.z - 0.05)
	_left -= delta
	_seen_enough -= delta
	_choose(at, hand)
	var ahead := Vector2(sin(heading), -cos(heading))
	var wanted := heading
	var pace := CRUISE
	var height := PoolTouch.bed(at) + 0.07 + 0.03 * sin(_beat * 0.13 + _number)
	var stone := 0.0 # Over the stones, not through them.
	for rock: Vector3 in ROCKS:
		stone = maxf(stone, 1.0 - smoothstep(rock.z, rock.z + 0.24, at.distance_to(Vector2(rock.x, rock.y))))
	height = minf(height + stone * 0.12, PoolTouch.WATER - 0.055)
	if stone > 0.1 and mood == Mood.NAP:
		mood = Mood.GLIDE
	match mood:
		Mood.GLIDE:
			_wander = clampf(_wander + randf_range(-1.0, 1.0) * delta * 1.6, -0.5, 0.5)
			wanted = heading + _wander
		Mood.NAP:
			pace = 0.0
			height = PoolTouch.bed(at) + 0.012
		Mood.CURIOUS:
			var target := hand if _pool.still_for > 0.0 else Vector2(_pool.company.x, _pool.company.z)
			var away := target - at
			wanted = atan2(away.x, -away.y) if away.length() > 0.05 else heading
			# Slide under the palm, on past it, and round again.
			pace = CRUISE * 1.25 if away.length() > 0.3 else 0.055
			height = lerpf(PoolTouch.WATER - 0.052, height, clampf((away.length() - 0.12) / 0.4, 0.0, 1.0))
		Mood.FLEE:
			var away := at - hand
			wanted = atan2(away.x, -away.y)
			pace = DASH * clampf(_left * 0.8, 0.25, 1.0)
	# Turn before the tiles.
	var next := at + ahead * (0.26 + _speed * 0.3)
	var room := PoolTouch.depth_in(next)
	if room < 0.12 and mood != Mood.NAP:
		var middle := -at
		wanted = atan2(middle.x, -middle.y)
	for other: PoolSkate in _pool.skates:
		if other != self and other.position.distance_to(position) < 0.36 and mood != Mood.NAP:
			var apart := position - other.position
			wanted = lerp_angle(wanted, atan2(apart.x, -apart.z), 0.6)
	var turn := clampf(angle_difference(heading, wanted), -1.0, 1.0) * (1.7 + _speed * 4.0) * delta
	if mood != Mood.NAP:
		heading = wrapf(heading + turn, -PI, PI)
	_speed = lerpf(_speed, pace, 1.0 - exp(-(5.0 if mood == Mood.FLEE else 1.4) * delta))
	at += Vector2(sin(heading), -cos(heading)) * _speed * delta
	if PoolTouch.depth_in(at) < 0.14: # Never through the wall.
		at = at.lerp(at * 0.9, minf(delta * 6.0, 1.0))
	position = Vector3(at.x, lerpf(position.y, height, 1.0 - exp(-1.6 * delta)), at.y)
	_bank = lerpf(_bank, clampf(turn / maxf(delta, 0.001), -1.6, 1.6) * 0.2, 1.0 - exp(-4.0 * delta))
	rotation = Vector3(0, -heading, -_bank)
	_beat += delta * (1.4 + _speed * 13.0)
	_skin.set_shader_parameter(&"beat", -_beat)
	_skin.set_shader_parameter(&"flap", 0.006 if mood == Mood.NAP else 0.02 + minf(_speed, 0.6) * 0.045)


func _choose(at: Vector2, hand: Vector2) -> void:
	var away := at.distance_to(hand)
	if _pool.fright > 0.5 and away < 0.95:
		if mood != Mood.FLEE:
			_pool.ripple(at, 0.8)
		mood = Mood.FLEE
		_left = 2.6
		return
	if mood == Mood.CURIOUS and away < 0.13 and _pool.still_for > 0.0 and position.y > PoolTouch.WATER - 0.09:
		_pool.felt("skate")
		if _left > 6.0:
			_left = 6.0
	var called := _pool.still_for > PoolTouch.STILL and away < 1.5 and _pool.hand_at.y > PoolTouch.WATER - 0.06
	if _pool.company != Vector3.INF and at.distance_to(Vector2(_pool.company.x, _pool.company.z)) < 1.6 and _number != 0:
		called = true
	if called and mood != Mood.CURIOUS and _seen_enough <= 0.0:
		mood = Mood.CURIOUS
		_left = 14.0
	if mood == Mood.CURIOUS and (not called or _left <= 0.0):
		mood = Mood.GLIDE
		_seen_enough = 5.0 + _number * 3.0
		_left = randf_range(8.0, 18.0)
	elif _left <= 0.0:
		mood = Mood.NAP if mood == Mood.GLIDE and PoolTouch.depth_in(at) > 0.25 else Mood.GLIDE
		_left = randf_range(5.0, 11.0) if mood == Mood.NAP else randf_range(10.0, 24.0)
