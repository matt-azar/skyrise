class_name LibWallsDaybed
extends Prop
## Augusta's daybed, to lie down on.

var _station: PropStation
var _spent := 0.0


func _ready() -> void:
	_station = station("Lie down", "[Esc]  Get up", Vector3(0.6, 0.3, 0.7), Vector3(0.66, 0.66, 0), Vector3(0.62, 0.82, 0.04), Vector3(-2.2, 1.05, 2.6))
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void:
		_spent = 0.0
		sound("lib_walls_springs", Vector3(0, 0.4, 0), -12.0)
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact") and _spent > 1.0:
			_station.leave())
	set_process(false)


func _process(delta: float) -> void:
	_spent += delta
