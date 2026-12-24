extends Prop
## A plaster statue on a plinth. It is hollow, and it turns to face whichever
## way it was not facing.

var _model: Node3D
var _turn := 0.0
var _unseen := 0.0


func _ready() -> void:
	remember()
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


func capture() -> Variant:
	return _turn


func restore(state: Variant) -> void:
	_turn = float(state)
	_model.rotation.y = _turn


## After a long while unwatched, it has turned a little.
func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > 12.0:
		return
	_unseen = 0.0 if AtticKit.is_seen(self, global_position + Vector3.UP) else _unseen + delta
	if _unseen > 25.0:
		_unseen = 0.0
		var way := to_local(eye.global_position)
		_turn = lerp_angle(_turn, clampf(atan2(way.x, way.z), -1.2, 1.2), 0.5)
		_model.rotation.y = _turn
