extends "res://game/props/greenhouse/valve.gd"
## The wheel on the wall that feeds the misters. A clockwork stop shuts it again
## after ten minutes.


func _init() -> void:
	key = &"mist"
	words_on = "Turn off the mist"
	words_off = "Turn on the mist"
	wheel_at = Vector3(0, 1.22, 0.2)
	wheel_radius = 0.105


func _ready() -> void:
	super()
	GreenhouseParts.plate(self, "Mist", Vector2(0.13, 0.046), Vector3(0, 1.44, 0.028))
