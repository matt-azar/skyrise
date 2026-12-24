extends Prop
## A plaster statue on a plinth. It is hollow.

var _model: Node3D


func _ready() -> void:
	for child: Node in get_children():
		if child.name.begins_with("MarbleBust") or child.name.begins_with("HorseHead"):
			_model = child as Node3D
	Blocks.light_from_probes(_model)
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false): # Painted plaster, not stone.
		var mesh := node as MeshInstance3D
		var paint := (mesh.get_active_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		paint.albedo_texture = null
		paint.albedo_color = Color("d8cfbc")
		paint.metallic = 0.0
		mesh.material_override = paint
	handle("Knock on it", Vector3(0.36, 0.55, 0.36), _model.position + Vector3.UP * 0.25, func(_by: Player) -> void:
		sound("tv_attic_box_shut", _model.position, -4.0, 1.5)
		Captions.say(self, "Plaster, and hollow."))
