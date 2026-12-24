class_name MobyBowerWhale
extends Node3D
## A mother or a child in the still pool. It looks along -Z and its nose is the
## origin. MobyBowerPool moves it, and bower_whale.gdshader sinks it.

enum { ROAM, COME, STAY, LEAVE }

const COW := 10.4
const CALF := 4.3

var size: float
var mode := ROAM
var is_calf: bool
## Seconds it goes on listening to somebody who hums.
var listening := 0.0
## 0 to 1: rolled over to look at the visitor.
var showing := 0.0
var clock: float
var joy := 0.0

var skin: ShaderMaterial
var eyes: Array[ShaderMaterial] = []

var _pool: Node3D
var _phase := 0.0
var _speed := 0.0
var _number: int
var _turning := 0.0


func _init(pool: Prop, calf: bool, number: int) -> void:
	_pool = pool
	is_calf = calf
	size = CALF if calf else COW
	_number = number
	clock = number * 37.0
	pool.add_child(self)
	skin = MobyBower.paint("whale", {"size": size, "stroke": 0.045 if calf else 0.03})
	var body := MobyBower.add(pool, "whales/calf" if calf else "whales/cow", skin, Vector3.ZERO, self)
	body.ignore_occlusion_culling = true
	body.visibility_range_end = 0.0
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var black := MobyBower.paint("whale", {"size": size, "stroke": 0.0, "eye": 1.0})
		var eye := MobyBower.add(pool, "whales/eye", black, Vector3(side * 0.0835, -0.031, 0.235) * size, self)
		eye.scale = Vector3(0.55, 1.0, 1.0) * (1.0 if calf else 1.5)
		eye.ignore_occlusion_culling = true
		eye.visibility_range_end = 0.0
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.append(black)
	transform = _roaming()


## Where it would be if nobody were here: slow rounds, the children nearer the
## light and never far from their mothers.
func _roaming() -> Transform3D:
	var turn := clock * (0.055 if is_calf else 0.030) + _number * 2.3
	var out := Vector2(1.9 + 0.35 * _number, 1.5 + 0.2 * _number) if is_calf else Vector2(3.6 + _number, 3.0)
	var way := 1.0 if _number % 2 == 0 else -1.0
	var deep := 3.1 + 0.9 * (_number % 3) + 0.5 * sin(clock * 0.09 + _number) if is_calf else 7.0 + 2.2 * _number + 0.7 * sin(clock * 0.05)
	var at := Vector3(cos(turn * way) * out.x, 0.44 - deep, sin(turn * way) * out.y)
	var ahead := Vector3(-sin(turn * way) * out.x, 0.12 * sin(clock * 0.11), cos(turn * way) * out.y) * way
	var facing := Basis.looking_at(ahead.normalized(), Vector3.UP)
	# "Floating on their sides, the mothers also seemed quietly eyeing us."
	var roll := (0.35 * sin(clock * 0.13 + _number * 2.0) + 0.45 * way) if is_calf else 1.05 * way
	facing = facing * Basis(Vector3.BACK, roll)
	# The nose leads by half a length.
	return Transform3D(facing, at + ahead.normalized() * size * 0.42)


func live(delta: float, goal: Transform3D) -> void:
	clock += delta * (0.25 if listening > 0.0 else 1.0)
	listening = maxf(listening - delta, 0.0)
	var wanted := goal if mode == COME or mode == STAY else _roaming()
	var way := wanted.origin - position
	var far := way.length()
	var top := 1.35 if is_calf else 1.9
	var pace := minf(far * 0.9, top) if mode != ROAM else minf(far * 1.6, top)
	if far > 0.0001:
		position += way / far * minf(pace * delta, far)
	_speed = lerpf(_speed, pace, 1.0 - exp(-1.5 * delta))
	var facing := wanted.basis
	if far > size * 0.55 and mode != STAY: # It looks where it is going until it is near.
		facing = Basis.looking_at((way / far * Vector3(1, 0.7, 1)).normalized(), Vector3.UP)
	var before := basis
	basis = basis.orthonormalized().slerp(facing.orthonormalized(), 1.0 - exp(-(0.9 if is_calf else 0.55) * delta))
	var swing := before.x.dot(basis.z) / maxf(delta, 0.001)
	_turning = lerpf(_turning, clampf(-swing * 1.4, -0.35, 0.35), 1.0 - exp(-1.2 * delta))
	if mode == COME and far < 0.35:
		mode = STAY
	elif mode == LEAVE and far < 0.6:
		mode = ROAM
	_phase += delta * (0.8 + _speed * (2.6 if is_calf else 1.5))
	skin.set_shader_parameter(&"phase", _phase)
	skin.set_shader_parameter(&"curl", _turning)


## The blowhole, on the left of the brow, from the pool's origin.
func blowhole() -> Vector3:
	return transform * (Vector3(-0.019, 0.068, 0.020) * size)
