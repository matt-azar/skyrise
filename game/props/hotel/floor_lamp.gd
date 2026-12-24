extends "res://game/props/hotel/lamp.gd"
## The same lamp on a tall stand.


func _init() -> void:
	shade = [Vector2(0.23, 0), Vector2(0.225, 0.014), Vector2(0.15, 0.22), Vector2(0.11, 0.25)]
	shade_at = 1.38
	reach = 3.8
	energy = 1.1
