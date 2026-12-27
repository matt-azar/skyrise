class_name MoonLabParts
extends RefCounted
## Single nodes of the laboratory's models, for the scripts that move or place them. They are sculpted by
## tools/moon/models/lab_*.py.

const PLACE := "res://art/models/moon_lab/%s.glb"

static var _known: Dictionary[String, Mesh] = {}


## The mesh of one node, such as of("saw", "Blade").
static func of(file: String, node: String) -> Mesh:
	var key := file + "/" + node
	if not _known.has(key):
		var whole := (load(PLACE % file) as PackedScene).instantiate()
		for made: Node in whole.find_children("*", "MeshInstance3D", true, false):
			_known[file + "/" + String(made.name)] = (made as MeshInstance3D).mesh
		whole.free()
	return _known.get(key)


## Small print is drawn only from where it can be read.
static func print_nearby(prop: Node3D, reach := 5.0) -> void:
	for node: Node in prop.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.font_size * label.pixel_size < 0.05:
			label.visibility_range_end = reach
