class_name CathedralCloisterRobe
extends Prop
## The stand where the cope for the day hangs, so that its creases fall out.

const COPE := "res://art/models/cathedral/cloister_cope.glb"
const SAYS := {
	"white": "It is not a feast, as far as anyone knows. It could become one.",
	"blue": "Saint Maren’s blue. It smells of lamp oil.",
	"red": "Red. The gold thread is worn where hands have been folded over it.",
	"green": "Green. An ordinary Sunday, whatever the day.",
	"violet": "Violet. It hangs as though it were listening.",
	"rose": "Rose. It would suit you. Everyone says that to the loser.",
}

var color := "green"

var _cope: MeshInstance3D


func _ready() -> void:
	add_to_group(&"cathedral_robe")
	remember()
	var scene := (load(COPE) as PackedScene).instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_cope = part(found.mesh, Vector3(0, 0.03, 0))
	scene.free()
	handle("Look at the cope", Vector3(0.8, 1.4, 0.7), Vector3(0, 0.75, 0), func(_player: Player) -> void:
		Captions.say(self, String(SAYS[color])))
	wear(color)


func wear(new_color: String) -> void:
	color = new_color
	for i: int in _cope.mesh.get_surface_count():
		if (_cope.mesh.surface_get_material(i) as Material).resource_path.contains("cobalt"):
			_cope.set_surface_override_material(i, CathedralCloisterPress.cloth(color))


func capture() -> Dictionary:
	return {"color": color}


func restore(state: Dictionary) -> void:
	var was := String(state.get("color", color))
	wear(was if SAYS.has(was) else "green")
