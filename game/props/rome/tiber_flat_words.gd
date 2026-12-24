extends "res://game/props/raised_letters.gd"
## Letters laid in the ground, read by someone facing north.


func _ready() -> void:
	super()
	(get_child(get_child_count() - 1) as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.UP * depth / 2.0)
