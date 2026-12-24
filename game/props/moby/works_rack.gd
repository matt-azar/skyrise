class_name MobyWorksRack
extends Prop
## Pegs with weapons on them. Take one, carry it, and put it back.

## What hangs where, from the top: names that MobyWorksThings.make knows, with commas.
@export var holds := "harpoon,harpoon,lance"
@export var first := Vector3(0, 0.95, 0.06)
@export var drop := 0.2
@export var length := 2.2
## Degrees about X, so that things may stand upright.
@export var tip := 0.0

var there: Array[bool] = []

var _ids: PackedStringArray
var _looks: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	_ids = holds.split(",")
	for i: int in _ids.size():
		there.append(true)
		var at := first - Vector3(0, drop * i, 0) if is_zero_approx(tip) else first + Vector3(drop * i, 0, 0)
		var peg := pivot(at)
		peg.rotation.y = PI / 2.0 if is_zero_approx(tip) else 0.0
		peg.rotation.x = deg_to_rad(tip)
		var mesh: Mesh
		match _ids[i]:
			"harpoon":
				mesh = MobyWorksThings.harpoon_mesh()
			"lance":
				mesh = MobyWorksThings.lance_mesh()
			"musket":
				mesh = MobyWorksThings.musket_mesh()
		part(mesh, Vector3.ZERO, peg)
		_looks.append(peg)
		var size := Vector3(length, drop * 0.86, 0.14) if is_zero_approx(tip) else Vector3(drop * 0.86, length, 0.16)
		_handles.append(handle("", size, at, _on_used.bind(i)))
	_show()


func _on_used(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	if there[i]:
		there[i] = false
		hands.take(MobyWorksThings.make(_ids[i]))
		sound("moby_works_take", first)
	elif Hands.has(self, _ids[i]):
		there[i] = true
		hands.discard()
		sound("moby_works_take", first, -2.0, 0.85)
	else:
		Captions.say(self, "The peg is empty.")
	_show()


func _show() -> void:
	for i: int in there.size():
		_looks[i].visible = there[i]
		_handles[i].prompt = ("Take the %s" if there[i] else "Put back the %s") % _ids[i]


## Nothing dropped is kept when the player leaves the floor, so the rack is full again then.
func capture() -> Array:
	return there.duplicate()


func restore(_state: Array) -> void:
	pass
