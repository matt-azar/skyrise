class_name HospitalGlassware
extends Node3D
## Any number of colored bottles and jars, drawn together by shape. Add them, then
## call `finish`. Each can be hidden, and lit as if a lamp came on behind it.

const GLASS := preload("res://game/props/hospital/pharmacy_glass.gdshader")

## Outlines, a label's lower and upper edge, how tall the glass is, and where cork begins.
const SHAPES: Array[Dictionary] = [
	{"line": [Vector2(0, 0), Vector2(0.048, 0), Vector2(0.052, 0.008), Vector2(0.052, 0.13), Vector2(0.044, 0.152), Vector2(0.02, 0.17), Vector2(0.018, 0.192), Vector2(0.026, 0.196), Vector2(0.026, 0.203), Vector2(0.012, 0.207), Vector2(0.021, 0.218), Vector2(0.022, 0.232), Vector2(0.014, 0.246), Vector2(0, 0.25)], "paper": Vector2(0.03, 0.105), "tall": 0.18, "wide": 0.052, "cork": 9.0},
	{"line": [Vector2(0, 0), Vector2(0.035, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.17), Vector2(0.032, 0.192), Vector2(0.016, 0.212), Vector2(0.015, 0.248), Vector2(0.021, 0.252), Vector2(0.021, 0.262), Vector2(0.013, 0.2625), Vector2(0.015, 0.285), Vector2(0, 0.286)], "paper": Vector2(0.045, 0.135), "tall": 0.24, "wide": 0.038, "cork": 0.2622},
	{"line": [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.008), Vector2(0.055, 0.12), Vector2(0.048, 0.132), Vector2(0.058, 0.136), Vector2(0.058, 0.15), Vector2(0.04, 0.165), Vector2(0.012, 0.171), Vector2(0.017, 0.184), Vector2(0, 0.195)], "paper": Vector2(0.028, 0.1), "tall": 0.135, "wide": 0.055, "cork": 9.0},
	{"line": [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.052, 0.018), Vector2(0.06, 0.045), Vector2(0.06, 0.075), Vector2(0.046, 0.108), Vector2(0.021, 0.132), Vector2(0.018, 0.17), Vector2(0.026, 0.175), Vector2(0.026, 0.182), Vector2(0.012, 0.186), Vector2(0.02, 0.202), Vector2(0, 0.218)], "paper": Vector2(0.028, 0.09), "tall": 0.16, "wide": 0.06, "cork": 9.0},
	{"line": [Vector2(0, 0), Vector2(0.046, 0), Vector2(0.046, 0.012), Vector2(0.037, 0.022), Vector2(0.044, 0.06), Vector2(0.043, 0.11), Vector2(0.05, 0.135), Vector2(0.055, 0.142), Vector2(0.055, 0.152), Vector2(0.034, 0.176), Vector2(0.01, 0.184), Vector2(0.015, 0.2), Vector2(0, 0.212)], "paper": Vector2(0.036, 0.108), "tall": 0.142, "wide": 0.044, "cork": 9.0},
]

static var _meshes: Dictionary[int, Mesh] = {}

var _all: Array[Dictionary] = []
var _sets: Dictionary[int, MultiMeshInstance3D] = {}


static func mesh_of(shape: int) -> Mesh:
	if not _meshes.has(shape):
		var about := SHAPES[shape]
		var glass := ShaderMaterial.new()
		glass.shader = GLASS
		glass.set_shader_parameter("paper", about.paper)
		glass.set_shader_parameter("tall", about.tall)
		glass.set_shader_parameter("stopper", about.cork)
		var line := PackedVector2Array()
		for point: Vector2 in about.line:
			line.append(point)
		_meshes[shape] = Shapes.lathe(line, glass, 12)
	return _meshes[shape]


## `label` is 0 for none, 1 for small print, and 2 for a blank one with words to come.
func add(shape: int, where: Transform3D, color: Color, glow := 0.0, full := 0.75, label := 1.0) -> int:
	_all.append({"shape": shape, "where": where, "color": color, "about": Color(glow, full, label, _all.size() * 0.137)})
	return _all.size() - 1


func finish() -> void:
	for shape: int in SHAPES.size():
		var mine := _all.filter(func(each: Dictionary) -> bool: return each.shape == shape)
		if mine.is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = mesh_of(shape)
		many.instance_count = mine.size()
		for i: int in mine.size():
			var each: Dictionary = mine[i]
			each["index"] = i
			many.set_instance_transform(i, each.where as Transform3D)
			many.set_instance_color(i, (each.color as Color).srgb_to_linear())
			many.set_instance_custom_data(i, each.about as Color)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
		_sets[shape] = node


func glow(which: int, amount: float) -> void:
	var each := _all[which]
	var about: Color = each.about
	about.r = amount
	each.about = about
	_sets[int(each.shape)].multimesh.set_instance_custom_data(int(each.index), about)


func set_shown(which: int, shown: bool) -> void:
	var each := _all[which]
	_sets[int(each.shape)].multimesh.set_instance_transform(int(each.index), (each.where as Transform3D) if shown else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (each.where as Transform3D).origin))


## The name typed on the label of a bottle of this shape, standing at `where`.
static func name_on(onto: Node3D, shape: int, where: Transform3D, name: String) -> Label3D:
	var about := SHAPES[shape]
	var paper: Vector2 = about.paper
	var text := name.replace(" ", "\n") if name.length() > 9 or shape == 1 else name
	var longest := 1
	for word: String in text.split("\n"):
		longest = maxi(longest, word.length())
	var room := float(about.wide) * 1.24
	var height := minf(minf(0.017, room / longest * 1.62), (paper.y - paper.x) * 0.66 / text.split("\n").size())
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("typed")
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.line_spacing = -14.0
	label.modulate = HospitalPharmacy.INK
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.transform = where * Transform3D(Basis.IDENTITY, Vector3(0, (paper.x + paper.y) / 2.0, float(about.wide) + 0.0015))
	label.visibility_range_end = 5.0
	onto.add_child(label)
	return label
