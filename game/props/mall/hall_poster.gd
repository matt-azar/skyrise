extends Prop
## A framed poster in the mall's halls. All six are on one picture.

const SHEET := "res://art/textures/mall_atrium/posters.webp"
const COUNT := 6

@export_range(0, 5) var which := 0

static var _paper: StandardMaterial3D


func _ready() -> void:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(SHEET) as Texture2D
		_paper.roughness = 0.35
		_paper.emission_enabled = true
		_paper.emission_texture = _paper.albedo_texture
		_paper.emission_energy_multiplier = 0.25
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.0, 1.5)
	var arrays := sheet.get_mesh_arrays()
	var corners: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i: int in corners.size():
		corners[i].x = (corners[i].x + which) / COUNT
	arrays[Mesh.ARRAY_TEX_UV] = corners
	var cut := ArrayMesh.new()
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cut.surface_set_material(0, _paper)
	part(cut, Vector3(0, 0, 0.035))
