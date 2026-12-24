class_name GarageLift
extends Prop
## The hoist in the repair shop: a polished ram in the floor with four arms. The
## lever sends whatever is parked over it up to the ceiling and down again.

const GROUP := &"garage_lift"
const HIGH := 1.72
const SPEED := 0.24
const REACH := 1.5

@export var starts_up := true

var height := 0.0

var _wanted := 0.0
var _head: Node3D
var _ram: MeshInstance3D
var _car: GarageCar
var _car_base := 0.0
var _noise: AudioStreamPlayer3D
var _lever: Node3D
var _plug := true
var _stream: MeshInstance3D
var _drained := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	lathe([Vector2(0.42, 0.0), Vector2(0.4, 0.012), Vector2(0.0, 0.012)], Vector3.ZERO, "steel")
	_ram = cylinder(0.125, 2.0, Vector3(0, -0.8, 0), "chrome")
	_head = pivot(Vector3(0, 0.1, 0))
	rounded(Vector3(0.5, 0.12, 0.5), 0.03, Vector3.ZERO, "#c79a28 r0.55 m0.2", _head)
	for spot: Vector3 in [Vector3(0.45, 0, 1.0), Vector3(-0.45, 0, 1.0), Vector3(0.45, 0, -1.0), Vector3(-0.45, 0, -1.0)]:
		var arm := pivot(Vector3.ZERO, _head)
		arm.basis = Basis.looking_at(spot)
		box(Vector3(0.11, 0.08, spot.length()), Vector3(0, 0, -spot.length() / 2.0), "#c79a28 r0.55 m0.2", arm)
		cylinder(0.075, 0.09, spot + Vector3(0, 0.07, 0), "#1b1b1b r0.9", _head)
	# The post with the lever.
	var post := Vector3(-2.7, 0, 0.6)
	rounded(Vector3(0.2, 1.15, 0.16), 0.02, post + Vector3(0, 0.575, 0), "#c79a28 r0.55")
	Blocks.add_shape(self, "Post", Vector3(0.22, 1.15, 0.2), post + Vector3(0, 0.575, 0))
	_lever = pivot(post + Vector3(-0.11, 1.0, 0))
	cylinder(0.012, 0.3, Vector3(-0.02, 0.12, 0), "steel", _lever)
	ball(0.03, Vector3(-0.02, 0.28, 0), "#b3230f r0.4", _lever)
	handle("Hoist", Vector3(0.3, 0.6, 0.34), post + Vector3(-0.05, 1.05, 0), _on_lever)
	_noise = loop("loop_garage_lift", Vector3(0, 0.4, 0), -2.0, 26.0)
	Blocks.light_from_probes(self)
	remember()
	set_physics_process(false)
	FloorManager.when_complete(_settle)


func _settle() -> void:
	_car = _over()
	if _car != null:
		_car_base = _car.global_position.y
		if starts_up:
			height = HIGH
			_wanted = HIGH
	_show()
	if _car != null and _car.lifted:
		_build_underneath()


func _over() -> GarageCar:
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		var car := node as GarageCar
		var at := to_local(car.global_position)
		if Vector2(at.x, at.z).length() < REACH and absf(at.y) < 2.2 and not car.occupied():
			return car
	return null


func _on_lever(_player: Player) -> void:
	sound("garage_ratchet", _lever.position, -8.0)
	if height < 0.02:
		_car = _over()
		if _car != null:
			_car_base = _car.global_position.y
	_wanted = 0.0 if _wanted > 0.0 else HIGH
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var going_down := _wanted < height
	if going_down and _somebody_under():
		if _noise.playing:
			_noise.stop()
			Captions.say(self, "It won't come down on you.")
		return
	if height == _wanted:
		_noise.stop()
		sound("garage_hiss", Vector3.ZERO, -8.0)
		set_physics_process(false)
		return
	if not _noise.playing:
		_noise.play()
	_noise.pitch_scale = 0.8 if going_down else 1.0
	height = move_toward(height, _wanted, SPEED * delta)
	_show()


func _show() -> void:
	_head.position.y = 0.1 + height
	_ram.position.y = -0.92 + height
	_lever.rotation.x = 0.5 if _wanted > 0.0 else -0.5
	if _car != null and is_instance_valid(_car):
		var at := _car.global_transform
		at.origin.y = _car_base + height
		_car.park(at)
		_car.held_up = height > 0.15


func _somebody_under() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _car == null:
		return false
	var at := _car.global_transform.affine_inverse() * player.global_position
	return absf(at.x) < float(_car.spec.half) + 0.35 and absf(at.z) < float(_car.spec.length) / 2.0 + 0.35 and player.seat == null


## The hidden half of a car, worth walking under for.
func _build_underneath() -> void:
	var under := pivot(Vector3.ZERO, _car)
	tube([Vector3(0.25, 0.3, 1.3), Vector3(0.3, 0.2, 0.7), Vector3(0.3, 0.2, -1.0), Vector3(0.5, 0.24, -1.6), Vector3(0.55, 0.22, -2.7)], 0.03, "#5a3a26 r0.9 m0.3", under)
	rounded(Vector3(0.24, 0.16, 0.7), 0.06, Vector3(0.36, 0.2, -0.35), "#5f4632 r0.9 m0.3", under)
	tube([Vector3(0, 0.27, 0.9), Vector3(0, 0.3, -1.45)], 0.04, "#2a2a2a r0.6 m0.6", under)
	for z: float in [float(_car.spec.wheels[0][1]), float(_car.spec.wheels[1][1])]:
		tube([Vector3(-0.75, 0.3, z), Vector3(0.75, 0.3, z)], 0.04, "#2a2a2a r0.6 m0.6", under)
	ball(0.15, Vector3(0, 0.3, float(_car.spec.wheels[0][1])), "#2a2a2a r0.6 m0.6", under)
	rounded(Vector3(0.36, 0.14, 0.62), 0.04, Vector3(0, 0.2, 1.45), "#22251f r0.45 m0.3", under)
	cylinder(0.02, 0.03, Vector3(0, 0.125, 1.3), "brass", under)
	var scratched := words("IVY  WAS  UNDER  HERE", 0.05, Vector3(-0.45, 0.212, 0.2), Color("b9b2a0"), "hand", under)
	scratched.rotation = Vector3(PI / 2.0, PI / 2.0, 0)
	var plug := handle("Drain plug", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.12, 1.3), _on_plug, under)
	plug.name = "DrainPlug"
	# Its pan stands below.
	var place := to_local(_car.global_transform * Vector3(0, 0, 1.3))
	lathe([Vector2(0.17, 0.0), Vector2(0.24, 0.12), Vector2(0.235, 0.12), Vector2(0.165, 0.008), Vector2(0.0, 0.008)], Vector3(place.x, 0.0, place.z), "#3b3e3a r0.5 m0.4")
	_stream = cylinder(0.008, 1.0, Vector3(place.x, 0.0, place.z), "#1a1006 r0.12")
	_stream.visible = false
	_stream.visibility_range_end = 12.0
	Blocks.light_from_probes(under)


func _on_plug(_player: Player) -> void:
	_plug = not _plug
	sound("garage_ratchet", Vector3(0, 1.6, 0), -4.0, 1.2)
	if _plug:
		_stream.visible = false
		return
	if _drained > 0.0:
		Captions.say(self, "One drop. It thinks about a second.")
		return
	_drained = 1.0
	_stream.visible = true
	var tall := height + 0.1
	(_stream.mesh as CylinderMesh).height = tall
	_stream.position.y = tall / 2.0 + 0.01
	Captions.say(self, "Black as the day it went in.")
	var run := create_tween()
	run.tween_interval(5.0)
	run.tween_property(_stream, "scale", Vector3(0.2, 1, 0.2), 3.0)
	run.tween_callback(func() -> void: _stream.visible = false)


func capture() -> Variant:
	return {"up": _wanted > 0.0, "plug": _plug, "drained": _drained}


func restore(state: Variant) -> void:
	starts_up = state.up
	_plug = state.plug
	_drained = state.drained
	if not starts_up and height > 0.0: # It has settled already.
		height = 0.0
		_wanted = 0.0
		_show()
