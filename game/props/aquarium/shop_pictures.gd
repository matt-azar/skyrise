class_name SeaPictures
## The aquarium's own drawings of its animals, used on cards, signs, postcards,
## shirts and pennies. Each fits a box one wide and faces left.

const INK := Color("1c4a4c")

## Set for one drawing at a time: one flat color, or none for full color.
static var _flat := Color.TRANSPARENT
static var _on: CanvasItem


## Draws an animal in a box. With `flat`, only its shape in that color.
static func draw(on: CanvasItem, species: String, box: Rect2, flat := Color.TRANSPARENT, turn := 0.0) -> void:
	_on = on
	_flat = flat
	on.draw_set_transform(box.get_center(), turn, Vector2.ONE * minf(box.size.x, box.size.y))
	match species:
		"striped_bass":
			_fish(0.13, "b9c4c4", "8d9c9e", 0.55)
			for i: int in 6:
				_line([Vector2(-0.24, -0.075 + i * 0.026), Vector2(0.05, -0.085 + i * 0.03), Vector2(0.3, -0.03 + i * 0.012)], 0.007, "39474c")
		"menhaden":
			_fish(0.15, "a9b9b2", "8a8f5c", 0.7)
			_dot(-0.2, -0.03, 0.02, "2c3a3c")
			for i: int in 5:
				_dot(-0.1 + i * 0.07, -0.03 + 0.02 * (i % 2), 0.01, "5a6a68")
		"tautog":
			_fish(0.17, "4c4a40", "38362e", 0.1)
			for spot: Vector2 in [Vector2(-0.12, -0.07), Vector2(0.02, 0.04), Vector2(0.14, -0.05), Vector2(-0.1, 0.07)]:
				_ellipse(spot, 0.04, 0.03, "6b6656")
		"horseshoe_crab":
			_shape([Vector2(-0.38, 0.0), Vector2(-0.34, -0.2), Vector2(-0.16, -0.31), Vector2(0.0, -0.28), Vector2(0.09, -0.24), Vector2(0.0, -0.12), Vector2(-0.02, 0.0),
					Vector2(0.0, 0.12), Vector2(0.09, 0.24), Vector2(0.0, 0.28), Vector2(-0.16, 0.31), Vector2(-0.34, 0.2)], "7a5f3c")
			_shape([Vector2(-0.01, -0.15), Vector2(0.1, -0.19), Vector2(0.21, -0.09), Vector2(0.24, 0.0), Vector2(0.21, 0.09), Vector2(0.1, 0.19), Vector2(-0.01, 0.15)], "69502f")
			for i: int in 5:
				for side: float in [-1.0, 1.0]:
					_line([Vector2(0.08 + i * 0.03, side * (0.18 - i * 0.022)), Vector2(0.13 + i * 0.032, side * (0.225 - i * 0.026))], 0.008, "69502f")
			_line([Vector2(0.23, 0), Vector2(0.49, 0)], 0.016, "5a4427")
			for side: float in [-1.0, 1.0]:
				_line([Vector2(-0.3, side * 0.05), Vector2(-0.14, side * 0.13), Vector2(0.0, side * 0.13)], 0.008, "9b7d50")
				_dot(-0.14, side * 0.16, 0.018, "33260f")
		"sardine":
			_fish(0.085, "9fb4bd", "49707f", 0.75)
			for i: int in 7:
				_dot(-0.17 + i * 0.058, -0.012, 0.009, "2a4450")
		"sand_tiger":
			_shark("8c8266", "6d644c")
			for spot: Vector2 in [Vector2(-0.05, -0.03), Vector2(0.09, 0.0), Vector2(0.2, -0.02), Vector2(0.03, 0.02)]:
				_dot(spot.x, spot.y, 0.013, "5c4f36")
		"leopard_shark":
			_shark("a9a38c", "8f8870")
			for i: int in 6:
				_ellipse(Vector2(-0.18 + i * 0.09, -0.045 + 0.006 * i), 0.03, 0.022, "3f3a2d")
				_dot(-0.14 + i * 0.09, 0.015, 0.011, "3f3a2d")
		"cownose_ray":
			_shape([Vector2(-0.24, -0.05), Vector2(-0.21, 0.0), Vector2(-0.24, 0.05), Vector2(-0.14, 0.12), Vector2(-0.02, 0.4), Vector2(0.09, 0.45), Vector2(0.09, 0.22), Vector2(0.17, 0.05),
					Vector2(0.17, -0.05), Vector2(0.09, -0.22), Vector2(0.09, -0.45), Vector2(-0.02, -0.4), Vector2(-0.14, -0.12)], "866a4a")
			_line([Vector2(0.15, 0), Vector2(0.3, 0.02), Vector2(0.5, -0.03)], 0.014, "5f4830")
			for side: float in [-1.0, 1.0]:
				_dot(-0.19, side * 0.055, 0.013, "1e1810")
				_line([Vector2(-0.12, side * 0.1), Vector2(0.03, side * 0.32)], 0.006, "6b5238")
		"green_turtle":
			for side: float in [-1.0, 1.0]:
				_shape([Vector2(-0.17, side * 0.14), Vector2(-0.12, side * 0.32), Vector2(0.06, side * 0.47), Vector2(0.0, side * 0.27), Vector2(-0.04, side * 0.16)], "6f7f4c")
				_shape([Vector2(0.18, side * 0.12), Vector2(0.33, side * 0.25), Vector2(0.38, side * 0.2), Vector2(0.26, side * 0.06)], "6f7f4c")
			_ellipse(Vector2(-0.34, 0), 0.09, 0.065, "7f8f58")
			_ellipse(Vector2(0.03, 0), 0.29, 0.22, "4f5c30")
			_ellipse(Vector2(0.03, 0), 0.26, 0.19, "7c7a3e")
			for i: int in 4:
				_shape([Vector2(-0.17 + i * 0.11, 0), Vector2(-0.14 + i * 0.11, -0.05), Vector2(-0.09 + i * 0.11, -0.05), Vector2(-0.07 + i * 0.11, 0), Vector2(-0.09 + i * 0.11, 0.05), Vector2(-0.14 + i * 0.11, 0.05)], "a3954e", false)
			for side: float in [-1.0, 1.0]:
				for i: int in 3:
					_ellipse(Vector2(-0.1 + i * 0.12, side * 0.115), 0.045, 0.045, "948848")
				_dot(-0.38, side * 0.035, 0.012, "14180c")
		"sunfish":
			_shape([Vector2(0.06, -0.2), Vector2(0.1, -0.5), Vector2(0.17, -0.49), Vector2(0.24, -0.14)], "6d7c84")
			_shape([Vector2(0.06, 0.2), Vector2(0.1, 0.5), Vector2(0.17, 0.49), Vector2(0.24, 0.14)], "6d7c84")
			_shape([Vector2(-0.42, 0.0), Vector2(-0.33, -0.15), Vector2(-0.1, -0.27), Vector2(0.13, -0.27), Vector2(0.27, -0.2), Vector2(0.32, -0.12), Vector2(0.29, -0.06), Vector2(0.33, 0), Vector2(0.29, 0.06), Vector2(0.32, 0.12),
					Vector2(0.27, 0.2), Vector2(0.13, 0.27), Vector2(-0.1, 0.27), Vector2(-0.33, 0.13)], "93a2a8")
			_line([Vector2(0.21, -0.22), Vector2(0.18, 0.0), Vector2(0.21, 0.22)], 0.008, "6d7c84")
			_shape([Vector2(-0.08, -0.03), Vector2(0.03, -0.07), Vector2(0.05, 0.02), Vector2(-0.04, 0.05)], "6d7c84")
			_eye(-0.28, -0.05, 0.03)
			_dot(-0.41, 0.0, 0.018, "3a464b")
		"chromis":
			_fish(0.2, "5fc3b4", "3f9fa4", 0.9)
		"yellow_tang":
			_disc_fish("f2c52e", "e0a81c")
		"moorish_idol":
			_line([Vector2(-0.02, -0.3), Vector2(0.12, -0.46), Vector2(0.4, -0.48)], 0.02, "efe9d4")
			_disc_fish("efe3b0", "e4c65a")
			for x: float in [-0.17, 0.1]:
				_shape([Vector2(x - 0.05, -0.2 - x * 0.3), Vector2(x + 0.06, -0.24), Vector2(x + 0.07, 0.24), Vector2(x - 0.05, 0.2)], "23211d")
			_eye(-0.26, -0.03, 0.02)
		"clownfish":
			_fish(0.18, "f07a22", "d9641a", 0.08)
			for x: float in [-0.19, 0.03, 0.25]:
				var tall := 0.15 if x < 0.2 else 0.06
				_line([Vector2(x + 0.01, -tall), Vector2(x - 0.02, 0), Vector2(x + 0.01, tall)], 0.062, "211c1a")
				_line([Vector2(x + 0.01, -tall), Vector2(x - 0.02, 0), Vector2(x + 0.01, tall)], 0.044, "f7f1e4")
		"garibaldi":
			_fish(0.26, "f26a1b", "dc5210", 0.6)
		"moray":
			_eel("5e8a34", "47702a")
		"moon_jelly":
			_jelly_arms(9, 0.16, "b8cfe0")
			_bell(0.34, "c3d6e8")
			for i: int in 4:
				_ring(Vector2(-0.105 + i * 0.07, -0.15 + 0.02 * absf(i - 1.5)), 0.032, "8f7fb4")
		"sea_nettle":
			_jelly_arms(6, 0.52, "c77f35")
			for i: int in 3:
				_wave(Vector2(-0.05 + i * 0.05, -0.05), 0.48, 0.03, 0.03, "f0d4a0")
			_bell(0.28, "dd9a44")
			for i: int in 5:
				_line([Vector2(0, -0.32), Vector2(-0.18 + i * 0.09, -0.09)], 0.008, "a8642a")
		"comb_jelly":
			_ellipse(Vector2(0, 0), 0.23, 0.36, "bcd8de")
			for i: int in 5:
				for j: int in 11:
					var y := -0.29 + j * 0.058
					var x := (-0.17 + i * 0.085) * sqrt(maxf(1.0 - pow(y / 0.36, 2.0), 0.0))
					_dot(x, y, 0.014, Color.from_hsv(float(j) / 11.0, 0.6, 0.9).to_html(false))
		"anglerfish":
			_line([Vector2(-0.08, -0.2), Vector2(-0.14, -0.4), Vector2(-0.3, -0.42), Vector2(-0.37, -0.3)], 0.014, "463a34")
			_dot(-0.37, -0.28, 0.034, "bff2dc")
			_shape([Vector2(0.24, -0.06), Vector2(0.44, -0.14), Vector2(0.4, 0.0), Vector2(0.44, 0.14), Vector2(0.24, 0.07)], "463a34")
			_shape([Vector2(-0.3, -0.18), Vector2(-0.12, -0.24), Vector2(0.1, -0.2), Vector2(0.27, -0.04), Vector2(0.2, 0.14), Vector2(0.0, 0.28), Vector2(-0.24, 0.25), Vector2(-0.38, 0.12), Vector2(-0.18, 0.06), Vector2(-0.12, -0.02), Vector2(-0.2, -0.1)], "3b302c")
			for i: int in 5:
				var at := Vector2(-0.33, 0.115).lerp(Vector2(-0.16, 0.05), i / 5.0)
				_shape([at, at + Vector2(0.02, -0.075), at + Vector2(0.03, -0.006)], "e9e2cc", false)
				var over := Vector2(-0.28, -0.145).lerp(Vector2(-0.15, -0.055), i / 5.0)
				_shape([over, over + Vector2(0.0, 0.075), over + Vector2(0.025, 0.012)], "e9e2cc", false)
			_eye(-0.12, -0.14, 0.022)
		"gulper_eel":
			_wave_line([Vector2(-0.08, -0.06), Vector2(0.08, -0.1), Vector2(0.2, 0.02), Vector2(0.33, 0.1), Vector2(0.42, 0.0), Vector2(0.5, -0.1)], 0.05, 0.008, "2d2b36")
			_shape([Vector2(-0.46, -0.14), Vector2(-0.3, -0.17), Vector2(-0.02, -0.12), Vector2(0.03, -0.03), Vector2(-0.04, 0.08), Vector2(-0.18, 0.26), Vector2(-0.36, 0.3), Vector2(-0.3, 0.08)], "3a3745")
			_shape([Vector2(-0.44, -0.12), Vector2(-0.12, -0.05), Vector2(-0.18, 0.14), Vector2(-0.33, 0.25), Vector2(-0.27, 0.06)], "17151d")
			_eye(-0.42, -0.145, 0.012)
			_dot(0.49, -0.1, 0.014, "e06a8a")
		"vampire_squid":
			for side: float in [-1.0, 1.0]:
				_shape([Vector2(side * 0.12, -0.32), Vector2(side * 0.27, -0.42), Vector2(side * 0.29, -0.31), Vector2(side * 0.15, -0.22)], "7c2029")
			_shape([Vector2(0, -0.46), Vector2(0.14, -0.34), Vector2(0.15, -0.12), Vector2(0.32, 0.18), Vector2(0.38, 0.44), Vector2(0.27, 0.3), Vector2(0.19, 0.46), Vector2(0.1, 0.32), Vector2(0, 0.48),
					Vector2(-0.1, 0.32), Vector2(-0.19, 0.46), Vector2(-0.27, 0.3), Vector2(-0.38, 0.44), Vector2(-0.32, 0.18), Vector2(-0.15, -0.12), Vector2(-0.14, -0.34)], "932a30")
			for i: int in 5:
				_line([Vector2(-0.04 + i * 0.02, -0.02), Vector2(-0.26 + i * 0.13, 0.28)], 0.007, "5c141c")
			for side: float in [-1.0, 1.0]:
				_dot(side * 0.085, -0.12, 0.042, "a9d6e8")
				_dot(side * 0.085, -0.12, 0.02, "10181c")
		"hatchetfish":
			_shape([Vector2(0.18, -0.05), Vector2(0.42, -0.17), Vector2(0.37, -0.02), Vector2(0.42, 0.13), Vector2(0.18, 0.04)], "7d8f98")
			_shape([Vector2(-0.36, -0.1), Vector2(-0.24, -0.25), Vector2(0.0, -0.24), Vector2(0.22, -0.07), Vector2(0.2, 0.05), Vector2(0.09, 0.1), Vector2(0.03, 0.29), Vector2(-0.14, 0.33), Vector2(-0.29, 0.18)], "b4c5cb")
			_shape([Vector2(-0.1, -0.23), Vector2(0.02, -0.36), Vector2(0.09, -0.19)], "7d8f98")
			for i: int in 7:
				_ellipse(Vector2(-0.23 + i * 0.042, 0.22 + 0.028 * sin(i * 0.5)), 0.012, 0.024, "6fd8f0")
			_eye(-0.25, -0.12, 0.05)
		"octopus":
			for i: int in 8:
				var side := -1.0 if i < 4 else 1.0
				var out := 0.14 + 0.11 * (3 - i if i < 4 else i - 4)
				var curl := out + 0.03
				_wave_line([Vector2(side * 0.07, 0.04), Vector2(side * out * 0.75, 0.13 + 0.04 * (i % 2)), Vector2(side * out, 0.33 - out * 0.35), Vector2(side * curl, 0.42 - out * 0.4), Vector2(side * (curl - 0.05), 0.46 - out * 0.45)], 0.05, 0.012, "a8482f" if i % 2 == 0 else "b9543a")
			_ellipse(Vector2(0.0, 0.03), 0.13, 0.1, "b9543a")
			_shape([Vector2(-0.1, 0.0), Vector2(-0.18, -0.16), Vector2(-0.17, -0.34), Vector2(-0.02, -0.45), Vector2(0.14, -0.37), Vector2(0.18, -0.18), Vector2(0.1, 0.0)], "c25d40")
			for side: float in [-1.0, 1.0]:
				_dot(side * 0.075, -0.02, 0.034, "e8b04c")
				_line([Vector2(side * 0.075 - 0.022, -0.02), Vector2(side * 0.075 + 0.022, -0.02)], 0.012, "180c08")
		"whale":
			_shape([Vector2(-0.49, 0.0), Vector2(-0.38, -0.1), Vector2(-0.15, -0.14), Vector2(0.1, -0.1), Vector2(0.3, -0.05), Vector2(0.4, -0.04), Vector2(0.5, -0.13), Vector2(0.48, -0.0), Vector2(0.49, 0.09), Vector2(0.39, 0.0),
					Vector2(0.2, 0.05), Vector2(0.0, 0.11), Vector2(-0.25, 0.15), Vector2(-0.43, 0.09)], "3f5a66")
			_shape([Vector2(-0.22, 0.08), Vector2(-0.12, 0.09), Vector2(-0.02, 0.24), Vector2(-0.12, 0.2)], "2f4650")
			for i: int in 5:
				_line([Vector2(-0.44, 0.05 + i * 0.014), Vector2(-0.2, 0.075 + i * 0.016)], 0.005, "9fb6bd")
			_dot(-0.34, 0.015, 0.01, "10181c")
		"tower":
			_shape([Vector2(-0.11, 0.45), Vector2(-0.11, -0.34), Vector2(-0.07, -0.34), Vector2(-0.07, -0.37), Vector2(-0.035, -0.37), Vector2(-0.035, -0.4), Vector2(-0.008, -0.4), Vector2(0, -0.5), Vector2(0.008, -0.4), Vector2(0.035, -0.4), Vector2(0.035, -0.37), Vector2(0.07, -0.37), Vector2(0.07, -0.34), Vector2(0.11, -0.34), Vector2(0.11, 0.45)], "35505c", false)
			for row: int in 12:
				for column: int in 4:
					if (row * 7 + column * 3) % 5 < 2:
						_shape([Vector2(-0.085 + column * 0.05, 0.38 - row * 0.05), Vector2(-0.065 + column * 0.05, 0.38 - row * 0.05), Vector2(-0.065 + column * 0.05, 0.41 - row * 0.05), Vector2(-0.085 + column * 0.05, 0.41 - row * 0.05)], "f0c878", false)
		_: # The one with no name leaves only a tidemark.
			for i: int in 4:
				var ring := PackedVector2Array()
				for j: int in 41:
					var angle := TAU * j / 40.0
					ring.append(Vector2.from_angle(angle) * (0.44 - i * 0.1 + 0.018 * sin(angle * (5 + i) + i)))
				_on.draw_polyline(ring, _tint("22383c"), 0.022 - i * 0.004)
	on.draw_set_transform(Vector2.ZERO)


# --- Kinds of animal ---

static func _fish(tall: float, body: String, fins: String, fork: float) -> void:
	var notch := lerpf(0.49, 0.38, fork)
	_shape([Vector2(0.3, -0.02), Vector2(0.48, -maxf(tall, 0.1) * 0.95), Vector2(notch, 0), Vector2(0.48, maxf(tall, 0.1) * 0.95), Vector2(0.3, 0.02)], fins)
	_shape([Vector2(-0.16, -tall * 0.85), Vector2(-0.02, -tall * 1.5), Vector2(0.22, -tall * 0.95), Vector2(0.24, -tall * 0.4)], fins)
	_shape([Vector2(0.03, tall * 0.8), Vector2(0.13, tall * 1.45), Vector2(0.25, tall * 0.4)], fins)
	_shape([Vector2(-0.16, tall * 0.8), Vector2(-0.06, tall * 1.4), Vector2(-0.02, tall * 0.8)], fins)
	_shape([Vector2(-0.44, 0.01), Vector2(-0.32, -tall * 0.66), Vector2(-0.1, -tall), Vector2(0.14, -tall * 0.74), Vector2(0.34, -tall * 0.22),
			Vector2(0.34, tall * 0.22), Vector2(0.14, tall * 0.74), Vector2(-0.1, tall), Vector2(-0.32, tall * 0.7)], body)
	_line([Vector2(-0.24, -tall * 0.55), Vector2(-0.205, 0.0), Vector2(-0.24, tall * 0.55)], 0.008, fins)
	_shape([Vector2(-0.18, 0.02), Vector2(-0.06, 0.0), Vector2(-0.05, tall * 0.45)], fins)
	_eye(-0.33, -tall * 0.2, 0.017 + tall * 0.05)


static func _disc_fish(body: String, fins: String) -> void:
	_shape([Vector2(0.24, -0.03), Vector2(0.43, -0.15), Vector2(0.4, 0), Vector2(0.43, 0.15), Vector2(0.24, 0.03)], fins)
	_shape([Vector2(-0.24, -0.12), Vector2(-0.08, -0.36), Vector2(0.16, -0.34), Vector2(0.27, -0.12), Vector2(0.25, 0.12), Vector2(0.14, 0.33), Vector2(-0.06, 0.34), Vector2(-0.22, 0.12)], fins)
	_shape([Vector2(-0.45, 0.04), Vector2(-0.31, -0.05), Vector2(-0.18, -0.2), Vector2(0.02, -0.26), Vector2(0.18, -0.16), Vector2(0.28, 0), Vector2(0.18, 0.16), Vector2(0.02, 0.26), Vector2(-0.18, 0.2), Vector2(-0.33, 0.09)], body)
	_shape([Vector2(-0.13, 0.0), Vector2(0.0, -0.02), Vector2(0.0, 0.08)], fins)
	_eye(-0.26, -0.03, 0.022)


static func _shark(body: String, fins: String) -> void:
	_shape([Vector2(0.33, -0.01), Vector2(0.5, -0.2), Vector2(0.45, -0.04), Vector2(0.46, 0.08), Vector2(0.36, 0.03)], fins)
	_shape([Vector2(-0.08, -0.08), Vector2(0.03, -0.21), Vector2(0.06, -0.06)], fins)
	_shape([Vector2(0.17, -0.05), Vector2(0.25, -0.13), Vector2(0.28, -0.03)], fins)
	_shape([Vector2(-0.17, 0.06), Vector2(-0.02, 0.21), Vector2(-0.03, 0.06)], fins)
	_shape([Vector2(0.14, 0.04), Vector2(0.22, 0.11), Vector2(0.24, 0.02)], fins)
	_shape([Vector2(-0.49, -0.015), Vector2(-0.35, -0.065), Vector2(-0.14, -0.105), Vector2(0.1, -0.075), Vector2(0.36, -0.018), Vector2(0.36, 0.022), Vector2(0.1, 0.05), Vector2(-0.14, 0.085), Vector2(-0.36, 0.06)], body)
	for i: int in 4:
		_line([Vector2(-0.24 + i * 0.022, -0.03), Vector2(-0.232 + i * 0.022, 0.04)], 0.006, fins)
	_line([Vector2(-0.43, 0.035), Vector2(-0.36, 0.028), Vector2(-0.32, 0.045)], 0.007, "3c2c26")
	_eye(-0.385, -0.02, 0.013)


static func _eel(body: String, fins: String) -> void:
	var path: Array[Vector2] = [Vector2(-0.36, -0.16), Vector2(-0.18, -0.13), Vector2(-0.05, 0.05), Vector2(0.1, 0.2), Vector2(0.24, 0.08), Vector2(0.3, -0.12), Vector2(0.47, -0.2)]
	_wave_line(path, 0.15, 0.03, fins)
	_wave_line(path, 0.115, 0.018, body)
	_shape([Vector2(-0.49, -0.17), Vector2(-0.36, -0.25), Vector2(-0.2, -0.21), Vector2(-0.2, -0.05), Vector2(-0.34, -0.03), Vector2(-0.46, -0.06), Vector2(-0.36, -0.12)], body)
	_eye(-0.37, -0.175, 0.016)


static func _bell(wide: float, color: String) -> void:
	var edge: Array[Vector2] = []
	for i: int in 13:
		var angle := PI + PI * i / 12.0
		edge.append(Vector2(cos(angle) * wide, -0.05 + sin(angle) * wide * 0.95))
	edge.append(Vector2(wide * 0.6, 0.0))
	edge.append(Vector2(0, 0.012))
	edge.append(Vector2(-wide * 0.6, 0.0))
	_shape(edge, color)


static func _jelly_arms(count: int, long: float, color: String) -> void:
	for i: int in count:
		_wave(Vector2(-0.24 + 0.48 * i / (count - 1), -0.06), long, 0.02, 0.009, color)


# --- Strokes ---

static func _tint(color: String) -> Color:
	return _flat if _flat.a > 0.0 else Color(color)


## A filled outline, with its corners rounded unless told otherwise.
static func _shape(points: Array[Vector2], color: String, soft := true) -> void:
	var outline := PackedVector2Array(points)
	if soft:
		outline = PackedVector2Array()
		var count := points.size()
		for i: int in count:
			for step: int in 6:
				outline.append(points[i].cubic_interpolate(points[(i + 1) % count], points[posmod(i - 1, count)], points[(i + 2) % count], step / 6.0))
	if Geometry2D.triangulate_polygon(outline).is_empty():
		outline = PackedVector2Array(points)
	_on.draw_colored_polygon(outline, _tint(color))


static func _line(points: Array[Vector2], thick: float, color: String) -> void:
	_wave_line(points, thick, thick, color)


## A line that thins from one end to the other.
static func _wave_line(points: Array[Vector2], from: float, to: float, color: String) -> void:
	var last := points.size() - 1
	var path: Array[Vector2] = []
	for i: int in last:
		for step: int in 8:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, last)], step / 8.0))
	path.append(points[last])
	for i: int in path.size():
		var thick := lerpf(from, to, float(i) / (path.size() - 1))
		_on.draw_circle(path[i], thick / 2.0, _tint(color))
		if i > 0:
			_on.draw_line(path[i - 1], path[i], _tint(color), thick)


static func _wave(from: Vector2, long: float, sway: float, thick: float, color: String) -> void:
	var points: Array[Vector2] = []
	for i: int in 7:
		points.append(from + Vector2(sin(i * 1.3 + from.x * 9.0) * sway, long * i / 6.0))
	_wave_line(points, thick, thick * 0.4, color)


static func _ellipse(at: Vector2, wide: float, tall: float, color: String) -> void:
	var outline := PackedVector2Array()
	for i: int in 28:
		outline.append(at + Vector2(cos(TAU * i / 28.0) * wide, sin(TAU * i / 28.0) * tall))
	_on.draw_colored_polygon(outline, _tint(color))


static func _dot(x: float, y: float, radius: float, color: String) -> void:
	_ellipse(Vector2(x, y), radius, radius, color)


static func _ring(at: Vector2, radius: float, color: String) -> void:
	_on.draw_arc(at, radius, 0.0, TAU, 24, _tint(color), 0.012)


static func _eye(x: float, y: float, radius: float) -> void:
	if _flat.a > 0.0:
		return
	_dot(x, y, radius, "efe6c4")
	_dot(x, y, radius * 0.55, "101416")
