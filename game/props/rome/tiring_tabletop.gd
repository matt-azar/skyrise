class_name RomeTiringTabletop
## Small things on the company's tables.


static func item(what: String) -> ArrayMesh:
	var parts: Array = []
	match what:
		"tankard":
			parts = [[RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.052, 0), Vector2(0.054, 0.012), Vector2(0.046, 0.03), Vector2(0.041, 0.12), Vector2(0.044, 0.13), Vector2(0.038, 0.13), Vector2(0.036, 0.1), Vector2(0, 0.1)], 20), Vector3.ZERO, "#7f7c74"], [RomeTiringShapes.rod(0.036, 0.004), Vector3(0, 0.104, 0), "#9a5f22"], [RomeTiringShapes.bar([Vector3(0.042, 0.112, 0), Vector3(0.062, 0.117, 0), Vector3(0.076, 0.108, 0), Vector3(0.082, 0.092, 0), Vector3(0.082, 0.07, 0), Vector3(0.076, 0.05, 0), Vector3(0.064, 0.036, 0), Vector3(0.046, 0.031, 0)], 0.0065), Vector3.ZERO, "#6f6c65"], [RomeTiringShapes.ball(0.016, 0.022, 0.012, 8), Vector3(0.056, 0.128, 0), "#6f6c65"]]
			for band: Vector2 in [Vector2(0.0535, 0.014), Vector2(0.0462, 0.032), Vector2(0.0425, 0.092), Vector2(0.0425, 0.128)] as Array[Vector2]:
				parts.append([RomeTiringShapes.turned([Vector2(band.x - 0.001, 0), Vector2(band.x + 0.0022, 0.002), Vector2(band.x + 0.0022, 0.005), Vector2(band.x - 0.001, 0.007)], 24), Vector3(0, band.y - 0.0035, 0), "#a09c92"])
		"sweets":
			parts = [[RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.095, 0.035), Vector2(0.1, 0.045), Vector2(0.09, 0.04), Vector2(0, 0.018)], 22), Vector3.ZERO, "#6e4426"]]
			for i: int in 26:
				parts.append([RomeTiringShapes.ball(0.021, 0.017, 0.021, 8), Vector3(sin(i * 2.4) * 0.013 * sqrt(i), 0.036 + 0.012 * (i % 3) - 0.0004 * i, cos(i * 2.4) * 0.013 * sqrt(i)), ["#efe2cf", "#d98a94", "#efe2cf", "#c9b45a"][i % 4]])
		"puff":
			parts = [[RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.03), Vector2(0.05, 0.034), Vector2(0, 0.03)], 20), Vector3.ZERO, "#8d8a80"], [RomeTiringShapes.ball(0.07, 0.04, 0.07, 12), Vector3(0, 0.045, 0), "#efe6d6"], [RomeTiringShapes.rod(0.006, 0.05), Vector3(0, 0.08, 0), "#5a3418"]]
		"pots":
			for i: int in 5:
				var where := Vector3((i % 3 - 1) * 0.075, 0, (i / 3) * 0.07)
				parts.append([RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.02), Vector2(0.026, 0.036), Vector2(0.022, 0.036), Vector2(0, 0.026)], 14), where, "#b98a5c"])
				parts.append([RomeTiringShapes.rod(0.022, 0.004), where + Vector3(0, 0.031, 0), ["#8c1f22", "#e8dcc4", "#2a1c16", "#c06a4a", "#5a6f8a"][i]])
		"beard":
			parts = [[RomeTiringShapes.cloth([Vector2(0.03, 0.0), Vector2(0.075, 0.09), Vector2(0.09, 0.15), Vector2(0.07, 0.17)], Vector2(1, 0.4), 11, 0.2), RomeTiringShapes.at(0, 0.02, 0, Vector3(-68, 0, 0)), "#6b4a30"], [RomeTiringShapes.bar([Vector3(-0.09, 0.03, -0.12), Vector3(-0.12, 0.012, -0.03), Vector3(-0.06, 0.008, 0.06)], 0.002), Vector3.ZERO, "#efe2cf"]]
		"bell":
			parts = [[RomeTiringShapes.turned([Vector2(0.036, 0), Vector2(0.034, 0.006), Vector2(0.022, 0.03), Vector2(0.016, 0.045), Vector2(0, 0.05)], 16), Vector3.ZERO, "#b8923f"], [RomeTiringShapes.rod(0.007, 0.06, 0.01), Vector3(0, 0.08, 0), "#3b271a"]]
		"candle":
			parts = [[RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.06, 0.012), Vector2(0.05, 0.01), Vector2(0.014, 0.012), Vector2(0.016, 0.03), Vector2(0, 0.03)], 18), Vector3.ZERO, "#b8923f"], [RomeTiringShapes.rod(0.011, 0.1, 0.01), Vector3(0, 0.075, 0), "#efe6cc"]]
		"purse":
			parts = [[RomeTiringShapes.ball(0.11, 0.075, 0.09, 14), Vector3(0, 0.035, 0), "#5a3a22"], [RomeTiringShapes.cloth([Vector2(0.03, 0.06), Vector2(0.02, 0.075), Vector2(0.036, 0.1)], Vector2.ONE, 7, 0.2), Vector3.ZERO, "#5a3a22"]]
			for i: int in 9:
				parts.append([RomeTiringShapes.rod(0.011, 0.003, -1.0, 12), Vector3(0.09 + 0.02 * sin(i * 2.0), 0.002 + 0.003 * (i % 3), 0.03 * cos(i * 2.4)), "#a9a6a0"])
	return RomeTiringShapes.joined(parts)
