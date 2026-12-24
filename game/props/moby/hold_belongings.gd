class_name MobyHoldBelongings
## Small things that sailors keep. put() adds one to a kit, standing on `at`.


static func put(kit: MobyHoldKit, kind: String, at: Vector3, turn := 0.0, color := "") -> void:
	kit.from(Transform3D(Basis(Vector3.UP, turn), at))
	match kind:
		"jar":
			kit.turned([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.052, 0.03)], Vector3.ZERO, "#8a3a22", Vector3.UP, 16)
			kit.turned([Vector2(0.052, 0.03), Vector2(0.053, 0.055)], Vector3.ZERO, "#cfc4ac", Vector3.UP, 16)
			kit.turned([Vector2(0.053, 0.055), Vector2(0.05, 0.085)], Vector3.ZERO, "#2a2624", Vector3.UP, 16)
			kit.turned([Vector2(0.05, 0.085), Vector2(0.034, 0.105), Vector2(0.036, 0.118), Vector2(0, 0.12)], Vector3.ZERO, "clay_red", Vector3.UP, 16)
		"pipe":
			kit.rod([Vector3(-0.09, 0.012, 0), Vector3(0.02, 0.009, 0), Vector3(0.05, 0.014, 0)], 0.0035, "clay", 6)
			kit.turned([Vector2(0, 0), Vector2(0.009, 0.004), Vector2(0.012, 0.022), Vector2(0.0095, 0.034), Vector2(0.007, 0.03), Vector2(0, 0.02)], Vector3(0.056, 0.008, 0), "clay", Vector3(0.25, 1, 0), 10)
		"whale":
			kit.ball(Vector3(0.12, 0.045, 0.04), Vector3(0, 0.022, 0), "war_wood", 12)
			kit.box(Vector3(0.05, 0.018, 0.012), Vector3(0.07, 0.026, 0), "war_wood", 0.004, Vector3(0, 0, 14))
			kit.box(Vector3(0.018, 0.008, 0.06), Vector3(0.095, 0.036, 0), "war_wood", 0.003)
			kit.ball(Vector3(0.006, 0.006, 0.044), Vector3(-0.03, 0.024, 0), "bone", 6)
		"blanket", "cloth":
			for i: int in 3:
				kit.box(Vector3(0.23 - i * 0.008, 0.032, 0.3 - i * 0.012), Vector3(sin(i * 2.0) * 0.004, 0.016 + i * 0.03, 0), color if color != "" else "wool", 0.014, Vector3(0, i * 2.0 - 2.0, 0))
		"hoop":
			_ring(kit, 0.036, 0.0045, Vector3(0, 0.005, 0), "gold")
		"razor":
			kit.box(Vector3(0.13, 0.014, 0.018), Vector3(0, 0.007, 0), "bone", 0.005)
			kit.box(Vector3(0.09, 0.003, 0.02), Vector3(0.09, 0.008, 0.012), "steel", 0.0, Vector3(0, 40, 0))
		"bag":
			var look := color if color != "" else "canvas"
			kit.ball(Vector3(0.3, 0.16, 0.27), Vector3(0, 0.07, 0), look, 14)
			kit.ball(Vector3(0.13, 0.1, 0.13), Vector3(0.12, 0.12, 0.03), look, 10)
			kit.rod([Vector3(0.1, 0.16, 0.09), Vector3(0.18, 0.15, 0.03), Vector3(0.13, 0.17, -0.03)], 0.005, "rope", 5)
		"comb":
			kit.box(Vector3(0.1, 0.007, 0.018), Vector3(0, 0.004, -0.014), "bone", 0.003)
			for i: int in 11:
				kit.box(Vector3(0.004, 0.004, 0.032), Vector3(-0.045 + i * 0.009, 0.004, 0.008), "bone")
		"book":
			kit.box(Vector3(0.12, 0.028, 0.17), Vector3(0, 0.015, 0), "paper")
			for y: float in [0.002, 0.03]:
				kit.box(Vector3(0.13, 0.004, 0.18), Vector3(0, y, 0), "leather")
			kit.box(Vector3(0.006, 0.032, 0.18), Vector3(-0.063, 0.016, 0), "leather", 0.002)
		"inkwell":
			kit.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.03), Vector2(0.014, 0.042), Vector2(0.016, 0.05), Vector2(0, 0.05)], Vector3.ZERO, "glass", Vector3.UP, 12)
			kit.rod([Vector3(0, 0.045, 0), Vector3(0.05, 0.16, 0.02)], 0.002, "bone", 5)
			kit.box(Vector3(0.03, 0.1, 0.002), Vector3(0.045, 0.13, 0.018), "linen", 0.0, Vector3(0, 0, -23))
		"papers":
			for i: int in 4:
				kit.box(Vector3(0.15, 0.003, 0.2), Vector3(0, 0.003 + i * 0.0035, 0), "paper", 0.0, Vector3(0, i * 7.0 - 9.0, 0))
		"jinglers":
			kit.box(Vector3(0.1, 0.002, 0.09), Vector3(0, 0.002, 0), "paper", 0.0, Vector3(0, 20, 0))
			for i: int in 5:
				_disc(kit, 0.013, 0.003, Vector3(cos(i * 1.3) * 0.022, 0.006 + i * 0.001, sin(i * 1.3) * 0.02), "brass")
		"buttons":
			for i: int in 7:
				_disc(kit, 0.007 + 0.002 * (i % 3), 0.003, Vector3(cos(i * 2.4) * 0.012 * sqrt(i), 0.002, sin(i * 2.4) * 0.012 * sqrt(i)), ["bone", "brass", "ink", "pewter"][i % 4])
		"star":
			var outline: Array[Vector2] = []
			for i: int in 10:
				outline.append(Vector2.from_angle(TAU * i / 10.0) * (0.035 if i % 2 == 0 else 0.015))
			kit.plate(outline, 0.002, Vector3(0, 0.003, 0), "tin", Vector3(-90, 0, 0))
		"button":
			_disc(kit, 0.021, 0.006, Vector3.ZERO, "brass")
			_disc(kit, 0.016, 0.009, Vector3.ZERO, "gold")
		"pencil":
			kit.rod([Vector3(-0.05, 0.004, 0), Vector3(0.04, 0.004, 0)], 0.0036, "#7a5a22", 6)
			kit.rod([Vector3(0.04, 0.004, 0), Vector3(0.05, 0.004, 0)], 0.002, "ink", 5)
		"mittens":
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.085, 0.026, 0.12), Vector3(side * 0.055, 0.014, 0), color if color != "" else "wool", 0.012, Vector3(0, side * 9, 0))
				kit.box(Vector3(0.075, 0.03, 0.05), Vector3(side * 0.062, 0.016, 0.08), "wool", 0.012, Vector3(0, side * 9, 0))
				kit.box(Vector3(0.03, 0.022, 0.05), Vector3(side * 0.005, 0.014, 0.01), color if color != "" else "wool", 0.01, Vector3(0, side * 34, 0))
		"cat":
			kit.ball(Vector3(0.05, 0.075, 0.055), Vector3(0, 0.036, 0), "oak", 10)
			kit.ball(Vector3(0.042, 0.038, 0.04), Vector3(0, 0.088, 0.008), "oak", 10)
			for side: float in [-1.0, 1.0]:
				kit.turned([Vector2(0.008, 0), Vector2(0, 0.018)], Vector3(side * 0.012, 0.1, 0.006), "oak", Vector3.UP, 5)
				kit.ball(Vector3(0.005, 0.005, 0.004), Vector3(side * 0.009, 0.092, 0.027), "ink", 5)
		"net":
			for i: int in 6:
				kit.rod([Vector3(-0.09, 0.02 + 0.008 * (i % 3), -0.06 + i * 0.024), Vector3(0, 0.035, -0.05 + i * 0.02), Vector3(0.09, 0.018, -0.06 + i * 0.024)], 0.003, "tarred", 4)
				kit.rod([Vector3(-0.08 + i * 0.03, 0.02, -0.08), Vector3(-0.07 + i * 0.03, 0.036, 0), Vector3(-0.08 + i * 0.03, 0.02, 0.08)], 0.003, "tarred", 4)
			kit.box(Vector3(0.15, 0.005, 0.018), Vector3(0.0, 0.046, 0.02), "bone", 0.002, Vector3(0, 30, 0))
		"bottle", "flask":
			kit.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.09), Vector2(0.012, 0.12), Vector2(0.012, 0.155), Vector2(0.015, 0.16), Vector2(0, 0.162)], Vector3(-0.07, 0.032, 0), "glass" if kind == "bottle" else "leather", Vector3.RIGHT, 12)
			kit.turned([Vector2(0.009, 0), Vector2(0.01, 0.02), Vector2(0, 0.021)], Vector3(0.088, 0.032, 0), "pine", Vector3.RIGHT, 8)
		"spoon":
			kit.rod([Vector3(-0.06, 0.004, 0), Vector3(0.03, 0.006, 0)], 0.003, "pewter", 6)
			kit.ball(Vector3(0.045, 0.01, 0.028), Vector3(0.05, 0.006, 0), "pewter", 10)
		"song":
			for i: int in 3:
				kit.box(Vector3(0.16, 0.002, 0.22), Vector3(0, 0.003 + i * 0.003, 0), "paper", 0.0, Vector3(0, i * 9.0 - 6.0, 0))
			for i: int in 7:
				kit.box(Vector3(0.1, 0.001, 0.004), Vector3(0.0, 0.0105, -0.07 + i * 0.022), "ink", 0.0, Vector3(0, 12, 0))
		"shoes", "shoes_new", "pumps":
			var leather := "new_wood" if kind == "shoes" else "boot" if kind == "pumps" else "leather"
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.078, 0.014, 0.25), Vector3(side * 0.05, 0.007, 0), "pine" if kind == "shoes_new" else leather, 0.006)
				kit.ball(Vector3(0.084, 0.085, 0.15), Vector3(side * 0.05, 0.032, 0.055), leather, 12)
				kit.box(Vector3(0.074, 0.06, 0.11), Vector3(side * 0.05, 0.04, -0.06), leather, 0.02)
				kit.box(Vector3(0.05, 0.004, 0.08), Vector3(side * 0.05, 0.0715, -0.06), "dark", 0.002)
				if kind == "pumps":
					kit.box(Vector3(0.03, 0.006, 0.022), Vector3(side * 0.05, 0.07, 0.05), "gold", 0.002, Vector3(20, 0, 0))
		"bulb":
			kit.box(Vector3(0.16, 0.04, 0.07), Vector3(-0.04, 0.02, 0), "linen", 0.018)
			kit.turned([Vector2(0.006, 0), Vector2(0.022, 0.01), Vector2(0.026, 0.028), Vector2(0.008, 0.052), Vector2(0, 0.056)], Vector3(0.03, 0.028, 0), "#7a4a2a", Vector3(1, 0.5, 0), 12)
			kit.turned([Vector2(0.007, 0), Vector2(0.006, 0.02), Vector2(0, 0.045)], Vector3(0.074, 0.05, 0), "leaf", Vector3(0.7, 1, 0), 7)
		"tub":
			kit.turned([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.068, 0.09), Vector2(0.06, 0.09), Vector2(0.056, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "pine", Vector3.UP, 14)
			_ring(kit, 0.066, 0.003, Vector3(0, 0.06, 0), "iron")
			kit.ball(Vector3(0.1, 0.02, 0.1), Vector3(0, 0.07, 0), "#c9b060", 10)
		"ribbon":
			kit.rod([Vector3(-0.07, 0.004, 0), Vector3(-0.02, 0.01, 0.03), Vector3(0.02, 0.004, -0.02), Vector3(0.06, 0.012, 0.02), Vector3(0.09, 0.004, 0)], 0.006, "#8a2f3a", 4)
		"skates":
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.026, 0.02, 0.2), Vector3(side * 0.035, 0.012, 0), "bone", 0.007, Vector3(0, side * 4, 0))
				kit.rod([Vector3(side * 0.035, 0.02, 0.07), Vector3(side * 0.05, 0.035, 0.05), Vector3(side * 0.02, 0.03, 0.04)], 0.004, "leather", 5)
		"wool":
			for i: int in 3:
				kit.ball(Vector3.ONE * (0.07 - i * 0.008), Vector3(i * 0.055 - 0.05, 0.034 - i * 0.004, (i % 2) * 0.05), ["wool", "#4a5a66", "canvas"][i], 10)
		"broom":
			kit.rod([Vector3(-0.32, 0.03, 0), Vector3(0.12, 0.03, 0)], 0.012, "pine", 7)
			kit.turned([Vector2(0.014, 0), Vector2(0.03, 0.05), Vector2(0.052, 0.18), Vector2(0, 0.17)], Vector3(0.11, 0.05, 0), "straw", Vector3(1, -0.05, 0), 9)
			_ring_x(kit, 0.022, 0.005, Vector3(0.135, 0.05, 0), "#8a2f3a")
		"cap":
			kit.ball(Vector3(0.17, 0.08, 0.17), Vector3(0, 0.035, 0), "red", 12)
			kit.rod([Vector3(0.04, 0.06, 0.02), Vector3(0.09, 0.03, 0.06)], 0.004, "ink", 5)
			kit.ball(Vector3(0.022, 0.03, 0.022), Vector3(0.095, 0.018, 0.064), "ink", 7)
		"knight":
			kit.box(Vector3(0.05, 0.03, 0.075), Vector3(0, 0.018, 0), "tin", 0.01)
			kit.ball(Vector3(0.036, 0.036, 0.04), Vector3(0, 0.022, -0.056), "brass", 9)
			kit.box(Vector3(0.006, 0.03, 0.03), Vector3(0, 0.04, -0.066), "red")
			for side: float in [-1.0, 1.0]:
				kit.rod([Vector3(side * 0.026, 0.02, -0.03), Vector3(side * 0.05, 0.012, 0.0), Vector3(side * 0.045, 0.01, 0.035)], 0.007, "tin", 6)
				kit.rod([Vector3(side * 0.012, 0.016, 0.036), Vector3(side * 0.017, 0.01, 0.1)], 0.009, "tin", 6)
			kit.rod([Vector3(0.045, 0.012, 0.035), Vector3(0.09, 0.008, -0.03)], 0.002, "steel", 4)
		"lemon":
			kit.ball(Vector3(0.05, 0.04, 0.04), Vector3(0, 0.02, 0), "lemon", 10)
			kit.ball(Vector3(0.012, 0.01, 0.01), Vector3(0.026, 0.02, 0), "lemon", 6)
		"corn":
			kit.turned([Vector2(0.008, 0), Vector2(0.022, 0.03), Vector2(0.02, 0.1), Vector2(0.006, 0.15), Vector2(0, 0.152)], Vector3(-0.07, 0.022, 0), "#b8862c", Vector3.RIGHT, 9)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.09, 0.004, 0.04), Vector3(-0.05, 0.012, side * 0.024), "straw", 0.0, Vector3(side * 30, side * 12, 0))
		"hoe":
			kit.box(Vector3(0.14, 0.006, 0.09), Vector3(0, 0.02, 0), "rust", 0.002, Vector3(8, 0, 6))
			kit.rod([Vector3(0, 0.03, -0.03), Vector3(-0.05, 0.05, -0.06)], 0.009, "iron", 6)
		"pumice":
			kit.ball(Vector3(0.075, 0.05, 0.06), Vector3(0, 0.025, 0), "#8e8b84", 8)
			for i: int in 8:
				kit.ball(Vector3.ONE * 0.008, Vector3(cos(i * 2.4) * 0.03, 0.028 + sin(i * 1.7) * 0.014, sin(i * 2.4) * 0.024), "#3f3d39", 5)
		"abacus":
			for z: float in [-0.06, 0.02, 0.06]:
				kit.box(Vector3(0.22, 0.016, 0.01), Vector3(0, 0.012, z), "war_wood")
			for x: float in [-0.11, 0.11]:
				kit.box(Vector3(0.01, 0.016, 0.13), Vector3(x, 0.012, 0), "war_wood")
			for i: int in 9:
				var x := -0.09 + i * 0.0225
				kit.rod([Vector3(x, 0.012, -0.06), Vector3(x, 0.012, 0.06)], 0.0012, "brass", 4)
				for j: int in 4:
					kit.ball(Vector3(0.018, 0.013, 0.009), Vector3(x, 0.012, [-0.045, 0.031, 0.041, 0.051][j] - (0.008 if (i * 3 + j) % 4 == 0 else 0.0)), "leather", 6)
		"tin":
			kit.box(Vector3(0.09, 0.11, 0.09), Vector3(0, 0.055, 0), "#2f3d36", 0.006)
			kit.box(Vector3(0.05, 0.05, 0.092), Vector3(0, 0.055, 0), "gold")
			kit.turned([Vector2(0.024, 0), Vector2(0.024, 0.016), Vector2(0, 0.018)], Vector3(0, 0.11, 0), "tin", Vector3.UP, 12)
		"cup":
			kit.turned([Vector2(0, 0.004), Vector2(0.016, 0.0), Vector2(0.018, 0.005), Vector2(0.034, 0.04), Vector2(0.031, 0.04), Vector2(0.015, 0.008), Vector2(0, 0.008)], Vector3.ZERO, "#a9b3ae", Vector3.UP, 14)
		"brush":
			kit.rod([Vector3(-0.08, 0.006, 0), Vector3(0.05, 0.006, 0)], 0.004, "straw", 6)
			kit.turned([Vector2(0.005, 0), Vector2(0.007, 0.012), Vector2(0, 0.032)], Vector3(0.05, 0.006, 0), "ink", Vector3.RIGHT, 7)
		"lota":
			kit.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.006), Vector2(0.052, 0.035), Vector2(0.05, 0.062), Vector2(0.026, 0.084), Vector2(0.026, 0.092), Vector2(0.042, 0.106), Vector2(0.038, 0.106), Vector2(0.022, 0.092)], Vector3.ZERO, "brass", Vector3.UP, 18)
			_disc(kit, 0.023, 0.002, Vector3(0, 0.085, 0), "#31414a")
		"beads":
			for i: int in 22:
				var angle := TAU * i / 22.0
				kit.ball(Vector3.ONE * 0.012, Vector3(cos(angle) * 0.05, 0.006, sin(angle) * 0.03 * (1.0 + 0.3 * sin(angle * 2.0))), ["#8a2f2a", "#2f5a62", "gold"][i % 3], 6)
		"mat":
			kit.turned([Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.07, 0.56), Vector2(0, 0.56)], Vector3(-0.28, 0.068, -0.02), "straw", Vector3.RIGHT, 12)
			for i: int in 14:
				_ring_x(kit, 0.0705, 0.0018, Vector3(-0.26 + i * 0.04, 0.068, -0.02), "#6e6a3a" if i % 3 == 0 else "#7a6638")
			for x: float in [-0.14, 0.14]:
				_ring_x(kit, 0.0725, 0.004, Vector3(x, 0.068, -0.02), "rope")
		"shell":
			kit.ball(Vector3(0.07, 0.036, 0.05), Vector3(0, 0.018, 0), "#b9906a", 12)
			kit.ball(Vector3(0.05, 0.008, 0.012), Vector3(0, 0.034, 0), "#4a2f22", 8)
		"tile":
			kit.box(Vector3(0.12, 0.012, 0.12), Vector3(0, 0.007, 0), "#d4d2c6", 0.002)
			for i: int in 4:
				kit.box(Vector3(0.05, 0.002, 0.012), Vector3(cos(i * PI / 2) * 0.028, 0.0135, sin(i * PI / 2) * 0.028), "#2f4f86", 0.0, Vector3(0, -i * 90.0, 0))
				kit.box(Vector3(0.022, 0.002, 0.022), Vector3(cos(i * PI / 2 + PI / 4) * 0.062, 0.0135, sin(i * PI / 2 + PI / 4) * 0.062), "#2f4f86", 0.0, Vector3(0, 45, 0))
			_disc(kit, 0.016, 0.002, Vector3(0, 0.013, 0), "#2f4f86")
		"fish_tin":
			kit.box(Vector3(0.11, 0.028, 0.07), Vector3(0, 0.014, 0), "tin", 0.01)
			for i: int in 4:
				kit.ball(Vector3(0.09, 0.012, 0.015), Vector3(0, 0.029, -0.022 + i * 0.015), "steel", 7)
		"amber":
			kit.ball(Vector3(0.04, 0.026, 0.032), Vector3(0, 0.013, 0), "#a85f18", 10)
			kit.box(Vector3(0.004, 0.002, 0.007), Vector3(0.002, 0.027, 0), "ink")
		"knife":
			kit.plate([Vector2(0, 0), Vector2(0.12, 0.004), Vector2(0.15, 0.016), Vector2(0.11, 0.024), Vector2(0, 0.022)], 0.003, Vector3(0, 0.004, 0.01), "steel", Vector3(-90, 0, 0))
			kit.box(Vector3(0.1, 0.016, 0.026), Vector3(-0.05, 0.008, 0), "bone", 0.006)
			kit.box(Vector3(0.05, 0.002, 0.03), Vector3(-0.1, 0.003, 0.03), "paper", 0.0, Vector3(0, 30, 0))
		"ball":
			kit.ball(Vector3.ONE * 0.072, Vector3(0, 0.036, 0), "#6a2420", 14)
			_ring(kit, 0.0362, 0.0014, Vector3(0, 0.036, 0), "linen")
		"fan":
			for i: int in 11:
				var angle := deg_to_rad(20 + i * 14)
				kit.box(Vector3(0.09, 0.002, 0.017), Vector3(cos(angle) * 0.075, 0.004 + i * 0.0004, 0.03 - sin(angle) * 0.075), "#a5462f" if i % 2 == 0 else "#c0a060", 0.0, Vector3(0, rad_to_deg(angle), 0))
				kit.box(Vector3(0.06, 0.003, 0.004), Vector3(cos(angle) * 0.02, 0.003, 0.03 - sin(angle) * 0.02), "bone", 0.0, Vector3(0, rad_to_deg(angle), 0))
		"sheath":
			kit.box(Vector3(0.16, 0.012, 0.03), Vector3(0, 0.006, 0), "leather", 0.005)
			kit.box(Vector3(0.02, 0.014, 0.032), Vector3(-0.075, 0.007, 0), "brass", 0.004)
		"cards":
			kit.box(Vector3(0.06, 0.014, 0.09), Vector3(0, 0.007, 0), "paper", 0.002)
			for i: int in 3:
				kit.box(Vector3(0.06, 0.0012, 0.09), Vector3(0.05 + i * 0.022, 0.002 + i * 0.0014, 0.01), "paper", 0.0, Vector3(0, -12.0 - i * 13, 0))
			kit.box(Vector3(0.02, 0.001, 0.02), Vector3(0.1, 0.006, 0.01), "red", 0.0, Vector3(0, 8, 0))
		"shirt":
			kit.box(Vector3(0.24, 0.035, 0.3), Vector3(0, 0.018, 0), "linen", 0.014)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.07, 0.014, 0.03), Vector3(side * 0.03, 0.038, -0.11), "linen", 0.005, Vector3(0, side * 24, 0))
			for i: int in 4:
				kit.ball(Vector3(0.008, 0.004, 0.008), Vector3(0, 0.037, -0.07 + i * 0.05), "bone", 6)
		"whistle":
			kit.rod([Vector3(-0.13, 0.008, 0), Vector3(0.13, 0.008, 0)], 0.007, "tin", 9)
			for i: int in 6:
				_disc(kit, 0.003, 0.0004, Vector3(-0.0 + i * 0.018, 0.0149, 0), "dark")
			kit.box(Vector3(0.025, 0.012, 0.013), Vector3(-0.125, 0.009, 0), "dark_oak", 0.004)
		"lock_key":
			kit.rod([Vector3(-0.13, 0.012, 0), Vector3(0.11, 0.012, 0)], 0.009, "iron", 7)
			kit.box(Vector3(0.03, 0.02, 0.03), Vector3(0.12, 0.012, 0), "iron", 0.004)
			kit.rod([Vector3(-0.13, 0.012, 0), Vector3(-0.13, 0.012, 0.09)], 0.009, "rust", 7)
		"biscuit":
			_disc(kit, 0.052, 0.012, Vector3.ZERO, "bread")
			for i: int in 9:
				kit.ball(Vector3.ONE * 0.005, Vector3(cos(i * 2.4) * 0.011 * sqrt(i) * 1.1, 0.0125, sin(i * 2.4) * 0.011 * sqrt(i) * 1.1), "#5a4224", 5)
		_:
			push_error("No belonging called " + kind)
	kit.from(Transform3D.IDENTITY)


static func _ring(kit: MobyHoldKit, radius: float, thick: float, at: Vector3, look: String) -> void:
	var path: Array[Vector3] = []
	for i: int in 21:
		path.append(at + Vector3(cos(TAU * i / 20.0) * radius, 0, sin(TAU * i / 20.0) * radius))
	kit.rod(path, thick, look, 6)


static func _ring_x(kit: MobyHoldKit, radius: float, thick: float, at: Vector3, look: String) -> void:
	var path: Array[Vector3] = []
	for i: int in 13:
		path.append(at + Vector3(0, cos(TAU * i / 12.0) * radius, sin(TAU * i / 12.0) * radius))
	kit.rod(path, thick, look, 4)


static func _disc(kit: MobyHoldKit, radius: float, high: float, at: Vector3, look: String) -> void:
	kit.turned([Vector2(0, 0), Vector2(radius, 0), Vector2(radius, high), Vector2(0, high)], at, look, Vector3.UP, 12)
