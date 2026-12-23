class_name PoolStar
extends Node3D
## A sea star. It clings to fingers that wait, can be turned over in the palm,
## and creeps along the sand when left alone.

const CLING_SECONDS := 0.7
const CREEP := 0.0016

var at := Vector2.ZERO
var held := false

var _pool: PoolTouch
var _skin: ShaderMaterial
var _body: MeshInstance3D
var _clung := 0.0
var _hug := 0.0
var _over := 0.0 # 0 on its feet, 1 on its back.
var _wants_over := 0.0
var _way := 0.0


func _init(pool: PoolTouch, start: Vector2, top: Color, below: Color, number: int) -> void:
	_pool = pool
	_skin = pool.wet(PoolTouch.WET, {"color": top, "below": below})
	pool.add_child(self)
	_body = PoolModels.add(self, "star", _skin)
	_body.scale = Vector3.ONE * [0.82, 0.95, 0.68, 0.76][number]
	_way = number * 1.9
	rotation.y = number * 1.3
	settle(start)


func settle(new_at: Vector2) -> void:
	at = new_at
	held = false
	_over = 0.0
	_wants_over = 0.0
	position = Vector3(at.x, PoolTouch.bed(at) + 0.007, at.y)


## Called while fingers rest on it. True once it has hold of them.
func cling(delta: float) -> bool:
	_clung += delta * 2.0
	return _clung > CLING_SECONDS * 2.0


func lift() -> void:
	held = true
	_clung = 0.0
	_wants_over = 0.0


func turn_over() -> void:
	_wants_over = 1.0 - _wants_over


func put_back() -> void:
	held = false
	at = Vector2(_pool.hand_at.x, _pool.hand_at.z)
	while PoolTouch.depth_in(at) < 0.12:
		at *= 0.95
	_pool.ripple(at, 1.0)
	_pool.sound("aquarium_dip", position, -8.0, 0.8)


func live(delta: float) -> void:
	_clung = maxf(_clung - delta, 0.0)
	var goal: Vector3
	if held:
		# On the open palm.
		goal = _pool.hand_at + Vector3(0.0, 0.052, 0.0)
		position = position.lerp(goal, 1.0 - exp(-11.0 * delta))
	else:
		if at.distance_to(Vector2(_pool.hand_at.x, _pool.hand_at.z)) > 0.3:
			var step := Vector2(sin(_way), cos(_way)) * CREEP * delta
			if PoolTouch.depth_in(at + step * 50.0) > 0.14:
				at += step
			else:
				_way += 1.7
		goal = Vector3(at.x, PoolTouch.bed(at) + 0.007 + _over * 0.012, at.y)
		if position.y > goal.y + 0.002 or Vector2(position.x, position.z).distance_to(at) > 0.004: # Sinks slowly, rocking.
			position = position.move_toward(goal, delta * (0.22 if position.y < PoolTouch.WATER else 0.7))
		elif _over > 0.5: # It rights itself in its own time.
			_wants_over = 0.0
	_over = move_toward(_over, _wants_over, delta * (2.2 if held else 0.07))
	var turned := smoothstep(0.0, 1.0, _over)
	_body.rotation.x = PI * turned
	_body.position.y = sin(turned * PI) * 0.05 * (1.0 if held else 0.7)
	var hug := 0.55 if held else 0.35 * _clung
	if held or _over > 0.05:
		hug += 0.35 * sin(Time.get_ticks_msec() * 0.0011) + sin(turned * PI) * 0.8
	_hug = lerpf(_hug, hug, 1.0 - exp(-3.0 * delta))
	_skin.set_shader_parameter(&"hug", _hug)
	_skin.set_shader_parameter(&"dry", 1.0 if position.y > PoolTouch.WATER else 0.0)
