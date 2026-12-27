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
	_head = pivot(NECK)
	part(MoonLabParts.of("probe", "Head"), Vector3.ZERO, _head)
	_eye = pivot(Vector3(0, 0.19, 0), _head) # Looks along its own -Z.
	part(MoonLabParts.of("probe", "Eye"), Vector3.ZERO, _eye)
	for side: float in [-1.0, 1.0]: # Painted on the two boxes.
		var turn := Basis(Vector3.UP, side * PI / 3.0)
		words("PROSPECTOR 4" if side > 0.0 else "1966", 0.05, Vector3(side * 0.46, 0.96, 0.26 if side > 0.0 else 0.24) + turn * Vector3(0, 0, 0.196 if side > 0.0 else 0.186), Color("2a2d2e"), "sign").basis = turn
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
