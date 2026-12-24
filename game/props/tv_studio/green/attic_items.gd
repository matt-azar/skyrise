class_name AtticItems
## Small things on the green room's tables and the prop store's shelves: how each
## one looks, and what happens when the player uses it.

const MODELS := "res://art/models/"
const ITEMS: Dictionary[String, Dictionary] = {
	"apple": {"title": "Apple", "size": Vector3(0.09, 0.09, 0.09), "bites": 4},
	"pear": {"title": "Pear", "size": Vector3(0.07, 0.09, 0.07), "bites": 3},
	"lemon": {"title": "Lemon", "size": Vector3(0.07, 0.07, 0.09), "bites": 2, "end": "That was a lemon."},
	"banana": {"title": "Banana", "size": Vector3(0.16, 0.05, 0.08), "bites": 4},
	"sandwich": {"title": "Sandwich", "size": Vector3(0.12, 0.05, 0.08), "bites": 3, "end": "Egg and cress. Cut a minute ago."},
	"cookie": {"title": "Star cookie", "size": Vector3(0.07, 0.02, 0.07), "bites": 2},
	"coffee": {"title": "Cup of coffee", "size": Vector3(0.1, 0.08, 0.08), "drink": "#3a1f12 r0.1"},
	"tea": {"title": "Cup of tea", "size": Vector3(0.1, 0.08, 0.08), "drink": "#a85a1e r0.1"},
	"soda": {"title": "Orange soda", "size": Vector3(0.06, 0.2, 0.06), "drink": "#e8872a r0.1"},
	"chicken": {"title": "Roast chicken", "size": Vector3(0.24, 0.14, 0.18), "fake": "Foam. Very well painted foam."},
	"lobster": {"title": "Lobster", "size": Vector3(0.16, 0.06, 0.3), "fake": "Rubber. It squeaks a little."},
	"cake": {"title": "Wedding cake", "size": Vector3(0.24, 0.3, 0.24), "fake": "Plaster. It has been in eleven weddings."},
	"grapes": {"title": "Bunch of grapes", "size": Vector3(0.12, 0.12, 0.1), "fake": "Wax. Somebody else tried this. There are tooth marks."},
	"bottle": {"title": "Breakaway bottle", "size": Vector3(0.08, 0.28, 0.08), "smash": true},
}


## Something to carry, ready for `Hands.take`.
static func make(item: String) -> Held:
	var about := ITEMS[item]
	var held := Held.new(StringName("snack:" + item), about.title, about.size)
	var body := build(item)
	body.name = "Body"
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.19, -0.25, -0.45))
	held.data = {"left": int(about.get("bites", 4)), "all": int(about.get("bites", 4))}
	if about.has("drink"):
		held.id = &"cup"
		held.verb = "Drink"
		held.on_use = func(by: Player) -> void: _sip(held, item, by)
	elif about.has("fake"):
		held.pose.origin = Vector3(0.12, -0.34, -0.6)
		held.verb = "Take a bite"
		held.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "tv_attic_foam", Vector3(0, -0.1, -0.3), -6.0)
			Captions.say(by, about.fake)
	elif about.has("smash"):
		held.verb = "Smash"
		held.on_use = func(by: Player) -> void: _smash(by)
	else:
		held.verb = "Eat"
		held.on_use = func(by: Player) -> void: _bite(held, item, by)
	return held


static func _bite(held: Held, item: String, by: Player) -> void:
	held.data.left -= 1
	Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -8.0, randf_range(0.9, 1.1))
	if held.data.left > 0:
		(held.get_node(^"Body") as Node3D).scale = Vector3.ONE * (0.55 + 0.45 * held.data.left / held.data.all)
		return
	Hands.of(by).discard()
	Facts.announce(&"device_used", "ate:" + item)
	if ITEMS[item].has("end"):
		Captions.say(by, ITEMS[item].end)


static func _sip(held: Held, item: String, by: Player) -> void:
	held.data.left -= 1
	Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -11.0, randf_range(0.95, 1.15))
	var drink := held.get_node(^"Body/Drink") as Node3D
	drink.scale.y = maxf(float(held.data.left) / held.data.all, 0.02)
	if held.data.left <= 0:
		drink.hide()
		held.title = "Empty bottle" if item == "soda" else "Empty cup"
		held.id = &"empty_cup"
		held.verb = ""
		held.on_use = Callable()
	Hands.of(by).describe()


static func _smash(by: Player) -> void:
	Sounds.play(by.camera, "tv_attic_smash", Vector3(0, 0, -0.4), -5.0)
	Hands.of(by).discard()
	Captions.say(by, "Sugar glass. The biggest piece tastes of candy.")
	var shards := CPUParticles3D.new()
	shards.mesh = Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.004), Vector2(0.008, 0.024)]), 0.003, Blocks.material("#3f7a4a r0.05 a0.7"))
	shards.amount = 26
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.lifetime = 1.1
	shards.direction = Vector3(0, 0.6, -1)
	shards.spread = 60.0
	shards.initial_velocity_min = 0.8
	shards.initial_velocity_max = 2.6
	shards.angle_max = 360.0
	shards.gravity = Vector3(0, -7, 0)
	by.get_parent().add_child(shards)
	shards.global_transform = Transform3D(by.camera.global_basis, by.camera.global_position - by.camera.global_basis.z * 0.5)
	shards.emitting = true
	shards.finished.connect(shards.queue_free)


## The thing itself, standing on its origin.
static func build(item: String) -> Node3D:
	var root := Node3D.new()
	match item:
		"apple":
			_model(root, "food_apple_01")
		"lemon":
			_model(root, "lemon", Vector3(0, 0.035, 0), Vector3(PI / 2.0, 0, 0.3))
		"pear":
			AtticKit.lathe(root, [Vector2(0, 0), Vector2(0.022, 0.003), Vector2(0.036, 0.022), Vector2(0.035, 0.04), Vector2(0.021, 0.064), Vector2(0.015, 0.08), Vector2(0, 0.087)], Vector3.ZERO, "#a8a83c r0.5", Vector3.ZERO, 18)
			AtticKit.tube(root, [Vector3(0, 0.084, 0), Vector3(0.004, 0.104, 0.002)], 0.002, "#5a3a20 r0.9", 5)
		"banana":
			var path := PackedVector3Array()
			var steps := 10
			for i: int in steps + 1:
				var angle := lerpf(-0.95, 0.95, float(i) / steps)
				path.append(Vector3(sin(angle) * 0.095, 0.017, cos(angle) * 0.095 - 0.07))
			for i: int in steps:
				var thick := 0.017 * (0.55 + 0.45 * sin(PI * (i + 0.5) / steps))
				AtticKit.add(root, Shapes.tube(path.slice(i, i + 2), thick, Blocks.material("#e0b83a r0.5"), 7), Vector3.ZERO)
				AtticKit.ball(root, Vector3.ONE * thick * 2.0, path[i], "#e0b83a r0.5", Vector3.ZERO, 8)
			AtticKit.ball(root, Vector3.ONE * 0.016, path[0], "#5a4020 r0.8", Vector3.ZERO, 8)
			AtticKit.ball(root, Vector3.ONE * 0.018, path[steps], "#6a4c24 r0.8", Vector3.ZERO, 8)
		"sandwich":
			var half: Array[Vector2] = [Vector2(-0.055, -0.03), Vector2(0.055, -0.03), Vector2(0, 0.032)]
			for layer: Array in [[0.007, 0.013, "#ecdcb4 r0.95", 1.0], [0.0155, 0.004, "#5a9a4a r0.7", 1.06], [0.0205, 0.007, "#f0d468 r0.7", 1.0], [0.0255, 0.004, "#5a9a4a r0.7", 1.05], [0.0345, 0.013, "#ecdcb4 r0.95", 1.0]]:
				var outline: Array[Vector2] = []
				for point: Vector2 in half:
					outline.append(point * float(layer[3]))
				AtticKit.cut(root, outline, layer[1], Vector3(0, layer[0], 0), layer[2], Vector3(-PI / 2.0, 0, 0))
			AtticKit.tube(root, [Vector3(0, 0.0, 0), Vector3(0, 0.075, 0)], 0.0014, "#d8b070 r0.8", 5)
			AtticKit.ball(root, Vector3.ONE * 0.012, Vector3(0, 0.048, 0), "#6a8a3a r0.3", Vector3.ZERO, 8)
		"cookie":
			AtticKit.cut(root, AtticKit.star(0.036, 5, 0.6), 0.009, Vector3(0, 0.005, 0), "#d09a52 r0.9", Vector3(-PI / 2.0, 0, 0))
			AtticKit.cut(root, AtticKit.star(0.029, 5, 0.6), 0.003, Vector3(0, 0.011, 0), "#e07a2c r0.4", Vector3(-PI / 2.0, 0, 0))
		"coffee", "tea":
			_cup(root)
			_drink(root, [Vector2(0.026, 0.0), Vector2(0.033, 0.045), Vector2(0, 0.046)], 0.01, ITEMS[item].drink)
		"empty_cup":
			_cup(root)
		"soda":
			_drink(root, [Vector2(0.023, 0.0), Vector2(0.023, 0.1), Vector2(0.011, 0.14), Vector2(0, 0.141)], 0.005, ITEMS[item].drink)
			AtticKit.lathe(root, [Vector2(0.026, 0), Vector2(0.027, 0.01), Vector2(0.027, 0.105), Vector2(0.012, 0.155), Vector2(0.012, 0.19)], Vector3.ZERO, "#f4d8b0 r0.05 a0.28", Vector3.ZERO, 16)
			AtticKit.lathe(root, [Vector2(0.0275, 0.035), Vector2(0.0275, 0.085)], Vector3.ZERO, "#14213d r0.5", Vector3.ZERO, 16)
			AtticKit.lathe(root, [Vector2(0.0278, 0.055), Vector2(0.0278, 0.065)], Vector3.ZERO, "#e2d8c2 r0.5", Vector3.ZERO, 16)
			AtticKit.lathe(root, [Vector2(0.0145, 0.186), Vector2(0.0145, 0.194), Vector2(0, 0.196)], Vector3.ZERO, "#c79a3a r0.3 m1", Vector3.ZERO, 14)
		"chicken":
			const SKIN := "#b8702c r0.25"
			AtticKit.lathe(root, [Vector2(0.09, 0), Vector2(0.15, 0.012), Vector2(0.15, 0.016), Vector2(0, 0.006)], Vector3.ZERO, "#c8c8c4 r0.25 m1", Vector3.ZERO, 24, Vector2(1.0, 0.72))
			AtticKit.ball(root, Vector3(0.19, 0.115, 0.13), Vector3(0, 0.066, 0), SKIN)
			AtticKit.ball(root, Vector3(0.11, 0.08, 0.12), Vector3(-0.05, 0.088, 0), SKIN)
			for side: float in [-1.0, 1.0]:
				AtticKit.ball(root, Vector3(0.11, 0.06, 0.055), Vector3(0.055, 0.064, side * 0.062), SKIN, Vector3(0, side * 0.35, 0.35))
				AtticKit.lathe(root, [Vector2(0.016, 0), Vector2(0.009, 0.03), Vector2(0.008, 0.055), Vector2(0.014, 0.062), Vector2(0, 0.068)], Vector3(0.095, 0.074, side * 0.05), "#e8d8b4 r0.7", Vector3(0, 0, -1.15), 10)
				AtticKit.ball(root, Vector3(0.075, 0.022, 0.035), Vector3(-0.04, 0.075, side * 0.069), SKIN, Vector3(0.3 * side, side * -0.3, 0))
		"lobster":
			const SHELL := "#c23a22 r0.35"
			for i: int in 6:
				AtticKit.ball(root, Vector3(0.06 - i * 0.005, 0.045 - i * 0.004, 0.036), Vector3(0, 0.024, 0.02 + i * 0.022), SHELL, Vector3.ZERO, 12)
			AtticKit.ball(root, Vector3(0.068, 0.055, 0.11), Vector3(0, 0.028, -0.035), SHELL)
			for i: int in 3:
				AtticKit.cut(root, [Vector2(-0.012, 0), Vector2(0.012, 0), Vector2(0.02, 0.05), Vector2(-0.02, 0.05)], 0.006, Vector3((i - 1) * 0.016, 0.018, 0.142), SHELL, Vector3(PI / 2.0, (i - 1) * 0.5, 0))
			for side: float in [-1.0, 1.0]:
				AtticKit.tube(root, [Vector3(side * 0.03, 0.022, -0.06), Vector3(side * 0.07, 0.024, -0.075), Vector3(side * 0.062, 0.024, -0.105)], 0.009, SHELL, 7)
				AtticKit.ball(root, Vector3(0.045, 0.026, 0.075), Vector3(side * 0.06, 0.024, -0.135), SHELL, Vector3(0, side * 0.15, 0), 12)
				AtticKit.ball(root, Vector3(0.018, 0.016, 0.045), Vector3(side * 0.036, 0.024, -0.15), SHELL, Vector3(0, side * -0.25, 0), 10)
				AtticKit.tube(root, [Vector3(side * 0.012, 0.035, -0.085), Vector3(side * 0.05, 0.06, -0.06), Vector3(side * 0.075, 0.05, 0.05)], 0.0014, SHELL, 4)
				AtticKit.ball(root, Vector3.ONE * 0.011, Vector3(side * 0.014, 0.05, -0.078), "#101010 r0.1", Vector3.ZERO, 8)
				for i: int in 3:
					AtticKit.tube(root, [Vector3(side * 0.028, 0.02, -0.03 + i * 0.022), Vector3(side * 0.056, 0.026, -0.028 + i * 0.026), Vector3(side * 0.07, 0.002, -0.024 + i * 0.03)], 0.0035, SHELL, 5)
		"cake":
			for i: int in 3:
				var wide := 0.12 - i * 0.034
				AtticKit.lathe(root, [Vector2(wide, 0), Vector2(wide, 0.07), Vector2(wide - 0.008, 0.078), Vector2(0, 0.079)], Vector3(0, i * 0.078, 0), "#f2ead8 r0.5")
				for j: int in 14 - i * 3:
					var angle := TAU * j / (14 - i * 3)
					AtticKit.ball(root, Vector3.ONE * 0.017, Vector3(cos(angle) * wide, i * 0.078 + 0.006, sin(angle) * wide), "#e09a72 r0.5", Vector3.ZERO, 8)
			AtticKit.cut(root, AtticKit.star(0.028), 0.008, Vector3(0, 0.262, 0), "#e07a2c r0.4")
		"grapes":
			var dice := RandomNumberGenerator.new()
			dice.seed = 4
			for i: int in 26:
				var part := i / 26.0
				var angle := i * 2.4
				AtticKit.ball(root, Vector3.ONE * dice.randf_range(0.022, 0.027), Vector3(cos(angle) * 0.04 * (1.0 - part * 0.7), 0.014 + part * 0.03, (part - 0.5) * 0.12) + Vector3(0, absf(sin(angle)) * 0.02, sin(angle) * 0.014), "#5a3070 r0.2", Vector3.ZERO, 10)
			AtticKit.tube(root, [Vector3(0, 0.04, -0.05), Vector3(0.006, 0.055, -0.085)], 0.003, "#6a5030 r0.9", 5)
		"bottle":
			AtticKit.lathe(root, [Vector2(0, 0), Vector2(0.036, 0.002), Vector2(0.038, 0.01), Vector2(0.038, 0.15), Vector2(0.014, 0.2), Vector2(0.0135, 0.265), Vector2(0.017, 0.267), Vector2(0.017, 0.28)], Vector3.ZERO, "#3f7a4a r0.06 a0.72", Vector3.ZERO, 18)
			AtticKit.lathe(root, [Vector2(0.0385, 0.05), Vector2(0.0385, 0.12)], Vector3.ZERO, "#e2d8c2 r0.8", Vector3.ZERO, 18)
	var kept := root.get_node_or_null(^"Drink")
	if kept != null:
		root.remove_child(kept)
	AtticKit.fuse(root)
	if kept != null:
		root.add_child(kept)
	return root


static func _model(root: Node3D, id: String, at := Vector3.ZERO, turn := Vector3.ZERO) -> void:
	var model := (load(MODELS + "%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	model.position = at
	model.rotation = turn
	root.add_child(model)


static func _cup(root: Node3D) -> void:
	AtticKit.lathe(root, [Vector2(0, 0.001), Vector2(0.024, 0), Vector2(0.028, 0.006), Vector2(0.036, 0.06), Vector2(0.034, 0.06), Vector2(0.026, 0.009), Vector2(0, 0.008)], Vector3.ZERO, AtticKit.CREAM_GLOSS, Vector3.ZERO, 20)
	for i: int in 3:
		var y := 0.032 + i * 0.007
		var wide := 0.0283 + (y - 0.006) * 0.148
		AtticKit.lathe(root, [Vector2(wide, 0), Vector2(wide + 0.0008, 0.005)], Vector3(0, y, 0), [AtticKit.TEAL, AtticKit.MUSTARD, AtticKit.ORANGE][i], Vector3.ZERO, 20)
	var loop: Array[Vector3] = []
	for i: int in 9:
		var angle := -PI / 2.0 + PI * i / 8.0
		loop.append(Vector3(0.031 + cos(angle) * 0.022, 0.033 + sin(angle) * 0.017, 0))
	AtticKit.tube(root, loop, 0.0036, AtticKit.CREAM_GLOSS, 6)


static func _drink(root: Node3D, outline: Array[Vector2], y: float, paint: String) -> void:
	AtticKit.lathe(root, outline, Vector3(0, y, 0), paint, Vector3.ZERO, 16).name = "Drink"
