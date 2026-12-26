class_name HauntedShovel
extends Held
## A shovel for earth or coal. `data["load"]` says what is on it.

const Pieces := preload("res://game/props/mall/pieces.gd")
const ID := &"shovel"

var _heap: MeshInstance3D


func _init(is_wide := false) -> void:
	super(ID, "Coal shovel" if is_wide else "Sexton's spade", Vector3(0.26, 0.08, 1.0))
	pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.25, 0.1)), Vector3(0.24, -0.36, -0.42))
	mass = 1.5
	var wide := 0.25 if is_wide else 0.17
	if is_wide:
		Blocks.add_mesh(self, "Shovel", Pieces.of("basement_coal_shovel", "basement_coal_shovel"), Vector3(0, -0.02, 0))
	else: # The model stands on its blade.
		Blocks.add_mesh(self, "Shovel", Pieces.of("basement_spade", "basement_spade"), Vector3.ZERO).transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), Vector3(0, 0.03, -0.51))
	_heap = Blocks.add_mesh(self, "Load", HauntedShapes.sphere(Vector3(wide * 0.85, 0.1, 0.24), Blocks.material("haunted_under_coal"), 9), Vector3(0, 0.035, -0.36))
	fill("")


## "coal", "earth" or nothing.
func fill(what: String) -> void:
	data["load"] = what
	_heap.visible = not what.is_empty()
	if not what.is_empty():
		_heap.material_override = Blocks.material("haunted_under_coal" if what == "coal" else "haunted_earth")


static func held_by(from: Node) -> HauntedShovel:
	return Hands.carried(from) as HauntedShovel
