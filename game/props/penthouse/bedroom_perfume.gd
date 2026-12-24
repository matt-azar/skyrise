extends PenthouseRoom
## Three perfume bottles on a tray. Each one sprays, and smells of something.

const BOTTLES: Array[Array] = [
	["Quarter to Ten", "#c98a3a r0.05 a0.75", ["Orange peel, tobacco, a coat check.", "Now it is mostly the coat check."]],
	["Halcyon No. 3", "#3f7a66 r0.05 a0.75", ["Cut stems and cold water.", "Somebody wore this in the elevator."]],
	["Ivy", "#d8c890 r0.05 a0.75", ["Rain on a warm roof. The bottle is full.", "You put it back exactly where it was."]],
]

var _sprays: Array[int] = [0, 0, 0]


func _ready() -> void:
	for i: int in 3:
		var x := (i - 1) * 0.095
		var at := Vector3(x, 0.012, 0.012 * (i % 2))
		var bottle := pivot(at)
		match i:
			0: # A stepped flask.
				for step: int in 3:
					rounded(Vector3(0.062 - step * 0.014, 0.026, 0.03), 0.005, Vector3(0, 0.014 + step * 0.024, 0), BOTTLES[i][1], bottle)
			1: # A round one on edge.
				var disc := cylinder(0.036, 0.024, Vector3(0, 0.038, 0), BOTTLES[i][1], bottle)
				disc.rotation.x = PI / 2.0
			2:
				lathe([Vector2(0.018, 0), Vector2(0.032, 0.01), Vector2(0.03, 0.05), Vector2(0.01, 0.075), Vector2(0, 0.075)], Vector3.ZERO, BOTTLES[i][1], bottle)
		cylinder(0.008, 0.02, Vector3(0, 0.086, 0), "pent_brass", bottle)
		cylinder(0.004, 0.016, Vector3(0, 0.09, 0.01), "pent_brass", bottle).rotation.x = PI / 2.0
		tube([Vector3(0, 0.09, -0.006), Vector3(0.012, 0.094, -0.022), Vector3(0.026, 0.075, -0.03)], 0.0025, "pent_rust", bottle)
		var bulb := part(Shapes.sphere(Vector3(0.026, 0.034, 0.026), Blocks.material("pent_rust")), Vector3(0.028, 0.058, -0.03), bottle)
		merge_parts(bottle)
		var scent := mist(at + Vector3(0, 0.1, 0.06), Color(1, 0.96, 0.88, 0.3), 9, Vector3.ONE * 0.012, 0.12, 1.5, 0.12)
		scent.one_shot = true
		scent.explosiveness = 0.85
		scent.direction = Vector3(0, 0.35, 1)
		var number := i
		handle("Spray " + String(BOTTLES[i][0]), Vector3(0.08, 0.14, 0.08), at + Vector3(0.005, 0.06, 0), func(_player: Player) -> void:
			sound(S + "spritz", at, -8.0, 0.95 + number * 0.05)
			var press := create_tween()
			press.tween_property(bottle, "scale", Vector3(1.03, 0.95, 1.03), 0.07)
			press.tween_property(bottle, "scale", Vector3.ONE, 0.2)
			scent.restart()
			var lines: Array = BOTTLES[number][2]
			Captions.say(self, String(BOTTLES[number][0]) + ". " + String(lines[mini(_sprays[number], lines.size() - 1)]))
			_sprays[number] += 1)
