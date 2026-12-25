class_name LibStairsPoster
extends Prop
## A real poster in a frame, from data/grand_library/stairs_posters.json, with a card
## beside it. The origin is the picture's middle, on the wall. The portrait on the
## landing is one too, in a gilt frame.

const FOLDER := "res://art/grand_library/stairs/"
const LIST := "res://data/grand_library/stairs_posters.json"
## The frames' outlines from the picture outward, as (distance, depth) in meters.
const OAK: Array[Vector2] = [Vector2(0, 0.016), Vector2(0.006, 0.02), Vector2(0.034, 0.03), Vector2(0.04, 0.026), Vector2(0.042, 0)]
const GILT: Array[Vector2] = [Vector2(0, 0.014), Vector2(0.012, 0.022), Vector2(0.02, 0.022), Vector2(0.05, 0.05), Vector2(0.07, 0.055), Vector2(0.078, 0.07), Vector2(0.1, 0.07), Vector2(0.112, 0.05), Vector2(0.118, 0)]

@export var picture := "books_wanted"
@export var tall := 1.0
@export var gilt := false

static var _list: Dictionary = {}


func _ready() -> void:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var about: Dictionary = _list[picture]
	var image := load(FOLDER + ("" if gilt else "poster_") + picture + ".webp") as Texture2D
	var size := Vector2(tall * image.get_width() / image.get_height(), tall)
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = image
	paint.roughness = 0.6 if gilt else 0.8
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.013))
	part(_frame(size, GILT if gilt else OAK), Vector3.ZERO)
	var card: String = "%s\n%s, %s" % [about.title, about.artist, about.year] if not about.get("card") else String(about.card)
	var low := -tall / 2.0 - (0.18 if gilt else 0.1)
	box(Vector3(0.3, 0.075, 0.006) if gilt else Vector3(0.24, 0.06, 0.004), Vector3(0, low, 0.004), "#b08c46 r0.35 m0.8" if gilt else "#e4d9bd r0.95")
	var label := words(card, 0.0125, Vector3(0, low, 0.0085 if gilt else 0.007), Color("2a2018"), "serif")
	label.visibility_range_end = 5.0
	var wide := label.font.get_multiline_string_size(card, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size).x * label.pixel_size
	label.pixel_size *= minf(1.0, (0.28 if gilt else 0.22) / wide)
	var away := maxf(size.y * 0.76, size.x * 0.45) + 0.1
	var hint: String = about.line
	var look := station("Look at the portrait" if gilt else "Look at the poster", hint if gilt else "%s. %s, %s.     %s" % [about.title, about.artist, about.year, hint], Vector3(size.x + 0.08, size.y + 0.08, 0.06), Vector3(0, 0, 0.03), Vector3(0, 0, away), Vector3.ZERO)
	look.event_name = &"item_read"


## Four lengths of the outline, mitred at the corners.
func _frame(size: Vector2, outline: Array[Vector2]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#b08c46 r0.42 m0.75" if gilt else "#6b4a2a r0.55"))
	var half := size / 2.0
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in outline.size() - 1:
			var near := outline[i]
			var far := outline[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.add_vertex(turned * corners[at])
	return tool.commit()
