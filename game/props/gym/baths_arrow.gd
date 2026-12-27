class_name GymBathsArrow
extends Prop
## An arrow in a circle on a wall. It points right, or left when turned upside down.

const MIDDLE := Vector3(0, 0.3, 0)

@export var left := false


func _ready() -> void:
	if left:
		transform *= Transform3D(Basis.IDENTITY, MIDDLE) * Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -MIDDLE)
