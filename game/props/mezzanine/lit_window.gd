class_name LitWindow
extends Node3D
## A window across the street, one plate of the Field Guide to Lit Windows in
## the penthouse library. Seen only through the mezzanine's telescope.

## Bays along the facade and floors up from the Watcher's window, so that each
## one covers a real window of the building.
const BAY := Vector2(2.64, 3.6)
const PLATES: Dictionary[String, Vector2i] = {
	"reader": Vector2i(-6, -1), "supper": Vector2i(-10, 1), "party": Vector2i(-4, 3), "left_on": Vector2i(-13, -2),
	"watcher": Vector2i(0, 0),
}
const BLACK := "#07090c r1"
const SIZE := Vector2(2.4, 2.1)

var plate := ""

var _prop: Prop
var _room: MeshInstance3D
var _second: Node3D
var _dancers: Array[Node3D] = []
var _long_shape: Node3D
var _time := 0.0


static func make(prop: Prop, id: String, watcher_at: Vector3) -> LitWindow:
	var made := LitWindow.new()
	made.name = id.to_pascal_case()
	made.plate = id
	made._prop = prop
	made.position = watcher_at + Vector3(PLATES[id].x * BAY.x, PLATES[id].y * BAY.y, 0)
	prop.add_child(made)
	made._build()
	for part: Node in made.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).visibility_range_end = 0.0 # Small parts usually vanish at this distance.
	made.hide()
	return made


func _build() -> void:
	var room: String = {"reader": "#a8763c g0.35", "supper": "#ffd79a g0.8", "party": "#ffb870 g1.3", "left_on": "#ffe2b0 g1.0",
			"watcher": "#39424e g0.25"}[plate]
	_room = _prop.box(Vector3(SIZE.x, SIZE.y, 0.02), Vector3.ZERO, room, self)
	for edge: float in [-1.0, 1.0]:
		_prop.box(Vector3(0.07, SIZE.y, 0.05), Vector3(edge * SIZE.x / 2.0, 0, 0.09), BLACK, self)
	_prop.box(Vector3(SIZE.x, 0.09, 0.16), Vector3(0, -SIZE.y / 2.0, 0.1), "#6b665c r0.9", self)
	var floor_line := -SIZE.y / 2.0 + 0.04
	match plate:
		"reader":
			var stand := _prop.pivot(Vector3(-0.72, floor_line, 0.04), self)
			_prop.box(Vector3(0.03, 0.8, 0.02), Vector3(0, 0.4, 0), BLACK, stand)
			_prop.lathe([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.13, 0.26), Vector2(0, 0.26)], Vector3(0, 0.8, 0), "#ffdf9c g2.6", stand)
			_person(Vector3(0.05, floor_line, 0.05), true)
			_prop.rounded(Vector3(0.86, 0.34, 0.04), 0.02, Vector3(0.12, floor_line + 0.17, 0.06), BLACK, self)
			_prop.rounded(Vector3(0.16, 1.02, 0.04), 0.02, Vector3(0.48, floor_line + 0.51, 0.06), BLACK, self)
			var book := _prop.box(Vector3(0.24, 0.17, 0.02), Vector3(-0.24, floor_line + 0.72, 0.08), "#e8dcc0 g0.5", self)
			book.rotation.z = 0.35
		"supper":
			_prop.box(Vector3(1.1, 0.04, 0.03), Vector3(0, floor_line + 0.72, 0.07), BLACK, self)
			_prop.box(Vector3(0.05, 0.72, 0.03), Vector3(0, floor_line + 0.36, 0.07), BLACK, self)
			_prop.box(Vector3(0.018, 0.2, 0.02), Vector3(0, floor_line + 0.84, 0.07), "#f4ead0 g0.6", self)
			_prop.ball(0.022, Vector3(0, floor_line + 0.97, 0.07), "#ffc060 g5", self)
			for side: float in [-1.0, 1.0]:
				_prop.box(Vector3(0.05, 1.0, 0.03), Vector3(side * 0.88, floor_line + 0.5, 0.05), BLACK, self)
				_prop.box(Vector3(0.36, 0.05, 0.03), Vector3(side * 0.72, floor_line + 0.45, 0.05), BLACK, self)
			_person(Vector3(-0.72, floor_line, 0.06), true)
			_second = _person(Vector3(0.72, floor_line, 0.06), true)
			_second.hide()
		"party":
			for i: int in 6:
				var dancer := _person(Vector3(-0.95 + i * 0.38, floor_line - 0.06 * (i % 2), 0.05 + 0.02 * (i % 2)), false)
				dancer.scale = Vector3.ONE * (0.94 + 0.05 * (i * 7 % 3))
				if i % 3 != 1:
					for side: float in [-1.0, 1.0]:
						var arm := _prop.box(Vector3(0.05, 0.5, 0.02), Vector3(side * 0.26, 1.42, 0), BLACK, dancer)
						arm.rotation.z = side * -0.35
				_dancers.append(dancer)
			for i: int in 9:
				_prop.ball(0.035, Vector3(-1.0 + i * 0.25, 0.86 - 0.16 * sin(PI * i / 8.0), 0.06), ["#ff5a4a g3", "#ffd45a g3", "#5ac8ff g3"][i % 3] as String, self)
		"left_on":
			_prop.box(Vector3(0.015, 0.5, 0.02), Vector3(0.1, SIZE.y / 2.0 - 0.25, 0.05), BLACK, self)
			_prop.lathe([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.06, 0.17), Vector2(0, 0.17)], Vector3(0.1, 0.4, 0.05), "#fff0c8 g3", self)
			_prop.box(Vector3(0.7, 0.04, 0.03), Vector3(0.1, floor_line + 0.7, 0.06), BLACK, self)
			for side: float in [-1.0, 1.0]:
				_prop.box(Vector3(0.04, 0.7, 0.03), Vector3(0.1 + side * 0.31, floor_line + 0.35, 0.06), BLACK, self)
			_prop.rounded(Vector3(0.11, 0.11, 0.02), 0.01, Vector3(-0.02, floor_line + 0.77, 0.06), BLACK, self) # A cup.
			_prop.box(Vector3(0.42, 0.03, 0.03), Vector3(-0.8, floor_line + 1.5, 0.05), BLACK, self)
			_prop.rounded(Vector3(0.3, 0.8, 0.04), 0.02, Vector3(-0.8, floor_line + 1.1, 0.06), BLACK, self) # A coat.
		"watcher":
			_person(Vector3(-0.2, floor_line, 0.05), false)
			_prop.box(Vector3(0.05, 1.2, 0.03), Vector3(0.16, floor_line + 0.6, 0.05), BLACK, self)
			_long_shape = _prop.pivot(Vector3(0.16, floor_line + 1.42, 0.12), self)
			_prop.rounded(Vector3(0.3, 0.17, 0.3), 0.02, Vector3.ZERO, BLACK, _long_shape)
			for side: float in [-1.0, 1.0]:
				_prop.cylinder(0.055, 0.01, Vector3(side * 0.08, 0, 0.155), "#9fc4e8 g1.2", _long_shape).rotation.x = PI / 2.0


## Somebody, all in one color against the light.
func _person(at: Vector3, sitting: bool) -> Node3D:
	var body := _prop.pivot(at, self)
	var hips := 0.45 if sitting else 0.84
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.13, 0), Vector2(0.16, hips * 0.6), Vector2(0.17, hips), Vector2(0.135, hips + 0.2),
			Vector2(0.2, hips + 0.42), Vector2(0.17, hips + 0.5), Vector2(0.06, hips + 0.55), Vector2(0.05, hips + 0.64), Vector2(0, hips + 0.64)]
	_prop.lathe(outline, Vector3.ZERO, BLACK, body).scale.z = 0.2
	var head := _prop.ball(0.115, Vector3(0, hips + 0.73, 0), BLACK, body)
	head.scale = Vector3(0.88, 1.12, 0.3)
	return body


## The reader's lamp goes off in the middle of a chapter.
func light(on: bool) -> void:
	for child: Node in get_children():
		if child != _room:
			(child as Node3D).visible = on
	_room.mesh = Blocks.box_mesh(Vector3(SIZE.x, SIZE.y, 0.02), "#a8763c g0.35" if on else "#0b0d11 r0.4")


## The second person came.
func seat_the_second() -> void:
	_second.show()


## The watcher turns as the player does.
func mirror(turned: Vector2) -> void:
	_long_shape.rotation = Vector3(deg_to_rad(turned.y) * 4.0, deg_to_rad(turned.x) * 8.0, 0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for i: int in _dancers.size():
		_dancers[i].rotation.z = 0.09 * sin(_time * 4.4 + i * 1.7)
		_dancers[i].position.y = -SIZE.y / 2.0 + 0.04 + 0.05 * absf(sin(_time * 4.4 + i * 0.9))
