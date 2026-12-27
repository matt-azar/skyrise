class_name CathedralCloisterRobe
extends Prop
## The stand where the chasuble for the day hangs. Its back is to the room, with the cross on it.

var color := "white"

var _robe: MeshInstance3D


func _ready() -> void:
	add_to_group(&"cathedral_robe")
	remember()
	_robe = part(CathedralCloister.scan("cathedral_cloister_chasuble"), Vector3(0, 0.375, 0.0))
	handle("Look at the chasuble", Vector3(0.68, 1.2, 0.46), Vector3(0, 0.95, 0), func(_player: Player) -> void:
		Captions.say(self, "A chasuble, which the priest wears at the altar. " + _when()))
	wear(color)


func _when() -> String:
	for row: Array in CathedralCloisterPress.COLORS:
		if row[0] == color:
			return String(row[3])
	return ""


func wear(new_color: String) -> void:
	color = new_color
	_robe.material_override = CathedralCloisterPress.cloth(color)


func capture() -> Dictionary:
	return {"color": color}


func restore(state: Dictionary) -> void:
	color = String(state.get("color", color))
	wear("white" if _when().is_empty() else color)
