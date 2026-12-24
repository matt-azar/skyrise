class_name MobyChapelBoard
extends Prop
## The hymn board: three rows of number cards that slide in from a box below. The
## organ in the gallery reads the top row. The origin is its middle, on the wall.

const ROWS := 3
const DIGITS := 3
const STEP := Vector2(0.105, 0.17)
const TOP := 0.115
const GROUP := &"moby_chapel_board"

@export var numbers := "18 100777"

var _digits: Array[Label3D] = []
var _cards: Array[MeshInstance3D] = []
var _mark: MeshInstance3D
var _at := 0
var _station: PropStation


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var card := Blocks.box_mesh(Vector3(0.092, 0.138, 0.004), "#d3c8aa r0.85")
	for i: int in ROWS * DIGITS:
		var at := _place(i)
		_cards.append(part(card, at))
		var digit := words("", 0.135, at + Vector3(0, 0.004, 0.0035), Color("1d1a18"), "serif_bold")
		digit.visibility_range_end = 14.0
		_digits.append(digit)
	_mark = box(Vector3(0.09, 0.008, 0.012), Vector3.ZERO, "#a8874a r0.4 m0.7")
	_mark.hide()
	_station = station("Change the numbers", "[0] to [9]  Put up a number      [A] [D] [W] [S]  Move      [Space]  Take it down", Vector3(0.44, 0.74, 0.06), Vector3(0, 0, 0.04), Vector3(0, 0, 0.72), Vector3.ZERO)
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void:
		_mark.show()
		_move(0))
	_station.finished.connect(_mark.hide)
	_station.pressed.connect(_on_pressed)
	_show_all()


func _place(i: int) -> Vector3:
	return Vector3((i % DIGITS - 1) * STEP.x, TOP - (i / DIGITS) * STEP.y, 0.034)


## The number in a row, or 0 if it is empty.
func number(row: int) -> int:
	return numbers.substr(row * DIGITS, DIGITS).replace(" ", "").to_int()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var code := key.physical_keycode
		var digit := code - KEY_0 if code >= KEY_0 and code <= KEY_9 else code - KEY_KP_0 if code >= KEY_KP_0 and code <= KEY_KP_9 else -1
		if digit >= 0:
			put(_at, str(digit))
			_move(1)
			return
	if event.is_action_pressed(&"fire") or key != null and key.pressed and key.physical_keycode == KEY_BACKSPACE:
		put(_at, " ")
	elif event.is_action_pressed(&"left"):
		_move(-1)
	elif event.is_action_pressed(&"right"):
		_move(1)
	elif event.is_action_pressed(&"forward"):
		_move(-DIGITS)
	elif event.is_action_pressed(&"back"):
		_move(DIGITS)


func put(i: int, what: String) -> void:
	numbers = numbers.left(i) + what + numbers.substr(i + 1)
	sound("moby_chapel_number", _place(i), -8.0, randf_range(0.93, 1.1))
	var card := _cards[i]
	card.position.x = _place(i).x + 0.05
	create_tween().tween_property(card, ^"position:x", _place(i).x, 0.16)
	_show_all()


func _move(by: int) -> void:
	_at = posmod(_at + by, ROWS * DIGITS)
	_mark.position = _place(_at) + Vector3(0, -0.078, 0.004)


func _show_all() -> void:
	numbers = numbers.rpad(ROWS * DIGITS)
	for i: int in ROWS * DIGITS:
		_digits[i].text = numbers[i].strip_edges()
		_cards[i].visible = numbers[i] != " "


func capture() -> Variant:
	return numbers


func restore(state: Variant) -> void:
	numbers = String(state).left(ROWS * DIGITS)
	_show_all()
