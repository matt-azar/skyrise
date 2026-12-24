extends Prop
## A framed poster for one of Vesper's shows. They share one sheet of pictures.

## Counted along the sheet: Keeper, Room, Button Hour, Orbit Nine, Last Floor, Evening Edition.
@export var show_number := 0

static var _papers: Dictionary[int, StandardMaterial3D] = {}


func _ready() -> void:
	if not _papers.has(show_number):
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = load("res://art/textures/tv_posters.png")
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paper.uv1_scale = Vector3(1.0 / 3.0, 0.5, 1)
		paper.uv1_offset = Vector3((show_number % 3) / 3.0, (show_number / 3) * 0.5, 0)
		paper.roughness = 0.3
		_papers[show_number] = paper
	var quad := QuadMesh.new()
	quad.size = Vector2(0.68, 0.96)
	quad.material = _papers[show_number]
	part(quad, Vector3(0, 0.52, 0.026))
