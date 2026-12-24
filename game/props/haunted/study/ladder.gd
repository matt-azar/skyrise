extends "res://game/props/penthouse/library_ladder.gd"
## The penthouse's rolling ladder, in this house's dark wood.


func _ready() -> void:
	super()
	for node: Node in _car.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for i: int in piece.mesh.get_surface_count():
			var was := piece.mesh.surface_get_material(i)
			if was != null and was.resource_path.contains("walnut"):
				piece.set_surface_override_material(i, Blocks.material("#2e1c11 r0.45"))
			elif was != null and was.resource_path.contains("brass"):
				piece.set_surface_override_material(i, Blocks.material("haunted_brass"))
