class_name LibWallsLanthornReading
extends LibWallsReading
## The Lanthorn Book, open. One line of it is for the player to write.

signal wanted ## The player takes it with them.

var typing := false
var typed := ""

var _state: Dictionary = {}
var _can_take := false


func read(player_reading: Player, state: Dictionary, can_take: bool) -> void:
	_state = state
	_can_take = can_take
	hint = _keys()
	pressed.connect(_on_pressed)
	hold(player_reading, _left(), _right(), LibWallsBook.CLOTH)


func _keys() -> String:
	if typing:
		return "[Enter]  Sign it      [Esc]  Not now"
	return ("[E]  Write a line      " if String(_state.get("line", "")).is_empty() else "") + ("[F]  Take it to the desk      " if _can_take else "") + "[Esc]  Shut it"


func _left() -> Array:
	return [{"gap": 60}, {"text": "THE LANTHORN BOOK", "font": "serif_bold", "size": 38, "center": true}, {"text": "One line to a reader.", "font": "serif_italic", "size": 26, "center": true}, {"gap": 40}, {"line": "8a7a5c"}, {"gap": 6},
		{"text": "DATE DUE", "font": "typed", "size": 24, "center": true}, {"text": "NOV 9 1931", "font": "typed", "size": 24, "center": true, "color": "7a2a22"}, {"gap": 4}, {"line": "8a7a5c"}, {"gap": 40},
		{"text": "Borrowed the night of November 2, 1931, by the owner, who said she would only be a minute.", "font": "serif_italic", "size": 23, "center": true, "color": "5c5548"}]


func _right() -> Array:
	var page: Array = [{"gap": 4}, {"text": LibWallsBook.FIRST, "size": 26, "font": "serif"}, {"gap": 6}]
	for hand: Array in LibWallsBook.HANDS:
		page.append_array([{"text": hand[0], "font": "hand", "size": 31, "color": hand[2], "spacing": -4}, {"text": "      " + String(hand[1]), "font": "hand", "size": 24, "color": hand[2], "spacing": -4}])
	page.append_array([{"text": LibWallsBook.LAST, "font": "hand", "size": 31, "color": "1b1a19", "ink": true, "spacing": -4}, {"text": "      " + LibWallsKit.date(1), "font": "hand", "size": 24, "color": "1b1a19", "ink": true, "spacing": -4}])
	var line := String(_state.get("line", ""))
	if typing:
		page.append({"text": typed + "|", "font": "hand", "size": 31, "color": "25356b", "spacing": -4})
	elif not line.is_empty():
		page.append_array([{"text": line, "font": "hand", "size": 31, "color": "25356b", "spacing": -4}, {"text": "      " + String(_state.get("date", "")), "font": "hand", "size": 24, "color": "25356b", "spacing": -4}])
	return page


func _on_pressed(event: InputEvent) -> void:
	if typing:
		_type(event)
	elif event.is_action_pressed(&"interact"):
		if String(_state.get("line", "")).is_empty():
			typing = true
			_draw_again()
		else:
			leave()
	elif event.is_action_pressed(Hands.USE) and _can_take:
		leave()
		wanted.emit()


func _type(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_action_pressed(&"interact"):
		_sign()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_sign()
	elif key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
		_draw_again()
	elif key.unicode >= 32 and key.unicode != 127 and typed.length() < LibWallsBook.LONGEST:
		typed += char(key.unicode)
		_draw_again()


## An empty line is a kind of line too, but it can wait for another night.
func _sign() -> void:
	typing = false
	var line := typed.strip_edges()
	if not line.is_empty():
		_state["line"] = line
		_state["date"] = LibWallsKit.date()
		Sounds.play(get_parent() as Node3D if get_parent() is Node3D else self, "hotel_pen", Vector3.ZERO, -8.0)
		Captions.say(self, "It is in the book now.", 2.2)
	_draw_again()


func _draw_again() -> void:
	set_pages(_left(), _right(), false)
	say_hint(_keys())
