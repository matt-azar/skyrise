extends Prop
## A champions' banner on a brass rod. Without a `team` it shows only the year.

const WIDTH := 1.15
const HEIGHT := 2.1

@export var year := "1971"
@export var team := "Pin Pals"
@export var felt := "#5c1a1c"


func _ready() -> void:
	var made := BowlingAssembly.new()
	var half := WIDTH / 2.0
	var cloth := func(edge: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-half + edge, 0.28 + edge * 0.6), Vector2(0, edge * 1.15), Vector2(half - edge, 0.28 + edge * 0.6), Vector2(half - edge, HEIGHT - edge), Vector2(-half + edge, HEIGHT - edge)])
	made.prism(cloth.call(0.0), 0.008, Vector3(0, 0, 0.04), "#d9a030 r0.9")
	made.prism(cloth.call(0.035), 0.008, Vector3(0, 0, 0.0425), felt + " r0.95")
	made.tube([Vector3(-half - 0.08, HEIGHT, 0.04), Vector3(half + 0.08, HEIGHT, 0.04)] as Array[Vector3], 0.016, "#b08a3c r0.28 m1")
	for side: float in [-1.0, 1.0]:
		made.ball(Vector3.ONE * 0.055, Vector3(side * (half + 0.09), HEIGHT, 0.04), "#b08a3c r0.28 m1")
		made.box(Vector3(0.02, 0.02, 0.05), Vector3(side * half * 0.8, HEIGHT, 0.015), "#b08a3c r0.28 m1")
	var ink := "#efe2c6 r0.9"
	made.text("LEAGUE", 0.13, Vector3(0, 1.84, 0.05), ink, "sign")
	made.text("CHAMPIONS", 0.13, Vector3(0, 1.68, 0.05), ink, "sign")
	made.text(year, 0.36, Vector3(0, 1.32, 0.05), "#d9a030 r0.9", "bold")
	if not team.is_empty():
		var lines := team.split(" ")
		for i: int in lines.size():
			made.text(lines[i], 0.27, Vector3(0, 0.9 - i * 0.28, 0.05), ink, "script")
	part(made.build(), Vector3.ZERO)
