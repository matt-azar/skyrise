extends "res://game/props/hinged.gd"
## A door in a frame with no wall. It is part of a set.


func _init() -> void:
	door = Vector3(0.95, 2.13, 0.05)
	at = Vector3(0, 1.12, 0)
	material = "#8a9a86 r0.6"
	title = "stage door"
	angle = 95.0


func _ready() -> void:
	super()
	for y: float in [-0.5, 0.45]:
		for z: float in [-0.028, 0.028]:
			box(Vector3(0.62, 0.75, 0.006), Vector3(0.475, y, z), "#74846f r0.6", _hinge)
	words("2508", 0.09, Vector3(0.475, 0.93, 0.031), Color("d8b060"), "deco", _hinge)
