class_name HauntedShovel
extends Held
## A shovel for earth or coal. `data["load"]` says what is on it.

const ID := &"shovel"

var _heap: MeshInstance3D


func _init(is_wide := false) -> void:
	super(ID, "Coal shovel" if is_wide else "Sexton's spade", Vector3(0.26, 0.08, 1.0))
	pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.25, 0.1)), Vector3(0.24, -0.36, -0.42))
	mass = 1.5
	var iron := "haunted_iron"
	Blocks.add_mesh(self, "Shaft", HauntedShapes.tube(PackedVector3Array([Vector3(0, 0.05, 0.62), Vector3(0, 0.05, -0.1), Vector3(0, 0.03, -0.24)]), 0.015, Blocks.material("haunted_boards")), Vector3.ZERO)
	Blocks.add_mesh(self, "Grip", HauntedShapes.tube(PackedVector3Array([Vector3(-0.055, 0.05, 0.64), Vector3(0.055, 0.05, 0.64)]), 0.014, Blocks.material("haunted_boards")), Vector3.ZERO)
	var wide := 0.25 if is_wide else 0.17
	var blade := Blocks.add_mesh(self, "Blade", Blocks.box_mesh(Vector3(wide, 0.006, 0.3), iron), Vector3(0, 0.018, -0.36))
	blade.rotation.x = 0.06
	for side: float in [-1.0, 1.0]:
		var lip := Blocks.add_mesh(self, "Lip", Blocks.box_mesh(Vector3(0.006, 0.035 if is_wide else 0.014, 0.28), iron), Vector3(side * wide / 2.0, 0.03, -0.35))
		lip.rotation.x = 0.06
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
