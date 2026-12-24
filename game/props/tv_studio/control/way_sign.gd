extends Prop
## Where everything is on the upper floor. The board is the prop's boxes.

## Arrow, then room. The arrows are for someone facing north, reading the sign.
const ROOMS: Array[Array] = [
	["<", "Balcony", "Studio B from above"], ["<", "Sound Stage", "Doors, rain, footsteps"], ["v", "Catwalk", "Mind your head"],
	[">", "Control Room", "Quiet when lit"], [">", "Tape Library", "Rewind, please"], [">", "Master Control", "Through the tapes"],
]


func _ready() -> void:
	_left("46", 0.24, Vector3(-0.51, 1.98, 0.036), Color("#e07a2c"), "bold")
	_left("Upper floor", 0.075, Vector3(-0.2, 2.02, 0.036), Color("#e2d8c2"), "sign")
	_left("Studios and reception downstairs", 0.034, Vector3(-0.2, 1.94, 0.036), Color("#c79a3a"), "sign_light")
	for i: int in ROOMS.size():
		var y := 1.755 - i * 0.135
		var arrow := pivot(Vector3(-0.455, y, 0.037))
		arrow.rotation.z = {"<": PI, ">": 0.0, "v": -PI / 2.0}[ROOMS[i][0]]
		part(Shapes.prism(PackedVector2Array([Vector2(-0.032, 0.008), Vector2(0.002, 0.008), Vector2(0.002, 0.026), Vector2(0.034, 0),
				Vector2(0.002, -0.026), Vector2(0.002, -0.008), Vector2(-0.032, -0.008)]), 0.004, Blocks.material("#c9652a r0.6")), Vector3.ZERO, arrow)
		_left(ROOMS[i][1], 0.066, Vector3(-0.37, y + 0.008, 0.036), Color("#e2d8c2"), "sign")
		var small := _left(ROOMS[i][2], 0.034, Vector3(0.51, y, 0.036), Color("#8f98ab"), "sign_light")
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _left(text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := words(text, height, at, color, font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label
