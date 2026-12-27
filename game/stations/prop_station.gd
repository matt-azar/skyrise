class_name PropStation
extends ActivityStation
## A station that is part of a prop. It holds the camera and passes the
## player's keys to the prop's script, which does the rest.

signal pressed(event: InputEvent)

## The button that started the station must be let go before it counts again.
var _armed := false
var _first_hint := "" # The hint they came to, which is shown again the next time.
var _said := ""


func in_use() -> bool:
	return player != null


## True while "fire" (Space, Enter or E) is held on purpose.
func is_held() -> bool:
	return player != null and _armed and Input.is_action_pressed(&"fire")


func stick() -> Vector2:
	return Input.get_vector(&"left", &"right", &"forward", &"back") if player != null else Vector2.ZERO


## Shows a hint until the player leaves. While nobody is here, it is what the next one sees.
func say_hint(text: String) -> void:
	hint = text
	_said = text
	if player != null:
		player.hint_changed.emit(text)


## Moves the camera while the station is in use.
func aim(at: Transform3D) -> void:
	view.global_transform = at


func _begin() -> void:
	_armed = false
	_first_hint = hint
	_said = hint


func _finish() -> void:
	if hint == _said: # Not one that a script has set for good.
		hint = _first_hint


func _process(_delta: float) -> void:
	if player != null and not _armed and not Input.is_action_pressed(&"fire"):
		_armed = true


func _station_input(event: InputEvent) -> void:
	pressed.emit(event)
