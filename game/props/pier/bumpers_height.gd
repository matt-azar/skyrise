extends Prop
## The height board at the bumper cars' gate. Somebody has been measured here every summer.

const TICKS: Array[int] = [36, 40, 44, 48, 52, 56, 60]
const INCH := 0.0254


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(0.3, 1.62, 0.025), 0.01, Vector3(0, 0.83, 0), "pier_wall_cream", still)
	box(Vector3(0.012, 1.56, 0.004), Vector3(-0.125, 0.82, 0.0135), "#2b2622 r0.9", still)
	for tick: int in TICKS:
		var wide := 0.07 if tick != 48 else 0.24
		box(Vector3(wide, 0.006, 0.004), Vector3(-0.12 + wide / 2.0, tick * INCH, 0.0135), "#a8503f r0.8" if tick == 48 else "#2b2622 r0.9", still)
		words(str(tick), 0.032, Vector3(-0.025, tick * INCH + 0.02, 0.0145), Color("2b2622"), "sign")
	words("THIS TALL TO\nDRIVE ALONE", 0.037, Vector3(0.062, 48 * INCH + 0.052, 0.0145), Color("7a2418"), "sign")
	for i: int in 11: # One pencil line on top of another
		var at := Vector3(0.055 + 0.018 * sin(i * 2.3), 44 * INCH + (i % 4 - 1.5) * 0.0015, 0.0142)
		box(Vector3(0.09 + 0.01 * (i % 3), 0.0008, 0.0006), at, "#4c4a48 r0.7", still).rotation.z = 0.02 * sin(i * 1.7)
	BarMesh.merge(still)
	for column: Array in [[0.028, "Ivy 1924\nIvy\nIvy 1938\nIvy '46\nIvy again"], [0.1, "Ivy '27\nIvy '33\nIvy\nIvy '52\nIvy 1961"]]:
		words(column[1], 0.03, Vector3(column[0], 44 * INCH - 0.125, 0.0143), Color("232020"), "hand").rotation.z = 0.06 if column[0] < 0.05 else -0.04
