extends "res://game/props/greenhouse/swing.gd"
## A wicker seat for two, hung on cords from the ribs of the winter garden.


func _init() -> void:
	hook = Vector3(0, 3.35, 0)
	full_swing = deg_to_rad(6.0)


func _build() -> void:
	const WIDE := 1.2
	const LOW := -2.93 # The seat, from the hook.
	const CANE := "subway_rattan"
	const GILT := "#b08a45 r0.34 m0.85"
	var pieces: Array[Array] = []
	pieces.append([Ironwork.box(Vector3(WIDE, 0.05, 0.52), 0.022, CANE), Vector3(0, LOW, 0)])
	pieces.append([Ironwork.box(Vector3(WIDE - 0.08, 0.075, 0.46), 0.034, "rest_velvet_loose"), Vector3(0, LOW + 0.055, 0.015)])
	for i: int in 5: # The back, rounded at the corners.
		var y := LOW + 0.1 + i * 0.09
		var out := 0.02 * i
		pieces.append([Shapes.tube(PackedVector3Array([Vector3(-WIDE / 2.0, y - 0.02, 0.2 - i * 0.05), Vector3(-WIDE / 2.0 - 0.01, y, -0.1), Vector3(-WIDE / 2.0 + 0.07, y, -0.25 - out), Vector3(0, y + 0.015 * i, -0.29 - out), Vector3(WIDE / 2.0 - 0.07, y, -0.25 - out), Vector3(WIDE / 2.0 + 0.01, y, -0.1), Vector3(WIDE / 2.0, y - 0.02, 0.2 - i * 0.05)]), 0.011 if i < 4 else 0.02, Blocks.material(CANE), 7), Vector3.ZERO])
	for i: int in 13:
		var x := (i - 6) / 6.0 * (WIDE / 2.0 - 0.07)
		pieces.append([Ironwork.rod(Vector3(x, LOW, -0.26), Vector3(x * 1.02, LOW + 0.5, -0.36), 0.006, CANE, 5), Vector3.ZERO])
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE / 2.0 - 0.02)
		for z: float in [0.22, -0.24]:
			pieces.append([Shapes.tube(PackedVector3Array([Vector3(x, LOW - 0.02, z), Vector3(x * 1.03, LOW + 0.7, z * 0.75), Vector3(x * 0.98, -0.25, z * 0.1), Vector3(x * 0.96, 0, 0)]), 0.008, Blocks.material("#1f5a5e r0.8"), 6), Vector3.ZERO])
		pieces.append([Ironwork.spun([Vector2(0, 0), Vector2(0.03, 0.005), Vector2(0.036, 0.03), Vector2(0.012, 0.05), Vector2(0.01, 0.2), Vector2(0, 0.2)], GILT), Vector3(x * 0.96, -0.02, 0)])
	part(Ironwork.join(pieces, "rest_salon_swing"), Vector3.ZERO, _hung)
