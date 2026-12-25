extends Prop
## The board that says how tall a moon traveler must be.

const INCH := 0.0254


func _ready() -> void:
	var face := 0.0135
	var ink := Color("3a3330")
	words("ARE YOU AS TALL\nAS A MOON MAN?", 0.036, Vector3(0, 1.575, face), Color("8a3b2e"), "sign")
	for inch: int in range(24, 58, 2):
		var long := 0.07 if inch % 12 == 0 else 0.04
		box(Vector3(long, 0.004, 0.002), Vector3(-0.135 + long / 2.0, inch * INCH, face), "#3a3330 r0.9")
		if inch % 12 == 0:
			words(str(inch), 0.04, Vector3(-0.045, inch * INCH + 0.002, face), ink, "sign_light")
	box(Vector3(0.27, 0.009, 0.003), Vector3(0, 40 * INCH, face), "#8a3b2e r0.9")
	words("THIS TALL TO RIDE ALONE", 0.02, Vector3(0.01, 40 * INCH - 0.02, face), Color("8a3b2e"), "sign")
	var pencil := Color("4c4a48", 0.8)
	var names: Array[String] = ["Ruth '26", "Ned '27", "Flo '31", "Eddie '39", "Joan '46", "Carl '53", "Linda '61"]
	for i: int in names.size():
		var note := words(names[i], 0.026, Vector3(0.035 + 0.055 * (i % 2) + 0.006 * (i % 3), (39 + i * 5 % 7 * 2.1) * INCH, face + 0.0004 * i), pencil, "hand")
		note.rotation.z = 0.10 * sin(i * 2.3)
