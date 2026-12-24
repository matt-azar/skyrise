extends Prop
## A real safety poster from the 1930s and 40s, on the sheet that
## tools/assets/vintage_posters.py makes.

const SHEET := "res://art/textures/plant_safety.webp"
const POSTERS: Array[String] = ["hands", "oil", "water", "eyes", "cold", "sleeves", "smoke", "coffee"]
const ACROSS := 4
const DOWN := 2
const PAPER := Vector2(0.64, 0.94)

@export var picture := "hands"

static var _ink: StandardMaterial3D


func _ready() -> void:
	if _ink == null:
		_ink = StandardMaterial3D.new()
		_ink.albedo_texture = load(SHEET)
		_ink.roughness = 0.85
		_ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	box(Vector3(0.7, 1.0, 0.02), Vector3(0, 0.5, 0.01), PlantKit.BLACK).visibility_range_end = 24.0
	var number := POSTERS.find(picture)
	@warning_ignore("integer_division")
	var cell := Vector2(number % ACROSS, number / ACROSS)
	var part_of := Vector2.ONE / Vector2(ACROSS, DOWN)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_ink)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv((cell + corner) * part_of)
		tool.add_vertex(Vector3((corner.x - 0.5) * PAPER.x, (0.5 - corner.y) * PAPER.y, 0))
	part(tool.commit(), Vector3(0, 0.5, 0.0215)).visibility_range_end = 24.0
