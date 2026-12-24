class_name SecurityPrint
extends Prop
## A poster or an enamel sign from art/textures/security/intake_prints.webp,
## which tools/security/intake_art.py draws. The origin is its middle, on a wall.

const SHEET := "res://art/textures/security/intake_prints.webp"
const SIZE := Vector2(2048, 2048)
const POSTER := Vector2(512, 720)
const SIGN := Vector2(512, 152)

@export var poster := -1
@export var plate := -1
## Height of a poster or width of a sign, in meters.
@export var measure := 0.8
@export var framed := true

static var _paint: StandardMaterial3D


func _ready() -> void:
	var is_sign := plate >= 0
	var which := plate if is_sign else poster
	var cell := SIGN if is_sign else POSTER
	var corner := Vector2(which % 4, which / 4) * cell + (Vector2(0, POSTER.y * 2) if is_sign else Vector2.ZERO)
	var size := Vector2(measure, measure * cell.y / cell.x) if is_sign else Vector2(measure * cell.x / cell.y, measure)
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load(SHEET) as Texture2D
		_paint.roughness = 0.4
		_paint.emission_enabled = true
		_paint.emission_texture = _paint.albedo_texture
		_paint.emission_energy_multiplier = 0.1
		_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	tool.set_normal(Vector3.BACK)
	for spot: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv((corner + spot * cell) / SIZE)
		tool.add_vertex(Vector3((spot.x - 0.5) * size.x, (0.5 - spot.y) * size.y, 0))
	part(tool.commit(), Vector3(0, 0, 0.016))
	if framed:
		box(Vector3(size.x + 0.03, size.y + 0.03, 0.014), Vector3(0, 0, 0.007), "security_iron" if not is_sign else "#20302b r0.3")
