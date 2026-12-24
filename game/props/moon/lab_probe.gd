class_name MoonLabProbe
extends Prop
## Prospector 4, an automatic lander from 1966. Its camera turns through four positions on a schedule of its
## own, and the laboratory's receiver prints the pictures it has stored.

const NECK := Vector3(0.46, 1.5, 0.98)
const NEAR := 60.0 # Nobody sees it turn from farther away.
const HOLD := 24.0 # Seconds in each position.
const SPEED := 0.22
## Where it looks, in plan: the station, Supper Hill, Katydid and House Rock.
const POSITIONS: Array[Vector2] = [Vector2(0, 0), Vector2(34, 118), Vector2(-44, 34), Vector2(70, -96)]

## For the receiver, in MoonBase.memory.
const CLEAN := "probe_clean"

var _head: Node3D
var _eye: Node3D
var _servo: AudioStreamPlayer3D
var _time := 0.0
var _way := 0.0
var _handle: Interactable


func _ready() -> void:
	tube([Vector3(0.46, 1.1, 0.96), NECK + Vector3(0, -0.08, 0)], 0.022, "#b4b9bb r0.38 m0.75")
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.085, 0.015), Vector2(0.085, 0.05), Vector2(0.06, 0.06), Vector2(0, 0.06)], NECK + Vector3(0, -0.09, 0), "#dfe2dc r0.45")
	_head = pivot(NECK)
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.01), Vector2(0.08, 0.11), Vector2(0.06, 0.13), Vector2(0, 0.13)], Vector3(0, -0.03, 0), "#dfe2dc r0.45", _head)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.025, 0.2, 0.09), 0.01, Vector3(side * 0.125, 0.16, 0), "#b4b9bb r0.38 m0.75", _head)
	rounded(Vector3(0.27, 0.025, 0.09), 0.01, Vector3(0, 0.075, 0), "#b4b9bb r0.38 m0.75", _head)
	_eye = pivot(Vector3(0, 0.19, 0), _head) # Looks along its own -Z.
	rounded(Vector3(0.21, 0.19, 0.24), 0.045, Vector3(0, 0, 0.02), "#dfe2dc r0.45", _eye)
	var barrel := lathe([Vector2(0.062, 0), Vector2(0.074, 0), Vector2(0.076, 0.09), Vector2(0.07, 0.1), Vector2(0.062, 0.085), Vector2(0.058, 0.02)], Vector3(0, 0, -0.09), "#2a2d2e r0.5", _eye)
	barrel.rotation.x = -PI / 2.0
	ball(0.058, Vector3(0, 0, -0.105), "#0a1016 r0.03 m0.3", _eye).scale = Vector3(1, 1, 0.5)
	ball(0.012, Vector3(-0.02, 0.022, -0.133), "#e8f2f6 r0.1 g0.6", _eye)
	rounded(Vector3(0.23, 0.02, 0.16), 0.008, Vector3(0, 0.105, -0.07), "#d2571e r0.5", _eye)
	words("PROSPECTOR 4", 0.05, Vector3(0.46, 1.095, 0.26), Color("2a2d2e"), "sign").rotation = Vector3(-PI / 2.0, PI / 3.0, 0)
	words("1966", 0.045, Vector3(-0.46, 1.035, 0.24), Color("2a2d2e"), "sign").rotation = Vector3(-PI / 2.0, -PI / 3.0, 0)
	_servo = loop("loop_moon_lab_servo", NECK, -10.0, 14.0)
	_handle = handle("Wipe the dust off the lens", Vector3(0.34, 0.4, 0.4), NECK + Vector3(0, 0.15, 0), func(_player: Player) -> void: _wipe())
	MoonBase.outdoors(self)
	_way = _goal()
	_head.rotation.y = _way
	_eye.rotation.x = -0.06
	FloorManager.when_complete(_show_lens)


## A clean lens needs nothing more.
func _show_lens() -> void:
	var base := MoonBase.of(self)
	var is_clean := base != null and base.memory.has(CLEAN)
	_handle.enabled = not is_clean
	_handle.collision_layer = 0 if is_clean else Interactable.LAYER


func _wipe() -> void:
	var base := MoonBase.of(self)
	if base == null:
		return
	base.memory[CLEAN] = true
	_show_lens()


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > NEAR:
		_way = _goal()
		_head.rotation.y = _way
		if _servo.playing:
			_servo.stop()
		return
	var off := angle_difference(_way, _goal())
	_way += clampf(off, -SPEED * delta, SPEED * delta)
	_head.rotation.y = snappedf(_way, 0.01)
	var is_moving := absf(off) > 0.02
	if is_moving != _servo.playing:
		_servo.playing = is_moving


## Which way the present position is.
func _goal() -> float:
	var place := POSITIONS[int(_time / HOLD) % POSITIONS.size()]
	var to := to_local(MoonBase.middle + Vector3(place.x, 0, place.y)) - NECK
	return atan2(-to.x, -to.z)
