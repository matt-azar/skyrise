class_name RomeFieldFallen
extends Prop
## Those who fell at Philippi, and what they dropped. From the edge of the field they are two
## armies. Up close they are lay figures, with a ball at every joint and no face.
##
## tools/rome/field_fallen.py carves them, and field_fallen_places.py lays them out.

const MODELS := "res://art/models/rome_field_fallen/rome_field_fallen.glb"
const SHADE := "res://art/models/rome_field_fallen/rome_field_shade.glb"
const PLACES := "res://data/julius_caesar/field_fallen.json"
const LOOK := preload("res://game/props/rome/field_fallen.gdshader")
const DARK := preload("res://game/props/rome/field_shade.gdshader")
## Small things are left out from this far away, in meters.
const SEEN: Dictionary[String, float] = {"arrow": 11.0, "sword": 13.0}
const NEAR := 5.5 ## Figures farther off than this are the plainer ones.

var figures := 0


func _ready() -> void:
	var places := JSON.parse_string(FileAccess.get_file_as_string(PLACES)) as Dictionary
	var look := ShaderMaterial.new()
	look.shader = LOOK
	var meshes := _meshes(MODELS, look)
	var n := 0
	for place: Dictionary in places["lie"]:
		var id: String = place["what"]
		var at: Array = place["at"]
		var turn: Array = place["turn"]
		var size: float = place["size"]
		var where := Transform3D(Basis(Quaternion(float(turn[0]), float(turn[1]), float(turn[2]), float(turn[3])).normalized()).scaled_local(Vector3.ONE * size), Vector3(float(at[0]), float(at[1]), float(at[2])))
		var is_figure: bool = place.get("figure", false)
		for kind: String in [id, id + "_far"] if is_figure else [id]:
			var node := MeshInstance3D.new()
			node.name = "%s%d" % [kind.to_pascal_case(), n]
			node.mesh = meshes[kind]
			node.transform = where
			node.set_instance_shader_parameter(&"side", float(place["side"]))
			node.set_instance_shader_parameter(&"dice", float(place["dice"]))
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			node.visibility_range_end = SEEN.get(id, 0.0)
			if is_figure and kind == id:
				node.visibility_range_end = NEAR
			elif is_figure:
				node.visibility_range_begin = NEAR
				node.lod_bias = 0.4
			add_child(node)
		if is_figure:
			figures += 1
		n += 1
	for heap: Array in places["heaps"]: # The low ones are stepped over.
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = heap[3]
		shape.height = 0.7
		solid.shape = shape
		solid.position = Vector3(float(heap[0]), float(heap[1]) + 0.2, float(heap[2]))
		add_child(solid)
	var dark := ShaderMaterial.new()
	dark.shader = DARK
	var shade := MeshInstance3D.new()
	shade.name = "Shade"
	shade.mesh = _meshes(SHADE, dark)["shade"]
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(shade)


static func _meshes(path: String, look: Material) -> Dictionary[String, Mesh]:
	var made: Dictionary[String, Mesh] = {}
	var scene := (load(path) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		mesh.surface_set_material(0, look)
		made[String(node.name)] = mesh
	scene.free()
	return made
