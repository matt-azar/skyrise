extends Prop
## A poster in a walnut frame, or a sticker, from art/textures/radio_prints.webp.
## tools/floors/radio/prints.py draws that sheet. The origin is the middle of
## the picture's back.

const SHEET := "res://art/textures/radio_prints.webp"
## In the order of the sheet, four to a row.
const POSTERS: Array[String] = [
	"quartet", "islanders", "tarrow", "dial", "overnight", "mic", "rain", "news", "tower", "telephone", "drama", "equipment",
]
const STICKERS: Array[String] = ["freq", "stay_up", "line_4", "dead_air", "far_out", "ivy", "louder", "moths"]
const WHOLE := Vector2(2048, 2288)
const POSTER := Vector2(512, 720)
const STICKER := Vector2(256, 128)
const DEEP := 0.022

## One of POSTERS or STICKERS.
@export var picture := "dial"
## Meters across the paper.
@export var across := 0.6

static var _paper: StandardMaterial3D


func _ready() -> void:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(SHEET)
		_paper.roughness = 0.6
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paper.emission_enabled = true # Enough to read in a dim room.
		_paper.emission_texture = _paper.albedo_texture
		_paper.emission_energy_multiplier = 0.08
	var is_poster := picture in POSTERS
	var dots := POSTER if is_poster else STICKER
	var index := POSTERS.find(picture) if is_poster else STICKERS.find(picture)
	assert(index >= 0, "No radio print called " + picture)
	@warning_ignore("integer_division")
	var corner := Vector2(index % 4 * dots.x, index / 4 * dots.y) if is_poster else Vector2(index * dots.x, 3 * POSTER.y)
	var paper := Vector2(across, across * dots.y / dots.x)
	var mesh := _face(paper, Rect2((corner + Vector2.ONE * 2.0) / WHOLE, (dots - Vector2.ONE * 4.0) / WHOLE))
	mesh.surface_set_material(0, _paper)
	var hung := part(mesh, Vector3(0, 0, DEEP - 0.006 if is_poster else 0.0015))
	hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_poster:
		_frame(paper)


func _face(paper: Vector2, from: Rect2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(from.position + from.size * point)
		tool.add_vertex(Vector3((point.x - 0.5) * paper.x, (0.5 - point.y) * paper.y, 0))
	return tool.commit()


## Four bars as one mesh.
func _frame(paper: Vector2) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 0.018
	for side: float in [-1.0, 1.0]:
		for bar: Array in [[Vector3(wide, paper.y + wide * 2.0, DEEP), Vector3(side * (paper.x + wide) / 2.0, 0, DEEP / 2.0)],
				[Vector3(paper.x, wide, DEEP), Vector3(0, side * (paper.y + wide) / 2.0, DEEP / 2.0)]]:
			var mesh := BoxMesh.new()
			mesh.size = bar[0]
			tool.append_from(Shapes.loose(mesh), 0, Transform3D(Basis.IDENTITY, bar[1]))
	tool.set_material(Blocks.material("#2a160c r0.4"))
	part(tool.commit(), Vector3.ZERO)
