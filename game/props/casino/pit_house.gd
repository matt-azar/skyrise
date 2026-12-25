class_name CasinoPitHouse
extends Node3D
## Lena Quill at one table of the pit: the voice behind its brass grille. The static part is what
## the tables share: the settings of the pit boss's switchboard, tonight's tally and the layouts.

const AREA := "pit"
const PACES: Array[float] = [1.5, 1.0, 0.55]
const PACE_NAMES: Array[String] = ["Unhurried", "Steady", "Brisk"]
const FILE := "res://data/casino/pit.json"

static var _data: Dictionary = {}

var _voice: Voice
var _waiting: Array[String] = []
var _text := ""
var _seconds := 0.0


static func at(parent: Node3D, place: Vector3) -> CasinoPitHouse:
	var made := CasinoPitHouse.new()
	made.name = "Lena"
	made.position = place
	parent.add_child(made)
	return made


static func book(from: Node) -> Dictionary:
	return Casino.book(from, AREA)


## Where the bets go, as tools/casino/pit_layouts.py drew them.
static func layout(id: String) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
	return _data[id]


static func talks(from: Node) -> bool:
	return bool(book(from).get("lena", true))


static func pace(from: Node) -> int:
	return clampi(int(book(from).get("pace", 1)), 0, 2)


## How long something takes at the pace the switchboard is set to.
static func paced(from: Node, seconds: float) -> float:
	return seconds * PACES[clampi(int(Casino.book(from, AREA).get("pace", 1)), 0, 2)]


static func count(from: Node, what: String, by := 1) -> void:
	var tally: Dictionary = Casino.book(from, AREA).get_or_add("tally", {})
	tally[what] = int(tally.get(what, 0)) + by


static func tally(from: Node, what: String) -> int:
	return int((Casino.book(from, AREA).get("tally", {}) as Dictionary).get(what, 0))


## Where the mouse points on a prop's table top this high, from the prop's origin.
static func under(prop: Node3D, event: InputEventMouse, height: float) -> Vector3:
	var camera := prop.get_viewport().get_camera_3d()
	var plane := Plane(Vector3.UP, prop.to_global(Vector3(0, height, 0)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
	return prop.to_local(hit as Vector3) if hit != null else Vector3(0, -100, 0)


## A flat picture from art/textures/casino_pit, cut to an outline of [x, z] if there is one.
static func cloth(picture: String, size: Vector2, outline := PackedVector2Array()) -> ArrayMesh:
	var points := outline
	if points.is_empty():
		points = PackedVector2Array([-size / 2.0, Vector2(size.x, -size.y) / 2.0, size / 2.0, Vector2(-size.x, size.y) / 2.0])
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/casino_pit/%s.jpg" % picture) as Texture2D
	paint.roughness = 0.95
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var corners := Geometry2D.triangulate_polygon(points)
	for i: int in range(0, corners.size(), 3):
		var three := [points[corners[i]], points[corners[i + 1]], points[corners[i + 2]]]
		if (three[1] - three[0]).cross(three[2] - three[0]) < 0.0:
			three.reverse()
		for point: Vector2 in three:
			tool.set_normal(Vector3.UP)
			tool.set_uv(point / size + Vector2.ONE * 0.5)
			tool.add_vertex(Vector3(point.x, 0, point.y))
	return tool.commit()


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3.ZERO, -4.0)
	_voice.said.connect(func(_id: String) -> void: _next())


## Says these lines of data/voices/casino_pit.json one after another, while `text` is on screen.
## With her switch off, only the text is shown.
func call_out(lines: Array[String], text := "", seconds := 4.0) -> void:
	_waiting.clear()
	if talks(self):
		_waiting.assign(lines)
	_text = text
	_seconds = seconds
	if _waiting.is_empty():
		if not text.is_empty():
			Captions.say(self, text, seconds)
	else:
		_next()


## Says a line even with her switch off.
func insist(line: String) -> void:
	_waiting.clear()
	_text = ""
	_voice.speak("casino_pit/" + line)


func _next() -> void:
	if _waiting.is_empty():
		return
	var is_first := _voice.line.is_empty() or not _text.is_empty()
	_voice.speak("casino_pit/" + String(_waiting.pop_front()))
	if is_first and not _text.is_empty():
		Captions.say(self, _text, _seconds)
