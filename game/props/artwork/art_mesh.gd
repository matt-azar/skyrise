class_name ArtMesh
extends RefCounted
## Builds framed pictures, and anything else flat and printed, as single meshes
## for picture.gdshader.

const FOLDER := "res://art/artwork/"
const SHADER := preload("res://game/props/artwork/picture.gdshader")

## Mouldings, from the picture's edge outward: [out, up] in meters, and a paint
## for the face that ends there.
const FRAMES: Dictionary[String, Array] = {
	"gilt": [[0.0, 0.016, ""], [0.012, 0.018, "#efe3c2 r0.7"], [0.02, 0.03, "#8a642c r0.45 m0.5"], [0.05, 0.044, "#c39545 r0.4 m0.6"],
		[0.058, 0.04, "#7a5522 r0.5 m0.5"], [0.085, 0.056, "#d2a552 r0.36 m0.6"], [0.1, 0.052, "#dcb263 r0.32 m0.6"], [0.108, 0.0, "#8a642c r0.5 m0.4"]],
	"walnut": [[0.0, 0.012, ""], [0.006, 0.016, "#c39545 r0.4 m0.6"], [0.01, 0.026, "#3d2415 r0.5"], [0.034, 0.03, "#5b3720 r0.42"],
		[0.042, 0.024, "#4a2c19 r0.45"], [0.044, 0.0, "#3d2415 r0.55"]],
	"black": [[0.0, 0.012, ""], [0.002, 0.026, "#1a1816 r0.45"], [0.02, 0.026, "#211f1c r0.38"], [0.022, 0.0, "#1a1816 r0.45"]],
	"brass": [[0.0, 0.012, ""], [0.002, 0.022, "#7c5c2a r0.4 m0.7"], [0.018, 0.022, "#c99d50 r0.3 m0.6"], [0.02, 0.0, "#8a6630 r0.4 m0.7"]],
}
const MAT := "#dcd5c6 r0.9"
const PLATE := "#cfa65c r0.36 m0.4"

static var _data: Dictionary = {}
static var _materials: Dictionary[String, ShaderMaterial] = {}
static var _paints: Dictionary[String, Array] = {}

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://game/props/artwork/works.json")
	return _data


static func work(id: String) -> Dictionary:
	return (data().works as Dictionary).get(id, {})


static func material(file: String, sheen := 0.55) -> ShaderMaterial:
	if not _materials.has(file):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"picture", load(FOLDER + file + ".jpg"))
		made.set_shader_parameter(&"sheen", sheen)
		_materials[file] = made
	return _materials[file]


func finish(with: Material) -> ArrayMesh:
	var mesh := _tool.commit()
	mesh.surface_set_material(0, with)
	return mesh


## Four corners, clockwise as seen from the front.
func quad(corners: Array[Vector3], paint: String) -> void:
	var words := _paint(paint)
	var spots: Array[Vector2] = [words[1], words[1], words[1], words[1]]
	_quad(corners, words[0], spots)


## Part of the picture file, upright and facing +Z before `turn`.
func print_at(middle: Vector3, size: Vector2, part := Rect2(0, 0, 1, 1), turn := Basis.IDENTITY) -> void:
	var half := size / 2.0
	var corners: Array[Vector3] = [middle + turn * Vector3(-half.x, half.y, 0), middle + turn * Vector3(half.x, half.y, 0),
			middle + turn * Vector3(half.x, -half.y, 0), middle + turn * Vector3(-half.x, -half.y, 0)]
	var spots: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]
	_quad(corners, Color.WHITE, spots)


## The front and four sides of a box, and the back too if it stands free.
func block(middle: Vector3, size: Vector3, paint: String, turn := Basis.IDENTITY, back := false) -> void:
	var h := size / 2.0
	for face: Array in [
		[Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, -1), Vector3(1, -1, -1)],
		[Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1)],
		[Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
		[Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)],
		[Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(-1, -1, 1), Vector3(-1, -1, -1)],
		[Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)],
	].slice(0 if back else 1):
		var corners: Array[Vector3] = []
		for corner: Vector3 in face:
			corners.append(middle + turn * (corner * h))
		quad(corners, paint)


## A flat border between two rectangles, given by half their sizes.
func border(inner: Vector2, outer: Vector2, inner_z: float, outer_z: float, paint: String) -> void:
	const CORNERS: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i: int in 4:
		var a := CORNERS[i]
		var b := CORNERS[(i + 1) % 4]
		var corners: Array[Vector3] = [_at(a * outer, outer_z), _at(b * outer, outer_z), _at(b * inner, inner_z), _at(a * inner, inner_z)]
		quad(corners, paint)


## A moulding around an opening. Returns how far it reaches past the opening.
func frame(style: String, opening: Vector2, thick := 1.0) -> float:
	var steps: Array = FRAMES[style]
	for i: int in range(1, steps.size()):
		var a: Array = steps[i - 1]
		var b: Array = steps[i]
		border(opening / 2.0 + Vector2.ONE * float(a[0]) * thick, opening / 2.0 + Vector2.ONE * float(b[0]) * thick,
				float(a[1]) * thick, float(b[1]) * thick, b[2])
	return float(steps[-1][0]) * thick


## A brass plate with a work's title and maker on it, for `prop` to hang below.
static func label(prop: Prop, title: String, by: String, at: Vector3) -> void:
	var made := ArtMesh.new()
	made.block(at + Vector3(0, 0, 0.002), Vector3(maxf(0.1, maxf(title.length() * 0.0066, by.length() * 0.0052) + 0.022), 0.044, 0.004), PLATE)
	var plate := prop.part(made.finish(material("pins")), Vector3.ZERO)
	plate.visibility_range_end = 9.0
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for line: Array in [[title, 0.0125, 0.0085, "serif_bold"], [by, 0.0105, -0.0095, "serif"]]:
		var writing := prop.words(line[0], line[1], at + Vector3(0, line[2], 0.0048), Color("#1d140a"), line[3])
		writing.visibility_range_end = 3.0


static func depth_of(style: String, thick := 1.0) -> float:
	var deepest := 0.0
	for step: Array in FRAMES[style]:
		deepest = maxf(deepest, float(step[1]) * thick)
	return deepest


static func _at(flat: Vector2, z: float) -> Vector3:
	return Vector3(flat.x, flat.y, z)


func _quad(corners: Array[Vector3], color: Color, spots: Array[Vector2]) -> void:
	_tool.set_normal((corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized())
	_tool.set_color(color)
	for i: int in [0, 1, 2, 0, 2, 3]: # Godot's front faces wind clockwise.
		_tool.set_uv(spots[i])
		_tool.add_vertex(corners[i])


## Color with no alpha, and roughness and metal, from the paint words Blocks uses.
static func _paint(words: String) -> Array:
	if not _paints.has(words):
		var paint := Blocks.paint(words)
		_paints[words] = [Color(paint.albedo_color, 0.0), Vector2(paint.roughness, paint.metallic)]
	return _paints[words]
