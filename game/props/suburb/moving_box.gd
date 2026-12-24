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
	const CARD := "#b98f5e r0.9"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.52, 0.4, 0.012), Vector3(0, 0.2, side * 0.2), CARD)
		box(Vector3(0.012, 0.4, 0.4), Vector3(side * 0.254, 0.2, 0), CARD)
		var flap := pivot(Vector3(0, 0.4, side * 0.2))
		box(Vector3(0.5, 0.008, 0.2), Vector3(0, 0, -side * 0.1), "#c29a6a r0.9", flap)
		_flaps.append(flap)
	box(Vector3(0.5, 0.01, 0.4), Vector3(0, 0.01, 0), CARD)
	words("ALDER\nNEW HOUSE", 0.075, Vector3(0, 0.2, 0.208), Color("#2b2d33"), "hand")
	Blocks.add_shape(self, "Shape", Vector3(0.52, 0.4, 0.42), Vector3(0, 0.2, 0))
	var places: Array[Vector3] = [Vector3(-0.55, 0, 0.1), Vector3(-0.42, 0, 0.42), Vector3(0.55, 0, 0.18), Vector3(0.02, 0, 0.5), Vector3(0.45, 0, 0.5)]
	for i: int in THINGS:
		_things.append(pivot(places[i]))
	# A mug, a framed picture of this house, a clock, shoes, and a box.
	lathe([Vector2(0.034, 0), Vector2(0.036, 0.075), Vector2(0.032, 0.075), Vector2(0.03, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "#a9c0d9 r0.3", _things[0])
	var picture := pivot(Vector3(0, 0.09, 0), _things[1])
	picture.rotation.x = -0.25
	box(Vector3(0.24, 0.18, 0.014), Vector3.ZERO, "wood", picture)
	box(Vector3(0.2, 0.14, 0.004), Vector3(0, 0, 0.007), "#a8cbe0 r0.6", picture)
	box(Vector3(0.2, 0.045, 0.005), Vector3(0, -0.0475, 0.0075), "#5f9a3f r0.8", picture)
	box(Vector3(0.1, 0.055, 0.006), Vector3(0, -0.005, 0.008), "#a3cdb4 r0.7", picture)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0, 0.03)]), 0.006, Blocks.material("#6d6a72 r0.8")), Vector3(0, 0.022, 0.008), picture)
	rounded(Vector3(0.16, 0.14, 0.07), 0.03, Vector3(0, 0.07, 0), "#b5483c r0.4", _things[2])
	cylinder(0.052, 0.006, Vector3(0, 0.075, 0.034), "#f6f1e2 r0.5", _things[2]).rotation.x = PI / 2.0
	box(Vector3(0.005, 0.035, 0.003), Vector3(-0.012, 0.082, 0.039), "#2b2d33 r0.5", _things[2]).rotation.z = 0.9
	box(Vector3(0.004, 0.045, 0.003), Vector3(0.012, 0.09, 0.039), "#2b2d33 r0.5", _things[2]).rotation.z = -0.6
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.09, 0.06, 0.25), 0.03, Vector3(side * 0.06, 0.03, 0), "#4a3527 r0.5", _things[3])
		rounded(Vector3(0.08, 0.07, 0.1), 0.02, Vector3(side * 0.06, 0.065, -0.07), "#4a3527 r0.5", _things[3])
	rounded(Vector3(0.26, 0.2, 0.21), 0.004, Vector3(0, 0.1, 0), CARD, _things[4])
	box(Vector3(0.03, 0.002, 0.212), Vector3(0, 0.201, 0), "#d9c08c r0.4", _things[4])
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
		Captions.say(self, "Empty. It still weighs the same.")
		return
	out += 1
	sound("rustle", Vector3(0, 0.4, 0), -6.0, 0.8)
	_show()
	if out == THINGS:
		Captions.say(self, "A smaller box, already labeled.")


func _show() -> void:
	for i: int in THINGS:
		_things[i].visible = i < out
	for i: int in 2:
		_flaps[i].rotation.x = (1.0 if i == 0 else -1.0) * (-2.3 if out > 0 else 0.0)
	_handle.prompt = "Open the moving box" if out == 0 else ("Unpack something" if out < THINGS else "Look in the box")
