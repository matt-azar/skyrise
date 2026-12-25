class_name FinaleFigures
## The sculpted people of the finale, from art/models/finale_figures. They are made by
## tools/finale/figures.py and have a gray in their points' colors that darkens folds,
## but no material of their own.
##
##   add_child(FinaleFigures.one("kneeling", FinaleFigures.stone(Color("#b9aa92"))))
##   add_child(FinaleFigures.crowd("crouching", places, material))

const FOLDER := "res://art/models/finale_figures/%s.glb"
const STONE := preload("res://game/finale/figure_stone.gdshader")

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var scene := (load(FOLDER % name) as PackedScene).instantiate()
		_meshes[name] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _meshes[name]


static func one(name: String, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(name)
	node.material_override = material
	return node


## Many of one figure, drawn at once. Vary their size and turn a little.
static func crowd(name: String, places: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh(name)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node


## Stone, ash, bronze or wax. `glow` is light that comes through thin or raised parts.
static func stone(color: Color, roughness := 0.75, metal := 0.0, veins := 0.25, glow := Color.BLACK) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"roughness", roughness)
	material.set_shader_parameter(&"metal", metal)
	material.set_shader_parameter(&"veins", veins)
	material.set_shader_parameter(&"glow", glow)
	return material
