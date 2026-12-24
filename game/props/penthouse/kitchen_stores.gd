class_name PenthouseStores
## What is inside the kitchen's and dining room's cupboards and drawers.

const TINS: Array[String] = ["FLOUR", "SUGAR", "RICE", "SALT", "OATS", "BARLEY", "COCOA", "TEA"]


## Fills a cupboard. `inside` is the middle of its bottom and `shelf` the height
## of the shelf over it.
static func cupboard(prop: Prop, inside: Node3D, holds: String, width: float, shelf: float) -> void:
	var up := shelf + 0.012
	match holds:
		"pots":
			PenthouseLarder.model("brass_pot_01", Vector3(-0.09, 0, 0), inside)
			PenthouseLarder.model("brass_pot_02", Vector3(0.0, up, 0.02), inside)
			_mesh(inside, "lids", func() -> Mesh:
				var parts: Array = []
				for i: int in 3:
					parts.append([PenthouseLarder.turned([Vector2(0, 0.03), Vector2(0.012, 0.03), Vector2(0.012, 0.014), Vector2(0.06, 0.01), Vector2(0.1 - i * 0.012, 0)], PenthouseLarder.BRASS), PenthouseLarder.tilted(Vector3(1.35, 0, 0), Vector3(0.17, 0.1, -0.1 + i * 0.05))])
				return PenthouseLarder.gather(parts), Vector3.ZERO)
		"plates":
			_stack(inside, 9, Vector3(-0.12, 0, 0.02), 0.115)
			_stack(inside, 6, Vector3(0.14, 0, -0.02), 0.085)
			_stack(inside, 12, Vector3(-0.1, up, 0), 0.095)
			for i: int in 2:
				PenthouseLarder.offer(prop, PenthouseLarder.plate(), Vector3(0.13, up + i * 0.012, 0.03), inside)
		"cups":
			for i: int in 6:
				PenthouseLarder.offer(prop, PenthouseLarder.cup(), Vector3((i % 3 - 1) * 0.15, up if i > 2 else 0.0, 0.06 - (i % 2) * 0.09), inside, i * 0.7)
		"glasses":
			for i: int in 6:
				PenthouseLarder.offer(prop, PenthouseLarder.glass(), Vector3((i % 3 - 1) * 0.14, up if i > 2 else 0.0, 0.05 - (i % 2) * 0.08), inside)
		"tins":
			for i: int in 7:
				_tin(inside, TINS[i], Vector3((i % 4 - 1.5) * width * 0.23, 0.0 if i < 4 else up, 0.03 - (i % 2) * 0.05), i)
		"jars":
			_mesh(inside, "jars", _jars, Vector3.ZERO)
			PenthouseLarder.offer(prop, PenthouseLarder.make("olives"), Vector3(-0.12, up, 0.06), inside)
			PenthouseLarder.offer(prop, PenthouseLarder.make("olives"), Vector3(-0.02, up, 0.04), inside)
			_one_for_ivy(prop, inside, Vector3(0.14, up, 0.05))
		"biscuits":
			_tin(inside, "GINGER", Vector3(-0.13, 0, -0.03), 9)
			_stack(inside, 1, Vector3(0.08, 0, 0.05), 0.095)
			for i: int in 5:
				PenthouseLarder.offer(prop, PenthouseLarder.make("biscuit"), Vector3(0.08 + cos(i * 1.256) * 0.045, 0.008, 0.05 + sin(i * 1.256) * 0.045), inside)
			for i: int in 3:
				PenthouseLarder.offer(prop, PenthouseLarder.make("chocolate"), Vector3(-0.1 + i * 0.11, up, 0.03), inside, 1.4 + i * 0.1)
		"pantry": # Tall, with four shelves.
			for i: int in 3:
				_tin(inside, TINS[i + 5], Vector3((i - 1) * width * 0.3, up, 0.02), i + 1)
			_mesh(inside, "jars", _jars, Vector3(0, 1.268, 0))
			_mesh(inside, "sacks", func() -> Mesh:
				var parts: Array = []
				for i: int in 2:
					parts.append([PenthouseLarder.slab(Vector3(0.22, 0.3, 0.18), 0.06, "#c8b48a r0.95"), Vector3(i * 0.24 - 0.12, 0.15, 0)])
					parts.append([PenthouseLarder.slab(Vector3(0.14, 0.06, 0.1), 0.02, "#c8b48a r0.95"), Vector3(i * 0.24 - 0.12, 0.32, 0)])
				return PenthouseLarder.gather(parts), Vector3.ZERO)
			for i: int in 3:
				PenthouseLarder.offer(prop, PenthouseLarder.make("onion"), Vector3((i - 1) * 0.1, 1.638, 0.05 - (i % 2) * 0.05), inside, i * 1.5)
		"wine":
			for i: int in 6:
				var which: String = ["bordeaux", "alsace", "burgundy", "champagne"][i % 4]
				PenthouseLarder.model("wine_bottles_01", Vector3((i % 3 - 1) * 0.13, 0.0, 0.05 if i < 3 else -0.08), inside, "wine_bottles_01_" + which)
			for i: int in 4:
				PenthouseLarder.offer(prop, PenthouseLarder.glass(), Vector3((i - 1.5) * 0.12, up, 0.02), inside)
		"linen":
			_mesh(inside, "linen", _linen, Vector3.ZERO)
			_mesh(inside, "linen", _linen, Vector3(0, up, 0))
		"candles":
			_mesh(inside, "candles", _candles, Vector3.ZERO)
			PenthouseLarder.offer(prop, PenthouseLarder.make("matches"), Vector3(0.1, up, 0.06), inside, 0.4)
		"pail":
			_mesh(inside, "pail", func() -> Mesh: return PenthouseLarder.gather([
				[PenthouseLarder.turned([Vector2(0, 0.004), Vector2(0.09, 0.004), Vector2(0.09, 0), Vector2(0.125, 0.24), Vector2(0.12, 0.24), Vector2(0.088, 0.012)], "#b8bcb8 r0.4 m0.7"), Vector3(-0.1, 0, 0)],
				[PenthouseLarder.bent([Vector3(-0.12, 0.23, 0), Vector3(-0.09, 0.33, 0), Vector3(0, 0.37, 0), Vector3(0.09, 0.33, 0), Vector3(0.12, 0.23, 0)], 0.003, "#b8bcb8 r0.4 m0.7"), Vector3(-0.1, 0, 0)],
				[PenthouseLarder.bent([Vector3(0.16, 0.6, -0.14), Vector3(0.16, 0.18, -0.14), Vector3(0.12, 0.12, -0.14), Vector3(0.08, 0.18, -0.14), Vector3(0.08, 0.3, -0.18)], 0.024, "#8c8a80 r0.4 m0.6", 12), Vector3.ZERO],
				[PenthouseLarder.slab(Vector3(0.09, 0.05, 0.06), 0.012, "#d8c078 r0.8"), Vector3(0.14, 0.025, 0.08)]]), Vector3.ZERO)
		"shaker":
			_mesh(inside, "shaker", _shaker, Vector3.ZERO)
			for i: int in 3:
				PenthouseLarder.offer(prop, PenthouseLarder.glass(), Vector3((i - 1) * 0.14, up, 0.02), inside)
		"bare":
			_note(prop, inside, "Saved for the good service.", Vector3(0, up, 0.05))
		_:
			pass


## Fills a drawer. `inside` is the middle of its bottom.
static func drawer(prop: Prop, inside: Node3D, holds: String) -> void:
	match holds:
		"cutlery", "silver":
			_mesh(inside, holds, _cutlery.bind(PenthouseLarder.BRASS if holds == "cutlery" else PenthouseLarder.SILVER), Vector3.ZERO)
		"tools":
			var spoon := PenthouseLarder.model("wooden_spoon", Vector3(-0.12, 0.016, 0.03), inside)
			spoon.rotation.y = 0.3
			_mesh(inside, "tools", _tools, Vector3.ZERO)
		"matches":
			for i: int in 3:
				PenthouseLarder.offer(prop, PenthouseLarder.make("matches"), Vector3(-0.15 + i * 0.075, 0.0, 0.08 + 0.01 * i), inside, 0.2 * i)
			_mesh(inside, "candles", _candles, Vector3(0.06, 0, -0.06))
		"napkins":
			_mesh(inside, "linen", _linen, Vector3(0, 0, 0.02))
		"cards":
			_mesh(inside, "cards", _cards, Vector3.ZERO)
			_note(prop, inside, "Every card says Thursday.", Vector3(0.0, 0, 0.05))
		"odds":
			_mesh(inside, "odds", _odds, Vector3.ZERO)
			_note(prop, inside, "A key for a room on a floor that stops at noon.", Vector3(-0.1, 0, 0.06), "Look at the key", 0.14)
		"rope":
			PenthouseLarder.offer(prop, PenthouseLarder.make("chocolate"), Vector3(0.05, 0, 0.05), inside, 0.3)
			_mesh(inside, "string", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.orb(Vector3(0.08, 0.07, 0.08), "#c8b48a r0.95"), Vector3(-0.12, 0.034, 0.06)]]), Vector3.ZERO)
		_:
			pass


static func _mesh(parent: Node3D, key: String, maker: Callable, at: Vector3) -> MeshInstance3D:
	return PenthouseLarder.show_mesh(PenthouseLarder.cached("store " + key, maker), at, parent)


static func _stack(parent: Node3D, count: int, at: Vector3, radius: float) -> void:
	_mesh(parent, "stack %d %.3f" % [count, radius], func() -> Mesh:
		var parts: Array = []
		for i: int in count:
			parts.append([PenthouseLarder.plate_mesh(radius), Vector3(0.001 * sin(i * 2.0), i * 0.0085, 0.001 * cos(i * 3.0))])
		return PenthouseLarder.gather(parts), at)


static func _tin(parent: Node3D, label: String, at: Vector3, index: int) -> void:
	var paint: String = ["#1f4a3c r0.45", "#8a4a2e r0.45", "#d9cfb4 r0.45"][index % 3]
	_mesh(parent, "tin" + paint, func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.105, 0.17, 0.09), 0.012, paint), Vector3(0, 0.085, 0)],
		[PenthouseLarder.slab(Vector3(0.108, 0.02, 0.093), 0.008, PenthouseLarder.BRASS), Vector3(0, 0.178, 0)],
		[PenthouseLarder.slab(Vector3(0.106, 0.004, 0.091), 0.002, PenthouseLarder.BRASS), Vector3(0, 0.05, 0)],
		[PenthouseLarder.slab(Vector3(0.106, 0.004, 0.091), 0.002, PenthouseLarder.BRASS), Vector3(0, 0.12, 0)]]), at)
	var text := Label3D.new()
	text.text = label
	text.font = Lettering.font("deco")
	text.font_size = 48
	text.pixel_size = 0.0004
	text.outline_size = 0
	text.modulate = Color("2a2620") if index % 3 == 2 else Color("e9d9a8")
	text.position = at + Vector3(0, 0.085, 0.0465)
	parent.add_child(text)


static func _jars() -> Mesh:
	var parts: Array = []
	var fills: Array[String] = ["#d8b060 r0.8", "#6a2a18 r0.4", "#e8dcc0 r0.9", "#4a5a24 r0.6", "#a85a20 r0.4", "#c8a468 r0.9"]
	for i: int in 6:
		var at := Vector3((i % 3 - 1) * 0.15, 0, 0.06 - (i / 3) * 0.15)
		var level := 0.06 + 0.02 * (i * 7 % 4)
		parts.append([PenthouseLarder.disc(0.042, level, fills[i]), at + Vector3(0, level / 2.0 + 0.004, 0)])
		parts.append([PenthouseLarder.turned([Vector2(0.044, 0), Vector2(0.046, 0.005), Vector2(0.046, 0.14), Vector2(0.036, 0.155)], "#cfe0dc r0.05 a0.2", 20), at])
		parts.append([PenthouseLarder.disc(0.04, 0.018, PenthouseLarder.BRASS), at + Vector3(0, 0.162, 0)])
	return PenthouseLarder.gather(parts)


static func _linen() -> Mesh:
	var parts: Array = []
	for i: int in 9:
		var column := i % 2
		parts.append([PenthouseLarder.slab(Vector3(0.2, 0.014, 0.2), 0.006, "#e8dfc8 r0.95" if i % 3 else "#1f4a3c r0.95"), Vector3((column - 0.5) * 0.22, 0.008 + (i / 2) * 0.015, 0.0)])
	return PenthouseLarder.gather(parts)


static func _candles() -> Mesh:
	var parts: Array = []
	for i: int in 10:
		parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0), Vector3(0.108, 0, 0)]), 0.01, Blocks.material("#ece2c8 r0.5"), 8), Vector3(0, 0.011 + (i / 6) * 0.018, -0.06 + (i % 6) * 0.022 + (i / 6) * 0.011)])
	parts.append([PenthouseLarder.slab(Vector3(0.03, 0.045, 0.15), 0.002, "#1f4a3c r0.8"), Vector3(-0.02, 0.022, -0.005)])
	return PenthouseLarder.gather(parts)


static func _cutlery(metal: String) -> Mesh:
	var parts: Array = []
	for i: int in 4:
		parts.append([Blocks.box_mesh(Vector3(0.006, 0.04, 0.34), "#3a2618 r0.7"), Vector3(-0.21 + i * 0.14, 0.02, 0)])
	for i: int in 18:
		var kind := i / 6
		var at := Vector3(-0.17 + kind * 0.14 + (i % 6) * 0.017, 0.006 + (i % 2) * 0.004, 0.0)
		parts.append([[PenthouseTable.fork(metal), PenthouseTable.knife(metal), PenthouseTable.spoon(metal)][kind], at])
	return PenthouseLarder.gather(parts)


static func _tools() -> Mesh:
	var parts: Array = []
	# A whisk, a rolling pin and a slotted turner.
	parts.append([PenthouseLarder.bent([Vector3(0.02, 0.012, -0.16), Vector3(0.02, 0.012, -0.02)], 0.008, "#4a2c18 r0.5"), Vector3.ZERO])
	for i: int in 4:
		var turn := Basis(Vector3.BACK, PI * i / 4.0)
		var loop_path: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.024, 0, 0.06), Vector3(0.026, 0, 0.09), Vector3(0, 0, 0.12), Vector3(-0.026, 0, 0.09), Vector3(-0.024, 0, 0.06), Vector3(0, 0, 0)]
		parts.append([PenthouseLarder.bent(loop_path, 0.0012, PenthouseLarder.SILVER, 5), Transform3D(turn, Vector3(0.02, 0.026, -0.02))])
	parts.append([PenthouseLarder.bent([Vector3(0.12, 0.024, -0.16), Vector3(0.12, 0.024, -0.12)], 0.01, "#4a2c18 r0.5"), Vector3.ZERO])
	parts.append([PenthouseLarder.bent([Vector3(0.12, 0.024, -0.12), Vector3(0.12, 0.024, 0.1)], 0.024, "#b98a54 r0.6", 14), Vector3.ZERO])
	parts.append([PenthouseLarder.bent([Vector3(0.12, 0.024, 0.1), Vector3(0.12, 0.024, 0.14)], 0.01, "#4a2c18 r0.5"), Vector3.ZERO])
	return PenthouseLarder.gather(parts)


static func _cards() -> Mesh:
	var parts: Array = []
	for i: int in 22:
		parts.append([Blocks.box_mesh(Vector3(0.09, 0.0012, 0.055), "#efe6cc r0.9"), Transform3D(Basis(Vector3.UP, sin(i * 1.3) * 0.12), Vector3(0, 0.001 + i * 0.0016, 0.05))])
	return PenthouseLarder.gather(parts)


static func _odds() -> Mesh:
	var parts: Array = [
		[PenthouseLarder.bent([Vector3(-0.13, 0.004, 0.06), Vector3(-0.07, 0.004, 0.06)], 0.0028, PenthouseLarder.BRASS), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.006, 0.003, 0.016), PenthouseLarder.BRASS), Vector3(-0.076, 0.004, 0.068)], [Blocks.box_mesh(Vector3(0.005, 0.003, 0.012), PenthouseLarder.BRASS), Vector3(-0.088, 0.004, 0.066)],
		[PenthouseLarder.orb(Vector3(0.08, 0.07, 0.08), "#c8b48a r0.95"), Vector3(0.12, 0.034, 0.05)],
		[PenthouseLarder.slab(Vector3(0.09, 0.012, 0.12), 0.003, "#7a3420 r0.7"), Vector3(0.0, 0.006, -0.08)]]
	var ring: Array[Vector3] = []
	for i: int in 13:
		ring.append(Vector3(-0.142 + cos(TAU * i / 12.0) * 0.012, 0.004, 0.06 + sin(TAU * i / 12.0) * 0.012))
	parts.append([PenthouseLarder.bent(ring, 0.0024, PenthouseLarder.BRASS, 6), Vector3.ZERO])
	for i: int in 5:
		parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.009, 0.0), Vector2(0.007, 0.012), Vector2(0, 0.012)], "#b8854c r0.8", 10), Vector3(0.02 + i * 0.02, 0.0, 0.07 + 0.02 * sin(i * 4.0))])
	return PenthouseLarder.gather(parts)


static func _shaker() -> Mesh:
	return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.044, 0.02), Vector2(0.044, 0.14), Vector2(0.046, 0.142), Vector2(0.044, 0.146), Vector2(0.03, 0.18), Vector2(0.026, 0.182), Vector2(0.026, 0.21), Vector2(0.018, 0.225), Vector2(0, 0.228)], PenthouseLarder.SILVER, 28), Vector3(-0.12, 0, 0.03)],
		[PenthouseLarder.turned([Vector2(0, 0.004), Vector2(0.06, 0), Vector2(0.075, 0.02), Vector2(0.08, 0.13), Vector2(0.084, 0.135), Vector2(0.078, 0.135), Vector2(0.07, 0.02), Vector2(0, 0.012)], PenthouseLarder.SILVER, 28), Vector3(0.1, 0, 0.0)]])


## Something set aside with a tag on it.
static func _one_for_ivy(prop: Prop, inside: Node3D, at: Vector3) -> void:
	_mesh(inside, "ivys jar", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.disc(0.04, 0.09, "#7a1420 r0.25"), Vector3(0, 0.049, 0)],
		[PenthouseLarder.turned([Vector2(0.042, 0), Vector2(0.044, 0.005), Vector2(0.044, 0.11), Vector2(0.034, 0.125)], "#cfe0dc r0.05 a0.2", 20), Vector3.ZERO],
		[PenthouseLarder.disc(0.038, 0.018, PenthouseLarder.BRASS), Vector3(0, 0.132, 0)],
		[Blocks.box_mesh(Vector3(0.05, 0.03, 0.001), "#efe6cc r0.9"), Vector3(0, 0.06, 0.0455)]]), at)
	var tag := prop.words("Ivy's.", 0.018, at + Vector3(0, 0.06, 0.0465), Color("25356b"), "hand", inside)
	tag.pixel_size = 0.0003
	prop.handle("Open Ivy's jar", Vector3(0.1, 0.15, 0.1), at + Vector3(0, 0.07, 0), func(_player: Player) -> void:
		prop.sound("click", at, -10.0, 0.7)
		Captions.say(prop, "Cherries. The lid won't turn. It is not your jar."), inside)


static func _note(prop: Prop, inside: Node3D, line: String, at: Vector3, prompt := "Look closer", wide := 0.2) -> void:
	prop.handle(prompt, Vector3(wide, 0.08, 0.14), at + Vector3(0, 0.03, 0), func(_player: Player) -> void: Captions.say(prop, line), inside)
