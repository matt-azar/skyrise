class_name SuburbKit
## The sculpted parts of Evening Acres, from the files that tools/suburb/models makes.
##
##   part(SuburbKit.mesh("furniture/beds", "double"), Vector3.ZERO)

const FILES := "res://art/models/suburb_%s.glb"

static var _meshes: Dictionary[String, Mesh] = {}
static var _dyes: Dictionary[String, StandardMaterial3D] = {}


## One named part of a file, such as "drawer" of "things/bench".
static func mesh(file: String, id: String) -> Mesh:
	var key := file + " " + id
	if not _meshes.has(key):
		var scene := (load(FILES % file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[file + " " + node.name] = (node as MeshInstance3D).mesh
		scene.free()
	if not _meshes.has(key):
		push_error("No part called %s in %s" % [id, FILES % file])
	return _meshes.get(key)


## Paint over a white part, keeping the shading of its seams.
static func painted(color: String, roughness := 0.4) -> StandardMaterial3D:
	var key := "%s %s" % [color, roughness]
	if not _dyes.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(color)
		made.roughness = roughness
		made.vertex_color_use_as_albedo = true
		_dyes[key] = made
	return _dyes[key]


## The woven cloth in a color, over a white part.
static func dyed(color: String) -> StandardMaterial3D:
	var key := "cloth " + color
	if not _dyes.has(key):
		var made := (load("res://art/materials/suburb_fabric.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
		var light := made.albedo_color.r
		var dye := Color(color)
		made.albedo_color = Color(dye.r * light, dye.g * light, dye.b * light)
		_dyes[key] = made
	return _dyes[key]


static func is_sculpted(piece: MeshInstance3D) -> bool:
	return piece.mesh != null and piece.mesh.resource_path.contains(".gl")
