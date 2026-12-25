class_name HauntedStudyFlier
extends HauntedProp
## A book about bats, left open on its face on the map table.


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3.ZERO)
		rounded(Vector3(0.115, 0.004, 0.17), 0.0015, Vector3(side * 0.0575, 0.002, 0), "#2a1c30 r0.7", half)
		var leaves := box(Vector3(0.105, 0.012, 0.158), Vector3(side * 0.053, 0.01, 0), "#cdbd97 r0.9", half)
		leaves.rotation.z = side * 0.03
		for i: int in 7:
			box(Vector3(0.075, 0.0004, 0.0016), Vector3(side * 0.053, 0.0185 + 0.0007, -0.055 + i * 0.018), "#5a4c38 r0.9", half)
		half.rotation.z = side * 0.12
	handle("Pick up the book", Vector3(0.26, 0.09, 0.2), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		sound("page", Vector3.ZERO, -8.0)
		Captions.say(self, "\"Bats of the Eastern States,\" 1886.", 3.5))
