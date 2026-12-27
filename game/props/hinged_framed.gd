extends "res://game/props/hinged.gd"
## A hinged door with a framed panel, for doors that would be a plain slab.

@export var trim := "chrome"


func _ready() -> void:
	super()
	dress_door(trim, 0.04)
