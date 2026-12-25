class_name GymBathsThings
## What people left in their lockers. Each entry in data/gym/baths.json names a
## `look` below and says what it does: `say` something, `read` a document, or be
## taken away (`title`, `verb`, `does`). `at` is x, y, z from the middle of the
## locker's floor, and `color` its main color.

const Pieces := preload("res://game/props/mall/pieces.gd")
const SHELF := 0.625


static func fill(owner: GymBathsLockers, root: Node3D, number: int, things: Array) -> void:
	for i: int in things.size():
		var thing: Dictionary = things[i]
		var key := "%d:%d" % [number, i]
		if owner.taken.has(key):
			continue
		var place: Array = thing.get("at", [0, 0, 0])
		var spot := owner.pivot(Vector3(place[0], place[1], place[2]), root)
		spot.rotation.y = deg_to_rad(float(thing.get("turn", 0.0)))
		if thing.has("read"):
			var page := Document.new()
			page.text = String(thing.read)
			page.lying = not thing.get("standing", true)
			spot.add_child(page)
			if not page.lying:
				page.rotation.x = -0.12
			continue
		var size := _draw(String(thing.look), spot, String(thing.get("color", "#3f8f5f")))
		if thing.has("say") or thing.has("title"):
			var action := _take.bind(owner, spot, thing, key, size) if thing.has("title") else _say.bind(owner, spot, thing)
			var words := "Take " + String(thing.title).to_lower() if thing.has("title") else String(thing.get("prompt", "Look"))
			owner.handle(words, size.max(Vector3.ONE * 0.07), _middle(String(thing.look), size), action, spot)
		if thing.look == "radio":
			_wire_radio(owner, spot)


## Things that hang have their origin at the hook.
static func _middle(look: String, size: Vector3) -> Vector3:
	return Vector3(0, -size.y / 2.0 if look in ["robe", "whistle", "goggles", "medal", "rope", "tie", "jacket", "cap_hung"] else size.y / 2.0, 0)


static func _say(_player: Player, owner: GymBathsLockers, spot: Node3D, thing: Dictionary) -> void:
	Sounds.play(spot, String(thing.get("sound", "rustle")), Vector3.ZERO, -10.0, float(thing.get("pitch", 1.0)))
	Captions.say(owner, String(thing.say))


static func _take(player: Player, owner: GymBathsLockers, spot: Node3D, thing: Dictionary, key: String, size: Vector3) -> void:
	owner.taken[key] = true
	spot.queue_free()
	Hands.of(player).take(item(thing, size))
	Sounds.play(player, "rustle", Vector3(0, 1.2, 0), -14.0)
	if thing.has("say"):
		Captions.say(owner, String(thing.say))


## The thing as something to carry. `uses` lines are said in turn; after the last
## of an `eaten` thing, it is gone.
static func item(thing: Dictionary, size: Vector3) -> Held:
	var held := Held.new(StringName("gym_" + String(thing.look)), String(thing.title), size)
	_draw(String(thing.look), held, String(thing.get("color", "#3f8f5f")))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, -0.35, 0)), Vector3(0.2, -0.25 - size.y * 0.5, -0.5))
	if thing.has("does"):
		held.verb = String(thing.verb)
		held.data["used"] = 0
		held.on_use = func(by: Player) -> void:
			var lines: Array = thing.does
			var used := int(held.data.used)
			held.data.used = used + 1
			Sounds.play(by, String(thing.get("sound", "rustle")), Vector3(0, 1.3, 0), -8.0, float(thing.get("pitch", 1.0)))
			Captions.say(by, String(lines[used % lines.size()]))
			if thing.get("eaten", false) and used + 1 >= lines.size():
				Hands.of(by).discard()
	return held


static func _wire_radio(owner: GymBathsLockers, spot: Node3D) -> void:
	var tune := owner.loop("loop_gym_baths_radio", Vector3(0, 0.1, 0.05), -9.0, 15.0, spot)
	var button := owner.handle("Press play", Vector3(0.3, 0.2, 0.12), Vector3(0, 0.1, 0.02), func(_player: Player) -> void: pass, spot)
	button.used.connect(func(_player: Player) -> void:
		Sounds.play(spot, "office80_tape_key", Vector3.ZERO, -8.0)
		if tune.playing:
			tune.stop()
		else:
			tune.play()
			Captions.say(owner, "The tape is labeled LAPS.")
		button.prompt = "Press stop" if tune.playing else "Press play")


## Draws a thing and returns how big it is.
static func _draw(look: String, to: Node3D, color: String) -> Vector3:
	var made := BowlingAssembly.new()
	var main := color + " r0.6"
	var cloth := color + " r0.95"
	var white := "#f1ece0 r0.7"
	var ink := "#1c2b4a r0.6"
	var size := Vector3(0.12, 0.12, 0.12)
	match look:
		"shoes":
			size = Vector3(0.24, 0.12, 0.3)
			for side: float in [-1.0, 1.0]:
				var at := Vector3(side * 0.058, 0, 0)
				made.rounded(Vector3(0.09, 0.024, 0.285), 0.011, at + Vector3(0, 0.012, 0), white)
				made.rounded(Vector3(0.082, 0.055, 0.16), 0.026, at + Vector3(0, 0.044, 0.055), main)
				made.rounded(Vector3(0.08, 0.092, 0.12), 0.026, at + Vector3(0, 0.062, -0.075), main)
				made.ball(Vector3(0.058, 0.01, 0.085), at + Vector3(0, 0.107, -0.078), "#26282a r0.9")
				made.box(Vector3(0.086, 0.012, 0.03), at + Vector3(0, 0.05, 0.0), white, Vector3(18, 0, 0))
				for i: int in 4:
					made.box(Vector3(0.042, 0.004, 0.007), at + Vector3(0, 0.084 - i * 0.0055, -0.012 + i * 0.02), white, Vector3(16, 0, 0))
		"dress_shoes":
			size = Vector3(0.22, 0.09, 0.29)
			for side: float in [-1.0, 1.0]:
				var at := Vector3(side * 0.056, 0, 0)
				made.rounded(Vector3(0.076, 0.012, 0.28), 0.005, at + Vector3(0, 0.012, 0), "#17130f r0.5")
				made.rounded(Vector3(0.064, 0.02, 0.06), 0.004, at + Vector3(0, 0.01, -0.1), "#17130f r0.5")
				made.rounded(Vector3(0.074, 0.045, 0.17), 0.022, at + Vector3(0, 0.038, 0.05), color + " r0.15")
				made.rounded(Vector3(0.07, 0.06, 0.12), 0.02, at + Vector3(0, 0.05, -0.075), color + " r0.15")
				made.ball(Vector3(0.05, 0.01, 0.08), at + Vector3(0, 0.08, -0.075), "#c8a878 r0.8")
		"towel":
			size = Vector3(0.27, 0.12, 0.2)
			var folded := MeshInstance3D.new()
			folded.mesh = Pieces.of("gym_towels", "Plain")
			folded.material_override = Pieces.paint(Color(color), 0.95)
			folded.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			to.add_child(folded)
		"robe":
			size = Vector3(0.28, 0.78, 0.12)
			made.tube([Vector3(-0.13, -0.075, 0), Vector3(0, -0.015, 0), Vector3(0.13, -0.075, 0)], 0.008, "maple", 6)
			made.prism(PackedVector2Array([Vector2(-0.04, -0.02), Vector2(-0.135, -0.075), Vector2(-0.165, -0.4), Vector2(-0.11, -0.41), Vector2(-0.105, -0.2), Vector2(-0.125, -0.78), Vector2(0.125, -0.78), Vector2(0.105, -0.2), Vector2(0.11, -0.41), Vector2(0.165, -0.4), Vector2(0.135, -0.075), Vector2(0.04, -0.02)]), 0.07, Vector3.ZERO, cloth)
			made.box(Vector3(0.024, 0.52, 0.01), Vector3(-0.022, -0.27, 0.037), white, Vector3(0, 0, -7))
			made.box(Vector3(0.024, 0.52, 0.01), Vector3(0.026, -0.27, 0.039), white, Vector3(0, 0, 7))
			made.rounded(Vector3(0.235, 0.032, 0.085), 0.01, Vector3(0, -0.36, 0), white)
			made.box(Vector3(0.022, 0.16, 0.008), Vector3(0.02, -0.44, 0.045), white, Vector3(0, 0, 6))
		"jacket":
			size = Vector3(0.3, 0.52, 0.1)
			made.tube([Vector3(-0.13, -0.06, 0), Vector3(0, -0.012, 0), Vector3(0.13, -0.06, 0)], 0.008, "maple", 6)
			made.prism(PackedVector2Array([Vector2(-0.045, -0.02), Vector2(-0.14, -0.06), Vector2(-0.165, -0.46), Vector2(-0.115, -0.47), Vector2(-0.105, -0.2), Vector2(-0.112, -0.5), Vector2(0.112, -0.5), Vector2(0.105, -0.2), Vector2(0.115, -0.47), Vector2(0.165, -0.46), Vector2(0.14, -0.06), Vector2(0.045, -0.02)]), 0.06, Vector3.ZERO, main)
			made.box(Vector3(0.006, 0.45, 0.002), Vector3(0, -0.27, 0.031), "chrome")
			for side: float in [-1.0, 1.0]:
				made.box(Vector3(0.012, 0.36, 0.064), Vector3(side * 0.143, -0.26, 0), white, Vector3(0, 0, side * 3.5))
				made.rounded(Vector3(0.05, 0.022, 0.064), 0.006, Vector3(side * 0.14, -0.46, 0), white)
			made.rounded(Vector3(0.23, 0.03, 0.064), 0.01, Vector3(0, -0.5, 0), white)
			made.box(Vector3(0.09, 0.05, 0.07), Vector3(0, -0.025, 0), main)
		"radio":
			size = Vector3(0.3, 0.2, 0.1)
			made.rounded(Vector3(0.3, 0.17, 0.085), 0.012, Vector3(0, 0.085, 0), color + " r0.35")
			made.rounded(Vector3(0.28, 0.15, 0.004), 0.002, Vector3(0, 0.085, 0.043), "#26282a r0.5")
			for side: float in [-1.0, 1.0]:
				made.cylinder(0.042, 0.004, Vector3(side * 0.09, 0.075, 0.0455), "#8d9296 r0.4 m0.8", Vector3(90, 0, 0), 24)
				made.cylinder(0.014, 0.004, Vector3(side * 0.09, 0.075, 0.048), "#26282a r0.5", Vector3(90, 0, 0), 16)
			made.box(Vector3(0.075, 0.048, 0.003), Vector3(0, 0.082, 0.046), "#6b7378 r0.1")
			made.box(Vector3(0.05, 0.02, 0.001), Vector3(0, 0.084, 0.048), white)
			made.box(Vector3(0.24, 0.016, 0.003), Vector3(0, 0.145, 0.046), "#f2b632 r0.4")
			for i: int in 5:
				made.rounded(Vector3(0.02, 0.01, 0.018), 0.002, Vector3(-0.05 + i * 0.025, 0.173, 0.015), "#e4572e r0.4" if i == 0 else white)
			made.tube([Vector3(-0.13, 0.165, 0), Vector3(-0.125, 0.2, 0), Vector3(0.125, 0.2, 0), Vector3(0.13, 0.165, 0)], 0.006, "chrome", 6)
		"trophy":
			size = Vector3(0.16, 0.27, 0.1)
			made.rounded(Vector3(0.1, 0.05, 0.1), 0.004, Vector3(0, 0.025, 0), "#1d1f24 r0.3")
			made.box(Vector3(0.07, 0.022, 0.001), Vector3(0, 0.026, 0.0505), "chrome")
			made.lathe([Vector2(0.034, 0), Vector2(0.03, 0.008), Vector2(0.009, 0.02), Vector2(0.009, 0.05), Vector2(0.02, 0.06), Vector2(0.05, 0.1), Vector2(0.058, 0.17), Vector2(0.06, 0.2), Vector2(0.055, 0.2), Vector2(0.045, 0.11), Vector2(0, 0.075)], Vector3(0, 0.05, 0), "#e0b23c r0.2 m1")
			for side: float in [-1.0, 1.0]:
				made.tube([Vector3(side * 0.054, 0.21, 0), Vector3(side * 0.08, 0.215, 0), Vector3(side * 0.082, 0.17, 0), Vector3(side * 0.045, 0.14, 0)], 0.004, "#e0b23c r0.2 m1", 6)
		"sandwich":
			size = Vector3(0.15, 0.075, 0.14)
			made.box(Vector3(0.2, 0.0015, 0.19), Vector3(0, 0.001, 0), "#f4f1ea r0.5", Vector3(0, 12, 0))
			for level: Array in [[0.013, 0.02, "#c89a5c r0.95"], [0.027, 0.006, "#4f9a3c r0.8"], [0.034, 0.008, "#d8584a r0.5"], [0.042, 0.006, "#f2c84c r0.6"], [0.057, 0.022, "#c89a5c r0.95"]]:
				made.prism(PackedVector2Array([Vector2(-0.066, -0.055), Vector2(0.066, -0.055), Vector2(-0.066, 0.066)]), level[1], Vector3(0, level[0], 0), level[2], Vector3(-90, 0, 0))
		"thermos":
			size = Vector3(0.09, 0.28, 0.09)
			made.lathe([Vector2(0, 0), Vector2(0.041, 0), Vector2(0.041, 0.19), Vector2(0.034, 0.21), Vector2(0.032, 0.212), Vector2(0.032, 0.27), Vector2(0, 0.275)], Vector3.ZERO, main)
			made.cylinder(0.0415, 0.03, Vector3(0, 0.12, 0), white)
			made.cylinder(0.0332, 0.05, Vector3(0, 0.242, 0), white)
		"book":
			size = Vector3(0.14, 0.035, 0.2)
			made.box(Vector3(0.132, 0.026, 0.19), Vector3(-0.002, 0.016, 0), "#efe8d6 r0.9")
			for y: float in [0.0015, 0.0305]:
				made.box(Vector3(0.14, 0.003, 0.2), Vector3(0, y, 0), main)
			made.box(Vector3(0.003, 0.032, 0.2), Vector3(-0.0695, 0.016, 0), main)
			made.box(Vector3(0.09, 0.0006, 0.012), Vector3(0, 0.0323, -0.05), white)
			made.box(Vector3(0.06, 0.0006, 0.007), Vector3(0, 0.0323, -0.025), white)
		"bottle":
			size = Vector3(0.07, 0.2, 0.07)
			made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.01), Vector2(0.032, 0.12), Vector2(0.012, 0.15), Vector2(0.012, 0.165), Vector2(0, 0.165)], Vector3.ZERO, color + " r0.12")
			made.cylinder(0.015, 0.03, Vector3(0, 0.178, 0), "chrome")
			made.cylinder(0.0325, 0.055, Vector3(0, 0.065, 0), white)
			made.cylinder(0.0328, 0.01, Vector3(0, 0.075, 0), "#e4572e r0.6")
		"duck":
			size = Vector3(0.09, 0.09, 0.1)
			made.ball(Vector3(0.075, 0.05, 0.095), Vector3(0, 0.027, 0), color + " r0.35")
			made.ball(Vector3(0.05, 0.048, 0.05), Vector3(0, 0.067, 0.022), color + " r0.35")
			made.ball(Vector3(0.024, 0.01, 0.024), Vector3(0, 0.062, 0.05), "#e4572e r0.4")
			made.ball(Vector3(0.03, 0.03, 0.03), Vector3(0, 0.046, -0.045), color + " r0.35", Vector3(30, 0, 0))
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.007, 0.008, 0.007), Vector3(side * 0.015, 0.076, 0.042), "#17130f r0.2")
		"photo":
			size = Vector3(0.12, 0.16, 0.02)
			made.rounded(Vector3(0.12, 0.155, 0.008), 0.002, Vector3(0, 0.078, 0), "chrome", Vector3(-10, 0, 0))
			made.box(Vector3(0.102, 0.137, 0.001), Vector3(0, 0.0788, 0.0045), color + " r0.4", Vector3(-10, 0, 0))
			made.ball(Vector3(0.026, 0.03, 0.002), Vector3(-0.018, 0.1, 0.002), "#d8a880 r0.8")
			made.ball(Vector3(0.05, 0.05, 0.002), Vector3(-0.018, 0.06, 0.0085), "#1c2b4a r0.8")
			made.ball(Vector3(0.026, 0.03, 0.002), Vector3(0.024, 0.094, 0.003), "#8a5a3c r0.8")
			made.ball(Vector3(0.048, 0.05, 0.002), Vector3(0.024, 0.055, 0.0095), "#f2b632 r0.8")
		"racket":
			size = Vector3(0.22, 0.6, 0.06)
			var ring: Array[Vector3] = []
			for i: int in 25:
				ring.append(Vector3(cos(TAU * i / 24.0) * 0.095, 0.46 + sin(TAU * i / 24.0) * 0.12, 0))
			made.tube(ring, 0.008, "maple", 6)
			for i: int in 9:
				var x := (i - 4) * 0.02
				var high := 0.115 * sqrt(1.0 - pow(x / 0.095, 2.0))
				made.box(Vector3(0.0012, high * 2.0, 0.0012), Vector3(x, 0.46, 0), "#efe8d6 r0.6")
				made.box(Vector3(0.19 * sqrt(1.0 - pow(x * 1.2 / 0.12, 2.0)), 0.0012, 0.0012), Vector3(0, 0.46 + x * 1.2, 0), "#efe8d6 r0.6")
			made.cylinder(0.011, 0.2, Vector3(0, 0.25, 0), "maple")
			made.cylinder(0.016, 0.17, Vector3(0, 0.085, 0), main)
		"rope":
			size = Vector3(0.14, 0.4, 0.08)
			for turn: int in 3:
				made.tube([Vector3(-0.03 - turn * 0.008, 0, turn * 0.01), Vector3(-0.045, -0.28 - turn * 0.02, turn * 0.01), Vector3(0, -0.34 - turn * 0.02, turn * 0.01), Vector3(0.045, -0.28 - turn * 0.02, turn * 0.01), Vector3(0.03 + turn * 0.008, 0, turn * 0.01)], 0.004, white, 6)
			for side: float in [-1.0, 1.0]:
				made.cylinder(0.013, 0.12, Vector3(side * 0.055, -0.1, 0.03), main, Vector3(0, 0, side * 8))
		"clock":
			size = Vector3(0.12, 0.13, 0.06)
			made.cylinder(0.055, 0.045, Vector3(0, 0.065, 0), main, Vector3(90, 0, 0), 28)
			made.cylinder(0.047, 0.002, Vector3(0, 0.065, 0.0232), white, Vector3(90, 0, 0), 28)
			made.box(Vector3(0.004, 0.026, 0.001), Vector3(0.008, 0.075, 0.0248), ink, Vector3(0, 0, -40))
			made.box(Vector3(0.003, 0.036, 0.001), Vector3(0, 0.082, 0.0248), ink)
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.042, 0.03, 0.04), Vector3(side * 0.028, 0.127, 0), "chrome", Vector3(0, 0, side * -28))
				made.cylinder(0.005, 0.03, Vector3(side * 0.035, 0.012, 0), "chrome", Vector3(0, 0, side * 25))
		"plant":
			size = Vector3(0.14, 0.22, 0.14)
			made.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.05, 0.075), Vector2(0.044, 0.075), Vector2(0.042, 0.065), Vector2(0, 0.065)], Vector3.ZERO, "#c0603c r0.9")
			for i: int in 9:
				var turn := i * 2.4
				made.ball(Vector3(0.018, 0.1 + 0.02 * (i % 3), 0.01), Vector3(cos(turn) * 0.022, 0.12 + 0.008 * (i % 4), sin(turn) * 0.022), main, Vector3(rad_to_deg(sin(turn)) * 0.45, 0, -rad_to_deg(cos(turn)) * 0.45), 8)
		"hat":
			size = Vector3(0.28, 0.12, 0.3)
			made.lathe([Vector2(0.145, 0.012), Vector2(0.13, 0.002), Vector2(0.09, 0.006), Vector2(0.086, 0.07), Vector2(0.07, 0.105), Vector2(0.03, 0.09), Vector2(0, 0.088)], Vector3.ZERO, cloth)
			made.lathe([Vector2(0.0905, 0.01), Vector2(0.0885, 0.036)], Vector3.ZERO, ink)
		"umbrella":
			size = Vector3(0.1, 0.78, 0.1)
			made.lathe([Vector2(0.004, 0), Vector2(0.018, 0.12), Vector2(0.034, 0.5), Vector2(0.02, 0.54), Vector2(0.008, 0.55)], Vector3.ZERO, main, Vector3.ZERO, 10)
			made.cylinder(0.006, 0.12, Vector3(0, 0.6, 0), "chrome")
			made.tube([Vector3(0, 0.64, 0), Vector3(0, 0.73, 0), Vector3(0.02, 0.765, 0), Vector3(0.05, 0.76, 0), Vector3(0.06, 0.73, 0)], 0.01, "maple", 8)
		"lunchbox":
			size = Vector3(0.24, 0.2, 0.11)
			made.rounded(Vector3(0.24, 0.16, 0.1), 0.012, Vector3(0, 0.08, 0), color + " r0.35")
			made.box(Vector3(0.242, 0.004, 0.102), Vector3(0, 0.09, 0), "chrome")
			made.tube([Vector3(-0.045, 0.158, 0), Vector3(-0.04, 0.19, 0), Vector3(0.04, 0.19, 0), Vector3(0.045, 0.158, 0)], 0.007, ink, 6)
			made.cylinder(0.05, 0.002, Vector3(0, 0.075, 0.051), white, Vector3(90, 0, 0), 24)
			made.cylinder(0.034, 0.003, Vector3(0, 0.075, 0.0512), "#e4572e r0.4", Vector3(90, 0, 0), 24)
		"medal":
			size = Vector3(0.07, 0.3, 0.02)
			for side: float in [-1.0, 1.0]:
				made.box(Vector3(0.018, 0.24, 0.002), Vector3(side * 0.02, -0.115, 0), main, Vector3(0, 0, side * 9))
			made.cylinder(0.03, 0.005, Vector3(0, -0.262, 0), "#e0b23c r0.22 m1", Vector3(90, 0, 0), 28)
			made.text("2", 0.03, Vector3(0, -0.262, 0.0028), "#8a6a1c r0.5", "round")
		"goggles":
			size = Vector3(0.15, 0.16, 0.05)
			made.tube([Vector3(-0.06, -0.12, 0), Vector3(-0.045, -0.02, -0.01), Vector3(0, 0, -0.01), Vector3(0.045, -0.02, -0.01), Vector3(0.06, -0.12, 0)], 0.004, ink, 6)
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.062, 0.044, 0.03), Vector3(side * 0.036, -0.13, 0.008), color + " r0.12")
			made.box(Vector3(0.02, 0.005, 0.005), Vector3(0, -0.128, 0.014), ink)
		"cap":
			size = Vector3(0.19, 0.1, 0.22)
			made.ball(Vector3(0.18, 0.15, 0.2), Vector3(0, 0.02, 0), color + " r0.55")
			made.ball(Vector3(0.184, 0.02, 0.204), Vector3(0, 0.03, 0), white)
		"whistle":
			size = Vector3(0.06, 0.26, 0.04)
			made.tube([Vector3(0, 0, 0), Vector3(-0.02, -0.1, 0), Vector3(0, -0.215, 0), Vector3(0.02, -0.1, 0), Vector3(0, 0, 0)], 0.0025, main, 6)
			made.cylinder(0.014, 0.016, Vector3(0, -0.235, 0), "chrome", Vector3(90, 0, 0))
			made.box(Vector3(0.03, 0.01, 0.014), Vector3(0.02, -0.226, 0), "chrome")
		"harmonica":
			size = Vector3(0.11, 0.03, 0.035)
			made.rounded(Vector3(0.105, 0.024, 0.028), 0.006, Vector3(0, 0.013, 0), "chrome")
			made.box(Vector3(0.095, 0.007, 0.001), Vector3(0, 0.013, 0.0142), "#8a2a20 r0.6")
		"globe":
			size = Vector3(0.09, 0.1, 0.09)
			made.lathe([Vector2(0.04, 0), Vector2(0.036, 0.022), Vector2(0, 0.022)], Vector3.ZERO, main)
			made.ball(Vector3(0.05, 0.02, 0.05), Vector3(0, 0.028, 0), white)
			for i: int in 5:
				made.box(Vector3(0.007, 0.018 + 0.007 * (i % 3), 0.007), Vector3(-0.016 + i * 0.008, 0.042, 0.004 * (i % 2)), ink)
			var glass := MeshInstance3D.new()
			glass.mesh = Shapes.sphere(Vector3.ONE * 0.074, Blocks.material("glass"))
			glass.position.y = 0.054
			to.add_child(glass)
		"ball":
			size = Vector3.ONE * 0.24
			made.ball(Vector3.ONE * 0.238, Vector3(0, 0.12, 0), color + " r0.8", Vector3.ZERO, 24)
			made.lathe([Vector2(0.12, -0.002), Vector2(0.12, 0.002)], Vector3(0, 0.12, 0), "#26282a r0.9", Vector3(20, 0, 25))
			made.lathe([Vector2(0.12, -0.002), Vector2(0.12, 0.002)], Vector3(0, 0.12, 0), "#26282a r0.9", Vector3(110, 0, 25))
		"tin":
			size = Vector3(0.1, 0.06, 0.1)
			made.cylinder(0.05, 0.045, Vector3(0, 0.0225, 0), main)
			made.cylinder(0.052, 0.014, Vector3(0, 0.05, 0), "chrome")
			made.text("CHALK", 0.018, Vector3(0, 0.0575, 0), ink, "round", Vector3(-90, 0, 0))
		"fish_tank":
			size = Vector3(0.24, 0.2, 0.16)
			made.box(Vector3(0.23, 0.02, 0.15), Vector3(0, 0.01, 0), "#e8c070 r0.95")
			made.box(Vector3(0.22, 0.12, 0.14), Vector3(0, 0.085, 0), "#8cc8d8 r0.05 a0.35")
			made.ball(Vector3(0.05, 0.026, 0.012), Vector3(-0.03, 0.09, 0), "#e4572e r0.3")
			made.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.014), Vector2(0.022, -0.014)]), 0.004, Vector3(-0.008, 0.09, 0), "#e4572e r0.3")
			for i: int in 3:
				made.tube([Vector3(0.05 + i * 0.015, 0.02, -0.02), Vector3(0.045 + i * 0.018, 0.07, -0.02), Vector3(0.055 + i * 0.012, 0.13 - i * 0.02, -0.02)], 0.003, "#3f8f5f r0.7", 5)
			for x: float in [-0.113, 0.113]:
				for z: float in [-0.073, 0.073]:
					made.box(Vector3(0.006, 0.17, 0.006), Vector3(x, 0.095, z), "chrome")
		"hanger":
			size = Vector3(0.28, 0.12, 0.03)
			made.tube([Vector3(-0.13, -0.08, 0), Vector3(0, -0.02, 0), Vector3(0.13, -0.08, 0), Vector3(-0.13, -0.08, 0)], 0.0024, "chrome", 5)
	var mesh := made.build()
	if mesh.get_surface_count() > 0:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		to.add_child(node)
	return size
