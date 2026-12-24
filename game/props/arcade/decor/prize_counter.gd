extends Prop
## Small prizes under the glass: tops, whistles, jars, cards and tin toys.

const LOW := 0.402
const HIGH := 0.735


func _ready() -> void:
	var kit := ModelKit.new()
	for i: int in 13:
		var x := -1.62 + i * 0.27
		_small(kit, i % 7, Vector3(x, HIGH, 0.06))
		_small(kit, (i + 4) % 7, Vector3(x + 0.03, HIGH, -0.12))
		_big(kit, i % 5, Vector3(x, LOW, 0.02))
		kit.place = Transform3D.IDENTITY
		kit.box(Vector3(0.05, 0.026, 0.001), Vector3(x, HIGH + 0.012, 0.215), "#ffe08a", 0.0, Vector3(-25, 0, 0))
		kit.box(Vector3(0.05, 0.026, 0.001), Vector3(x, LOW + 0.014, 0.215), "#ffe08a", 0.0, Vector3(-25, 0, 0))
		for y: float in [HIGH + 0.012, LOW + 0.014]:
			kit.box(Vector3(0.028, 0.006, 0.001), Vector3(x, y, 0.2165), "#3a2a50", 0.0, Vector3(-25, 0, 0))
		await FloorManager.breathe(self)
	# On top: a roll of tickets and a bell.
	kit.place = Transform3D(Basis.IDENTITY, Vector3(-1.5, 1.08, 0.05))
	kit.rod(0.055, 0.05, Vector3(0, 0.055, 0), "#e8893c", Vector3(90, 0, 0), ModelKit.Look.MATTE, -1.0, 28)
	kit.rod(0.02, 0.052, Vector3(0, 0.055, 0), "#6b4a2a", Vector3(90, 0, 0), ModelKit.Look.MATTE, -1.0, 16)
	for i: int in 6:
		kit.box(Vector3(0.045, 0.0012, 0.048), Vector3(0.075 + i * 0.047, 0.002, 0), "#e8893c" if i % 2 == 0 else "#f0a050", 0.0, Vector3(0, i * 2.0, 0))
	kit.place = Transform3D(Basis.IDENTITY, Vector3(1.4, 1.08, 0.12))
	kit.lathe([Vector2(0.045, 0), Vector2(0.045, 0.01), Vector2(0.04, 0.014), Vector2(0.036, 0.032), Vector2(0.02, 0.046), Vector2(0, 0.05)], Vector3.ZERO, "#d8dadd", Vector3.ZERO,
			ModelKit.Look.METAL, 24)
	kit.rod(0.005, 0.014, Vector3(0, 0.055, 0), "#d8dadd", Vector3.ZERO, ModelKit.Look.METAL)
	kit.finish(self)
	for x: float in [-1.0, 1.0]:
		lamp(Vector3(x, 0.95, 0.12), Color("ffe6c4"), 0.8, 1.6)
	handle("Ring for service", Vector3(0.12, 0.09, 0.12), Vector3(1.4, 1.12, 0.12), func(_player: Player) -> void: sound("order_bell", Vector3(1.4, 1.1, 0.12), -4.0))


func _small(kit: ModelKit, kind: int, at: Vector3) -> void:
	kit.place = Transform3D(Basis(Vector3.UP, at.x * 9.0), at)
	match kind:
		0: # Yo-yos.
			for i: int in 2:
				var color: String = ["#c22b2f", "#2f6fc0"][i]
				kit.lathe([Vector2(0, 0), Vector2(0.026, 0.002), Vector2(0.029, 0.009), Vector2(0.008, 0.014), Vector2(0.029, 0.019), Vector2(0.026, 0.026), Vector2(0, 0.028)],
						Vector3(-0.034 + i * 0.068, 0, i * 0.012), color, Vector3.ZERO, ModelKit.Look.GLOSS)
		1: # Spinning tops.
			for i: int in 3:
				kit.lathe([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.021, 0.02), Vector2(0.019, 0.026), Vector2(0.005, 0.03), Vector2(0.004, 0.044), Vector2(0, 0.045)],
						Vector3(-0.045 + i * 0.045, 0.0055, 0.012 * (i % 2)), ["#e8b04a", "#3f9a8a", "#d05a9a"][i], Vector3(0, 0, 38), ModelKit.Look.GLOSS, 14)
		2: # Playing cards.
			kit.box(Vector3(0.062, 0.018, 0.088), Vector3(0, 0.009, 0), "#b0302a", 0.002)
			kit.box(Vector3(0.05, 0.0006, 0.076), Vector3(0, 0.0183, 0), "#f2ead6")
			kit.cut([Vector2(0, 0.024), Vector2(0.015, 0), Vector2(0, -0.024), Vector2(-0.015, 0)], 0.0006, Vector3(0, 0.0188, 0), "#b0302a", Vector3(-90, 0, 0))
		3: # Whistles.
			for i: int in 2:
				var side := -0.03 + i * 0.06
				kit.rod(0.013, 0.018, Vector3(side, 0.013, 0), "#e8b04a" if i == 0 else "#c22b2f", Vector3(0, 0, 90), ModelKit.Look.GLOSS)
				kit.box(Vector3(0.016, 0.011, 0.034), Vector3(side, 0.02, 0.022), "#e8b04a" if i == 0 else "#c22b2f", 0.003, Vector3.ZERO, ModelKit.Look.GLOSS)
		4: # Rubber balls.
			for i: int in 5:
				var turn := TAU * i / 5.0
				kit.ball(Vector3.ONE * 0.032, Vector3(cos(turn) * 0.036, 0.016, sin(turn) * 0.036), ["#d05a9a", "#7dd06a", "#e8b04a", "#4aa8e0", "#e0662a"][i], Vector3.ZERO, ModelKit.Look.GLOSS)
			kit.ball(Vector3.ONE * 0.032, Vector3(0, 0.034, 0), "#8a5ce0", Vector3.ZERO, ModelKit.Look.GLOSS)
		5: # A cat.
			kit.place = kit.place * Transform3D(Basis.from_scale(Vector3.ONE * 0.52), Vector3.ZERO)
			Characters.cat(kit, "#2a2a33", "#f0ece2")
		6: # Glow stars in a tray.
			kit.box(Vector3(0.11, 0.008, 0.07), Vector3(0, 0.004, 0), "#241b3a", 0.002)
			for i: int in 6:
				var star: Array[Vector2] = []
				for point: int in 10:
					star.append(Vector2(sin(TAU * point / 10.0), cos(TAU * point / 10.0)) * (0.014 if point % 2 == 0 else 0.006))
				kit.cut(star, 0.003, Vector3(-0.034 + (i % 3) * 0.034, 0.0105, -0.016 + (i / 3) * 0.032), "#b8ffb0", Vector3(-90, i * 17, 0))


func _big(kit: ModelKit, kind: int, at: Vector3) -> void:
	kit.place = Transform3D(Basis(Vector3.UP, sin(at.x * 7.0) * 0.35), at)
	match kind:
		0:
			Characters.robot(kit, "#c8402c")
		1: # A jar of gumballs.
			kit.lathe([Vector2(0.05, 0), Vector2(0.056, 0.01), Vector2(0.056, 0.012)], Vector3.ZERO, "#9fb7bd", Vector3.ZERO, ModelKit.Look.GLOSS)
			var random := RandomNumberGenerator.new()
			random.seed = int(absf(at.x) * 100)
			for i: int in 38:
				var turn := i * 2.4
				var layer := i / 10
				kit.ball(Vector3.ONE * 0.024, Vector3(cos(turn) * (0.041 if i % 5 else 0.014), 0.018 + layer * 0.02 + random.randf() * 0.004, sin(turn) * (0.041 if i % 5 else 0.014)),
						["#e0486a", "#f0c04a", "#5ac07a", "#4aa8e0", "#f2ead6"][i % 5], Vector3.ZERO, ModelKit.Look.GLOSS, 8)
			kit.rod(0.056, 0.092, Vector3(0, 0.056, 0), "#dff2f5", Vector3.ZERO, ModelKit.Look.CLEAR, -1.0, 20)
			kit.rod(0.05, 0.024, Vector3(0, 0.112, 0), "#c22b2f", Vector3.ZERO, ModelKit.Look.GLOSS, -1.0, 24)
		2:
			Characters.lamp(kit)
		3: # Toy ray gun.
			kit.place = kit.place * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.05, 0.06, 0))
			HomeSystems.light_gun(kit, "#3fae9a", "#f0c04a")
		4:
			Characters.pigeon(kit)
