extends Prop
## Beside the register: toothpicks that roll out one at a time, and a dish of mints.


func _ready() -> void:
	part(DinerCounterMesh.once("sweets", _build), Vector3.ZERO)
	handle("Take a toothpick", Vector3(0.08, 0.1, 0.09), Vector3(-0.06, 0.05, 0), func(player: Player) -> void:
		sound("diner_counter_click", Vector3(-0.06, 0.05, 0), -14.0, 1.5)
		var mesh := DinerCounterMesh.once("toothpick", func(made: DinerCounterMesh) -> void: made.cylinder(0.0011, 0.066, Vector3(0, 0.002, 0), "#e3c08a r0.8", Vector3(0, 0, 90), 6))
		var pick := DinerCounterMesh.item(&"diner_toothpick", "Toothpick", Vector3(0.07, 0.01, 0.01), mesh)
		pick.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.9, 0.3)), Vector3(0.09, -0.12, -0.3))
		pick.verb = "Look like Skip"
		pick.on_use = func(by: Player) -> void:
			Captions.say(by, "You lean on things and say nothing.", 3.0)
			Hands.of(by).discard()
		Hands.of(player).take(pick))
	handle("Take a mint", Vector3(0.12, 0.08, 0.12), Vector3(0.07, 0.04, 0), func(player: Player) -> void:
		sound("diner_counter_paper", Vector3(0.07, 0.05, 0), -14.0, 1.6)
		var mesh := DinerCounterMesh.once("mint", func(made: DinerCounterMesh) -> void: _mint(made, Vector3(0, 0.006, 0), 0))
		var mint := DinerCounterMesh.item(&"diner_mint", "Butter mint", Vector3(0.04, 0.02, 0.03), mesh)
		mint.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0)), Vector3(0.08, -0.12, -0.28))
		mint.verb = "Eat"
		mint.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "diner_bite", Vector3(0, -0.1, -0.2), -18.0, 1.5)
			Captions.say(by, "It melts before you can bite it.", 3.0)
			Hands.of(by).discard()
		Hands.of(player).take(mint))


static func _mint(mesh: DinerCounterMesh, at: Vector3, i: int) -> void:
	mesh.ball(Vector3(0.017, 0.011, 0.013), at, ["#f7e8b0 r0.5", "#f4bcc4 r0.5", "#bfe6d2 r0.5", "#fbf6ec r0.5"][i % 4], Vector3(0, i * 50, i * 17), 8)


static func _build(mesh: DinerCounterMesh) -> void:
	mesh.rounded(Vector3(0.062, 0.05, 0.05), 0.008, Vector3(-0.06, 0.026, 0), "chrome") # The toothpick box, with its roller
	mesh.box(Vector3(0.05, 0.02, 0.03), Vector3(-0.06, 0.056, -0.004), "#e3c08a r0.8")
	mesh.box(Vector3(0.056, 0.026, 0.036), Vector3(-0.06, 0.06, -0.004), "glass")
	mesh.cylinder(0.008, 0.07, Vector3(-0.06, 0.05, 0.026), "#c4202b r0.3", Vector3(0, 0, 90), 12)
	mesh.cylinder(0.001, 0.05, Vector3(-0.06, 0.058, 0.03), "#e3c08a r0.8", Vector3(0, 0, 90), 6)
	mesh.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.052, 0.024), Vector2(0.056, 0.032), Vector2(0.054, 0.033), Vector2(0.032, 0.009), Vector2(0, 0.007)], Vector3(0.07, 0, 0), "#2f9c95 r0.15", Vector3.ZERO, 24)
	for i: int in 22:
		var out := 0.038 * sqrt((i % 14 + 0.5) / 14.0)
		_mint(mesh, Vector3(0.07 + sin(i * 2.4) * out, 0.015 + out * 0.2 + (0.009 if i >= 14 else 0.0), cos(i * 2.4) * out), i)
	mesh.box(Vector3(0.05, 0.05, 0.002), Vector3(0.07, 0.05, -0.058), "#f3ead3 r0.6", Vector3(-10, 0, 0))
	mesh.label("mints", Vector2(0.048, 0.048), Vector3(0.07, 0.05, -0.0565), Vector3(-10, 0, 0))
