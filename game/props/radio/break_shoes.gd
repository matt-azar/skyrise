extends "res://game/props/radio/break_look.gd"
## The brown shoes under the cot.


func _ready() -> void:
	super()
	for side: float in [-1.0, 1.0]:
		TintedModel.add(self, "costume_oxford", "#6a3c24 r0.32", Transform3D(Basis(Vector3.UP, side * -0.06), Vector3(side * 0.065, 0, 0.005 + side * 0.005)))
