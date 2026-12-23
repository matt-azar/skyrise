class_name PoolCrab
extends Node3D
## A hermit crab with three houses. It tries them all and is never satisfied.

const HOMES: Array[String] = ["shell_a", "helmet", "shell_b"]
const SPOTS: Array[Vector2] = [Vector2(0.42, 0.22), Vector2(-0.12, 0.02), Vector2(0.75, -0.08)]
const PACE := 0.032

var at := Vector2(0.42, 0.22)
var wearing := 0

var _pool: PoolTouch
var _skins: Array[ShaderMaterial] = []
var _shells: Array[MeshInstance3D] = []
var _body: Node3D
var _skin: ShaderMaterial
var _hiding := 0.0
var _out := 1.0
var _facing := 0.6
var _goal := Vector2.ZERO
var _left := 6.0
var _moving := 0.0 # From one house to the next.
var _next := 1


func _init(pool: PoolTouch) -> void:
	_pool = pool
	pool.add_child(self)
	_skin = pool.wet(PoolTouch.WET, {"color": Color.WHITE})
	_body = Node3D.new()
	add_child(_body)
	PoolModels.add(_body, "crab", _skin)
	_body.scale = Vector3.ONE * 1.25
	for i: int in HOMES.size():
		var skin := pool.wet(PoolTouch.WET)
		var shell := PoolModels.add(pool, HOMES[i], skin)
		shell.scale = Vector3.ONE * [1.15, 1.0, 1.1][i]
		_shells.append(shell)
	wear(0)


## Moves in at once, and puts the other houses where they belong.
func wear(id: int) -> void:
	wearing = clampi(id, 0, 2)
	_moving = 0.0
	at = SPOTS[wearing] + Vector2(0.09, 0.05)
	for i: int in _shells.size():
		var spot := SPOTS[i]
		_shells[i].position = Vector3(spot.x, PoolTouch.bed(spot) - 0.004, spot.y)
		_shells[i].rotation = Vector3(0, i * 2.4 + 0.5, 0.12)
	_goal = at
	_show(0.0)


func hide_away() -> void:
	_hiding = 5.0


func live(delta: float) -> void:
	_hiding = maxf(_hiding - delta, 0.0)
	var away := at.distance_to(Vector2(_pool.hand_at.x, _pool.hand_at.z))
	if _pool.in_water and (away < 0.22 or (_pool.fright > 0.4 and away < 0.9)):
		_hiding = maxf(_hiding, 3.0)
	var scared := _hiding > 0.0 and _moving <= 0.0
	_out = move_toward(_out, 0.0 if scared else 1.0, delta * (7.0 if scared else 0.45))
	var walking := 0.0
	if _moving > 0.0:
		_moving = maxf(_moving - delta / 1.1, 0.0)
		if _moving <= 0.0:
			# The old house stays where it was left.
			var spot := at
			_shells[wearing].position = Vector3(spot.x, PoolTouch.bed(spot) - 0.004, spot.y)
			wearing = _next
			at = Vector2(_shells[wearing].position.x, _shells[wearing].position.z)
			_facing = _shells[wearing].rotation.y
			_pick()
	elif _out > 0.95:
		_left -= delta
		var way := _goal - at
		if way.length() > 0.012 and _left > 0.0:
			_facing = lerp_angle(_facing, atan2(way.x, way.y), 1.0 - exp(-3.0 * delta))
			# It stops to think.
			walking = smoothstep(-0.2, 0.3, sin(Time.get_ticks_msec() * 0.0011) + 0.45)
			at += way.normalized() * PACE * walking * delta
		elif _left <= 0.0:
			_next = (wearing + (1 if randf() < 0.7 else 2)) % 3
			var home := Vector2(_shells[_next].position.x, _shells[_next].position.z)
			if home.distance_to(at) < 0.11:
				_moving = 1.0
				_pool.sound("click", position, -30.0, 1.8)
			else:
				_goal = home + (at - home).normalized() * 0.085
				_left = 30.0
				if at.distance_to(_goal) < 0.015:
					_moving = 1.0
	_show(walking)


func _pick() -> void:
	_left = randf_range(9.0, 20.0)
	for i: int in 8:
		var a := randf() * TAU
		_goal = at + Vector2(cos(a), sin(a)) * randf_range(0.12, 0.35)
		if PoolTouch.depth_in(_goal) > 0.3 and _goal.length() < 0.95:
			return
	_goal = Vector2(0.3, 0.1)


func _show(walking: float) -> void:
	position = Vector3(at.x, PoolTouch.bed(at), at.y)
	rotation.y = _facing
	var shell := _shells[wearing]
	if _moving > 0.0:
		# Quick, and backward, with everything soft on show.
		var t := smoothstep(0.0, 1.0, 1.0 - _moving)
		var to := to_local(_pool.to_global(_shells[_next].position))
		_body.position = Vector3(to.x * t, 0.012 + sin(t * PI) * 0.03, to.z * t)
		_body.rotation.y = t * PI
		_skin.set_shader_parameter(&"walking", 1.0)
		return
	shell.position = Vector3(at.x, PoolTouch.bed(at) + 0.004 + absf(sin(Time.get_ticks_msec() * 0.012)) * 0.002 * walking, at.y)
	shell.rotation = Vector3(0, _facing, sin(Time.get_ticks_msec() * 0.007) * 0.05 * walking)
	_body.rotation.y = 0.0
	_body.position = Vector3(0, 0.001, lerpf(-0.03, 0.012, _out))
	_body.scale = Vector3.ONE * lerpf(0.55, 1.25, _out)
	_skin.set_shader_parameter(&"walking", walking)
