class_name SuburbMovingBox
extends Prop
## A moving box to unpack, one thing at a time. The last thing in it is a
## smaller moving box. Later it is packed again.

const THINGS := 5

var out := 0

var _flaps: Array[Node3D] = []
var _things: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	part(SuburbKit.mesh("things/boxes", "open_box"), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var flap := pivot(Vector3(0, 0.403, side * 0.203))
		flap.scale.z = side
		part(SuburbKit.mesh("things/boxes", "flap"), Vector3.ZERO, flap)
		_flaps.append(flap)
	words("ALDER\nNEW HOUSE", 0.075, Vector3(0, 0.2, 0.208), Color("#2b2d33"), "hand")
	Blocks.add_shape(self, "Shape", Vector3(0.52, 0.4, 0.42), Vector3(0, 0.2, 0))
	var places: Array[Vector3] = [Vector3(-0.55, 0, 0.1), Vector3(-0.42, 0, 0.42), Vector3(0.55, 0, 0.18), Vector3(0.02, 0, 0.5), Vector3(0.45, 0, 0.5)]
	for i: int in THINGS:
		_things.append(pivot(places[i]))
	# A mug, a framed picture of this house, a clock, shoes, and a box.
	part(SuburbKit.mesh("kitchen/things", "mug"), Vector3.ZERO, _things[0])
	var picture := pivot(Vector3(0, 0.09, 0), _things[1])
	picture.rotation.x = -0.25
	part(SuburbKit.mesh("furniture/small", "picture"), Vector3(0, -0.095, -0.004), picture).scale = Vector3(0.38, 0.38, 0.5)
	part(SuburbKit.mesh("things/boxes", "alarm"), Vector3.ZERO, _things[2])
	var shoes := (load("res://art/models/mall_west15/pair_brogue_tan.glb") as PackedScene).instantiate()
	part((shoes.get_child(0) as MeshInstance3D).mesh, Vector3.ZERO, _things[3])
	shoes.free()
	part(SuburbKit.mesh("things/boxes", "small_box"), Vector3.ZERO, _things[4])
	words("ALDER\nNEW HOUSE", 0.037, Vector3(0, 0.1, 0.108), Color("#2b2d33"), "hand", _things[4])
	_handle = handle("", Vector3(0.56, 0.3, 0.46), Vector3(0, 0.36, 0), func(_player: Player) -> void: unpack())
	SuburbTown.of(self).whenever_unseen(self, 20.0, Vector3(0, 0.3, 0), func() -> void:
		if out == THINGS and SuburbTown.of(self).distance_to_player(self) > 5.0:
			out = 0
			_show())
	_show()


func capture() -> Variant:
	return out


func restore(state: Variant) -> void:
	out = clampi(int(state), 0, THINGS)
	_show()


func unpack() -> void:
	if out >= THINGS:
		Captions.say(self, "The box is empty.")
		return
	out += 1
	sound("rustle", Vector3(0, 0.4, 0), -6.0, 0.8)
	_show()


func _show() -> void:
	for i: int in THINGS:
		_things[i].visible = i < out
	for i: int in 2:
		_flaps[i].rotation.x = (1.0 if i == 0 else -1.0) * (-2.3 if out > 0 else 0.0)
	_handle.prompt = "Open the moving box" if out == 0 else ("Unpack something" if out < THINGS else "Look in the box")
