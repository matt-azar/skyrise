class_name RestPrintsPoster
extends Prop
## A real poster of about 1900 in a slim frame, with a brass plate under it. The origin is the
## middle of the picture, on the wall. tools/restaurant/prints.py lists the posters.
##
## Using it steps back to see all of it. E goes up to the plate, and then WASD wander over
## the picture.

const WIDE := 0.04 # The frame, in meters.
## The frame's outline from the picture outward, as (distance, depth).
const OUTLINE: Array[Vector2] = [Vector2(-0.004, 0.012), Vector2(0.004, 0.022), Vector2(0.012, 0.026), Vector2(0.03, 0.034), Vector2(0.038, 0.028), Vector2(0.04, 0.0)]
const PLATE := Vector2(0.34, 0.084)
const PLATE_GAP := 0.075
const CLOSE := 0.42
const WANDER := 0.45 # Meters a second.

## A name in data/restaurant/prints.json.
@export var print := "chat_noir"
@export var gilt := false
## The poster is this much of its real size.
@export_range(0.3, 1.0) var shrink := 1.0

var size := Vector2.ONE
var is_close := false

var _made: ArrayMesh
var _station: PropStation
var _whole := Vector3.ZERO
var _over := Vector2.ZERO
var _eye := Vector3.ZERO


func prepare() -> void: # On the reading thread.
	size = RestPrintsKit.size_of(print) * shrink
	_made = _build()


func _ready() -> void:
	if _made == null:
		prepare()
	part(_made, Vector3.ZERO)
	_finish_look()
	Blocks.light_from_probes(self)
	_view()


## Overridden by posters without a frame.
func _build() -> ArrayMesh:
	var made := ArrayMesh.new()
	var picture := _tool(RestPrintsKit.paint(print, true))
	RestPrintsKit.add_flat(picture, print, size, 0.014)
	picture.commit(made)
	var frame := _tool(Blocks.material("#b08a45 r0.34 m0.85" if gilt else "rest_wood_loose"))
	var trim := _tool(Blocks.material("#b08a45 r0.34 m0.85"))
	_members(frame)
	_whiplash(frame, trim)
	RestPrintsKit.add(trim, Blocks.rounded_mesh(Vector3(PLATE.x, PLATE.y, 0.006), 0.002, "#b8923f r0.26 m0.9"), Transform3D(Basis.IDENTITY, Vector3(0, _plate_y(), 0.003)))
	frame.commit(made)
	trim.commit(made)
	return made


func _finish_look() -> void:
	var known := RestPrintsKit.about(print)
	var y := _plate_y()
	var ink := Color("2a1a0c")
	var room := PLATE.x - 0.03
	for line: Label3D in [RestPrintsKit.fitted(self, String(known.title), 0.021, Vector3(0, y + 0.02, 0.0068), ink, "deco", room, self),
			RestPrintsKit.fitted(self, "%s, %s" % [known.artist, known.year], 0.0135, Vector3(0, y - 0.004, 0.0068), ink, "serif", room, self),
			RestPrintsKit.fitted(self, String(known.line), 0.0125, Vector3(0, y - 0.024, 0.0068), ink, "serif_italic", room, self)]:
		line.visibility_range_end = 5.0


func _view() -> void:
	var tall := size.y + _above() + _below()
	var wide := size.x + WIDE * 2.0
	_whole = Vector3(0, (_above() - _below()) / 2.0, maxf(tall, wide / 1.6) * 0.53 / tan(deg_to_rad(Settings.field_of_view) / 2.0))
	_eye = _whole
	_station = station("Look at the poster", RestPrintsKit.label(print) + "   [E]  Closer", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.03), _whole, Vector3(0, _whole.y, 0))
	_station.began.connect(_begin)
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)


func _above() -> float:
	return 0.12


func _below() -> float:
	return PLATE_GAP + PLATE.y + 0.02


func _plate_y() -> float:
	return -size.y / 2.0 - PLATE_GAP - PLATE.y / 2.0


func _begin() -> void:
	is_close = false
	_eye = _whole
	_station.view.position = _whole - _station.position
	set_process(true)
	Captions.say(self, String(RestPrintsKit.about(print).line), 7.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo():
		is_close = not is_close
		_over = _first_look()
		_station.say_hint("WASD  Look around   [E]  Step back" if is_close else "[E]  Closer")


## What a closer look begins with.
func _first_look() -> Vector2:
	return Vector2(0, _plate_y() + 0.06)


func _process(delta: float) -> void:
	if is_close:
		var step := _station.stick() * WANDER * delta
		_over = Vector2(clampf(_over.x + step.x, -size.x / 2.0, size.x / 2.0), clampf(_over.y - step.y, minf(_first_look().y, -size.y / 2.0), size.y / 2.0))
	_eye = _eye.lerp(Vector3(_over.x, _over.y, CLOSE) if is_close else _whole, 1.0 - exp(-7.0 * delta))
	_station.view.position = _eye - _station.position


func _tool(paint: Material) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	return tool


## Four lengths of the outline, mitered at the corners.
func _members(tool: SurfaceTool) -> void:
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := size / 2.0 if side % 2 == 0 else Vector2(size.y, size.x) / 2.0
		for i: int in OUTLINE.size() - 1:
			var near := OUTLINE[i]
			var far := OUTLINE[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.set_uv(Vector2(corners[at].x, near.x + near.y))
				tool.add_vertex(turned * corners[at])


## The line of the house: a stem grows up each side, sweeps over the top and curls, with a
## lily where the two meet.
func _whiplash(stems: SurfaceTool, trim: SurfaceTool) -> void:
	var a := size.x / 2.0 + WIDE
	var h := size.y / 2.0 + WIDE
	var arch := clampf(size.x * 0.09, 0.045, 0.085)
	for i: float in [-1.0, 1.0]:
		RestPrintsKit.add(stems, Shapes.tube(RestPrintsKit.bend([Vector3(i * (a - 0.01), -h * 0.45, 0.016), Vector3(i * (a + 0.012), -h * 0.1, 0.018), Vector3(i * (a + 0.004), h * 0.55, 0.018),
				Vector3(i * (a + 0.014), h * 0.88, 0.02), Vector3(i * (a - 0.02), h + 0.018, 0.022), Vector3(i * a * 0.6, h + arch * 0.72, 0.02), Vector3(i * a * 0.25, h + arch, 0.018), Vector3(0, h + arch * 0.8, 0.016)]), 0.011, null, 6))
		RestPrintsKit.add(stems, Shapes.tube(RestPrintsKit.bend([Vector3(i * (a - 0.012), -h * 0.6, 0.016), Vector3(i * (a + 0.01), -h * 0.85, 0.018), Vector3(i * (a - 0.01), -h - 0.012, 0.02),
				Vector3(i * a * 0.72, -h - 0.02, 0.018), Vector3(i * a * 0.5, -h + 0.004, 0.018)]), 0.009, null, 6))
		RestPrintsKit.add(trim, Shapes.tube(RestPrintsKit.bend([Vector3(i * (a - 0.004), h * 0.62, 0.03), Vector3(i * (a + 0.02), h * 0.8, 0.032), Vector3(i * (a - 0.004), h * 0.97, 0.036),
				Vector3(i * a * 0.74, h + 0.012, 0.036), Vector3(i * a * 0.62, h + arch * 0.45, 0.034), Vector3(i * a * 0.7, h + arch * 0.62, 0.032)]), 0.0045, null, 5))
	for i: int in 5:
		var k := i - 2
		RestPrintsKit.add(trim, Blocks.rounded_mesh(Vector3(0.016, 0.062 - 0.006 * absi(k), 0.01), 0.0045, "#b08a45 r0.34 m0.85"),
				Transform3D(Basis(Vector3.BACK, deg_to_rad(-24.0 * k)), Vector3(0.017 * k, h + arch + 0.004 - 0.007 * absi(k), 0.03)))
