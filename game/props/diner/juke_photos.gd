class_name DinerJukePhotos
extends Prop
## Five Fridays. The dancers change, and the girl at the edge does not.

const PLACES := 5
const LINES: Array[String] = ["1953. The first Friday. Mel waxed the floor twice.", "1954. The Tailfins, before they had a name.", "1955. Two hours, one song.", "1956. Somebody's sister, showing off.", "1957. The big one. Nobody sat down."]
const EDGE: Array[String] = ["By the wall, in the pale dress: Ivy.", "Ivy, on the far right.", "Ivy again. Same dress.", "Ivy. She never blinks in these.", "Ivy hasn't aged a day."]

var looked := 0 # A bit for each
var _station: PropStation
var _place := 0


func _ready() -> void:
	remember()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/diner_juke/photos.webp")
	paint.roughness = 0.35
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	tool.set_normal(Vector3.BACK)
	for i: int in PLACES:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(Vector2((i % 3 + corner.x) / 3.0, (i / 3 + corner.y) / 2.0))
			tool.add_vertex(Vector3((i - 2) * 0.66 + (corner.x - 0.5) * 0.452, 0.4 - corner.y * 0.339, 0.0158))
		var year := words(str(1953 + i), 0.03, Vector3((i - 2) * 0.66, 0.044, 0.0158), Color("4a3a30"), "typed")
		year.visibility_range_end = 6.0
	part(tool.commit(), Vector3.ZERO)
	_station = station("Look at the pictures", "[A] [D]  Next picture", Vector3(3.3, 0.5, 0.12), Vector3(0, 0.23, 0.05), Vector3(0, 0.25, 0.62), Vector3(0, 0.215, 0))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_look.bind(0))
	FloorManager.when_complete(func() -> void: words("FRIDAY NIGHTS", 0.075, Vector3(0, 0.54, 0.004), Color("c4202b"), "sign"))


func capture() -> Variant:
	return looked


func restore(state: Variant) -> void:
	looked = int(state)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_look(_place - 1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		_look(_place + 1)


func _look(at: int) -> void:
	_place = posmod(at, PLACES)
	looked |= 1 << _place
	var middle := Vector3((_place - 2) * 0.66, 0.215, 0)
	_station.view.global_transform = global_transform * Transform3D(Basis.IDENTITY, middle + Vector3(0, 0.0, 0.56))
	Captions.say(self, LINES[_place] + "\n" + EDGE[_place], 6.0)
