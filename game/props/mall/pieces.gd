extends RefCounted
## Single nodes of the mall's models, for scripts that place or color them.

static var _models: Dictionary[String, Dictionary] = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


## The mesh of one node, such as of("mall_phone", "PeachReceiver").
static func of(model: String, node: String) -> Mesh:
	if not _models.has(model):
		var nodes: Dictionary[String, Mesh] = {}
		var whole := (load("res://art/models/%s/%s.gltf" % [model, model]) as PackedScene).instantiate()
		for part: Node in whole.find_children("*", "MeshInstance3D", true, false):
			nodes[String(part.name)] = (part as MeshInstance3D).mesh
		whole.free()
		_models[model] = nodes
	return _models[model][node]


## Colors a white model over the light and dark it has already.
static func paint(color: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [color.to_html(), rough, metal]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.albedo_color = color
		made.roughness = rough
		made.metallic = metal
		_paints[key] = made
	return _paints[key]
