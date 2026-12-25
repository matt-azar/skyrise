class_name MobyChapelTablet
extends Prop
## A marble tablet with a black border, "masoned into the wall". The origin is its
## middle, on the wall. The words are painted by tools/assets/moby_chapel.py, twelve
## tablets to a sheet. They remember the whalemen who are lost in the book.

const SHEET := "res://art/pictures/moby_chapel/tablets.jpg"
const NAMES: Array[String] = ["talbot", "eliza", "hardy", "radney", "macey", "delight", "rachel", "starbuck", "essex", "union", "blank"]
const ACROSS := 4
const DOWN := 3
const SIZE := Vector2(0.86, 0.86 * 4.0 / 3.0)
const FRONT := 0.052

static var _marble: StandardMaterial3D

@export var who := "talbot"

var reading: PropStation


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := Vector2(NAMES.find(who) % ACROSS, NAMES.find(who) / ACROSS)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv((cell + corner) / Vector2(ACROSS, DOWN))
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(Vector3((corner.x - 0.5) * SIZE.x, (0.5 - corner.y) * SIZE.y, 0))
	tool.set_material(marble())
	part(tool.commit(), Vector3(0, 0, FRONT))
	reading = station(_prompt(), _hint(), Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 1.0), Vector3.ZERO)
	reading.field_of_view = 66.0


func _prompt() -> String:
	return "Read the tablet"


func _hint() -> String:
	return "[Esc]  Step back"


static func marble() -> StandardMaterial3D:
	if _marble == null:
		_marble = StandardMaterial3D.new()
		_marble.albedo_texture = load(SHEET) as Texture2D
		_marble.roughness = 0.42
		_marble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _marble
