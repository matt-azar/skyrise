extends PenthouseRoom
## A medicine cabinet. Its door is a mirror, and its bottles have labels.

const SHELF: Array[Array] = [
	["the tonic", Vector3(-0.1, 0.36, 0.07), "Nightly tonic. One spoonful, after counting."],
	["the tooth powder", Vector3(0.03, 0.36, 0.07), "Meridian Tooth Powder. For smiles that keep."],
	["the bandages", Vector3(0.11, 0.05, 0.07), "Bandages. Not one has been used. It is a careful life."],
	["the eye drops", Vector3(-0.05, 0.05, 0.07), "Eye drops, for long evenings at the telescope. Nearly empty."],
]


func _ready() -> void:
	remember()
	var glass: Array[Interactable] = []
	for row: Array in SHELF:
		var at: Vector3 = row[1]
		match String(row[0]).get_slice(" ", 1):
			"tonic":
				lathe([Vector2(0.024, 0), Vector2(0.024, 0.085), Vector2(0.01, 0.105), Vector2(0.01, 0.125), Vector2(0, 0.125)], at, "#6a3a1c r0.1 a0.85")
				box(Vector3(0.036, 0.04, 0.002), at + Vector3(0, 0.045, 0.024), "#e6dcc0 r0.9")
			"tooth":
				cylinder(0.026, 0.09, at + Vector3(0, 0.045, 0), "pent_velvet")
				cylinder(0.021, 0.012, at + Vector3(0, 0.096, 0), "pent_brass")
			"bandages":
				for i: int in 3:
					cylinder(0.024, 0.03, at + Vector3((i % 2) * 0.03 - 0.02, 0.016 + 0.031 * (i / 2), (i % 2) * 0.01), "#e4dcc8 r1")
			"eye":
				lathe([Vector2(0.016, 0), Vector2(0.016, 0.05), Vector2(0.006, 0.06), Vector2(0.006, 0.085), Vector2(0.0, 0.09)], at, "#2c4a6a r0.1 a0.85")
		var words_of := String(row[2])
		var one := handle("Read " + String(row[0]), Vector3(0.09, 0.16, 0.09), at + Vector3(0, 0.07, 0), func(_player: Player) -> void:
			sound(S + "glass", at, -14.0, randf_range(0.9, 1.1))
			Captions.say(self, words_of))
		one.enabled = false
		glass.append(one)
	var leaf := door(Vector3(-0.2, 0.325, 0.135), Vector3(0.4, 0.62, 0.02), 1.0, "the cabinet", "pent_brass", 120.0)
	box(Vector3(0.37, 0.59, 0.004), Vector3(0.2, 0, 0.0105), "#a6aaa6 r0.1 m1", leaf)
	ball(0.012, Vector3(0.375, -0.02, 0.022), "pent_brass", leaf)
	moving[0].changed = func(now: bool, _instant: bool) -> void:
		for one: Interactable in glass:
			one.enabled = now
