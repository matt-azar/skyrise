extends "res://game/props/hinged.gd"
## The kitchenette's cupboards: wide ones on the wall, narrow ones below.

@export var upper := false


func _ready() -> void:
	door = Vector3(0.89, 0.58, 0.02) if upper else Vector3(0.665, 0.74, 0.02)
	at = Vector3(0, 0.3, 0.17) if upper else Vector3(0, 0.48, 0.3)
	material = "#c8743c r0.4"
	title = "the cupboard"
	super()
	dress_door("#8a4a20 r0.35", 0.055)
