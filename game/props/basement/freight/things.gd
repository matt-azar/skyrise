class_name FreightThings
## Everything that people leave behind, as small meshes. Each stands on its
## origin with its front to +Z, and its long side along X.

const WOOL: Array[String] = ["#2b2a2a", "#5a4636", "#3c4a58", "#6b2f2a", "#46543c", "#8a7a5c"]
const HIDE: Array[String] = ["#5b3420", "#2a2320", "#7a5230", "#3a2a2c", "#8c6a44"]
const PAINT: Array[String] = ["#a63a2c", "#2f5d7c", "#3f6b4a", "#c39a3a", "#d8d0bc", "#6b4a6e"]
const METALS: Array[String] = ["#b08a3c", "#a9abad", "#7a5a34"]

static var _made: Dictionary[String, FreightMesh] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}


## Shared by everything of the same kind and tint. Don't change it.
static func build(kind: String, tint: String) -> FreightMesh:
	var id := kind + tint
	if not _made.has(id):
		_made[id] = _build(kind, tint)
	return _made[id]


static func mesh(kind: String, tint: String) -> ArrayMesh:
	var id := kind + tint
	if not _meshes.has(id):
		_meshes[id] = build(kind, tint).mesh()
	return _meshes[id]


static func tints(kind: String) -> Array[String]:
	match kind:
		"umbrella", "glove", "scarf", "cap", "fedora", "bear", "sewing_box":
			return WOOL
		"shoe", "boot", "suitcase", "briefcase", "handbag", "trunk", "violin_case", "cello_case", "wallet", "spectacles", "camera", "binoculars", "book", "books", "globe":
			return HIDE
		"cane", "bone", "boater", "bowler", "typewriter", "telephone", "dentures", "bowling_shoe", "ticket", "doll", "letters", "crutch", "bowling_pin", "film_can", "spool", "skull", "ear_trumpet":
			return ["#cfc2a4"]
		"hotel_key", "trophy", "alarm_clock", "candlestick", "birdcage", "bell", "trumpet", "keys", "opera_glasses":
			return METALS
	return PAINT


static func _rot(x := 0.0, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func _at(x := 0.0, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func _build(kind: String, t: String) -> FreightMesh:
	var m := FreightMesh.new()
	var dark := "#1e1c1b"
	var brass := "#b08a3c"
	var pale := "#d9d0ba"
	match kind:
		# Worn and carried
		"umbrella":
			m.look(0.0, 0.85).cyl(0.045, 0.6, _at(-0.05, -0.255, 0), t, _rot(0, 0, 90), 8, 0.014)
			m.look(0.8, 0.35).cyl(0.004, 0.14, _at(-0.41, -0.025, 0), "#a9abad", _rot(0, 0, 90), 5)
			m.look(0.0, 0.5).tube([_at(0.24, 0.045), _at(0.4, 0.045), _at(0.45, 0.045, 0.01), _at(0.46, 0.045, 0.06), _at(0.41, 0.045, 0.075)], 0.011, "#5a3a22")
			m.points = _at_ground(m.points)
		"umbrella_open":
			m.look(0.0, 0.85).lathe([[0.5, 0.0], [0.44, 0.1], [0.3, 0.19], [0.13, 0.24], [0.0, 0.25]], _at(0, 0.52), t, _rot(), 8)
			m.look(0.8, 0.35).cyl(0.006, 0.8, _at(0, 0.02), "#a9abad", _rot(), 5)
			m.look(0.0, 0.5).tube([_at(0, 0.12), _at(0, 0.0), _at(0.02, -0.04), _at(0.06, -0.04), _at(0.075, 0.0)], 0.012, "#5a3a22")
		"cane":
			m.look(0.0, 0.4).tube([_at(-0.45, 0.012), _at(0.36, 0.012), _at(0.42, 0.012, 0.02), _at(0.43, 0.012, 0.08), _at(0.38, 0.012, 0.11)], 0.011, "#3b2417")
			m.look(1.0, 0.3).cyl(0.013, 0.05, _at(-0.43, -0.013), brass, _rot(0, 0, 90), 6)
		"crutch":
			m.look(0.0, 0.6)
			for side: float in [-1.0, 1.0]:
				m.tube([_at(-0.6, 0.02), _at(-0.1, 0.02, side * 0.03), _at(0.52, 0.02, side * 0.07)], 0.012, "#a47a4a")
			m.box(Vector3(0.05, 0.05, 0.2), _at(0.54, 0), "#6b4a34")
			m.box(Vector3(0.03, 0.03, 0.12), _at(0.15, 0.005), "#a47a4a")
		"fedora":
			m.look(0.0, 0.9).lathe([[0.0, 0.008], [0.165, 0.0], [0.17, 0.008], [0.1, 0.014], [0.098, 0.05], [0.085, 0.11], [0.05, 0.125], [0.0, 0.11]], _at(), t, _rot(), 14)
			m.look(0.0, 0.5).cyl(0.101, 0.026, _at(0, 0.014), dark, _rot(), 14)
		"bowler":
			m.look(0.0, 0.8).lathe([[0.0, 0.01], [0.135, 0.012], [0.145, 0.022], [0.1, 0.018], [0.1, 0.06], [0.08, 0.11], [0.04, 0.132], [0.0, 0.137]], _at(), "#262324", _rot(), 14)
			m.look(0.0, 0.4).cyl(0.102, 0.02, _at(0, 0.02), "#141313", _rot(), 14)
		"boater":
			m.look(0.0, 0.8).cyl(0.16, 0.01, _at(), "#cdb98a", _rot(), 16).cyl(0.1, 0.08, _at(0, 0.01), "#d6c494", _rot(), 16)
			m.look(0.0, 0.5).cyl(0.102, 0.03, _at(0, 0.012), "#7a2a2a", _rot(), 16)
		"cap":
			m.look(0.0, 0.9).ball(Vector3(0.23, 0.13, 0.24), _at(0, -0.02), t, _rot(), 10).box(Vector3(0.17, 0.012, 0.1), _at(0, 0.02, 0.14), t, _rot(12))
		"hat_box":
			m.look(0.0, 0.6).cyl(0.17, 0.2, _at(), t, _rot(), 16).cyl(0.176, 0.045, _at(0, 0.18), pale, _rot(), 16)
			m.tube([_at(-0.05, 0.225), _at(-0.03, 0.27), _at(0.03, 0.27), _at(0.05, 0.225)], 0.006, dark, 4)
		"glove":
			m.look(0.0, 0.85).prism([[-0.035, 0], [0.035, 0], [0.04, 0.09], [0.075, 0.12], [0.066, 0.135], [0.036, 0.125], [0.038, 0.19], [0.02, 0.19], [0.018, 0.135], [0.012, 0.21], [-0.006, 0.21], [-0.006, 0.14], [-0.014, 0.2], [-0.03, 0.195], [-0.026, 0.13], [-0.036, 0.175], [-0.05, 0.168], [-0.042, 0.09]], 0.02, _at(0, 0, 0), t, _rot(-14))
			m.look(0.0, 0.7).box(Vector3(0.1, 0.012, 0.07), _at(0, 0, -0.01), "#8a6a44").tube([_at(0, 0.01, -0.03), _at(0, 0.15, -0.055)], 0.006, "#8a6a44", 4)
		"scarf":
			m.look(0.0, 0.95).box(Vector3(0.3, 0.03, 0.2), _at(), t).box(Vector3(0.28, 0.03, 0.19), _at(0.01, 0.03, 0.005), t).box(Vector3(0.27, 0.028, 0.18), _at(-0.01, 0.06), t)
			for i: int in 6:
				m.box(Vector3(0.012, 0.012, 0.05), _at(-0.12 + i * 0.048, 0.05, 0.115), pale)
		"shoe":
			for side: float in [-1.0, 1.0]:
				_shoe(m, side * 0.062, t, t, "#1e1c1b")
		"one_shoe":
			_shoe(m, 0.0, t, t, "#1e1c1b")
		"bowling_shoe":
			_shoe(m, 0.0, "#8f2f2a", "#d8ccb0", "#c9b48a")
			m.look(0.0, 0.6).box(Vector3(0.04, 0.045, 0.004), _at(0, 0.035, -0.143), "#d8ccb0")
		"boot":
			for side: float in [-1.0, 1.0]:
				_shoe(m, side * 0.07, t, t, "#1e1c1b")
				m.look(0.0, 0.6).cyl(0.05, 0.2, _at(side * 0.07, 0.07, -0.07), t, _rot(), 8, 0.058)
		"roller_skate":
			_shoe(m, 0.0, "#d8d0bc", "#d8d0bc", t, 0.05)
			for x: float in [-0.035, 0.035]:
				for z: float in [-0.08, 0.08]:
					m.look(0.0, 0.5).cyl(0.027, 0.022, _at(x, 0.016, z), t, _rot(0, 0, 90), 8)
		"handbag":
			m.look(0.0, 0.5).prism([[-0.14, 0], [0.14, 0], [0.12, 0.17], [0.09, 0.19], [-0.09, 0.19], [-0.12, 0.17]], 0.09, _at(), t)
			m.look(0.9, 0.3).box(Vector3(0.18, 0.012, 0.03), _at(0, 0.188), brass).ball(Vector3.ONE * 0.022, _at(0, 0.198, 0.01), brass, _rot(), 6)
			m.look(0.0, 0.5).tube([_at(-0.08, 0.19), _at(-0.06, 0.29), _at(0, 0.32), _at(0.06, 0.29), _at(0.08, 0.19)], 0.008, t)
		"wallet":
			m.look(0.0, 0.5).box(Vector3(0.12, 0.022, 0.095), _at(), t).box(Vector3(0.115, 0.006, 0.09), _at(0, 0.022), t, _rot(0, 0, 3))
		"spectacles":
			for side: float in [-1.0, 1.0]:
				m.look(0.8, 0.3).ring(0.027, 0.0028, _at(side * 0.034, 0.03, 0.04), brass, _rot(80), 12)
				m.tube([_at(side * 0.06, 0.035, 0.04), _at(side * 0.062, 0.03, -0.05), _at(side * 0.058, 0.005, -0.075)], 0.002, brass, 4)
			m.tube([_at(-0.009, 0.035, 0.04), _at(0.009, 0.035, 0.04)], 0.002, brass, 4)
		"dentures":
			m.look(0.0, 0.1).lathe([[0.03, 0.0], [0.04, 0.09], [0.037, 0.09], [0.028, 0.012], [0.0, 0.012]], _at(), "#b9c8c4", _rot(), 12)
			m.look(0.0, 0.3).ring(0.027, 0.009, _at(0, 0.03), "#c98a86", _rot(8), 10).ring(0.026, 0.006, _at(0, 0.042), "#ece6d4", _rot(4), 10)
		"ear_trumpet":
			m.look(0.9, 0.35).lathe([[0.012, 0.0], [0.014, 0.1], [0.03, 0.2], [0.07, 0.27], [0.066, 0.27], [0.0, 0.16]], _at(-0.12, 0.065), brass, _rot(0, 0, -90), 12)
		# Cases
		"suitcase", "briefcase":
			var big := kind == "suitcase"
			var w := 0.52 if big else 0.4
			var h := 0.36 if big else 0.28
			var d := 0.17 if big else 0.09
			m.look(0.0, 0.55).box(Vector3(w, h, d), _at(), t)
			m.box(Vector3(w + 0.006, h + 0.006, 0.008), _at(0, -0.001, d * 0.12), dark)
			m.look(0.9, 0.35)
			for side: float in [-1.0, 1.0]:
				m.box(Vector3(0.045, 0.022, 0.03), _at(side * w * 0.3, h - 0.01, d * 0.12), brass)
				if big:
					for y: float in [0.0, h - 0.04]:
						m.box(Vector3(0.045, 0.042, d + 0.008), _at(side * (w / 2.0 - 0.02), y - 0.001), "#6a5030")
			m.look(0.0, 0.5).tube([_at(-0.07, h), _at(-0.055, h + 0.035), _at(0.055, h + 0.035), _at(0.07, h)], 0.009, dark)
			if big:
				m.look(0.0, 0.8).box(Vector3(0.09, 0.07, 0.003), _at(-0.12, 0.17, d / 2.0), "#c9b98a", _rot(0, 0, 8)).box(Vector3(0.07, 0.07, 0.003), _at(0.1, 0.09, d / 2.0), "#7f9a94", _rot(0, 0, -12))
		"trunk":
			m.look(0.0, 0.6).box(Vector3(0.8, 0.36, 0.44), _at(), t)
			m.look(0.0, 0.5).box(Vector3(0.81, 0.09, 0.45), _at(0, 0.36), t)
			for x: float in [-0.28, 0.0, 0.28]:
				m.look(0.0, 0.7).box(Vector3(0.04, 0.458, 0.462), _at(x, 0), "#8a6a44")
			m.look(0.9, 0.4)
			for x: float in [-0.39, 0.39]:
				m.box(Vector3(0.05, 0.05, 0.47), _at(x, 0), brass).box(Vector3(0.05, 0.05, 0.47), _at(x, 0.405), brass)
			m.box(Vector3(0.07, 0.08, 0.02), _at(0, 0.3, 0.232), brass)
		"violin_case":
			m.look(0.0, 0.6).prism([[-0.38, -0.05], [0.12, -0.1], [0.3, -0.11], [0.38, -0.06], [0.38, 0.06], [0.3, 0.11], [0.12, 0.1], [-0.38, 0.05]], 0.12, _at(0, 0.06), t, _rot(90))
			m.look(0.9, 0.4).box(Vector3(0.03, 0.02, 0.012), _at(-0.15, 0.06, 0.085), brass).box(Vector3(0.03, 0.02, 0.012), _at(0.2, 0.06, 0.112), brass)
			m.look(0.0, 0.5).tube([_at(-0.05, 0.07, 0.085), _at(-0.04, 0.07, 0.115), _at(0.05, 0.07, 0.12), _at(0.06, 0.07, 0.1)], 0.008, dark)
		"cello_case":
			m.look(0.0, 0.5).prism([[-0.09, 1.25], [0.09, 1.25], [0.1, 0.8], [0.19, 0.72], [0.2, 0.56], [0.15, 0.46], [0.23, 0.3], [0.24, 0.12], [0.14, 0.0], [-0.14, 0.0], [-0.24, 0.12], [-0.23, 0.3], [-0.15, 0.46], [-0.2, 0.56], [-0.19, 0.72], [-0.1, 0.8]], 0.24, _at(0, 0.02), t)
			m.look(0.9, 0.35)
			for y: float in [0.25, 0.65, 1.0]:
				m.box(Vector3(0.04, 0.05, 0.02), _at(-0.12, y, 0.122), brass)
			m.look(0.0, 0.5).tube([_at(0.08, 0.5, 0.12), _at(0.08, 0.52, 0.16), _at(0.08, 0.64, 0.16), _at(0.08, 0.66, 0.12)], 0.01, dark)
		"carton":
			m.look(0.0, 0.9).box(Vector3(0.42, 0.28, 0.34), _at(), "#9a7a52").box(Vector3(0.421, 0.004, 0.05), _at(0, 0.278), "#b89a68")
			m.box(Vector3(0.05, 0.09, 0.342), _at(0, 0.19), "#b89a68").box(Vector3(0.13, 0.09, 0.002), _at(0.11, 0.08, 0.17), "#e4dcc6")
		"sewing_box":
			m.look(0.0, 0.5).box(Vector3(0.3, 0.14, 0.2), _at(), "#6a4226").box(Vector3(0.31, 0.03, 0.21), _at(0, 0.14), "#7a5030")
			m.look(0.0, 0.9).box(Vector3(0.2, 0.012, 0.14), _at(0, 0.17), t)
		# Paper
		"books":
			var tall := 0.0
			var cloth: Array[String] = ["#5b2a24", "#2c3f4e", "#3d4b35", "#6a5534", "#403a4a"]
			for i: int in 5:
				var thick := 0.022 + 0.011 * ((i * 7) % 3)
				m.look(0.0, 0.7).box(Vector3(0.23 - 0.012 * (i % 3), thick, 0.165), _at(0.006 * (i % 2), tall), t if i == 2 else cloth[i], _rot(0, (i * 47) % 13 - 6, 0))
				tall += thick
		"book":
			m.look(0.0, 0.7).box(Vector3(0.15, 0.22, 0.035), _at(0, 0.004), t, _rot(-9))
			m.box(Vector3(0.143, 0.214, 0.03), _at(0.007, 0.007, 0.0), "#d9d0ba", _rot(-9)).box(Vector3(0.09, 0.02, 0.002), _at(0, 0.14, 0.013), brass, _rot(-9))
		"letters":
			for i: int in 6:
				m.look(0.0, 0.9).box(Vector3(0.22, 0.006, 0.11), _at(0, i * 0.006), "#d9cfb4" if i % 2 == 0 else "#c9bd9e", _rot(0, (i * 31) % 9 - 4, 0))
			m.box(Vector3(0.012, 0.042, 0.116), _at(), "#8a3a30").box(Vector3(0.226, 0.042, 0.012), _at(), "#8a3a30")
		"ticket":
			m.look(0.0, 0.9).box(Vector3(0.14, 0.002, 0.065), _at(0, 0.03, 0.01), "#4f8a86", _rot(62)).box(Vector3(0.1, 0.0025, 0.03), _at(0, 0.031, 0.011), "#e8dfc6", _rot(62)).box(Vector3(0.16, 0.02, 0.06), _at(), "#8a6a44")
		"picture":
			m.look(0.5, 0.5).box(Vector3(0.26, 0.32, 0.025), _at(0, 0.004), brass, _rot(-12))
			m.look(0.0, 0.6).box(Vector3(0.2, 0.26, 0.02), _at(0, 0.036, 0.006), "#cfc4a8", _rot(-12)).box(Vector3(0.09, 0.13, 0.02), _at(0, 0.075, 0.008), t, _rot(-12)).ball(Vector3(0.05, 0.06, 0.006), _at(0, 0.195, -0.012), "#e6d8bc", _rot(-12), 8)
		"film_can":
			for i: int in 3:
				m.look(0.8, 0.4).cyl(0.13, 0.028, _at(0.006 * i, i * 0.031), "#8d9092", _rot(), 16)
			m.look(0.0, 0.8).box(Vector3(0.12, 0.002, 0.05), _at(0.01, 0.091), pale)
		# Household
		"alarm_clock":
			m.look(0.8, 0.35).cyl(0.055, 0.045, _at(0, 0.0475), t, _rot(90), 14)
			m.look(0.0, 0.5).cyl(0.047, 0.004, _at(0, 0.068, 0.023), "#eee6d2", _rot(90), 14).box(Vector3(0.004, 0.032, 0.002), _at(0.001, 0.07, 0.026), dark).box(Vector3(0.026, 0.004, 0.002), _at(-0.012, 0.068, 0.026), dark)
			m.look(0.8, 0.35)
			for side: float in [-1.0, 1.0]:
				m.ball(Vector3(0.05, 0.035, 0.05), _at(side * 0.032, 0.12), t, _rot(0, 0, -side * 28), 8).cyl(0.006, 0.03, _at(side * 0.035, 0.0), t, _rot(0, 0, side * 20), 5)
		"mantel_clock":
			m.look(0.0, 0.4).prism([[-0.2, 0], [0.2, 0], [0.19, 0.04], [0.11, 0.09], [0.09, 0.17], [0.05, 0.21], [-0.05, 0.21], [-0.09, 0.17], [-0.11, 0.09], [-0.19, 0.04]], 0.11, _at(), "#4a2a18")
			m.look(0.7, 0.3).cyl(0.066, 0.01, _at(0, 0.115, 0.058), brass, _rot(90), 16)
			m.look(0.0, 0.5).cyl(0.058, 0.004, _at(0, 0.118, 0.064), "#eee6d2", _rot(90), 16).box(Vector3(0.004, 0.045, 0.002), _at(0.012, 0.12, 0.068), dark, _rot(0, 0, -30)).box(Vector3(0.005, 0.03, 0.002), _at(-0.01, 0.115, 0.068), dark, _rot(0, 0, 50))
		"birdcage":
			m.look(0.8, 0.4).cyl(0.17, 0.03, _at(), t, _rot(), 14).ring(0.165, 0.004, _at(0, 0.2), t, _rot(), 14)
			for i: int in 14:
				var way := Vector3(sin(TAU * i / 14), 0, cos(TAU * i / 14))
				m.tube([way * 0.165 + _at(0, 0.03), way * 0.165 + _at(0, 0.24), way * 0.1 + _at(0, 0.33), _at(0, 0.36)], 0.0022, t, 3)
			m.ring(0.025, 0.004, _at(0, 0.385), t, _rot(90), 8)
			m.look(0.0, 0.6).cyl(0.005, 0.2, _at(0, 0.02), "#8a6a44", _rot(0, 0, 90), 5)
		"lamp":
			m.look(0.0, 0.3).lathe([[0.07, 0], [0.075, 0.015], [0.03, 0.03], [0.055, 0.1], [0.06, 0.15], [0.02, 0.2], [0.012, 0.24], [0.0, 0.24]], _at(), t, _rot(), 12)
			m.look(0.0, 0.9).lathe([[0.14, 0.0], [0.085, 0.15], [0.08, 0.15], [0.135, 0.0]], _at(0, 0.23), "#d0bf98", _rot(), 14)
		"kettle":
			m.look(0.3, 0.35).lathe([[0.085, 0], [0.095, 0.03], [0.09, 0.09], [0.05, 0.125], [0.0, 0.13]], _at(), t, _rot(), 14).tube([_at(0.08, 0.05), _at(0.13, 0.09), _at(0.15, 0.115)], 0.013, t)
			m.look(0.0, 0.5).ball(Vector3.ONE * 0.022, _at(0, 0.128), dark, _rot(), 6).tube([_at(-0.07, 0.11), _at(-0.06, 0.19), _at(0.06, 0.19), _at(0.07, 0.11)], 0.007, dark)
		"teapot":
			m.look(0.0, 0.25).ball(Vector3(0.15, 0.13, 0.15), _at(), t, _rot(), 12).cyl(0.035, 0.012, _at(0, 0.122), t, _rot(), 10).ball(Vector3.ONE * 0.02, _at(0, 0.134), t, _rot(), 6)
			m.tube([_at(0.065, 0.05), _at(0.1, 0.07), _at(0.12, 0.115)], 0.011, t).tube([_at(-0.065, 0.095), _at(-0.11, 0.1), _at(-0.115, 0.06), _at(-0.07, 0.035)], 0.007, t)
		"vase":
			m.look(0.0, 0.25).lathe([[0.045, 0], [0.075, 0.08], [0.07, 0.15], [0.03, 0.22], [0.045, 0.26], [0.04, 0.26], [0.022, 0.21], [0.0, 0.18]], _at(), t, _rot(), 14)
		"candlestick":
			for side: float in [-1.0, 1.0]:
				m.look(0.9, 0.3).lathe([[0.05, 0], [0.052, 0.01], [0.015, 0.03], [0.02, 0.09], [0.012, 0.15], [0.03, 0.19], [0.0, 0.19]], _at(side * 0.07), t, _rot(), 10)
				m.look(0.0, 0.6).cyl(0.011, 0.05 + 0.03 * side, _at(side * 0.07, 0.19), pale, _rot(), 6)
		"thermos":
			m.look(0.1, 0.4).cyl(0.045, 0.25, _at(), t, _rot(), 12).look(0.8, 0.3).cyl(0.047, 0.06, _at(0, 0.25), "#a9abad", _rot(), 12, 0.04)
		"plant":
			m.look(0.0, 0.8).cyl(0.06, 0.12, _at(), "#9a5638", _rot(), 10, 0.08).cyl(0.074, 0.01, _at(0, 0.112), "#2a2018", _rot(), 10)
			for i: int in 9:
				var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4))
				m.look(0.0, 0.7).tube([_at(0, 0.11), way * 0.05 + _at(0, 0.2 + 0.012 * i), way * 0.13 + _at(0, 0.19 + 0.016 * i)], 0.008, "#6a5a3a" if i % 3 else "#4a5a34", 3)
		"teacup":
			m.look(0.0, 0.25).cyl(0.07, 0.01, _at(), "#e6dfce", _rot(), 12, 0.075).lathe([[0.02, 0], [0.04, 0.05], [0.037, 0.05], [0.0, 0.01]], _at(0, 0.01), "#e6dfce", _rot(), 12).tube([_at(0.038, 0.045), _at(0.065, 0.04), _at(0.03, 0.02)], 0.004, t, 4)
		# Machines
		"typewriter":
			m.look(0.1, 0.5).prism([[-0.17, 0], [0.15, 0], [0.15, 0.03], [0.02, 0.08], [0.0, 0.13], [-0.17, 0.13]], 0.31, _at(), "#26302e", _rot(0, -90, 0))
			m.look(0.0, 0.5).cyl(0.02, 0.36, _at(0, -0.035, -0.09), dark, _rot(0, 0, 90), 8)
			for row: int in 3:
				for i: int in 9:
					m.box(Vector3(0.02, 0.01, 0.018), _at(-0.108 + i * 0.027 + row * 0.006, 0.04 + row * 0.014, 0.125 - row * 0.033), "#d9d0ba")
			m.look(0.0, 0.9).box(Vector3(0.2, 0.14, 0.002), _at(0, 0.14, -0.1), "#e8e0cc", _rot(-14))
		"radio":
			m.look(0.0, 0.4).prism([[-0.15, 0], [0.15, 0], [0.15, 0.17], [0.1, 0.23], [-0.1, 0.23], [-0.15, 0.17]], 0.16, _at(), "#5a3420")
			m.look(0.0, 0.9).cyl(0.07, 0.006, _at(0, 0.12, 0.08), "#a08a5c", _rot(90), 14)
			m.look(0.5, 0.4).box(Vector3(0.12, 0.03, 0.006), _at(0, 0.055, 0.08), brass)
			m.look(0.0, 0.4)
			for x: float in [-0.07, 0.07]:
				m.cyl(0.014, 0.02, _at(x, 0.02, 0.09), t, _rot(90), 8)
		"telephone":
			m.look(0.0, 0.25).prism([[-0.1, 0], [0.1, 0], [0.09, 0.03], [0.05, 0.1], [-0.05, 0.1], [-0.09, 0.03]], 0.15, _at(), "#1b1a1a")
			m.tube([_at(-0.1, 0.12), _at(-0.06, 0.14), _at(0.06, 0.14), _at(0.1, 0.12)], 0.014, "#1b1a1a", 6)
			for x: float in [-0.1, 0.1]:
				m.cyl(0.028, 0.04, _at(x, 0.095), "#1b1a1a", _rot(), 8)
			m.look(0.0, 0.5).cyl(0.042, 0.008, _at(0, 0.045, 0.077), pale, _rot(90), 14).cyl(0.02, 0.01, _at(0, 0.045, 0.079), "#1b1a1a", _rot(90), 10)
		"camera":
			m.look(0.0, 0.7).box(Vector3(0.14, 0.085, 0.05), _at(), t).look(0.8, 0.35).box(Vector3(0.142, 0.02, 0.052), _at(0, 0.075), "#a9abad").cyl(0.03, 0.04, _at(0.0, 0.02, 0.04), "#a9abad", _rot(90), 12)
			m.look(0.0, 0.1).cyl(0.022, 0.042, _at(0, 0.02, 0.041), "#20303a", _rot(90), 12).look(0.0, 0.7).tube([_at(-0.07, 0.07), _at(-0.1, 0.02, 0.05), _at(0, 0.006, 0.1), _at(0.1, 0.02, 0.05), _at(0.07, 0.07)], 0.004, dark, 4)
		"binoculars", "opera_glasses":
			for side: float in [-1.0, 1.0]:
				m.look(0.1 if kind == "binoculars" else 0.9, 0.4).cyl(0.034, 0.09, _at(side * 0.042, 0.0), t, _rot(), 10, 0.026).cyl(0.023, 0.05, _at(side * 0.036, 0.09), dark, _rot(), 10)
			m.box(Vector3(0.05, 0.02, 0.02), _at(0, 0.07), t)
		"spool":
			m.look(0.0, 0.6).cyl(0.06, 0.01, _at(), "#a47a4a", _rot(), 12).cyl(0.045, 0.08, _at(0, 0.01), "#8a3a30", _rot(), 12).cyl(0.06, 0.01, _at(0, 0.09), "#a47a4a", _rot(), 12)
		# Play
		"bear":
			m.look(0.0, 0.95).ball(Vector3(0.15, 0.17, 0.13), _at(0, 0.02), t).ball(Vector3(0.12, 0.115, 0.11), _at(0, 0.17), t).ball(Vector3(0.05, 0.04, 0.05), _at(0, 0.185, 0.045), pale, _rot(), 6)
			for side: float in [-1.0, 1.0]:
				m.ball(Vector3.ONE * 0.045, _at(side * 0.045, 0.262), t, _rot(), 6).ball(Vector3(0.06, 0.06, 0.13), _at(side * 0.055, 0.0, 0.07), t, _rot(), 6).ball(Vector3(0.05, 0.12, 0.055), _at(side * 0.085, 0.07, 0.02), t, _rot(0, 0, side * 24), 6)
				m.look(0.0, 0.2).ball(Vector3.ONE * 0.014, _at(side * 0.022, 0.232, 0.05), dark, _rot(), 5).look(0.0, 0.95)
		"doll": # Faces the back of the shelf.
			m.look(0.0, 0.8).cyl(0.075, 0.17, _at(), "#7f97a6", _rot(), 10, 0.03).look(0.0, 0.3).ball(Vector3(0.085, 0.1, 0.09), _at(0, 0.17), "#e8d6c2")
			m.look(0.0, 0.9).ball(Vector3(0.1, 0.105, 0.075), _at(0, 0.175, 0.018), "#5a3a20")
			for side: float in [-1.0, 1.0]:
				m.look(0.0, 0.8).cyl(0.012, 0.09, _at(side * 0.05, 0.07), "#7f97a6", _rot(0, 0, side * 25), 5)
		"ball":
			m.look(0.0, 0.6).ball(Vector3.ONE * 0.2, _at(), t, _rot(), 14).cyl(0.0985, 0.03, _at(0, 0.085), pale, _rot(), 16)
		"boat":
			m.look(0.0, 0.6).prism([[-0.2, 0.07], [-0.14, 0.0], [0.13, 0.0], [0.2, 0.075]], 0.07, _at(), t).cyl(0.004, 0.3, _at(0, 0.06), "#a47a4a", _rot(), 5)
			m.look(0.0, 0.9).prism([[0.01, 0.1], [0.15, 0.1], [0.01, 0.34]], 0.004, _at(), "#e4dcc6").prism([[-0.01, 0.1], [-0.12, 0.1], [-0.01, 0.31]], 0.004, _at(), "#e4dcc6")
		"top":
			m.look(0.3, 0.35).lathe([[0.0, 0], [0.01, 0.02], [0.08, 0.07], [0.075, 0.09], [0.015, 0.12], [0.012, 0.16], [0.0, 0.165]], _at(0, 0.004, 0), t, _rot(0, 0, 20), 12)
		"racket":
			m.look(0.0, 0.5).ring(0.125, 0.007, _at(0.16, 0.012), "#a47a4a", _rot(), 16).tube([_at(0.035, 0.012), _at(-0.33, 0.012)], 0.013, "#7a4a2a")
			m.look(0.0, 0.7)
			for i: int in 5:
				m.box(Vector3(0.23 - absf(i - 2) * 0.03, 0.002, 0.002), _at(0.16, 0.012, (i - 2) * 0.04), pale).box(Vector3(0.002, 0.002, 0.23 - absf(i - 2) * 0.03), _at(0.16 + (i - 2) * 0.04, 0.012), pale)
		"bowling_ball":
			m.look(0.0, 0.15).ball(Vector3.ONE * 0.217, _at(), t, _rot(), 18).look(0.0, 0.8).cyl(0.014, 0.01, _at(-0.02, 0.196, 0.04), dark, _rot(20), 8).cyl(0.014, 0.01, _at(0.02, 0.196, 0.04), dark, _rot(20), 8)
		"bowling_pin":
			m.look(0.0, 0.3).lathe([[0.025, 0], [0.045, 0.05], [0.06, 0.115], [0.045, 0.2], [0.025, 0.25], [0.03, 0.31], [0.032, 0.34], [0.02, 0.375], [0.0, 0.381]], _at(), "#ece6d6", _rot(), 14).cyl(0.028, 0.014, _at(0, 0.255), "#a63a2c", _rot(), 14)
		"trophy":
			m.look(0.0, 0.4).box(Vector3(0.1, 0.06, 0.1), _at(), "#2a2320").look(0.95, 0.25).lathe([[0.03, 0], [0.012, 0.03], [0.015, 0.08], [0.055, 0.13], [0.065, 0.21], [0.06, 0.21], [0.0, 0.13]], _at(0, 0.06), t, _rot(), 12)
			for side: float in [-1.0, 1.0]:
				m.tube([_at(side * 0.06, 0.25), _at(side * 0.1, 0.24), _at(side * 0.095, 0.2), _at(side * 0.045, 0.18)], 0.005, t, 4)
		"snow_globe":
			m.look(0.0, 0.5).cyl(0.045, 0.03, _at(), "#2a2320", _rot(), 12).look(0.0, 0.08).ball(Vector3.ONE * 0.09, _at(0, 0.022), "#a9bcc4", _rot(), 12).look(0.0, 0.6).box(Vector3(0.016, 0.07, 0.016), _at(0, 0.03, 0.03), "#30343a")
		"music_box":
			m.look(0.0, 0.3).box(Vector3(0.16, 0.07, 0.11), _at(), "#4a2a18").box(Vector3(0.16, 0.012, 0.11), _at(0, 0.105, -0.05), "#4a2a18", _rot(75)).look(0.0, 0.9).box(Vector3(0.14, 0.004, 0.09), _at(0, 0.07), t)
			m.look(0.0, 0.5).cyl(0.018, 0.04, _at(0, 0.074), pale, _rot(), 8, 0.004).ball(Vector3.ONE * 0.014, _at(0, 0.112), "#e8d6c2", _rot(), 5)
		# Instruments
		"trumpet":
			m.look(0.95, 0.25).lathe([[0.006, 0.0], [0.008, 0.2], [0.02, 0.27], [0.06, 0.32], [0.056, 0.32], [0.0, 0.22]], _at(-0.02, 0.06), t, _rot(0, 0, -90), 12)
			m.tube([_at(0.0, 0.06), _at(-0.2, 0.06), _at(-0.23, 0.045), _at(-0.2, 0.03), _at(0.06, 0.03), _at(0.09, 0.045), _at(0.06, 0.06)], 0.007, t)
			for x: float in [-0.06, -0.03, 0.0]:
				m.cyl(0.011, 0.075, _at(x, 0.02), t, _rot(), 6)
		"drum":
			m.look(0.1, 0.4).cyl(0.17, 0.14, _at(), t, _rot(), 18).look(0.0, 0.7).cyl(0.168, 0.004, _at(0, 0.142), "#e4dcc6", _rot(), 18).look(0.8, 0.3).ring(0.173, 0.006, _at(0, 0.14), "#a9abad", _rot(), 18).ring(0.173, 0.006, _at(0, 0.006), "#a9abad", _rot(), 18)
			m.look(0.0, 0.5).tube([_at(-0.12, 0.155, 0.06), _at(0.16, 0.155, -0.02)], 0.006, "#a47a4a", 5).tube([_at(-0.13, 0.155, 0.02), _at(0.15, 0.155, 0.05)], 0.006, "#a47a4a", 5)
		"accordion":
			for side: float in [-1.0, 1.0]:
				m.look(0.0, 0.25).box(Vector3(0.07, 0.28, 0.15), _at(side * 0.15), t)
			for i: int in 6:
				m.look(0.0, 0.8).box(Vector3(0.03, 0.26, 0.135), _at(-0.095 + i * 0.038, 0.01), "#2a2320" if i % 2 else "#7a2a2a")
			for i: int in 8:
				m.look(0.0, 0.3).box(Vector3(0.004, 0.028, 0.05), _at(0.187, 0.02 + i * 0.031, 0.03), "#ece6d4")
		"bell":
			m.look(0.95, 0.25).lathe([[0.055, 0], [0.05, 0.02], [0.035, 0.06], [0.02, 0.08], [0.0, 0.085]], _at(), t, _rot(), 12).look(0.0, 0.5).cyl(0.012, 0.09, _at(0, 0.08), "#3b2417", _rot(), 8, 0.016)
		# From upstairs
		"bone":
			m.look(0.0, 0.8).tube([_at(-0.2, 0.035), _at(0, 0.03), _at(0.2, 0.035)], 0.021, "#cdbf9c", 7)
			for side: float in [-1.0, 1.0]:
				for z: float in [-0.024, 0.024]:
					m.ball(Vector3(0.07, 0.06, 0.055), _at(side * 0.21, 0.004, z), "#c6b792", _rot(), 7)
			m.box(Vector3(0.035, 0.002, 0.02), _at(-0.05, 0.05), "#e8e0cc")
		"skull":
			m.look(0.0, 0.8).ball(Vector3(0.12, 0.12, 0.16), _at(0, 0.03, -0.02), "#cdbf9c").box(Vector3(0.06, 0.05, 0.13), _at(0, 0.015, 0.1), "#c6b792", _rot(8))
			for side: float in [-1.0, 1.0]:
				m.ball(Vector3.ONE * 0.035, _at(side * 0.035, 0.075, 0.045), dark, _rot(), 6).tube([_at(side * 0.045, 0.12, -0.03), _at(side * 0.09, 0.17, -0.06), _at(side * 0.1, 0.22, -0.02)], 0.008, "#b9a87e", 5)
		"shell":
			m.look(0.0, 0.35).lathe([[0.0, 0], [0.05, 0.03], [0.06, 0.06], [0.04, 0.09], [0.042, 0.1], [0.025, 0.12], [0.026, 0.127], [0.0, 0.16]], _at(-0.07, 0.055), "#d6b394", _rot(0, 0, -80), 10)
		"hotel_key":
			m.look(0.9, 0.3).ring(0.02, 0.004, _at(-0.07, 0.07, 0.035), t, _rot(90), 10).box(Vector3(0.07, 0.008, 0.005), _at(-0.018, 0.066, 0.035), t).box(Vector3(0.012, 0.018, 0.004), _at(0.01, 0.05, 0.035), t)
			m.look(0.0, 0.35).prism([[-0.02, 0.0], [0.02, 0.0], [0.028, 0.03], [0.02, 0.06], [-0.02, 0.06], [-0.028, 0.03]], 0.008, _at(-0.08, 0.0, 0.035), "#2f5a44").look(0.0, 0.7).box(Vector3(0.2, 0.09, 0.02), _at(0, 0, 0.018), "#8a6a44", _rot(-6))
		"keys":
			m.look(0.9, 0.35).ring(0.035, 0.003, _at(0, 0.006), t, _rot(), 14)
			for i: int in 7:
				var way := Vector3(sin(0.4 + i * 0.45), 0, cos(0.4 + i * 0.45))
				m.tube([way * 0.033 + _at(0, 0.006), way * (0.09 + 0.008 * (i % 3)) + _at(0, 0.006)], 0.004, t, 4)
		"brick":
			m.look(0.0, 0.95).box(Vector3(0.21, 0.065, 0.1), _at(), "#8a4a36")
		"nothing": # A tag with no thing.
			m.look(0.0, 0.8).box(Vector3(0.24, 0.012, 0.16), _at(), "#8a6a44")
		_:
			push_error("No such thing: " + kind)
			m.box(Vector3.ONE * 0.1, _at(), t)
	return m


## Lifts loose parts until the lowest touches the ground.
static func _at_ground(points: PackedVector3Array) -> PackedVector3Array:
	var low := INF
	for point: Vector3 in points:
		low = minf(low, point.y)
	return Transform3D(Basis.IDENTITY, Vector3(0, -low, 0)) * points


static func _shoe(m: FreightMesh, x: float, upper: String, toe: String, sole: String, lift := 0.0) -> void:
	m.look(0.0, 0.6).prism([[-0.135, 0], [0.135, 0], [0.145, 0.012], [0.135, 0.022], [-0.135, 0.022]], 0.085, Vector3(x, lift, 0), sole, Vector3(0, -90, 0))
	m.look(0.0, 0.45).prism([[-0.13, 0.02], [0.04, 0.02], [0.04, 0.07], [-0.03, 0.095], [-0.06, 0.1], [-0.13, 0.1]], 0.075, Vector3(x, lift, 0), upper, Vector3(0, -90, 0))
	m.ball(Vector3(0.08, 0.075, 0.17), Vector3(x, lift + 0.005, 0.058), toe)
	m.look(0.0, 0.95).box(Vector3(0.045, 0.004, 0.09), Vector3(x, lift + 0.099, -0.085), "#0f0e0e")
