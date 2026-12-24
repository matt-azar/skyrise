class_name LibBinderyNipping
extends LibBinderyBench
## Glue for the back of the book, and the nipping press that squeezes it.

const TOP := 0.9
const PRESS := Vector3(-0.32, 0.962, 0.0)
const BLOCK := Vector3(0.28, 0.912, 0.16)
const POT := Vector3(0.12, 0.99, -0.14)

var _plate: Node3D
var _wheel: Node3D
var _screw: MeshInstance3D
var _brush: Node3D
var _book: Node3D
var _glue: MeshInstance3D
var _press_mat := "#1f2226 r0.42 m0.35"


func _ready() -> void:
	stage = "glue"
	_plate = pivot(PRESS)
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.36, 0.03, 0.32), 0.008, _press_mat), Vector3(0, 0.015, 0)], [Ironwork.box(Vector3(0.2, 0.03, 0.1), 0.01, _press_mat), Vector3(0, 0.045, 0)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.035, 0.03), Vector2(0.02, 0.04), Vector2(0, 0.04)], "lib_brass_loose"), Vector3(0, 0.055, 0)],
	] as Array[Array]), Vector3.ZERO, _plate)
	_wheel = pivot(Vector3(-0.32, 1.68, 0))
	var pieces: Array[Array] = []
	var rim := PackedVector3Array()
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.17)
	pieces.append([Shapes.tube(rim, 0.013, Blocks.material(_press_mat), 8), Vector3.ZERO])
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		pieces.append([Ironwork.rod(way * 0.02, way * 0.165, 0.01, _press_mat), Vector3.ZERO])
		pieces.append([Ironwork.spun([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.015, 0.03), Vector2(0.009, 0.06), Vector2(0, 0.065)], "lib_brass_loose", 12), way * 0.17])
	pieces.append([Ironwork.spun([Vector2(0, -0.03), Vector2(0.03, -0.03), Vector2(0.036, 0), Vector2(0.03, 0.02), Vector2(0, 0.03)], "lib_brass_loose"), Vector3.ZERO])
	part(Ironwork.join(pieces), Vector3.ZERO, _wheel)
	_screw = part(Ironwork.rod(Vector3.ZERO, Vector3(0, -0.6, 0), 0.018, "#8f9498 r0.32 m0.85", 12), Vector3.ZERO, _wheel)
	_brush = pivot(POT)
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.034, 0.045, 0.016), 0.005, "#3a2a1c r1"), Vector3(0, 0.0, 0)], [Ironwork.box(Vector3(0.036, 0.022, 0.018), 0.003, "lib_brass_loose"), Vector3(0, 0.032, 0)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.011, 0.05), Vector2(0.007, 0.15), Vector2(0, 0.155)], "lib_oak_loose", 12), Vector3(0, 0.04, 0)],
	] as Array[Array]), Vector3.ZERO, _brush)
	bench("Glue and press it", Vector3(1.15, 0.7, 0.56), Vector3(-0.02, 1.25, 0.05), Vector3(0.02, 1.86, 0.78), Vector3(-0.02, 1.08, 0.02), 58.0)
	steps = [
		{"say": "Hold [E]: brush glue along the back", "seconds": 2.0, "beats": 4, "sound": "brush", "move": _brush_on},
		{"say": "Hold [E]: slide it under the press", "seconds": 0.8, "sound": "sheet", "move": _slide},
		{"say": "Hold [E]: spin the wheel down", "seconds": 1.8, "beats": 3, "sound": "screw", "move": _screw_down, "end": func() -> void: sound("lib_bindery_knock", PRESS, -8.0, 0.8)},
		{"say": "Count to three, or don't. Hold [E]: let it up", "seconds": 1.0, "beats": 2, "sound": "screw", "move": func(t: float) -> void: _screw_down(1.0 - t)},
	]


func idle_name() -> String:
	return "the nipping press"


func _rest(standing: int) -> void:
	if _book != null:
		_book.queue_free()
		_book = null
	_brush.transform = Transform3D(Basis(Vector3.BACK, -0.3), POT)
	_screw_down(0.0)
	if standing != 0:
		return
	var thick := LibBinderyBook.thickness(job())
	_book = LibBinderyBook.block(self, thick, true)
	LibBinderyBook.tapes(_book, thick)
	_glue = part(Ironwork.box(Vector3(0.0016, thick * 0.98, 0.196), 0.0, "#a8742c r0.12"), Vector3(-0.0674, thick / 2.0, 0), _book)
	_glue.hide()
	_brush_on(0.0)


## On its fore-edge, so that the glue goes on from above.
func _brush_on(t: float) -> void:
	if _book == null:
		return
	_book.transform = Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, -PI / 2.0), BLOCK + Vector3(0, 0.066, 0))
	_glue.visible = t > 0.02
	_glue.scale.z = maxf(clampf(t * 1.3, 0.0, 1.0), 0.01)
	if t <= 0.0 or t >= 1.0:
		_brush.transform = Transform3D(Basis(Vector3.BACK, -0.3), POT)
	else:
		_brush.transform = Transform3D(Basis(Vector3.RIGHT, 0.5), _book.transform * Vector3(-0.1, LibBinderyBook.thickness(job()) / 2.0, 0.085 * sin(t * PI * 7.0 - PI / 2.0)))


func _slide(t: float) -> void:
	if _book == null:
		return
	var from := Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, -PI / 2.0), BLOCK + Vector3(0, 0.066, 0))
	var to := Transform3D(Basis.IDENTITY, PRESS)
	_book.transform = from.interpolate_with(to, smoothstep(0.0, 1.0, t))
	_book.position.y += sin(t * PI) * 0.04
	_book.position.z += sin(t * PI) * 0.2


func _screw_down(t: float) -> void:
	var eased := smoothstep(0.0, 1.0, t)
	var low := LibBinderyBook.thickness(job()) + 0.0005 if _book != null else 0.02
	var y := lerpf(0.17, low, eased)
	_plate.position.y = PRESS.y + y
	_wheel.position.y = PRESS.y + y + 0.66
	_wheel.rotation.y = -eased * TAU * 2.2
