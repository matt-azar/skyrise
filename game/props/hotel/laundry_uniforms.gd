extends Prop
## Pressed uniforms on a rail, each with a name.

const NAMES: Array[String] = ["Alma", "Dorsey", "Mr. Finch", "Ruth", "NEW", "Odile", "Sal"]
const WORDS: Array[String] = [
	"Alma. Front desk. There is a pencil in the pocket.", "Dorsey. Porter. One glove is missing.",
	"Mr. Finch. Dining room.", "Ruth. Kitchen. There is flour on the sleeves.", "New. A porter's uniform. No name has been sewn in yet.",
	"Odile. Housekeeping. It smells of lavender.", "Sal. Night kitchen. There is a tomato stain on the cuff."]
const PAINTS: Array[String] = ["#6a1c28 r0.8", "#6a1c28 r0.8", "#1c1e24 r0.8", "#e8e2d2 r0.9", "#6a1c28 r0.8", "#1e4034 r0.8", "#e8e2d2 r0.9"]

var _coats: Array[Node3D] = []


func _ready() -> void:
	for i: int in NAMES.size():
		var coat := pivot(Vector3((i - 3) * 0.23, 1.68, 0))
		coat.rotation.y = 0.6 + 0.06 * sin(i * 3.0)
		_coats.append(coat)
		_make(coat, PAINTS[i])
		var tag := pivot(Vector3(0, -0.36, 0.115), coat)
		box(Vector3(0.1, 0.045, 0.002), Vector3.ZERO, "#f3ead2 r0.9", tag)
		words(NAMES[i], 0.022, Vector3(0, 0, 0.002), Color("2a241e"), "typed", tag)
		handle("Look at the uniform: " + NAMES[i], Vector3(0.16, 1.0, 0.44), Vector3(0, -0.5, 0), func(_player: Player) -> void: _hold_up(i), coat)
	Blocks.light_from_probes(self)


func _make(coat: Node3D, paint: String) -> void:
	var model := (load("res://art/models/clothes_uniform/clothes_uniform.gltf") as PackedScene).instantiate() as Node3D
	coat.add_child(model)
	var cloth := Blocks.material(paint).duplicate() as StandardMaterial3D
	cloth.vertex_color_use_as_albedo = true
	var shape := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	for i: int in shape.mesh.get_surface_count():
		if shape.mesh.surface_get_material(i).resource_name == "cloth":
			shape.set_surface_override_material(i, cloth)


func _hold_up(i: int) -> void:
	sound("page", Vector3(0, 1.4, 0), -12.0, 0.7)
	var lift := create_tween()
	lift.tween_property(_coats[i], "position:z", 0.16, 0.25).set_trans(Tween.TRANS_SINE)
	lift.tween_interval(1.2)
	lift.tween_property(_coats[i], "position:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	Captions.say(self, WORDS[i])
