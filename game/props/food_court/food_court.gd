class_name FoodCourt
## What the stalls sell, and how each dish looks.

const PATH := "res://data/food_court.json"
const SHELVES := &"food_shelf"
const BOARDS := &"food_board"
const MODELS := "res://art/models/"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func stall(id: String) -> Dictionary:
	for entry: Dictionary in data().stalls:
		if entry.id == id:
			return entry
	return {}


static func dish(id: String) -> Dictionary:
	for entry: Dictionary in data().stalls:
		for food: Dictionary in entry.dishes:
			if food.id == id:
				return food
	return {}


## The next number the kiosk gives out. It starts again after the last.
static func next_number() -> int:
	var number := int(Facts.value("food_court.number", int(data().first_number) - 1)) + 1
	if number > int(data().last_number):
		number = int(data().first_number)
	Facts.put("food_court.number", number)
	return number


## A tray with one dish on it, ready to carry and eat.
static func tray(dish_id: String, number: int) -> Held:
	var held := Held.new(StringName("tray:" + dish_id), String(dish(dish_id).get("name", "Tray")), Vector3(0.38, 0.1, 0.28))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, -0.36, -0.52))
	_box(held, Vector3(0.4, 0.012, 0.3), Vector3(0, 0.006, 0), "#6a3a3c r0.5")
	for side: float in [-1.0, 1.0]:
		_box(held, Vector3(0.4, 0.022, 0.012), Vector3(0, 0.011, side * 0.147), "#6a3a3c r0.5")
		_box(held, Vector3(0.012, 0.022, 0.3), Vector3(side * 0.197, 0.011, 0), "#6a3a3c r0.5")
	_box(held, Vector3(0.09, 0.004, 0.13), Vector3(-0.13, 0.014, 0.02), "#f4f0e6 r0.9")
	var slip := Label3D.new()
	slip.text = str(number)
	slip.font_size = 64
	slip.pixel_size = 0.0007
	slip.modulate = Color("1c1c20")
	slip.outline_size = 0
	slip.rotation.x = -PI / 2.0
	slip.position = Vector3(-0.13, 0.0165, 0.02)
	held.add_child(slip)
	var food := build(dish_id)
	food.name = "Food"
	food.position = Vector3(0.05, 0.012, 0)
	held.add_child(food)
	held.data = {"dish": dish_id, "bites": 4}
	held.verb = "Eat"
	held.on_use = func(player: Player) -> void: _bite(held, player)
	return held


static func _bite(held: Held, player: Player) -> void:
	var left: int = held.data.bites
	if left <= 0:
		return
	held.data.bites = left - 1
	Sounds.play(player.camera, "slurp" if held.data.dish == "soup" else "bite", Vector3(0, -0.1, -0.3), -8.0, randf_range(0.9, 1.1))
	var food := held.get_node(^"Food") as Node3D
	var parts := food.get_children().filter(func(node: Node) -> bool: return node.is_in_group(&"edible") and (node as Node3D).visible)
	if parts.size() > 1:
		for i: int in ceili(float(parts.size()) / left):
			(parts[parts.size() - 1 - i] as Node3D).hide()
	elif parts.size() == 1:
		var part := parts[0] as Node3D
		part.scale *= 0.82
		if left == 1:
			part.hide()
	if left == 1:
		held.title = "Empty tray"
		held.verb = ""
		held.id = &"tray"
		Facts.announce(&"device_used", "ate:" + String(held.data.dish))
	Hands.of(player).describe()


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"soup", "rice":
			_turned(root, [Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.01), Vector2(0.09, 0.05), Vector2(0.095, 0.075), Vector2(0.09, 0.075), Vector2(0.08, 0.05), Vector2(0, 0.045)], "#f2efe6 r0.25")
			if id == "soup":
				_eat(_ball(root, Vector3(0.166, 0.01, 0.166), Vector3(0, 0.062, 0), "#b8702a r0.1"))
				for i: int in 9:
					var path := PackedVector3Array()
					for j: int in 9:
						var angle := i * 0.7 + j * 0.5
						path.append(Vector3(cos(angle), 0, sin(angle)) * (0.02 + 0.045 * absf(sin(i * 1.7 + j * 0.3))) + Vector3.UP * (0.068 + 0.004 * (i % 3)))
					_eat(_mesh(root, Shapes.tube(path, 0.0032, Blocks.material("#f0d890 r0.4"), 6), Vector3.ZERO))
				for i: int in 5:
					_eat(_ball(root, Vector3(0.016, 0.005, 0.016), Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.045 + Vector3.UP * 0.076, "#4a9a3a"))
			else:
				var random := RandomNumberGenerator.new()
				random.seed = 5
				_eat(_ball(root, Vector3(0.15, 0.07, 0.15), Vector3(0, 0.07, 0), "#e8cc88 r0.9"))
				for i: int in 40:
					var way := Vector3(random.randf_range(-1, 1), random.randf_range(0.35, 1.0), random.randf_range(-1, 1)).normalized()
					_eat(_ball(root, Vector3.ONE * 0.009, Vector3(0, 0.07, 0) + way * Vector3(0.074, 0.036, 0.074), ["#f0dca0", "#5aa83c", "#e87830", "#f0dca0", "#f4d060"][i % 5], 8))
		"dumplings":
			_plate(root)
			for i: int in 6:
				var angle := TAU * i / 6.0
				var one := _ball(root, Vector3(0.055, 0.03, 0.034), Vector3(cos(angle) * 0.052, 0.027, sin(angle) * 0.052), "#efe0c0 r0.35", 14)
				one.rotation.y = -angle
				_eat(one)
		"slice", "midnight":
			_plate(root)
			var crust := Shapes.prism(PackedVector2Array([Vector2(0, -0.085), Vector2(0.055, 0.065), Vector2(-0.055, 0.065)]), 0.01, Blocks.material("#d8a050 r0.8"))
			for layer: Array in [[crust, 0.017], [Shapes.prism(PackedVector2Array([Vector2(0, -0.075), Vector2(0.05, 0.06), Vector2(-0.05, 0.06)]), 0.005, Blocks.material("#f0c860 r0.35")), 0.024]]:
				var flat := _mesh(root, layer[0], Vector3(0, layer[1], 0))
				flat.rotation.x = -PI / 2.0
				_eat(flat)
			var rim := _mesh(root, Shapes.tube(PackedVector3Array([Vector3(-0.055, 0.022, -0.067), Vector3(0, 0.024, -0.074), Vector3(0.055, 0.022, -0.067)]), 0.011, Blocks.material("#c07830 r0.8")), Vector3.ZERO)
			_eat(rim)
			for i: int in 14 if id == "midnight" else 4:
				var along := 0.05 - 0.11 * fposmod(i * 0.618, 1.0)
				var spread := (0.05 + along) * 0.0 + (0.075 - along) * 0.28
				var at := Vector3((fposmod(i * 0.37, 1.0) * 2.0 - 1.0) * spread, 0.0275, along)
				_eat(_round(root, 0.006 if id == "midnight" else 0.0125, 0.004, at, "#181418 r0.3" if id == "midnight" else "#a82c1c r0.4"))
		"knots":
			_plate(root)
			for i: int in 5:
				var at := Vector3(cos(i * TAU / 4.0), 0, sin(i * TAU / 4.0)) * (0.045 if i < 4 else 0.0) + Vector3.UP * (0.032 if i < 4 else 0.055)
				var knot := TorusMesh.new()
				knot.inner_radius = 0.004
				knot.outer_radius = 0.028
				knot.material = Blocks.material("#d09038 r0.4")
				var node := _mesh(root, knot, at)
				node.rotation = Vector3(0.3 * i, i, 0.2)
				_eat(node)
		"burger", "double":
			_box(root, Vector3(0.17, 0.003, 0.17), Vector3(0, 0.002, 0), "#e8e0c8 r0.9").rotation.y = 0.4
			var layers: Array = [["bun", 0.02], ["patty", 0.016], ["cheese", 0.004], ["lettuce", 0.008], ["tomato", 0.008], ["top", 0.035]]
			if id == "double":
				layers = [["bun", 0.02], ["patty", 0.016], ["cheese", 0.004], ["patty", 0.016], ["cheese", 0.004], ["onion", 0.006], ["lettuce", 0.008], ["top", 0.035]]
			var height := 0.004
			for layer: Array in layers:
				var part := layer_of_burger(layer[0])
				part.position.y = height
				root.add_child(part)
				_eat(part)
				height += layer[1]
		"fries":
			var carton := _mesh(root, Shapes.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.05, 0.085)]), Blocks.material("#c02828 r0.7"), 4), Vector3.ZERO)
			carton.rotation.y = PI / 4.0
			(carton.mesh as ArrayMesh).surface_set_material(0, _two_sided("#c02828"))
			var random := RandomNumberGenerator.new()
			random.seed = 9
			for i: int in 26:
				var fry := _box(root, Vector3(0.008, random.randf_range(0.07, 0.1), 0.008), Vector3(random.randf_range(-0.026, 0.026), 0.065 + random.randf() * 0.015, random.randf_range(-0.026, 0.026)), "#f0c050 r0.6")
				fry.rotation = Vector3(random.randf_range(-0.25, 0.25), random.randf() * 3.0, random.randf_range(-0.25, 0.25))
				_eat(fry)
		"sundae":
			_turned(root, [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.036, 0.006), Vector2(0.009, 0.012), Vector2(0.009, 0.035), Vector2(0.035, 0.05), Vector2(0.056, 0.115), Vector2(0.053, 0.115), Vector2(0.032, 0.055), Vector2(0, 0.048)], "#dcecf0 r0.05 a0.35")
			for scoop: Array in [[Vector3(-0.018, 0.088, 0.008), "#f6ead0 r0.7"], [Vector3(0.02, 0.09, -0.01), "#e890a8 r0.7"], [Vector3(0.002, 0.125, 0.002), "#6a3a20 r0.7"], [Vector3(0.002, 0.152, 0.002), "#f8f6f0 r0.8"]]:
				_eat(_ball(root, Vector3(0.056, 0.05, 0.056), scoop[0], scoop[1]))
			_eat(_ball(root, Vector3.ONE * 0.018, Vector3(0.002, 0.182, 0.002), "#c01020 r0.15"))
		"croissant", "cake":
			_plate(root)
			var model := (load(MODELS + ("croissant/croissant.gltf" if id == "croissant" else "carrot_cake/carrot_cake.gltf")) as PackedScene).instantiate() as Node3D
			model.scale = Vector3.ONE * (0.95 if id == "croissant" else 0.62)
			model.position.y = 0.012
			root.add_child(model)
			_eat(model)
	return root


## One layer of a burger, its underside at the origin.
static func layer_of_burger(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"bun":
			_turned(root, [Vector2(0, 0), Vector2(0.046, 0), Vector2(0.053, 0.007), Vector2(0.053, 0.015), Vector2(0.05, 0.02), Vector2(0, 0.02)], "#d89848 r0.6")
		"top":
			_turned(root, [Vector2(0, 0), Vector2(0.051, 0), Vector2(0.054, 0.007), Vector2(0.049, 0.02), Vector2(0.032, 0.031), Vector2(0, 0.036)], "#c88030 r0.4")
			for i: int in 22:
				var out := sqrt(i / 22.0) * 0.042
				_ball(root, Vector3(0.004, 0.002, 0.0025), Vector3(cos(i * 2.4) * out, 0.036 - out * out * 8.2, sin(i * 2.4) * out), "#f4e6c0", 6)
		"patty":
			_turned(root, [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.005), Vector2(0.055, 0.012), Vector2(0.049, 0.016), Vector2(0, 0.016)], "#4a2816 r0.75")
		"cheese":
			_box(root, Vector3(0.1, 0.003, 0.1), Vector3(0, 0.002, 0), "#f0a820 r0.35").rotation.y = 0.5
		"lettuce":
			var leaf := PackedVector2Array([Vector2(0, 0.002)])
			leaf.append_array([Vector2(0.045, 0.002), Vector2(0.06, 0.007), Vector2(0.06, 0.009), Vector2(0.045, 0.005), Vector2(0, 0.005)])
			_mesh(root, Shapes.lathe(leaf, Blocks.material("#6ab83a r0.6"), 9), Vector3.ZERO)
		"tomato":
			for i: int in 3:
				_round(root, 0.026, 0.006, Vector3(cos(i * 2.1) * 0.023, 0.004 + i * 0.0006, sin(i * 2.1) * 0.023), "#d83020 r0.25")
		"onion":
			for i: int in 3:
				var hoop := TorusMesh.new()
				hoop.inner_radius = 0.017 + i * 0.008
				hoop.outer_radius = hoop.inner_radius + 0.005
				hoop.material = Blocks.material("#e8dcf0 r0.3")
				_mesh(root, hoop, Vector3(0.002 * i, 0.003, 0))
		"pickle":
			for i: int in 4:
				_round(root, 0.014, 0.004, Vector3(cos(i * 1.57) * 0.025, 0.003, sin(i * 1.57) * 0.025), "#7a9a30 r0.4")
	return root


static func _plate(root: Node3D) -> void:
	_turned(root, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.095, 0.012), Vector2(0.095, 0.015), Vector2(0.06, 0.006), Vector2(0, 0.006)], "#f4f2ec r0.3")


static func _eat(node: Node3D) -> void:
	node.add_to_group(&"edible")


static func _two_sided(color: String) -> StandardMaterial3D:
	var material := (Blocks.material(color) as StandardMaterial3D).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _mesh(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node


static func _box(root: Node3D, size: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	return _mesh(root, Blocks.box_mesh(size, material), at)


static func _round(root: Node3D, radius: float, height: float, at: Vector3, material: String) -> MeshInstance3D:
	return _mesh(root, Blocks.cylinder_mesh(Vector3(radius * 2, height, radius * 2), material), at)


static func _ball(root: Node3D, size: Vector3, at: Vector3, material: String, sides := 16) -> MeshInstance3D:
	return _mesh(root, Shapes.sphere(size, Blocks.material(material), sides), at)


static func _turned(root: Node3D, outline: Array[Vector2], material: String) -> MeshInstance3D:
	return _mesh(root, Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 28), Vector3.ZERO)
