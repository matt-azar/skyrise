class_name HospitalLabBlackboard
extends Prop
## Miss Vale's blackboard. Her sums come out one or two short at this hour, and
## anybody may put them right. The origin is on the wall, at the middle of the board.

## The sum, her answer, the right one, and what she writes when she finds it mended.
const SUMS: Array[Array] = [
	["12 + 19 + 8", "38", "39", "Thank you. I knew it felt light.  O.V."],
	["7 x 8", "54", "56", "Harold said 56. I owe him an apology."],
	["1951 - 1889", "63", "62", "Quite right. It only feels longer."],
	["144 / 6", "26", "24", "Of course. Bless you."],
]
const CHALK := Color("ece8dc")

var sum := 0
## What stands after the equals sign.
var answer := "38"
var mended := false
var thanked := false

var _station: PropStation
var _sum: Label3D
var _answer: Label3D
var _reply: Label3D
var _tick: MeshInstance3D
var _typing := false


func _ready() -> void:
	remember()
	_draw_still()
	_sum = words("", 0.15, Vector3(-0.42, 0.13, 0.021), CHALK, "hand")
	_answer = words("", 0.17, Vector3(0.0, 0.13, 0.021), CHALK, "hand")
	_answer.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_reply = words("", 0.062, Vector3(-0.32, -0.2, 0.021), Color("a8c0f0"), "hand")
	_tick = part(Shapes.tube(PackedVector3Array([Vector3(-0.045, 0.0, 0), Vector3(-0.015, -0.04, 0), Vector3(0.06, 0.06, 0)]), 0.005, Blocks.material("#f0dc88 r0.9 g0.1"), 5), Vector3(0.24, 0.12, 0.02))
	_station = station("Look over Miss Vale's sum", "", Vector3(1.0, 0.8, 0.12), Vector3(-0.28, 0, 0.05), Vector3(-0.2, 0.0, 0.98), Vector3(-0.2, 0.0, 0))
	_station.field_of_view = 55.0
	_station.began.connect(_say_hint)
	_station.finished.connect(_leave)
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Dictionary:
	return {"sum": sum, "answer": answer, "mended": mended, "thanked": thanked}


func restore(state: Dictionary) -> void:
	sum = clampi(int(state.get("sum", 0)), 0, SUMS.size() - 1)
	answer = String(state.get("answer", SUMS[sum][1]))
	mended = bool(state.get("mended", false))
	thanked = bool(state.get("thanked", false))
	if mended and thanked: # Another night, another sum.
		sum = (sum + 1) % SUMS.size()
		answer = SUMS[sum][1]
		mended = false
		thanked = false
	_show()


func wipe() -> void:
	answer = ""
	_typing = true
	sound("hospital_lab_wipe", Vector3.ZERO, -8.0)
	_show()


func write(digit: String) -> void:
	if mended:
		return
	if not _typing:
		wipe()
	if answer.length() >= 3:
		return
	answer += digit
	sound("deep_chalk", Vector3(0.1, 0.1, 0), -8.0, randf_range(0.95, 1.1))
	if answer == String(SUMS[sum][2]):
		mended = true
		_typing = false
		sound("right", Vector3.ZERO, -14.0)
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.remark("Found what was missing from Miss Vale's sum.")
		_say_hint()
	_show()


func _leave() -> void:
	if not mended and answer != String(SUMS[sum][1]):
		answer = SUMS[sum][1] # Her own answer goes back, out of respect.
		_typing = false
		_show()
	var hospital := Hospital.of(self)
	if hospital == null or not mended or thanked:
		return
	hospital.when_unseen(self, Vector3(-0.3, 0, 0.05), func() -> void:
		if mended and not thanked and not _station.in_use():
			thanked = true
			_show())


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.is_pressed() or key.is_echo():
		return
	var code := key.physical_keycode
	if code >= KEY_0 and code <= KEY_9:
		write(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		write(str(code - KEY_KP_0))
	elif code in [KEY_BACKSPACE, KEY_SPACE] and not mended:
		wipe()


func _say_hint() -> void:
	_station.say_hint("[Esc]  Step back" if mended else "[0] - [9]  Write an answer      [Backspace]  Wipe it off")


func _show() -> void:
	_sum.text = String(SUMS[sum][0]) + "  ="
	_answer.text = answer
	_answer.position.x = _sum.position.x + _sum.font.get_string_size(_sum.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * _sum.pixel_size / 2.0 + 0.045
	_tick.visible = mended
	_tick.position.x = _answer.position.x + 0.24
	_reply.text = String(SUMS[sum][3]) if thanked else ""


func _draw_still() -> void:
	var chalk := Blocks.material("#ece8dc r0.95 g0.04")
	var parts: Array[Array] = []
	# Dr. Pym, from life.
	var pig := PackedVector3Array()
	for point: Vector2 in [Vector2(-0.13, -0.05), Vector2(-0.15, 0.0), Vector2(-0.12, 0.05), Vector2(-0.05, 0.075), Vector2(0.03, 0.07), Vector2(0.06, 0.085), Vector2(0.075, 0.07), Vector2(0.11, 0.055), Vector2(0.14, 0.02), Vector2(0.142, -0.002), Vector2(0.12, -0.025), Vector2(0.08, -0.04), Vector2(0.075, -0.055), Vector2(-0.1, -0.055), Vector2(-0.13, -0.05)]:
		pig.append(Vector3(point.x, point.y, 0))
	parts.append([Shapes.tube(pig, 0.0028, chalk, 5), Vector3(0.52, -0.24, 0.02)])
	parts.append([Shapes.sphere(Vector3(0.012, 0.012, 0.004), chalk, 8), Vector3(0.62, -0.215, 0.02)])
	# A flask, and a molecule of something purple.
	var flask := PackedVector3Array([Vector3(-0.025, 0.11, 0), Vector3(-0.025, 0.05, 0), Vector3(-0.08, -0.05, 0), Vector3(0.08, -0.05, 0), Vector3(0.025, 0.05, 0), Vector3(0.025, 0.11, 0)])
	parts.append([Shapes.tube(flask, 0.0028, chalk, 5), Vector3(0.38, 0.22, 0.02)])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.058, -0.01, 0), Vector3(-0.02, 0.0, 0), Vector3(0.02, -0.016, 0), Vector3(0.058, -0.008, 0)]), 0.0022, chalk, 5), Vector3(0.38, 0.22, 0.02)])
	for which: int in 3:
		var ring := PackedVector3Array()
		for i: int in 7:
			ring.append(Vector3(cos(PI / 6.0 + TAU * i / 6.0), sin(PI / 6.0 + TAU * i / 6.0), 0) * 0.045)
		parts.append([Shapes.tube(ring, 0.0024, chalk, 5), Vector3(0.57 + 0.078 * which, 0.25 - 0.012 * (which / 2), 0.02)])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	words("cabbage", 0.045, Vector3(0.65, 0.165, 0.021), CHALK, "hand")
	words("Harold  4 cm\nDolores  4 cm (she says 5)\nBaby  a dot, but a good dot", 0.045, Vector3(0.52, 0.025, 0.021), CHALK, "hand").line_spacing = -20.0
	words("to scale", 0.036, Vector3(0.52, -0.335, 0.021), CHALK, "hand")
