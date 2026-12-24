extends Prop
## Which way to what, with a hand pointing at each.

const COLUMN := 0.46


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.text("HALE MEMORIAL HOSPITAL", 0.13, Vector3(0, 1.21, 0.0405), HospitalFront.ENAMEL, "sign")
	var lists: Dictionary[String, int] = {"left": 0, "right": 0}
	for line: Array in HospitalFront.data().directory:
		var side := -1.0 if line[0] == "left" else 1.0
		var y := 0.99 - lists[line[0]] * 0.165
		lists[line[0]] += 1
		var font := Lettering.font("sign")
		var wide := font.get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0 * 0.085
		made.text(line[1], 0.085, Vector3(side * (0.7 - wide / 2.0), y - 0.03, 0.0405), HospitalFront.ENAMEL, "sign")
		_point(made, Vector3(side * 0.815, y, 0.0405), side)
	made.text("THIRTY-NINTH FLOOR.  QUIET, PLEASE", 0.06, Vector3(0, 0.1, 0.0405), "#e2b65a r0.4", "sign")
	part(made.build(), Vector3.ZERO)


func _point(made: BowlingAssembly, at: Vector3, way: float) -> void:
	const U := 0.075
	for piece: Array in [[Vector2(0.28, 0.8), Vector2(-0.95, 0)], [Vector2(0.8, 0.72), Vector2(-0.35, -0.04)], [Vector2(0.9, 0.2), Vector2(0.45, 0.2)], [Vector2(0.34, 0.2), Vector2(-0.12, 0.42)]]:
		var of: Vector2 = piece[0]
		var where: Vector2 = piece[1]
		made.rounded(Vector3(of.x * U, of.y * U, 0.003), 0.0012, at + Vector3(way * where.x * U, where.y * U, 0), HospitalFront.ENAMEL)
