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
	part(SuburbKit.mesh("things/sky", "truck"), Vector3.ZERO, _car)
	_horn = loop("loop_suburb_chime", Vector3(0, 0.12, 0.2), -13.0, 48.0, _car)
	_horn.unit_size = 5.0
	_wheels = loop("loop_suburb_trolley", Vector3.ZERO, -16.0, 9.0, _car)
	_toggle = pivot(switch_at)
	part(SuburbKit.mesh("things/sky", "switch_box"), Vector3.ZERO, _toggle)
	words("TRUCK", 0.024, Vector3(0, 0.058, 0.0262), Color("#e8e2cc"), "sign", _toggle)
	box(Vector3(0.014, 0.03, 0.022), Vector3(0, 0.006, 0.034), "#8c2f2b r0.4", _toggle)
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
