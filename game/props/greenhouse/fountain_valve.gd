extends "res://game/props/greenhouse/valve.gd"
## The stand with the wheel that lets water into the pond's jets.


func _init() -> void:
	key = &"fountain"
	words_on = "Turn off the fountain"
	words_off = "Turn on the fountain"
	wheel_at = Vector3(0, 0.915, 0.215)
	wheel_radius = 0.1


func _ready() -> void:
	super()
	GreenhouseParts.plate(self, "Fountain", Vector2(0.17, 0.05), Vector3(0, 1.12, 0.045))
