class_name AirportInfo
extends Prop
## The information desk: a keyboard that writes on the last line of the board. Enter
## asks, and the board answers in its own time.

const HINT := "Type a question      [Enter]  Ask      [Esc]  Step away"

var text := ""

var _station: PropStation


func _ready() -> void:
	var weld := Office80Weld.new()
	weld.box(Vector3(0.52, 0.035, 0.2), Vector3(0, 1.07, 0.03), "#b9b4a4 r0.6", Vector3(12, 0, 0), 0.01)
	for row: int in 4:
		for column: int in 11 - row / 3 * 6:
			var wide := 0.033 if row < 3 else 0.036
			weld.box(Vector3(wide, 0.012, 0.031), Vector3((column - (5.0 if row < 3 else 2.0)) * 0.041 + (row % 2) * 0.01, 1.105 - row * 0.0085, -0.035 + row * 0.04), "#e9e4d4 r0.5" if row < 3 else "#cfcabb r0.5", Vector3(12, 0, 0), 0.004)
	part(weld.done(), Vector3.ZERO)
	_station = station("Ask the board a question", HINT, Vector3(0.6, 0.26, 0.34), Vector3(0, 1.14, 0.02), Vector3(0, 1.62, 0.5), Vector3(0, 1.4, -2.0))
	_station.began.connect(func() -> void:
		text = ""
		var board := _board()
		if board != null: # Look up at it from here.
			var eye := to_global(Vector3(0, 1.62, 0.35))
			_station.aim(Transform3D(Basis.looking_at(board.to_global(Vector3(0, 1.45, 0)) - eye), eye))
			_station.field_of_view = 58.0)
	_station.pressed.connect(_on_pressed)


func _board() -> AirportBoard:
	return get_tree().get_first_node_in_group(&"airport_board") as AirportBoard


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	var board := _board()
	if key == null or not key.pressed or board == null:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if key.echo or text.strip_edges().is_empty():
			return
		sound("airport_key", Vector3(0, 1.1, 0), -8.0, 0.8)
		board.typed(text, true)
		text = ""
		fact("airport_question")
		return
	if key.keycode == KEY_BACKSPACE:
		text = text.left(-1)
	else:
		var letter := char(key.unicode).to_upper() if key.unicode > 0 else ""
		if letter == "" or not AirportBoard.LETTERS.contains(letter) or text.length() >= AirportBoard.LINE:
			return
		text += letter
	sound("airport_key", Vector3(0, 1.1, 0), -10.0, randf_range(0.93, 1.07))
	board.typed(text, false)
