extends LitCase
## Sticks, dials, balls and guns: everything a hand has held to play.

const LOW := FLOOR_HEIGHT + 0.002


func _fill() -> void:
	var kit := ModelKit.new()
	var steps: Array[Vector3] = [Vector3(0.05, 0.03, 0.15), Vector3(-0.07, 0.09, 0.1)] # z, height and depth.
	for step: Vector3 in steps:
		kit.box(Vector3(1.36, step.y, step.z), Vector3(0, LOW + step.y / 2.0, step.x), "#2a2540", 0.004)
	var low := LOW + steps[0].y
	var high := LOW + steps[1].y
	_put(kit, HomeSystems.halfmoon_stick, Vector3(-0.5, high, -0.07), 15)
	_put(kit, HomeSystems.track_ball, Vector3(-0.2, high, -0.07), 0)
	_put(kit, HomeSystems.paddle, Vector3(0.1, high, -0.07), 12)
	_put(kit, _flight_stick, Vector3(0.44, high, -0.075), -14)
	_put(kit, HomeSystems.tin_robot_pad, Vector3(-0.44, low, 0.06), 10)
	_put(kit, HomeSystems.kestrel_pad, Vector3(-0.12, low + 0.006, 0.06), -8)
	_put(kit, _open_cartridge, Vector3(0.24, low, 0.06), -6)
	kit.place = Transform3D(Basis.IDENTITY, Vector3(-0.27, 1.3, -0.17))
	HomeSystems.light_gun(kit, "#e0662a", "#26403f")
	kit.place = Transform3D(Basis(Vector3.UP, PI), Vector3(0.3, 1.3, -0.17))
	HomeSystems.light_gun(kit, "#5d3f86", "#d8b23c")
	kit.place = Transform3D.IDENTITY
	for x: float in [-0.35, -0.24, 0.27, 0.38]: # Pegs holding up the guns.
		kit.rod(0.004, 0.075, Vector3(x, 1.327, -0.185), "#b9bcc4", Vector3(90, 0, 0), ModelKit.Look.METAL, -1.0, 8)
	var cord := Vector3(-0.235, 1.265, -0.17)
	kit.cable([cord, cord + Vector3(0.03, -0.1, 0), cord + Vector3(0.1, -0.12, 0), cord + Vector3(0.1, -0.03, -0.01), cord + Vector3(0.02, -0.06, 0.01),
			cord + Vector3(0.06, -0.2, -0.01), cord + Vector3(0.04, -0.37, -0.02)], 0.003, "#17181a")
	cord = Vector3(0.265, 1.265, -0.17)
	kit.cable([cord, cord + Vector3(-0.03, -0.1, 0), cord + Vector3(-0.1, -0.1, 0), cord + Vector3(-0.08, -0.02, -0.01), cord + Vector3(-0.02, -0.1, 0.01),
			cord + Vector3(-0.06, -0.37, -0.02)], 0.003, "#17181a")
	kit.finish(self)
	words("HANDS  ON", 0.075, Vector3(0, 1.846, 0.2), Color("cdf4ff"), "neon")
	card("controls", -0.36)
	card("light_guns", 0.36)
	light_up([0.0], Color("ffe6c4"))


func _put(kit: ModelKit, what: Callable, at: Vector3, turn: float) -> void:
	kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	what.call(kit)


## A grown-up stick on a heavy foot, with a trigger and a thumb button.
func _flight_stick(kit: ModelKit) -> void:
	kit.box(Vector3(0.12, 0.034, 0.12), Vector3(0, 0.018, 0), "#23252c", 0.01)
	kit.box(Vector3(0.1, 0.003, 0.1), Vector3(0, 0.036, 0), "#c22b2f", 0.001)
	kit.lathe([Vector2(0.034, 0), Vector2(0.031, 0.008), Vector2(0.025, 0.013), Vector2(0.021, 0.021), Vector2(0.014, 0.027)], Vector3(0, 0.037, 0), "#0c0c0e")
	kit.box(Vector3(0.026, 0.092, 0.034), Vector3(0, 0.105, 0.002), "#2f333d", 0.008, Vector3(9, 0, 0), ModelKit.Look.GLOSS)
	for i: int in 4: # Where the fingers go.
		kit.box(Vector3(0.028, 0.004, 0.036), Vector3(0, 0.08 + i * 0.014, -0.002 + i * 0.0022), "#0c0c0e", 0.0, Vector3(9, 0, 0))
	kit.box(Vector3(0.04, 0.026, 0.052), Vector3(0, 0.158, 0.002), "#c9ccd0", 0.007, Vector3(20, 0, 0), ModelKit.Look.GLOSS)
	for x: float in [-0.01, 0.01]:
		kit.rod(0.006, 0.008, Vector3(x, 0.172, 0.006), "#c22b2f", Vector3(20, 0, 0), ModelKit.Look.GLOSS)
	kit.box(Vector3(0.009, 0.024, 0.012), Vector3(0, 0.136, 0.028), "#c22b2f", 0.0, Vector3(-12, 0, 0), ModelKit.Look.GLOSS)
	for x: float in [-0.042, 0.042]:
		kit.rod(0.009, 0.006, Vector3(x, 0.039, 0.036), "#e8b04a", Vector3.ZERO, ModelKit.Look.GLOSS)


## A cartridge with its lid off, to show the little board inside.
func _open_cartridge(kit: ModelKit) -> void:
	kit.box(Vector3(0.112, 0.008, 0.104), Vector3(0, 0.004, 0), "#5b4632", 0.003)
	for wall: Array in [[Vector3(0.004, 0.012, 0.104), Vector3(-0.054, 0.008, 0)], [Vector3(0.004, 0.012, 0.104), Vector3(0.054, 0.008, 0)],
			[Vector3(0.112, 0.012, 0.004), Vector3(0, 0.008, -0.05)]]:
		kit.box(wall[0], wall[1], "#5b4632")
	kit.box(Vector3(0.092, 0.002, 0.088), Vector3(0, 0.011, 0.006), "#1d6b3f")
	for x: float in [-0.022, 0.022]:
		kit.box(Vector3(0.016, 0.006, 0.044), Vector3(x, 0.015, -0.008), "#141416", 0.001)
		for i: int in 7:
			kit.box(Vector3(0.024, 0.002, 0.002), Vector3(x, 0.0135, -0.026 + i * 0.006), "#cfd6d4", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for i: int in 8:
		kit.box(Vector3(0.006, 0.0006, 0.012), Vector3(-0.035 + i * 0.01, 0.0123, 0.043), "#d8a93c", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for x: float in [0.0, 0.006]:
		kit.rod(0.0025, 0.008, Vector3(x, 0.016, 0.026), "#c98a3a", Vector3(0, 0, 90), ModelKit.Look.GLOSS, -1.0, 8)
	# Its lid lies beside it, label up.
	kit.box(Vector3(0.112, 0.006, 0.104), Vector3(0.14, 0.003, 0.004), "#5b4632", 0.0025, Vector3(0, -9, 0))
	kit.art("label/pretzel_panic", 0.07, Vector3(0.14, 0.0064, 0.006), Vector3(-90, -9, 0))
