extends Prop
## A coat on a hook of the stand that the prop's data draws.

@export var color := "#b7a27a"
@export var angle := 225.0 ## Which way around the stand the hook is, in degrees.


func _ready() -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(angle))
	TintedModel.add(self, "clothes_overcoat", color, Transform3D(turn, turn * Vector3(0, 1.66, 0.14)), 0.92)
