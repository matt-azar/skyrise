extends Prop
## An old picture of a whale in a frame, from data/moby_dick/library_prints.json.
## The origin is its middle, on the wall.

const FOLDER := "res://art/pictures/moby_library/"
const PRINTS := "res://data/moby_dick/library_prints.json"
## The frame's outline from the picture outward, as (distance, depth) in meters.
const OUTLINE: Array[Vector2] = [Vector2(0, 0.012), Vector2(0.004, 0.017), Vector2(0.01, 0.017), Vector2(0.014, 0.027), Vector2(0.034, 0.024), Vector2(0.04, 0)]

@export var picture := "zandvoort"
## The longer side, in meters.
@export var long := 0.6
@export var gilt := false

static var _prints: Dictionary = {}


func _ready() -> void:
	var known := facts(picture)
	var shape: float = known.shape
	var size := Vector2(long, long / shape) if shape > 1.0 else Vector2(long * shape, long)
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FOLDER + picture + ".jpg") as Texture2D
	paint.roughness = 0.75
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.011))
	part(_frame(size), Vector3.ZERO)
	var away := maxf(size.y * 0.78, size.x * 0.46) + 0.14
	var look := station("Look at the picture", "%s. %s.     %s" % [known.title, known.by, known.caption], Vector3(size.x + 0.08, size.y + 0.08, 0.05), Vector3(0, 0, 0.025), Vector3(0, 0, away), Vector3.ZERO)
	look.event_name = &"item_read"


static func facts(id: String) -> Dictionary:
	if _prints.is_empty():
		_prints = JSON.parse_string(FileAccess.get_file_as_string(PRINTS))
	return _prints[id]


## Four lengths of the outline, mitred at the corners.
func _frame(size: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#9a7a3e r0.45 m0.6" if gilt else "#2c1f16 r0.5"))
	var half := size / 2.0
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in OUTLINE.size() - 1:
			var near := OUTLINE[i]
			var far := OUTLINE[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.add_vertex(turned * corners[at])
	return tool.commit()
