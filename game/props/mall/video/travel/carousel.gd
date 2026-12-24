extends "res://game/props/mall/video/shop.gd"
## The baggage claim. Nobody has claimed any.

const RADIUS := 0.74
const RUN := 45.0
const TOP := 0.4
## [size, paint, trim, tag]
const BAGS: Array[Array] = [
	[Vector3(0.52, 0.34, 0.2), "#b8583a r0.5", "#7a3420 r0.5", "SOMBRA KEY to PORT DRAUGHT, by way of SOMBRA KEY."],
	[Vector3(0.44, 0.3, 0.22), "#6a3a62 r0.6", "#d86c9c r0.5", "The tag says HEAVY. It is empty."],
	[Vector3(0.6, 0.38, 0.19), "#1f8a86 r0.45", "#e2bda4 r0.7", "The tag has today's date and LEVEL 17. It has been here for years."],
	[Vector3(0.3, 0.26, 0.26), "#f0b040 r0.5", "#1d1f24 r0.4", "A hat box. Something in it rolls, slowly, to the other side."]]

var _belt: Node3D
var _left := 0.0
var _motor: AudioStreamPlayer3D
var _speed := 0.0


func _ready() -> void:
	set_process(false)
	_belt = pivot(Vector3(0, TOP, 0))
	var slats: Array[Array] = []
	for i: int in 24:
		var turn := Basis(Vector3.UP, TAU * i / 24.0)
		slats.append([Vector3(0.2, 0.012, 0.4), turn * Vector3(0, 0.004 + 0.002 * (i % 2), RADIUS), "#26282e r0.7" if i % 2 == 0 else "#33363e r0.7", turn])
	for i: int in BAGS.size():
		var turn := Basis(Vector3.UP, TAU * (i + 0.12 * (i % 3)) / BAGS.size())
		var bag: Array = BAGS[i]
		var size: Vector3 = bag[0]
		var middle := turn * Vector3(0, size.y / 2.0 + 0.012, RADIUS)
		slats.append([size, middle, bag[1], turn])
		for side: int in [-1, 1]:
			slats.append([Vector3(0.035, size.y + 0.008, size.z + 0.008), middle + turn * Vector3(size.x * 0.3 * side, 0, 0), bag[2], turn])
		slats.append([Vector3(0.14, 0.03, 0.03), middle + turn * Vector3(0, size.y / 2.0 + 0.03, 0), bag[2], turn])
		slats.append([Vector3(0.05, 0.09, 0.004), middle + turn * Vector3(0.06, size.y / 2.0 - 0.06, size.z / 2.0 + 0.007), "#f4ecd8 r0.8", turn])
		var tag: String = bag[3]
		handle("Read the tag", size + Vector3.ONE * 0.02, middle, func(_player: Player) -> void:
			sound("mall_v_ticket", middle, -14.0)
			Captions.say(self, tag), _belt).basis = turn
	boxes(slats, _belt)
	words("BAGGAGE", 0.13, Vector3(0, 0.98, 0.152), Color("f0b040") * 1.4, "bold")
	words("BAGGAGE", 0.13, Vector3(0, 0.98, -0.152), Color("f0b040") * 1.4, "bold").rotation.y = PI
	_motor = loop("loop_mall_v_hood", Vector3(0, 0.3, 0), -16.0, 9.0)
	_motor.pitch_scale = 0.6
	for side: int in [-1, 1]:
		handle("Start the belt", Vector3(0.62, 0.34, 0.04), Vector3(0, 0.98, 0.16 * side), start)


func start(_player: Player) -> void:
	if _left <= 0.0:
		sound("mall_v_switch", Vector3(0, 0.9, 0), -6.0)
		_motor.play()
	_left = RUN
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	_speed = move_toward(_speed, 0.32 if _left > 0.0 else 0.0, delta * 0.3)
	_belt.rotation.y += _speed * delta
	if _speed <= 0.0 and _left <= 0.0:
		_motor.stop()
		set_process(false)
