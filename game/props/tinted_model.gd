class_name TintedModel
## Models from art/models whose main paint can take any color. That paint is white in the
## file. Its roughness, usually SHELL, tells it from the model's other paints.

const SHELL := 0.31

static var _paints: Dictionary[String, Material] = {}


static func add(to: Node3D, id: String, color: String, at := Transform3D.IDENTITY, rough := SHELL) -> Node3D:
	var made := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	made.transform = at
	for node: Node in made.find_children("*", "MeshInstance3D", true, false):
		var shape := node as MeshInstance3D
		shape.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for i: int in shape.mesh.get_surface_count():
			var paint := shape.mesh.surface_get_material(i) as StandardMaterial3D
			if paint != null and absf(paint.roughness - rough) < 0.002:
				shape.set_surface_override_material(i, painted(paint, color))
	to.add_child(made)
	return made


## `color` is like "#a14a22", or "#a14a22 r0.5 m0.8" with its own roughness and metal.
static func painted(paint: StandardMaterial3D, color: String) -> Material:
	var id := "%s %.2f" % [color, paint.roughness]
	if not _paints.has(id):
		var made := paint.duplicate() as StandardMaterial3D
		var words := color.split(" ")
		made.albedo_color = Color(words[0])
		for word: String in words.slice(1):
			match word[0]:
				"r": made.roughness = word.substr(1).to_float()
				"m": made.metallic = word.substr(1).to_float()
		_paints[id] = made
	return _paints[id]
