extends "res://game/props/bowling/bar_stool.gd"
## A bar stool in blue velvet that turns to the bar when someone sits.


func _init() -> void:
	look = "lull bar stool"


func _build_top() -> void:
	const COPPER := "#c77a55 r0.3 m0.9"
	cylinder(0.02, 0.2, Vector3(0, 0.1, 0), COPPER, _top)
	lathe([Vector2(0, 0.165), Vector2(0.168, 0.165), Vector2(0.186, 0.172), Vector2(0.188, 0.192), Vector2(0, 0.194)], Vector3.ZERO, COPPER, _top)
	lathe([Vector2(0.176, 0.19), Vector2(0.196, 0.202), Vector2(0.202, 0.228), Vector2(0.192, 0.256), Vector2(0.15, 0.274), Vector2(0.05, 0.27), Vector2(0, 0.262)], Vector3.ZERO, "jazz_velvet_loose", _top)
	ball(0.012, Vector3(0, 0.264, 0), COPPER, _top)
	var rail: Array[Vector3] = []
	for i: int in 15:
		var angle := lerpf(-1.25, 1.25, i / 14.0)
		rail.append(Vector3(sin(angle) * 0.21, 0.43 + 0.03 * cos(angle), cos(angle) * 0.21))
	tube(rail, 0.036, "jazz_velvet_loose", _top)
	for i: int in [2, 7, 12]:
		tube([rail[i] * Vector3(0.86, 0, 0.86) + Vector3(0, 0.18, 0), rail[i] * Vector3(1.05, 0, 1.05) + Vector3(0, 0.3, 0), rail[i] * Vector3(1.03, 1, 1.03)], 0.008, COPPER, _top)
	for i: int in [0, 14]:
		ball(0.037, rail[i], COPPER, _top)
