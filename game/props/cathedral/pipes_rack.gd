class_name CathedralPipesRack
extends Prop
## Pipes in a rack to blow into. Each is [kind, midi note, x, how long], and may name its own model as a fifth.

const KINDS: Dictionary[String, Array] = { # Sound, the note it was recorded at, what to call it
	"principal": ["blow_principal", 69, "a principal pipe"], "flute": ["blow_flute", 69, "a flute pipe"], "string": ["blow_string", 69, "a string pipe"],
	"wood": ["blow_wood", 57, "a wooden pipe"], "reed": ["blow_reed", 57, "a trumpet pipe"], "deep": ["blow_deep", 33, "the largest pipe"],
}

@export var pipes: Array = []
@export var foot := 0.1
@export var z := 0.0

var _parts: Dictionary[String, Mesh] = {}


func _ready() -> void:
	_parts = CathedralPipesKit.meshes()
	for one: Array in pipes:
		_stand(String(one[0]), int(one[1]), float(one[2]), float(one[3]), String(one[4]) if one.size() > 4 else "")
	_parts.clear()


func _stand(kind: String, note: int, x: float, long: float, model: String) -> void:
	var stand := pivot(Vector3(x, foot, z))
	var wide := clampf(long * 0.075, 0.03, 0.2)
	if model != "":
		part(_parts[model], Vector3.ZERO, stand)
	elif kind == "reed":
		part(_parts["reed"], Vector3(0, long * 0.2, 0), stand).scale = Vector3(0.14, long, 0.14)
	elif kind == "wood":
		wide = clampf(long * 0.09, 0.05, 0.16)
		part(_parts["wood_mouth"], Vector3(0, wide * 2.9, 0), stand).scale = Vector3.ONE * wide
		part(_parts["wood"], Vector3(0, wide * 2.9, 0), stand).scale = Vector3(wide, long, wide)
		part(_parts["stopper"], Vector3(0, wide * 2.9 + long, 0), stand).scale = Vector3.ONE * wide
	else:
		var look := "_spotted" if kind in ["principal", "string"] else ""
		part(_parts["mouth" + look], Vector3(0, wide * 3.0, 0), stand).scale = Vector3.ONE * wide
		part(_parts["tube" + look], Vector3(0, wide * 5.18, 0), stand).scale = Vector3(wide, maxf(long - wide * 2.18, 0.05), wide)
	for node: Node in stand.get_children():
		(node as GeometryInstance3D).visibility_range_end = 20.0
	var words := KINDS[kind]
	var high := minf(long if model != "" else long + wide * 3.0, 1.7)
	handle("Blow " + String(words[2]), Vector3(maxf(wide, 0.12), high, 0.2), Vector3(0, high / 2.0, 0), func(_player: Player) -> void:
		sound("cathedral_pipes_" + String(words[0]), stand.position + Vector3(0, 1.0, 0.1), -5.0, pow(2.0, (note - int(words[1])) / 12.0))
		var move := create_tween()
		move.tween_property(stand, "position:y", foot + 0.02, 0.12)
		move.tween_property(stand, "position:y", foot, 0.25), stand)
