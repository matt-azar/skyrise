class_name BreadSlice
## A slice of white bread, for any kitchen. It stands on its foot in x and y,
## and is about 0.11 wide, 0.1 high and 0.014 thick.

const MODEL := "res://art/models/food_bread_slice/food_bread_slice.gltf"

static var _mesh: Mesh
static var _paints: Dictionary[String, StandardMaterial3D] = {}


## Shows a slice with these colors, which darken as it toasts.
static func dress(node: MeshInstance3D, crumb: Color, crust: Color) -> void:
	if _mesh == null:
		var file := (load(MODEL) as PackedScene).instantiate()
		_mesh = (file.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		file.free()
	if node.mesh != _mesh:
		node.mesh = _mesh
	for i: int in _mesh.get_surface_count():
		node.set_surface_override_material(i, _paint(crust if _mesh.surface_get_material(i).resource_name == "crust" else crumb))


static func _paint(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = 0.9
		made.vertex_color_use_as_albedo = true
		_paints[key] = made
	return _paints[key]
