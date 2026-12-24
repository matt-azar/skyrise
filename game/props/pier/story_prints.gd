extends Prop
## Posters, maps and painted signs on one wall, all in one mesh. The origin is on
## the wall's face, which looks toward +Z. tools/assets/pier_story.py draws the sheet.

const SHEET := "res://art/textures/pier_story/prints.webp"
const WHOLE := Vector2(4096, 3264)
const POSTERS: Array[String] = [
	"carousel", "wheel", "coaster", "airships", "moon", "bumpers", "teacups", "slide",
	"fun_house", "striker", "mermaids", "babies", "last_day", "opening", "dancing", "lost",
]
const SIGNS: Array[String] = [
	"to_coaster", "to_moon", "to_wheel", "to_lost", "to_bumpers", "to_games", "to_stairs", "to_house",
	"to_airships", "to_tea", "to_arcade", "to_slide", "to_overlook", "to_food", "door_lost", "door_workshop",
	"door_office", "overlook", "arcade", "tickets", "no_diving", "no_fishing", "gulls", "thanks",
]

## Each is [name, across, height of its foot, width, degrees of lean].
@export var prints: Array = []

static var _paper: StandardMaterial3D


func _ready() -> void:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(SHEET)
		_paper.roughness = 0.85
		_paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_paper.alpha_scissor_threshold = 0.5
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paper.emission_enabled = true # A little of its own light, so it reads in the dim corners.
		_paper.emission_texture = _paper.albedo_texture
		_paper.emission_energy_multiplier = 0.08
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for print_: Array in prints:
		var id := String(print_[0])
		var area := area_of(id)
		if area.size == Vector2.ZERO:
			push_error("No print called " + id)
			continue
		var wide := float(print_[3])
		var size := Vector2(wide, wide * area.size.y / area.size.x)
		var turn := Basis(Vector3.BACK, deg_to_rad(float(print_[4])))
		var middle := Vector3(float(print_[1]), float(print_[2]) + size.y / 2.0, 0.0)
		_hang(tool, middle, turn, size, area, SIGNS.has(id))
	tool.generate_normals()
	var hung := part(tool.commit(), Vector3.ZERO)
	hung.material_override = _paper
	hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where a print is on the sheet, in dots.
static func area_of(id: String) -> Rect2:
	var number := POSTERS.find(id)
	if number >= 0:
		@warning_ignore("integer_division")
		return Rect2(number % 8 * 512, number / 8 * 768, 512, 768)
	if id.begins_with("map_"):
		return Rect2((id.to_int() - 35) * 1024, 1536, 1024, 768)
	number = SIGNS.find(id)
	@warning_ignore("integer_division")
	return Rect2(number % 4 * 1024, 2304 + number / 4 * 160, 1024, 160) if number >= 0 else Rect2()


## Paper bows a little between its nails and lifts at the foot. Boards are thick.
func _hang(tool: SurfaceTool, middle: Vector3, turn: Basis, size: Vector2, area: Rect2, is_board: bool) -> void:
	var steps := Vector2i(1, 1) if is_board else Vector2i(4, 5)
	var seed_ := float(hash(middle) % 100) / 100.0
	var point := func(i: int, j: int) -> Vector3:
		var u := float(i) / steps.x
		var v := float(j) / steps.y
		var out := 0.035 if is_board else 0.004 + 0.012 * sin(PI * u) * (0.4 + 0.6 * sin(v * 5.0 + seed_ * 6.0)) ** 2 + 0.03 * v ** 6 * absf(u - seed_)
		return middle + turn * Vector3((u - 0.5) * size.x, (0.5 - v) * size.y, out)
	for i: int in steps.x:
		for j: int in steps.y:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var share := Vector2(float(i + corner.x) / steps.x, float(j + corner.y) / steps.y)
				tool.set_uv((area.position + Vector2(2, 2) + (area.size - Vector2(4, 4)) * share) / WHOLE)
				tool.add_vertex(point.call(i + corner.x, j + corner.y))
	if not is_board:
		return
	var half := size / 2.0
	for side: Array in [[Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0)], [Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)]]:
		var a: Vector3 = middle + turn * (side[0] as Vector3)
		var c: Vector3 = middle + turn * (side[1] as Vector3)
		var out := Vector3(0, 0, 0.035)
		for at: Vector3 in [a, c, c + out, a, c + out, a + out]:
			tool.set_uv((area.position + Vector2(area.size.x / 2.0, 3)) / WHOLE)
			tool.add_vertex(at)
