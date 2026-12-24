class_name Characters
## The heroes and villains of the games, as solid little models about 0.2 m tall.
## Each stands on the kit's `place`, facing +Z. The prize wall sells the same ones
## as soft toys.

const ALL: Array[String] = ["moth", "shade", "lamp", "keeper", "cat", "robot"]


static func build(kit: ModelKit, id: String) -> void:
	match id:
		"moth":
			moth(kit)
		"shade":
			shade(kit, "#4b3580")
		"lamp":
			lamp(kit)
		"keeper":
			keeper(kit)
		"cat":
			cat(kit, "#d9822b", "#f3e3c8")
		"robot":
			robot(kit, HomeSystems.TEAL)
		"pigeon":
			pigeon(kit)


static func title(id: String) -> String:
	return {"moth": "The Moth", "shade": "The Shade", "lamp": "The Last Lamp", "keeper": "The Pigeon Keeper", "cat": "The Bodega Cat",
			"robot": "The Tin Robot", "pigeon": "The Pigeon"}.get(id, id)


static func moth(kit: ModelKit) -> void:
	var fur := "#cdb58e"
	kit.ball(Vector3(0.062, 0.1, 0.056), Vector3(0, 0.068, 0), fur)
	for i: int in 4: # Bands on the belly.
		kit.ring(0.028 - i * 0.004, 0.0045, Vector3(0, 0.062 - i * 0.012, 0), "#8d6a44" if i % 2 == 0 else fur)
	for i: int in 9: # A ruff.
		var turn := TAU * i / 9.0
		kit.ball(Vector3(0.03, 0.022, 0.03), Vector3(cos(turn) * 0.022, 0.112, sin(turn) * 0.02), "#efe2c4", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	kit.ball(Vector3(0.056, 0.05, 0.05), Vector3(0, 0.139, 0.004), fur)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.024, 0.027, 0.018), Vector3(side * 0.017, 0.142, 0.021), "#120d18", Vector3.ZERO, ModelKit.Look.GLOSS)
		kit.ball(Vector3.ONE * 0.005, Vector3(side * 0.017 + 0.004, 0.148, 0.029), "#ffffff", Vector3.ZERO, ModelKit.Look.GLOW, 6)
		var feeler: Array[Vector3] = [Vector3(side * 0.012, 0.158, 0.006), Vector3(side * 0.024, 0.182, 0.012), Vector3(side * 0.046, 0.197, 0.016)]
		kit.tube(feeler, 0.0022, "#6d5030")
		for i: int in 6:
			var at := feeler[0].lerp(feeler[2], 0.35 + i * 0.13) + Vector3(0, 0.008 * sin(PI * (0.35 + i * 0.13)), 0)
			kit.box(Vector3(0.0016, 0.012, 0.0016), at, "#8d6a44", 0.0, Vector3(0, 0, side * 25))
		kit.rod(0.0045, 0.04, Vector3(side * 0.034, 0.085, 0.016), "#6d5030", Vector3(-35, 0, side * 38), ModelKit.Look.MATTE, 0.003, 6)
		kit.ball(Vector3(0.022, 0.024, 0.032), Vector3(side * 0.014, 0.012, 0.006), "#6d5030", Vector3.ZERO, ModelKit.Look.MATTE, 8)
		var top: Array[Vector2] = [Vector2(0, 0), Vector2(0.03, 0.05), Vector2(0.085, 0.076), Vector2(0.116, 0.07), Vector2(0.112, 0.035), Vector2(0.09, -0.004),
				Vector2(0.045, -0.022)]
		var low: Array[Vector2] = [Vector2(0, 0), Vector2(0.045, -0.012), Vector2(0.082, -0.022), Vector2(0.088, -0.052), Vector2(0.06, -0.076), Vector2(0.026, -0.058)]
		var turn := Vector3(0, side * -16, 0)
		_wing(kit, top, side, Vector3(0, 0.1, -0.016), turn, "#a7835a", "#7b5533")
		_wing(kit, low, side, Vector3(0, 0.09, -0.022), turn, "#b9966c", "#7b5533")
		var spot := Basis(Vector3.UP, deg_to_rad(side * -16))
		for eye: Array in [[Vector3(side * 0.076, 0.036, 0.0035), 0.0135], [Vector3(side * 0.058, -0.045, -0.0025), 0.01]]:
			var where: Vector3 = Vector3(0, 0.1, -0.016) + spot * (eye[0] as Vector3)
			kit.rod(eye[1], 0.002, where, "#f0d79a", Vector3(90, side * -16, 0), ModelKit.Look.MATTE, -1.0, 14)
			kit.rod(eye[1] * 0.62, 0.003, where, "#33203f", Vector3(90, side * -16, 0), ModelKit.Look.GLOSS, -1.0, 12)


static func _wing(kit: ModelKit, outline: Array[Vector2], side: float, at: Vector3, turn: Vector3, color: String, edge: String) -> void:
	var shape: Array[Vector2] = []
	var inner: Array[Vector2] = []
	var middle := Vector2.ZERO
	for point: Vector2 in outline:
		middle += point / outline.size()
	for point: Vector2 in outline:
		shape.append(point * Vector2(side, 1))
		inner.append(middle.lerp(point, 0.86) * Vector2(side, 1))
	kit.cut(shape, 0.004, at, edge, turn)
	kit.cut(inner, 0.0055, at, color, turn)


static func shade(kit: ModelKit, cloth: String) -> void:
	kit.lathe([Vector2(0.066, 0), Vector2(0.062, 0.012), Vector2(0.046, 0.05), Vector2(0.036, 0.095), Vector2(0.037, 0.122), Vector2(0.041, 0.146),
			Vector2(0.036, 0.17), Vector2(0.02, 0.189), Vector2(0.006, 0.204), Vector2(0, 0.206)], Vector3.ZERO, cloth)
	for i: int in 11: # A hem that has been dragged through the dark.
		var turn := TAU * i / 11.0
		kit.ball(Vector3(0.03, 0.036, 0.024), Vector3(sin(turn) * 0.056, 0.011, cos(turn) * 0.056), cloth, Vector3(0, rad_to_deg(turn), 0), ModelKit.Look.MATTE, 8)
	kit.ring(0.028, 0.007, Vector3(0, 0.148, 0.026), cloth, Vector3(80, 0, 0))
	kit.ball(Vector3(0.056, 0.057, 0.034), Vector3(0, 0.148, 0.026), "#07050c")
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.009, 0.013, 0.006), Vector3(side * 0.011, 0.15, 0.0415), "#9ff0ff", Vector3(0, 0, side * 14), ModelKit.Look.GLOW, 8)
		kit.rod(0.019, 0.07, Vector3(side * 0.044, 0.086, 0.022), cloth, Vector3(-48, 0, side * 24), ModelKit.Look.MATTE, 0.011, 12)
		for i: int in 3:
			kit.rod(0.0028, 0.022, Vector3(side * (0.052 + i * 0.006), 0.057, 0.052 - i * 0.003), "#cfc6da", Vector3(-28, 0, side * (8 + i * 9)), ModelKit.Look.MATTE, 0.0014, 6)


static func lamp(kit: ModelKit) -> void:
	var iron := "#23372f"
	kit.lathe([Vector2(0.044, 0), Vector2(0.044, 0.008), Vector2(0.034, 0.014), Vector2(0.03, 0.026), Vector2(0.014, 0.034), Vector2(0.01, 0.05), Vector2(0.0085, 0.098),
			Vector2(0.014, 0.103), Vector2(0.0085, 0.108), Vector2(0.021, 0.12)], Vector3.ZERO, iron, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.lathe([Vector2(0.018, 0), Vector2(0.03, 0.048), Vector2(0.028, 0.05)], Vector3(0, 0.12, 0), "#ffd98a", Vector3.ZERO, ModelKit.Look.GLOW, 6)
	for i: int in 6:
		var turn := TAU * i / 6.0
		kit.rod(0.0018, 0.053, Vector3(sin(turn) * 0.0245, 0.145, cos(turn) * 0.0245), iron, Vector3(13.5 * cos(turn), 0, -13.5 * sin(turn)), ModelKit.Look.GLOSS, -1.0, 5)
	kit.lathe([Vector2(0.036, 0), Vector2(0.036, 0.005), Vector2(0.02, 0.021), Vector2(0.008, 0.027), Vector2(0.009, 0.034), Vector2(0, 0.043)], Vector3(0, 0.169, 0), iron,
			Vector3.ZERO, ModelKit.Look.GLOSS, 6)
	for side: float in [-1.0, 1.0]: # It is awake.
		kit.ball(Vector3(0.007, 0.011, 0.004), Vector3(side * 0.008, 0.15, 0.024), "#4a2a10", Vector3.ZERO, ModelKit.Look.GLOSS, 8)
		kit.tube([Vector3(side * 0.009, 0.092, 0), Vector3(side * 0.03, 0.084, 0.004), Vector3(side * 0.041, 0.1, 0.01)], 0.0035, iron, ModelKit.Look.GLOSS)
		kit.ball(Vector3.ONE * 0.013, Vector3(side * 0.041, 0.103, 0.01), "#f0e8d0", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	kit.tube([Vector3(-0.006, 0.137, 0.0225), Vector3(0, 0.134, 0.0225), Vector3(0.006, 0.137, 0.0225)], 0.0012, "#4a2a10")


static func keeper(kit: ModelKit) -> void:
	var coat := "#3f5570"
	for side: float in [-1.0, 1.0]:
		kit.rod(0.0125, 0.05, Vector3(side * 0.015, 0.032, 0), "#3a3230", Vector3.ZERO, ModelKit.Look.MATTE, -1.0, 10)
		kit.ball(Vector3(0.026, 0.02, 0.042), Vector3(side * 0.016, 0.009, 0.007), "#5b3a22", Vector3.ZERO, ModelKit.Look.GLOSS, 10)
	kit.lathe([Vector2(0.043, 0), Vector2(0.038, 0.03), Vector2(0.034, 0.055), Vector2(0.036, 0.075), Vector2(0.026, 0.092), Vector2(0.012, 0.096)], Vector3(0, 0.038, 0), coat,
			Vector3.ZERO, ModelKit.Look.MATTE, 14, Vector2(1.0, 0.78))
	kit.box(Vector3(0.0035, 0.08, 0.003), Vector3(0, 0.08, 0.0295), "#26364a", 0.0, Vector3(-5, 0, 0))
	for i: int in 4:
		kit.ball(Vector3.ONE * 0.005, Vector3(0.007, 0.056 + i * 0.018, 0.031 - i * 0.0014), "#d8b23c", Vector3.ZERO, ModelKit.Look.METAL, 6)
	kit.ring(0.018, 0.007, Vector3(0, 0.134, 0.001), "#b0402c")
	kit.box(Vector3(0.012, 0.04, 0.005), Vector3(0.014, 0.114, 0.029), "#b0402c", 0.002, Vector3(-6, 0, 12))
	kit.ball(Vector3(0.042, 0.047, 0.042), Vector3(0, 0.159, 0.002), "#c98f68")
	kit.ball(Vector3(0.011, 0.01, 0.012), Vector3(0, 0.156, 0.024), "#b97a55", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.0048, 0.0065, 0.004), Vector3(side * 0.0085, 0.163, 0.0215), "#1b1410", Vector3.ZERO, ModelKit.Look.GLOSS, 6)
		kit.ball(Vector3(0.017, 0.008, 0.01), Vector3(side * 0.007, 0.149, 0.0225), "#d9d4c8", Vector3(0, 0, side * -16), ModelKit.Look.MATTE, 8)
	kit.ball(Vector3(0.053, 0.022, 0.056), Vector3(0, 0.18, 0), "#6d5a3c") # Flat cap.
	kit.ball(Vector3(0.04, 0.008, 0.032), Vector3(0, 0.174, 0.024), "#5b4a30", Vector3(10, 0, 0))
	# One hand out for a bird, one on the long pole.
	kit.rod(0.0125, 0.05, Vector3(-0.044, 0.105, 0.006), coat, Vector3(-14, 0, -64), ModelKit.Look.MATTE, 0.01, 10)
	kit.ball(Vector3.ONE * 0.017, Vector3(-0.069, 0.118, 0.012), "#c98f68", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	kit.rod(0.0125, 0.055, Vector3(0.042, 0.094, 0.01), coat, Vector3(-24, 0, 34), ModelKit.Look.MATTE, 0.01, 10)
	kit.ball(Vector3.ONE * 0.017, Vector3(0.057, 0.073, 0.022), "#c98f68", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	kit.rod(0.0028, 0.235, Vector3(0.058, 0.1175, 0.022), "#8a6a40", Vector3.ZERO, ModelKit.Look.MATTE, -1.0, 6)
	kit.cut([Vector2(0, 0), Vector2(0, 0.028), Vector2(0.034, 0.02), Vector2(0.022, 0.013), Vector2(0.034, 0.004)], 0.0015, Vector3(0.059, 0.204, 0.022), "#b0402c")
	var home := kit.place
	kit.place = home * Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 0.27), Vector3(-0.07, 0.126, 0.012))
	pigeon(kit)
	kit.place = home


static func pigeon(kit: ModelKit) -> void:
	kit.ball(Vector3(0.085, 0.088, 0.14), Vector3(0, 0.078, -0.012), "#8b94a6", Vector3(-24, 0, 0))
	kit.ball(Vector3(0.068, 0.07, 0.068), Vector3(0, 0.097, 0.03), "#6a7a8c")
	kit.ball(Vector3(0.05, 0.062, 0.046), Vector3(0, 0.126, 0.042), "#4d7f78", Vector3(12, 0, 0), ModelKit.Look.METAL)
	kit.ball(Vector3(0.048, 0.046, 0.05), Vector3(0, 0.158, 0.05), "#6f7c92")
	kit.rod(0.0065, 0.022, Vector3(0, 0.154, 0.082), "#33303a", Vector3(98, 0, 0), ModelKit.Look.MATTE, 0.0015, 8)
	kit.ball(Vector3(0.012, 0.007, 0.01), Vector3(0, 0.1585, 0.0745), "#e8e4da", Vector3.ZERO, ModelKit.Look.MATTE, 8)
	kit.box(Vector3(0.05, 0.007, 0.075), Vector3(0, 0.05, -0.105), "#5b6478", 0.003, Vector3(-18, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.007, 0.011, 0.011), Vector3(side * 0.0225, 0.163, 0.056), "#e06a2a", Vector3.ZERO, ModelKit.Look.GLOSS, 8)
		kit.ball(Vector3(0.004, 0.006, 0.006), Vector3(side * 0.0248, 0.163, 0.0565), "#120d10", Vector3.ZERO, ModelKit.Look.GLOSS, 6)
		kit.ball(Vector3(0.022, 0.064, 0.12), Vector3(side * 0.038, 0.082, -0.03), "#a4acbc", Vector3(-20, side * 4, 0))
		for i: int in 2:
			kit.box(Vector3(0.004, 0.03, 0.009), Vector3(side * 0.0478, 0.078, -0.045 - i * 0.022), "#3a3f4e", 0.0015, Vector3(-20, 0, 0))
		kit.rod(0.0035, 0.032, Vector3(side * 0.018, 0.02, 0.004), "#d0604a", Vector3.ZERO, ModelKit.Look.MATTE, -1.0, 6)
		for toe: float in [-28.0, 0.0, 28.0]:
			kit.box(Vector3(0.005, 0.004, 0.024), Vector3(side * 0.018 + sin(deg_to_rad(toe)) * 0.011, 0.003, 0.004 + cos(deg_to_rad(toe)) * 0.011), "#d0604a", 0.0015, Vector3(0, toe, 0))


static func cat(kit: ModelKit, coat: String, bib: String) -> void:
	kit.ball(Vector3(0.088, 0.1, 0.1), Vector3(0, 0.052, -0.012), coat)
	kit.ball(Vector3(0.066, 0.094, 0.068), Vector3(0, 0.088, 0.008), coat, Vector3(-8, 0, 0))
	kit.ball(Vector3(0.042, 0.068, 0.03), Vector3(0, 0.082, 0.03), bib, Vector3(-10, 0, 0))
	kit.ball(Vector3(0.074, 0.062, 0.062), Vector3(0, 0.153, 0.014), coat)
	kit.ball(Vector3(0.032, 0.022, 0.022), Vector3(0, 0.141, 0.039), bib)
	kit.ball(Vector3(0.008, 0.006, 0.006), Vector3(0, 0.147, 0.0495), "#d77a78", Vector3.ZERO, ModelKit.Look.GLOSS, 8)
	for side: float in [-1.0, 1.0]:
		kit.cut([Vector2(-0.015, 0), Vector2(0.015, 0), Vector2(side * 0.006, 0.032)], 0.009, Vector3(side * 0.023, 0.172, 0.01), coat, Vector3(0, 0, side * -10))
		kit.cut([Vector2(-0.009, 0), Vector2(0.009, 0), Vector2(side * 0.0045, 0.021)], 0.002, Vector3(side * 0.023, 0.175, 0.0155), "#e4a8a0", Vector3(0, 0, side * -10))
		kit.ball(Vector3(0.013, 0.012, 0.007), Vector3(side * 0.017, 0.158, 0.0405), "#cfe06a", Vector3.ZERO, ModelKit.Look.GLOSS, 10)
		kit.ball(Vector3(0.0032, 0.0105, 0.004), Vector3(side * 0.0172, 0.158, 0.043), "#120d08", Vector3.ZERO, ModelKit.Look.GLOSS, 6)
		kit.rod(0.0125, 0.075, Vector3(side * 0.018, 0.038, 0.034), coat, Vector3(4, 0, 0), ModelKit.Look.MATTE, 0.014, 10)
		kit.ball(Vector3(0.027, 0.018, 0.034), Vector3(side * 0.018, 0.009, 0.042), bib, Vector3.ZERO, ModelKit.Look.MATTE, 10)
		kit.ball(Vector3(0.034, 0.05, 0.06), Vector3(side * 0.036, 0.03, -0.006), coat)
		for i: int in 2:
			kit.rod(0.0006, 0.036, Vector3(side * 0.031, 0.143 - i * 0.005, 0.04), "#f6f2e8", Vector3(0, side * -14, 84 + side * (i * 10 - 4)), ModelKit.Look.MATTE, -1.0, 4)
	for i: int in 3: # Stripes over the head and back.
		kit.box(Vector3(0.006, 0.004, 0.024), Vector3((i - 1) * 0.013, 0.1825 - absf(i - 1) * 0.0022, 0.012), "#9c4f16", 0.0018, Vector3(16, 0, (1 - i) * 14))
		kit.ring(0.033 + i * 0.004, 0.0035, Vector3(0, 0.112 - i * 0.02, -0.004 - i * 0.003), "#b9641d", Vector3(-10, 0, 0))
	kit.cable([Vector3(0.02, 0.012, -0.05), Vector3(0.062, 0.012, -0.03), Vector3(0.068, 0.013, 0.02), Vector3(0.05, 0.014, 0.05)], 0.0095, coat)
	kit.ring(0.03, 0.0036, Vector3(0, 0.126, 0.008), "#b0302a", Vector3(-6, 0, 0), ModelKit.Look.GLOSS)
	kit.ball(Vector3.ONE * 0.011, Vector3(0, 0.12, 0.039), "#e8c04a", Vector3.ZERO, ModelKit.Look.METAL, 8)


static func robot(kit: ModelKit, tin: String) -> void:
	var dark := "#26403f"
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.034, 0.016, 0.052), Vector3(side * 0.022, 0.008, 0.005), dark, 0.005, Vector3.ZERO, ModelKit.Look.GLOSS)
		kit.rod(0.0095, 0.034, Vector3(side * 0.022, 0.03, 0), "#aeb7b6", Vector3.ZERO, ModelKit.Look.METAL, -1.0, 10)
		for i: int in 3:
			kit.ring(0.0095, 0.0024, Vector3(side * 0.022, 0.022 + i * 0.008, 0), "#7d8786", Vector3.ZERO, ModelKit.Look.METAL)
		kit.ball(Vector3.ONE * 0.026, Vector3(side * 0.05, 0.103, 0), "#aeb7b6", Vector3.ZERO, ModelKit.Look.METAL, 10)
		kit.cable([Vector3(side * 0.053, 0.1, 0), Vector3(side * 0.066, 0.078, 0.004), Vector3(side * 0.06, 0.055, 0.016)], 0.0065, "#7d8786", ModelKit.Look.METAL)
		kit.rod(0.0115, 0.012, Vector3(side * 0.059, 0.05, 0.018), HomeSystems.ORANGE, Vector3(-20, 0, 0), ModelKit.Look.GLOSS, -1.0, 12)
		for claw: float in [-1.0, 1.0]:
			kit.box(Vector3(0.005, 0.018, 0.008), Vector3(side * 0.059 + claw * 0.007, 0.036, 0.0225), "#aeb7b6", 0.0018, Vector3(-20, 0, claw * -10), ModelKit.Look.METAL)
	kit.lathe([Vector2(0.036, 0), Vector2(0.043, 0.006), Vector2(0.045, 0.036), Vector2(0.041, 0.068), Vector2(0.03, 0.076), Vector2(0, 0.078)], Vector3(0, 0.046, 0), tin,
			Vector3.ZERO, ModelKit.Look.GLOSS, 20, Vector2(1.0, 0.82))
	kit.ring(0.041, 0.0025, Vector3(0, 0.055, 0), dark, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.044, 0.034, 0.006), Vector3(0, 0.09, 0.0355), "#d8d2be", 0.002, Vector3(-3, 0, 0))
	kit.rod(0.0095, 0.003, Vector3(-0.0105, 0.092, 0.039), "#1a1f20", Vector3(87, 0, 0), ModelKit.Look.GLOSS, -1.0, 14)
	kit.box(Vector3(0.0014, 0.009, 0.001), Vector3(-0.0085, 0.095, 0.041), "#ff5a30", 0.0, Vector3(0, 0, -35), ModelKit.Look.GLOW)
	for i: int in 3:
		kit.ball(Vector3.ONE * 0.0058, Vector3(0.007 + i * 0.0068, 0.099, 0.0385), ["#ff5a30", "#ffc24a", "#7dffb0"][i], Vector3.ZERO, ModelKit.Look.GLOW, 6)
		kit.box(Vector3(0.02, 0.0018, 0.001), Vector3(0.0125, 0.0905 - i * 0.0042, 0.0385), "#3a4644")
	kit.rod(0.017, 0.01, Vector3(0, 0.127, 0), "#7d8786", Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(0.066, 0.046, 0.05), Vector3(0, 0.154, 0), tin, 0.013, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.052, 0.022, 0.004), Vector3(0, 0.159, 0.0245), "#141a1b", 0.0018, Vector3.ZERO, ModelKit.Look.GLOSS)
	for side: float in [-1.0, 1.0]:
		kit.rod(0.0078, 0.004, Vector3(side * 0.0125, 0.159, 0.0268), "#ffcf7a", Vector3(90, 0, 0), ModelKit.Look.GLOW, -1.0, 14)
		kit.rod(0.0085, 0.009, Vector3(side * 0.036, 0.154, 0), HomeSystems.ORANGE, Vector3(0, 0, 90), ModelKit.Look.GLOSS, -1.0, 12)
	for i: int in 5:
		kit.box(Vector3(0.004, 0.006, 0.002), Vector3((i - 2) * 0.0066, 0.1395, 0.0248), "#d8d2be")
	kit.rod(0.0018, 0.026, Vector3(0, 0.189, 0), "#aeb7b6", Vector3.ZERO, ModelKit.Look.METAL, -1.0, 6)
	kit.ball(Vector3.ONE * 0.01, Vector3(0, 0.204, 0), "#ff5a30", Vector3.ZERO, ModelKit.Look.GLOW, 8)
