class_name B18Hold
extends PropStation
## Holding on to Lucifer's hide. Letting go halfway isn't possible, so Esc only pauses there.

signal looked(by: Vector2)

var is_between := false


func leave() -> void:
	if player != null and is_between and Input.is_action_just_pressed(&"leave") and not player.frozen:
		player.pause_requested.emit()
		return
	super()


func _station_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseMotion:
		looked.emit(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
