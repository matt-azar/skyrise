class_name SubwayPrint
extends Prop
## A mosaic, poster or card from the sheet that tools/subway/prints.py draws. The
## origin is the middle of its back, and it faces +Z.

const DATA := "res://data/basement_subway/prints.json"
const SHEET := "res://art/textures/subway_prints/sheet.webp"

@export var picture := "biscuits"
## Meters across, or 0 for its usual size.
@export var across := 0.0
## A wooden frame round posters, or a stone edge round mosaics.
@export_enum("wood", "stone", "none") var frame := "wood"
@export var glow := 0.05
## Faces the floor, for a ceiling.
@export var down := false

static var _data: Dictionary = {}
static var _paper: Dictionary[float, StandardMaterial3D] = {}


func _ready() -> void:
	var size := size_of(picture, across)
	if frame != "none":
		var edge := 0.035 if frame == "wood" else 0.05
		var deep := 0.03 if frame == "wood" else 0.045
		var color := "#3a2114 r0.45" if frame == "wood" else "#8a7d66 r0.7"
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			tool.append_from(Blocks.box_mesh(Vector3(size.x + edge * 2.0, edge, deep), color), 0, Transform3D(Basis.IDENTITY, Vector3(0, side * (size.y + edge) / 2.0, deep / 2.0)))
			tool.append_from(Blocks.box_mesh(Vector3(edge, size.y, deep), color), 0, Transform3D(Basis.IDENTITY, Vector3(side * (size.x + edge) / 2.0, 0, deep / 2.0)))
		tool.set_material(Blocks.material(color))
		part(tool.commit(), Vector3.ZERO)
	var made := part(quad(picture, size, Rect2(0, 0, 1, 1), glow), Vector3(0, 0, 0.018 if frame == "wood" else 0.03 if frame == "stone" else 0.004))
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if down:
		made.rotation.x = PI / 2.0
	if size.x < 1.0:
		made.visibility_range_end = 45.0


static func size_of(id: String, wide := 0.0) -> Vector2:
	var dots: Array = _find(id).dots
	var real := wide if wide > 0.0 else float(_find(id).across)
	return Vector2(real, real * float(dots[3]) / float(dots[2]))


## A flat piece showing `piece` of a picture, as parts of 1 from its top left.
static func quad(id: String, size: Vector2, piece := Rect2(0, 0, 1, 1), light := 0.05) -> Mesh:
	var dots: Array = _find(id).dots
	var whole := Vector2(_data.size[0], _data.size[1])
	var from := (Vector2(dots[0], dots[1]) + Vector2(dots[2], dots[3]) * piece.position) / whole
	var to := (Vector2(dots[0], dots[1]) + Vector2(dots[2], dots[3]) * piece.end) / whole
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper(light))
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2(lerpf(from.x, to.x, corner.x), lerpf(from.y, to.y, corner.y)))
		tool.add_vertex(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
	return tool.commit()


static func paper(light: float) -> StandardMaterial3D:
	if not _paper.has(light):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET)
		made.roughness = 0.45
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.emission_enabled = true
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = light
		_paper[light] = made
	return _paper[light]


static func _find(id: String) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	assert(_data.prints.has(id), "No print named %s" % id)
	return _data.prints[id]
