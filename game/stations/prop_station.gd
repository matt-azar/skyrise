class_name PropStation
extends ActivityStation
## A station that is part of a prop. It holds the camera and passes the
## player's keys to the prop's script, which does the rest.

signal pressed(event: InputEvent)

## The button that started the station must be let go before it counts again.
var _armed := false


func in_use() -> bool:
	return player != null


## True while "fire" (Space, Enter or E) is held on purpose.
func is_held() -> bool:
	return player != null and _armed and Input.is_action_pressed(&"fire")


func stick() -> Vector2:
	return Input.get_vector(&"left", &"right", &"forward", &"back") if player != null else Vector2.ZERO


func say_hint(text: String) -> void:
	hint = text
	if player != null:
		player.hint_changed.emit(text)


## Moves the camera while the station is in use.
func aim(at: Transform3D) -> void:
	view.global_transform = at
	if player != null:
		player._station_view = at


func _begin() -> void:
	_armed = false


func _process(_delta: float) -> void:
	if player != null and not _armed and not Input.is_action_pressed(&"fire"):
		_armed = true


func _station_input(event: InputEvent) -> void:
	pressed.emit(event)
