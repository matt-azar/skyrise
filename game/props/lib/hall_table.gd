extends Prop
## A long reading table for eight. It only writes the numbers on its brass plates.

const STEP := 1.34

@export var first := 1


func _ready() -> void:
	for i: int in 8:
		var side := 1.0 if i < 4 else -1.0
		var label := words(str(first + i), 0.034, Vector3((i % 4 - 1.5) * STEP, 0.7645, side * 0.6), Color("1f2a44"), "serif_bold")
		label.basis = Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, -PI / 2.0)
		label.visibility_range_end = 6.0
