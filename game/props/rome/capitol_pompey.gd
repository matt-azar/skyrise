class_name RomeCapitolPompey
extends Prop
## Pompey the Great under his sheet, twice as large as life.


func _ready() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var cloth := node as MeshInstance3D
		if cloth.mesh.get_surface_count() == 1 and String(cloth.name).begins_with("rome_standing"):
			cloth.mesh = RomeCapitol.dyed(cloth.mesh, Color(0.62, 0.6, 0.58))
