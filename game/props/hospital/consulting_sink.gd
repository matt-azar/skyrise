extends "res://game/props/tap.gd"
## The washbasin. It is the ordinary tap, with something to listen to.


func _init() -> void:
	spout = Vector3(0, 1.13, 0.25)
	fall = 0.24


func _ready() -> void:
	super()
	Hospital.listen_to(self, "loop_hospital_consulting_heard_pipes", "Water, on its way up to thirty-nine.")
