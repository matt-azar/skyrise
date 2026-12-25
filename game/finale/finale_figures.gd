class_name FinaleFigures
## The sculpted people of the finale, from art/models/finale_figures. They are made by
## tools/finale/figures.py and have a gray in their points' colors that darkens folds,
## but no material of their own.
##
##   add_child(FinaleFigures.one("kneeling", FinaleFigures.stone(Color("#b9aa92"))))
##   add_child(FinaleFigures.crowd("crouching", places, FinaleFigures.look("ash")))

const FOLDER := "res://art/models/finale_figures/%s.glb"
const STONE := preload("res://game/finale/figure_stone.gdshader")
const TOOL := preload("res://art/textures/finale_carving/tool.png")
const WORN := preload("res://art/textures/finale_carving/worn.png")
## See figure_stone.gdshader and figure_carving.gdshaderinc for what each value does.
const LOOKS: Dictionary[String, Dictionary] = {
	"ash": {"color": "#5b5752", "roughness": 0.95, "veins": 0.0, "marks": 0.6, "pits": 0.9, "wear": 0.7, "grime": 0.9, "through": 0.05, "dust": Color(0.62, 0.6, 0.57, 0.5)},
	"marble": {"color": "#d9d3c8", "roughness": 0.42, "veins": 0.6, "marks": 0.25, "pits": 0.15, "wear": 0.25, "grime": 0.55, "through": 0.35, "dust": Color(0.6, 0.57, 0.5, 0.12)},
	"limestone": {"color": "#b7a88c", "roughness": 0.9, "veins": 0.05, "marks": 0.8, "pits": 0.9, "wear": 0.4, "grime": 0.75, "through": 0.12, "dust": Color(0.24, 0.27, 0.14, 0.45)},
	"bronze": {"color": "#4d3622", "roughness": 0.42, "metal": 0.85, "veins": 0.0, "marks": 0.35, "pits": 0.35, "wear": 1.0, "grime": 0.8, "through": 0.0, "dust": Color(0.4, 0.38, 0.3, 0.1), "patina": Color(0.21, 0.34, 0.29, 0.85)},
	"gilt": {"color": "#b57d38", "roughness": 0.34, "metal": 0.95, "veins": 0.0, "marks": 0.2, "pits": 0.3, "wear": 0.6, "grime": 0.85, "through": 0.0, "dust": Color(0.3, 0.2, 0.12, 0.12), "patina": Color(0.16, 0.08, 0.04, 0.35)},
	"ice": {"color": "#8fb4c4", "roughness": 0.22, "veins": 0.5, "marks": 0.3, "pits": 0.25, "wear": 0.6, "grime": 0.25, "through": 0.7, "shine": 0.25, "dust": Color(0.85, 0.92, 0.97, 0.6)},
}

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


## Many of one figure, drawn at once. Each differs a little in size and build, and its tint and wear are its own.
static func crowd(name: String, places: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh(name)
	many.instance_count = places.size()
	for i: int in places.size():
		var a := fposmod(i * 0.618034, 1.0) - 0.5
		var b := fposmod(i * 0.754878 + 0.3, 1.0) - 0.5
		var tall := 1.0 + a * 0.07
		many.set_instance_transform(i, places[i].scaled_local(Vector3(tall * (1.0 + b * 0.08), tall, tall * (1.0 + b * 0.06))))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node


## Stone, ash, bronze or wax. `glow` is light that comes through thin or raised parts.
static func stone(color: Color, roughness := 0.75, metal := 0.0, veins := 0.25, glow := Color.BLACK) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	carve(material)
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"roughness", roughness)
	material.set_shader_parameter(&"metal", metal)
	material.set_shader_parameter(&"veins", veins)
	material.set_shader_parameter(&"glow", glow)
	return material


## One of LOOKS: "ash", "marble", "limestone", "bronze", "gilt" or "ice". Any of its values can be changed afterward.
##
##   FinaleFigures.look("bronze")
##   FinaleFigures.look("marble", Color("#cfd6de"))
static func look(kind: String, color := Color.TRANSPARENT) -> ShaderMaterial:
	var values: Dictionary = LOOKS[kind]
	var material := stone(color if color.a > 0.0 else Color(values.color as String))
	for key: String in values:
		if key != "color":
			var value: Variant = values[key]
			material.set_shader_parameter(key, value)
	return material


## Gives a shader that includes figure_carving.gdshaderinc its two pictures, and any of its values.
static func carve(material: ShaderMaterial, values: Dictionary[StringName, Variant] = {}) -> void:
	material.set_shader_parameter(&"figure_tool", TOOL)
	material.set_shader_parameter(&"figure_worn", WORN)
	for key: StringName in values:
		material.set_shader_parameter(key, values[key])
