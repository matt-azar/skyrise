class_name RomeCampWax
extends Prop
## A letter home on two leaves of wax, stopped halfway. The player finishes it.

const TOP := 0.482
const LEAF := Vector2(0.21, 0.28)
const BEGUN := "To my mother.\nWe are at a place called\nSardis. It is mostly mud.\nMy feet are well. You said\nto write if anything\nhappened, and"
const CHOICES: Array[Array] = [
	["nothing has.", "I would rather tell you\nafter.", "everybody is very quiet\nabout it."],
	["The general is kind, and\nreads all night.", "The general talks to people\nwho are not there.", "The two generals shouted,\nand then they drank."],
	["Home by the grapes.", "Keep my place at the table.", "Do not sell the dog."],
]
const HINT := "[1] [2] [3]  Choose what to write      [Esc]  Put the stylus down"
const DONE := "[Space]  Smooth the wax and write it again      [Esc]  Leave it for the post"

## What was chosen, one number for each gap.
var written: Array[int] = []

var _station: PropStation
var _lines: Label3D
var _stylus: Node3D
var _writing := false
var _run := 0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(LEAF.x, 0.014, LEAF.y), 0.004, Vector3(side * 0.109, TOP + 0.004, 0.02), "#7a5532 r0.6")
		box(Vector3(LEAF.x - 0.028, 0.004, LEAF.y - 0.028), Vector3(side * 0.109, TOP + 0.0095, 0.02), "#1d1613 r0.35")
	for z: float in [-0.06, 0.02, 0.1]:
		tube([Vector3(-0.008, TOP + 0.01, z), Vector3(0, TOP + 0.018, z), Vector3(0.008, TOP + 0.01, z)], 0.0015, "#8a7550 r1")
	_letters(BEGUN, -0.196)
	_lines = _letters("", 0.022)
	_stylus = pivot(Vector3(0.1, TOP + 0.02, 0.185))
	tube([Vector3(-0.07, 0, 0), Vector3(0.06, 0, 0)], 0.003, RomeCampKit.BRONZE, _stylus)
	box(Vector3(0.018, 0.002, 0.011), Vector3(0.066, 0, 0), RomeCampKit.BRONZE, _stylus)
	_station = station("Finish the letter", HINT, Vector3(0.5, 0.16, 0.36), Vector3(0, TOP + 0.06, 0.02), Vector3(0, TOP + 0.44, 0.2), Vector3(0, TOP, 0.025))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_offer)
	_station.finished.connect(func() -> void:
		_run += 1
		_writing = false
		_show()
		_station.hint = HINT
		Captions.offer(self, []))
	remember()
	_show()


func _letters(text: String, x: float) -> Label3D:
	var label := words(text, 0.0155, Vector3(x, TOP + 0.0125, -0.093), Color("b79a74"), "hand")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.offset = Vector2.ZERO
	label.rotation.x = -PI / 2.0
	return label


func text() -> String:
	var said := ""
	for i: int in written.size():
		said += CHOICES[i][written[i]] + "\n"
	return said + ("Your son,\nVolumnius" if written.size() == CHOICES.size() else "")


func _offer() -> void:
	if written.size() < CHOICES.size():
		_station.say_hint(HINT)
		Captions.offer(self, CHOICES[written.size()].map(func(words_: String) -> String: return RomeCampKit.one_line(words_)))
	else:
		_station.say_hint(DONE)


func _on_pressed(event: InputEvent) -> void:
	if _writing:
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 3 and written.size() < CHOICES.size():
		_write(picked)
	elif RomeCampKit.fire(event) and written.size() == CHOICES.size():
		written.clear()
		sound("rome_camp_leather", Vector3(0, TOP, 0), -8.0)
		_show()
		_offer()


func _write(picked: int) -> void:
	var run := _run
	_writing = true
	Captions.offer(self, [])
	var before := text().length()
	written.append(picked)
	var whole := text()
	sound("rome_camp_scratch", Vector3(0.1, TOP, 0), -6.0)
	for i: int in range(before, whole.length() + 1):
		_lines.text = whole.left(i)
		if i % 3 == 0:
			_stylus.position = Vector3(0.05 + 0.13 * fmod(i * 0.041, 1.0), TOP + 0.03, -0.08 + 0.0175 * whole.left(i).count("\n"))
			_stylus.rotation = Vector3(0, 0.6, 0.7)
		if i == before + 34:
			sound("rome_camp_scratch", Vector3(0.1, TOP, 0), -6.0, 1.06)
		await get_tree().create_timer(0.028, false).timeout
		if run != _run:
			return
	_writing = false
	_show()
	if written.size() == CHOICES.size():
		Captions.say(self, "It will go with the next rider. He has a bagful.")
	_offer()


func _show() -> void:
	_lines.text = text()
	_stylus.transform = Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.1, TOP + 0.004, 0.185))


func capture() -> Dictionary:
	return {"written": written}


func restore(state: Dictionary) -> void:
	written.clear()
	for number: Variant in state.get("written", []):
		if written.size() < CHOICES.size():
			written.append(clampi(int(number), 0, 2))
	_show()
