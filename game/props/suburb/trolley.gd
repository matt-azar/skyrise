class_name SuburbTrolley
extends Prop
## The ice cream truck: a horn on a little motor that runs along a rail behind
## the sky. From the street it seems to go by a few streets away.

const HALF := 17.6
const SPEED := 1.05
const REST := 45.0

@export var switch_at := Vector3(1.4, 1.3, 0)
@export var rail := 2.35

var on := true

var _car: Node3D
var _horn: AudioStreamPlayer3D
var _wheels: AudioStreamPlayer3D
var _way := 1.0
var _wait := 14.0
var _toggle: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	box(Vector3(2 * HALF + 1.2, 0.05, 0.04), Vector3(0, rail, 0.12), "#8a8f92 r0.4 m0.7")
	for i: int in 15:
		box(Vector3(0.04, 0.04, 0.14), Vector3(-HALF + i * HALF / 7.0, rail, 0.05), "#6a6e72 r0.5 m0.7")
	_car = pivot(Vector3(-HALF, rail, 0.12))
	rounded(Vector3(0.34, 0.16, 0.16), 0.02, Vector3(0, 0.12, 0), "#e8e2cc r0.5", _car)
	box(Vector3(0.345, 0.03, 0.165), Vector3(0, 0.1, 0), "#e5a0a8 r0.5", _car)
	for x: float in [-0.12, 0.12]:
		cylinder(0.035, 0.03, Vector3(x, 0.035, 0.03), "#22242a r0.6", _car).rotation.x = PI / 2.0
	var bell := lathe([Vector2(0.02, 0), Vector2(0.03, 0.08), Vector2(0.12, 0.22), Vector2(0.115, 0.22), Vector2(0.02, 0.08)], Vector3(0, 0.12, 0.08), "#c9ccce r0.35 m0.6", _car)
	bell.rotation.x = PI / 2.0
	var cone := lathe([Vector2(0.0, 0), Vector2(0.045, 0.12)], Vector3(0, 0.2, -0.02), "#c99a5a r0.8", _car)
	cone.name = "Cone"
	ball(0.05, Vector3(0, 0.345, -0.02), "#f3d9dc r0.6", _car)
	_horn = loop("loop_suburb_chime", Vector3(0, 0.12, 0.2), -13.0, 48.0, _car)
	_horn.unit_size = 5.0
	_wheels = loop("loop_suburb_trolley", Vector3.ZERO, -16.0, 9.0, _car)
	_toggle = pivot(switch_at)
	rounded(Vector3(0.1, 0.16, 0.05), 0.01, Vector3.ZERO, "#5d6a63 r0.45", _toggle)
	words("TRUCK", 0.024, Vector3(0, 0.1, 0.027), Color("#e8e2cc"), "sign", _toggle)
	box(Vector3(0.02, 0.05, 0.03), Vector3(0, 0, 0.03), "#8c2f2b r0.4", _toggle)
	_handle = handle("", Vector3(0.2, 0.26, 0.14), Vector3.ZERO, func(_player: Player) -> void:
		sound("switch", switch_at, -10.0)
		_run(not on), _toggle)
	_run(true)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_run(bool(state))


func is_moving() -> bool:
	return on and _wait <= 0.0


func _run(now: bool) -> void:
	on = now
	_handle.prompt = "Stop the ice cream truck" if on else "Send the ice cream truck round"
	if on:
		_wait = minf(_wait, 2.0) if is_node_ready() else _wait
	else:
		_horn.stop()
		_wheels.stop()
	set_process(on)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_horn.play()
			_wheels.play()
		return
	_car.position.x += _way * SPEED * delta
	if absf(_car.position.x) > HALF:
		_car.position.x = clampf(_car.position.x, -HALF, HALF)
		_way = -_way
		_wait = REST
		_horn.stop()
		_wheels.stop()
