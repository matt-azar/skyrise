class_name HauntedBlankTomb
extends HauntedTomb
## The tomb nobody has claimed. There is a chisel, so anybody can. Whatever is
## carved is finished off later, by somebody else.

const LONGEST := 14

var carved := ""
var is_answered := false

var _station: PropStation
var _chisel: Node3D
var _answer: Label3D


func _ready() -> void:
	super()
	_chisel = pivot(Vector3(0.52, 0.835, 0.72))
	cylinder(0.009, 0.17, Vector3(0, 0.01, 0), "haunted_iron", _chisel).rotation.z = PI / 2.0
	cylinder(0.045, 0.1, Vector3(0.02, 0.045, 0.1), "haunted_wood", _chisel).rotation.z = PI / 2.0
	cylinder(0.013, 0.2, Vector3(0.02, 0.045, 0.2), "haunted_boards", _chisel).rotation.x = PI / 2.0
	_answer = _line("", letter * 0.6, words_at - Vector3(0, letter * 1.6, 0), "serif")
	_station = station("Carve a name", "Type a name      [Backspace]  Smooth it over      [Esc]  Put down the chisel",
			Vector3(1.3, 0.66, 0.08), Vector3(0, 1.36, 0.14), Vector3(0, 1.42, 1.25), Vector3(0, 1.38, 0.1))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _chisel.visible = false)
	_station.finished.connect(func() -> void: _chisel.visible = true)
	HauntedHouse.behind_back(self, 9.0, words_at, _finish_it)
	_show()


func capture() -> Variant:
	return {"lily": has_lily, "carved": carved, "answered": is_answered}


func restore(state: Variant) -> void:
	carved = state.carved
	is_answered = state.answered
	super(state.lily)
	_show()


func type(key: String) -> void:
	if key == "\b":
		if carved.is_empty():
			return
		carved = carved.left(-1)
		sound("haunted_under_rattle", words_at, -14.0, 1.5)
	elif carved.length() < LONGEST:
		carved += key.to_upper()
		sound("haunted_under_chisel", words_at, -5.0, randf_range(0.9, 1.1))
	is_answered = false
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_BACKSPACE:
		type("\b")
	elif key.unicode >= 32 and key.unicode < 0x250:
		var letter_typed := char(key.unicode)
		if letter_typed == " " and (carved.is_empty() or carved.ends_with(" ")):
			return
		type(letter_typed)


func _finish_it() -> void:
	if carved.strip_edges().length() < 2 or is_answered or _station.in_use():
		return
	is_answered = true
	sound("haunted_under_chisel", words_at, -16.0, 0.8)
	_show()


func _show() -> void:
	if _answer == null:
		return
	_name.text = carved
	var answers: Array = written().answers
	_answer.text = String(answers[carved.hash() % answers.size()]) if is_answered else ""
