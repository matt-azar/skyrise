class_name LullCameraWall
extends LullCameraPlaces
## Six frames on the studio wall with nothing in them. What the player puts in one stays.

const COLUMNS := 3
const STEP := Vector2(0.42, 0.38)
const FRAMED := Vector2(0.33, 0.28)


func _ready() -> void:
	var frames := pivot(Vector3.ZERO)
	for i: int in 6:
		var at := Vector3((i % COLUMNS - 1) * STEP.x, (0.5 - i / COLUMNS) * STEP.y, 0)
		box(Vector3(FRAMED.x - 0.01, FRAMED.y - 0.01, 0.008), at + Vector3(0, 0, 0.004), "#e6dabd r0.85", frames)
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(FRAMED.x + 0.024, 0.02, 0.022), 0.004, at + Vector3(0, side * FRAMED.y / 2.0, 0.011), "#0e0d10 r0.2", frames)
			rounded(Vector3(0.02, FRAMED.y, 0.022), 0.004, at + Vector3(side * (FRAMED.x + 0.004) / 2.0, 0, 0.011), "#0e0d10 r0.2", frames)
		rounded(Vector3(0.05, 0.013, 0.003), 0.001, at + Vector3(0, -FRAMED.y / 2.0, 0.0235), "#c77a55 r0.3 m0.9", frames)
		add_place(at + Vector3(0, 0, 0.0095), Vector3(FRAMED.x + 0.03, FRAMED.y + 0.03, 0.06))
	LullCameraKit.merge(frames)


func _empty_words() -> String:
	return "This frame is empty. A dry print fits it."


func _refuses(print_: Dictionary) -> String:
	return "This print is still wet. Hang it on the line first." if bool(print_.wet) else ""


func _dress(home: Node3D, print_: Dictionary, _i: int) -> void:
	var loose := print_.duplicate()
	loose["trimmed"] = print_.trimmed
	home.add_child(LullCameraPhoto.sheet(album, loose, 0.27))
