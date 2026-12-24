extends HauntedSleep
## An atomizer of scent. It goes on spraying a little after you stop.

const LINES: Array[String] = ["Night Lily. It smells of a front parlor with the blinds down.", "Under the lilies there is something sensible, like carbolic soap.", "Somebody behind you breathes in."]

var _sprays := 0


func _ready() -> void:
	var bottle := pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.034, 0.014), Vector2(0.033, 0.03), Vector2(0.018, 0.056), Vector2(0.011, 0.07), Vector2(0, 0.07)] as Array[Vector2], Vector3.ZERO, "#4a2a52 r0.06 a0.8", bottle)
	lathe([Vector2(0, 0.068), Vector2(0.013, 0.068), Vector2(0.012, 0.082), Vector2(0.005, 0.088), Vector2(0.005, 0.1), Vector2(0, 0.103)] as Array[Vector2], Vector3.ZERO, "haunted_brass", bottle)
	tube([Vector3(0, 0.094, 0), Vector3(0, 0.094, 0.022)] as Array[Vector3], 0.003, "haunted_brass", bottle)
	tube([Vector3(0, 0.094, 0), Vector3(0.012, 0.1, -0.02), Vector3(0.035, 0.08, -0.028), Vector3(0.05, 0.05, -0.02)] as Array[Vector3], 0.0025, "haunted_velvet_plum", bottle)
	part(HauntedShapes.sphere(Vector3(0.028, 0.04, 0.028), Blocks.material("haunted_velvet_plum"), 14), Vector3(0.052, 0.03, -0.018), bottle)
	fuse(bottle)
	var cloud := mist(Vector3(0, 0.1, 0.05), Color(0.86, 0.8, 0.92, 0.3), 14, Vector3.ONE * 0.012, 0.14, 2.6, 0.14)
	cloud.one_shot = true
	cloud.explosiveness = 0.8
	cloud.direction = Vector3(0, 0.35, 1)
	handle("Spray the scent", Vector3(0.12, 0.13, 0.1), Vector3(0.015, 0.06, 0), func(_player: Player) -> void:
		sound(S + "spritz", Vector3(0, 0.1, 0), -8.0, 0.92)
		cloud.restart()
		say_next(LINES, _sprays)
		_sprays += 1)
