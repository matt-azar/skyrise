extends "res://game/props/tv_studio/dressing/mirror_desk.gd"
## The star's own mirror, with an arched top.


func _ready() -> void:
	glass = Vector2(0.8, 1.08)
	middle = Vector3(0, 1.38, -0.214)
	arch = true
	super()
