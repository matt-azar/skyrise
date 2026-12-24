extends "res://game/props/hinged.gd"
## One of the wardrobe's two tall doors.


func _ready() -> void:
	door = Vector3(0.96, 2.16, 0.03)
	at = Vector3(0.485 if right else -0.485, 1.2, 0.325)
	material = "walnut"
	title = "the wardrobe"
	angle = 112.0
	super()
