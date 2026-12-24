extends Prop
## The sum A.V. is stuck on: how many lit windows there will be, and when. The
## last line can be finished by anyone who walks past.

const CHALK := Color(0.9, 0.9, 0.86, 0.9)
const FRONT := 0.034

var is_done := false

var _answer: Label3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_write("lights, by night", 0.1, Vector3(-0.78, 2.42, 0))
	_write("4112 - 4096 = 16", 0.075, Vector3(-0.8, 2.26, 0))
	_write("4096 - 3871 = 225", 0.075, Vector3(-0.8, 2.15, 0))
	_write("3871 - 3240 = 631 ?", 0.075, Vector3(-0.8, 2.04, 0))
	_write("halves every 31 nights", 0.075, Vector3(-0.72, 1.88, 0))
	_write("but never reaches 0", 0.075, Vector3(-0.72, 1.77, 0))
	_write("Thurs.  9:40", 0.085, Vector3(0.82, 2.42, 0))
	_line([Vector2(0.62, 2.37), Vector2(0.86, 2.355), Vector2(1.04, 2.37)])
	# The curve of the count, falling and flattening.
	_line([Vector2(0.02, 2.3), Vector2(0.015, 1.92), Vector2(0.02, 1.62)])
	_line([Vector2(0.02, 1.62), Vector2(0.5, 1.625), Vector2(1.12, 1.615)])
	var curve: Array[Vector2] = []
	for i: int in 22:
		var x := i / 21.0
		curve.append(Vector2(0.03 + x * 1.05, 1.645 + 0.62 / (1.0 + pow(x * 2.6, 3.0)) + sin(i * 2.7) * 0.004))
	_line(curve)
	_write("us", 0.075, Vector3(1.06, 1.74, 0))
	var loop_points: Array[Vector2] = []
	for i: int in 15:
		loop_points.append(Vector2(1.07 + cos(i * TAU / 13.0) * 0.05, 1.652 + sin(i * TAU / 13.0) * 0.032))
	_line(loop_points)
	_write("1  +  Ivy  =", 0.12, Vector3(-0.55, 1.52, 0))
	_answer = _write("2", 0.14, Vector3(-0.12, 1.52, 0))
	_answer.modulate = Color("f0d890")
	_handle = handle("", Vector3(1.0, 0.24, 0.06), Vector3(-0.45, 1.52, 0.06), func(_player: Player) -> void:
		_finish(not is_done)
		sound("penthouse_chalk", Vector3(-0.2, 1.52, 0.1), -8.0, 1.0 if is_done else 0.7)
		if is_done:
			Captions.say(self, "2. It looks right.", 2.5))
	_finish(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return is_done


func restore(state: Variant) -> void:
	_finish(bool(state))


func _finish(now: bool) -> void:
	is_done = now
	_answer.visible = now
	_handle.prompt = "Rub it out" if now else "Finish the sum"


func _write(text: String, height: float, at: Vector3) -> Label3D:
	var label := words(text, height, at + Vector3(0, 0, FRONT), CHALK, "hand")
	label.rotation.z = randf_range(-0.012, 0.012)
	return label


func _line(points: Array[Vector2]) -> void:
	var path: Array[Vector3] = []
	for point: Vector2 in points:
		path.append(Vector3(point.x, point.y, FRONT - 0.002))
	tube(path, 0.004, "#dcdcd2 r1")
