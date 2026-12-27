extends Prop
## A bowl of lemons, for the oysters.

const COUNT := 7
const MODEL := "res://art/models/pier_food_things/pier_food_things.glb"

var left := COUNT

var _bowl: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_bowl = pivot(Vector3.ZERO)
	_handle = handle("Take a lemon", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.08, 0), func(player: Player) -> void: _take(player))
	_show()
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"lemon": # Put it back.
		hands.discard()
		left = mini(left + 1, COUNT)
		_show()
		return
	if left <= 0:
		left = COUNT
		_show()
		return
	left -= 1
	_show()
	var lemon := Held.new("lemon", "Lemon", Vector3(0.09, 0.07, 0.07))
	lemon.mass = 0.18
	_lemon(lemon, Vector3(0, 0.032, 0))
	lemon.verb = "Smell"
	lemon.on_use = func(_by: Player) -> void: Captions.say(lemon, "The lemon smells fresh.")
	hands.take(lemon)


## A lemon lying along X, with its middle at `at`.
func _lemon(parent: Node3D, at: Vector3, turn := 0.0) -> void:
	var middle := Node3D.new()
	middle.position = at
	middle.rotation = Vector3(turn * 0.7, turn, 0.2)
	parent.add_child(middle)
	for piece: Node in MadeModel.add(middle, MODEL, "lemon").get_children():
		(piece as MeshInstance3D).material_override = Blocks.material("#e6bd22 r0.42")


func _show() -> void:
	for old: Node in _bowl.get_children():
		old.queue_free()
	for i: int in left:
		var at := Vector3(0, 0.082, 0) if i == 6 else Vector3(cos(i * 1.047) * 0.058, 0.052, sin(i * 1.047) * 0.058)
		_lemon(_bowl, at, i * 1.9)


func capture() -> Dictionary:
	return {"left": left}


func restore(state: Dictionary) -> void:
	left = clampi(int(state.get("left", COUNT)), 0, COUNT)
	_show()
