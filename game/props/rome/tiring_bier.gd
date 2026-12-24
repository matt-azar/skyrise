extends Prop
## The bier. It wants a leg, and stands on books at that corner. The leg is somewhere in the room.

const S := "rome_tiring_"
const CORNER := Vector3(0.86, 0, 0.27)

@export var fitted := false

var _leg: MeshInstance3D
var _books: MeshInstance3D
var _top: Node3D
var _use: Interactable


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	var parts: Array = [[RomeTiringShapes.block(2.0, 0.05, 0.07), Vector3(0, 0.53, 0.29), "#6e4426"], [RomeTiringShapes.block(2.0, 0.05, 0.07), Vector3(0, 0.53, -0.29), "#6e4426"], [RomeTiringShapes.block(0.06, 0.05, 0.6), Vector3(0.94, 0.53, 0), "#5f3a20"], [RomeTiringShapes.block(0.06, 0.05, 0.6), Vector3(-0.94, 0.53, 0), "#5f3a20"]]
	for i: int in 9:
		parts.append([RomeTiringShapes.block(0.18, 0.018, 0.54), Vector3(-0.8 + i * 0.2, 0.55, 0), "#7d5431" if i % 2 else "#744c2b"])
	for side: float in [-0.29, 0.29]: # Handles for four citizens.
		for end: float in [-1.0, 1.0]:
			parts.append([RomeTiringShapes.rod(0.022, 0.32, 0.026), RomeTiringShapes.at(end * 1.14, 0.53, side, Vector3(0, 0, 90)), "#5a3418"])
	for x: float in [-0.86, 0.86]:
		for z: float in [-0.27, 0.27]:
			if not (x > 0.0 and z > 0.0):
				parts.append([RomeTiringGoods.item("leg"), Vector3(x, 0, z), "#6e4426"])
	var cloth := func(u: float, v: float) -> Vector3:
		var over := maxf(absf(v - 0.5) * 0.92 - 0.31, 0.0)
		return Vector3((u - 0.5) * 0.9 - 0.42 + 0.02 * sin(v * 9.0), 0.574 - over * 1.6 + 0.008 * sin(u * 21.0) * sin(v * 13.0), (v - 0.5) * 0.92 - signf(v - 0.5) * over * 0.75 + 0.012 * sin(u * 26.0) * float(over > 0.0))
	parts.append([RomeTiringShapes.sheet(30, 26, cloth), Vector3.ZERO, "#9c1219"])
	part(RomeTiringShapes.joined(parts), Vector3.ZERO, _top)
	_leg = part(RomeTiringGoods.item("leg"), CORNER)
	var books: Array = []
	for i: int in 9:
		books.append([RomeTiringShapes.block(0.24 - 0.02 * (i % 3), 0.05, 0.17 + 0.01 * (i % 2)), RomeTiringShapes.at(CORNER.x, 0.025 + i * 0.0505, CORNER.z, Vector3(0, i * 37.0, 0)), ["#6b1f1c", "#3d4a34", "#3b3550", "#7a5a2a"][i % 4]])
	_books = part(RomeTiringShapes.joined(books), Vector3.ZERO)
	_use = handle("", Vector3(2.0, 0.55, 0.7), Vector3(0, 0.36, 0), _try)
	remember()
	_show()


func _try(player: Player) -> void:
	if not fitted and Hands.has(self, "tiring_leg"):
		Hands.of(player).discard()
		fitted = true
		sound(S + "wood_2", CORNER, -2.0)
		Captions.say(self, "Four legs. Somebody can cross that off after two hundred years.")
		_show()
		return
	sound(S + ("wood_1" if fitted else "wood_2"), CORNER, -8.0)
	Captions.say(self, "It holds. Four could carry it, or one crowd." if fitted else "It tips toward the corner with the books. A leg is missing.")
	var tween := create_tween()
	tween.tween_property(_top, "rotation:z", -0.006 if fitted else -0.035, 0.12)
	tween.tween_property(_top, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _show() -> void:
	_leg.visible = fitted
	_books.visible = not fitted
	_use.prompt = "Lean on the bier" if fitted else "Try the bier"
	for other: Node in get_tree().get_nodes_in_group(&"rome_tiring_leg"):
		other.call(&"show_leg", not fitted)


func _process(_delta: float) -> void:
	set_process(false)
	_show()


func capture() -> Dictionary:
	return {"fitted": fitted}


func restore(state: Dictionary) -> void:
	fitted = bool(state.get("fitted", fitted))
	_show()
