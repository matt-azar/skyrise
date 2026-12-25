class_name FoodCourt
## What the stalls sell, and how each dish looks.

const Pieces := preload("res://game/props/mall/pieces.gd")
const PATH := "res://data/food_court.json"
const SHELVES := &"food_shelf"
const BOARDS := &"food_board"
const MODELS := "res://art/models/"
const LAYERS: Dictionary[String, String] = {"bun": "Bun", "top": "BunTop", "patty": "Patty", "cheese": "Cheese", "lettuce": "Lettuce", "tomato": "Tomato", "onion": "Onion", "pickle": "Pickle"}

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


## One node of the mall_food model, such as "BunTop".
static func piece(id: String) -> Mesh:
	return Pieces.of("mall_food", id)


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
			_mesh(root, piece("Bowl"), Vector3.ZERO)
			if id == "soup":
				for part: String in ["Broth", "Noodles0", "Noodles1", "Noodles2", "SoupTop"]:
					_eat(_mesh(root, piece(part), Vector3.ZERO))
			else:
				_eat(_mesh(root, piece("Rice"), Vector3.ZERO))
		"dumplings":
			_plate(root)
			for i: int in 6:
				var angle := TAU * i / 6.0
				var one := _mesh(root, piece("Dumpling"), Vector3(cos(angle) * 0.048, 0.0075, sin(angle) * 0.048))
				one.rotation.y = -angle - 0.9
				_eat(one)
		"slice", "midnight":
			_plate(root)
			_eat(_mesh(root, piece("Slice"), Vector3(0, 0.0105, 0.004)))
			for i: int in 14 if id == "midnight" else 4:
				var along := 0.045 - 0.1 * fposmod(i * 0.618, 1.0)
				var spread := (along + 0.075) * 0.3
				var side := (fposmod(i * 0.37, 1.0) * 2.0 - 1.0) * spread
				var bit := _mesh(root, piece("Olive" if id == "midnight" else "Pepperoni"), Vector3(side, 0.0205, along + 0.002))
				bit.rotation = Vector3(0.1 * sin(i * 3.0), i * 1.3, 0.1 * cos(i * 2.0))
				_eat(bit)
		"knots":
			_plate(root)
			for i: int in 5:
				var node := _mesh(root, piece("Knot"), Vector3(cos(i * TAU / 4.0), 0, sin(i * TAU / 4.0)) * (0.043 if i < 4 else 0.0) + Vector3.UP * (0.008 if i < 4 else 0.032))
				node.rotation = Vector3(0.1 * sin(i * 2.0), i * 1.9, 0.12 * cos(i * 3.0))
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
			_mesh(root, piece("Carton"), Vector3.ZERO)
			var random := RandomNumberGenerator.new()
			random.seed = 9
			for i: int in 26:
				var fry := _mesh(root, piece("Fry"), Vector3(random.randf_range(-0.03, 0.03), random.randf_range(0.012, 0.034), random.randf_range(-0.013, 0.013)))
				fry.rotation = Vector3(random.randf_range(-0.12, 0.12), random.randf() * TAU, -fry.position.x * 9.0 + random.randf_range(-0.1, 0.1))
				_eat(fry)
		"sundae":
			_turned(root, [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.036, 0.006), Vector2(0.009, 0.012), Vector2(0.009, 0.035), Vector2(0.035, 0.05), Vector2(0.056, 0.115), Vector2(0.053, 0.115), Vector2(0.032, 0.055), Vector2(0, 0.048)], "#dcecf0 r0.05 a0.35")
			for scoop: Array in [[Vector3(-0.018, 0.062, 0.008), "f6ead0"], [Vector3(0.02, 0.066, -0.01), "e890a8"], [Vector3(0.002, 0.098, 0.002), "6a3a20"]]:
				var ball := _mesh(root, piece("Scoop"), scoop[0])
				ball.material_override = Pieces.paint(Color(String(scoop[1])))
				ball.rotation.y = scoop[0].x * 90.0
				_eat(ball)
			_eat(_mesh(root, piece("Cream"), Vector3(0.002, 0.136, 0.002)))
			_eat(_mesh(root, piece("Cherry"), Vector3(0.002, 0.169, 0.002)))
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
	_mesh(root, piece(LAYERS[kind]), Vector3.ZERO)
	return root


static func _plate(root: Node3D) -> void:
	_turned(root, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.095, 0.012), Vector2(0.0965, 0.0138), Vector2(0.095, 0.015), Vector2(0.078, 0.0095), Vector2(0.063, 0.0065), Vector2(0, 0.006)], "#f4f2ec r0.3")


static func _eat(node: Node3D) -> void:
	node.add_to_group(&"edible")


static func _mesh(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node


static func _box(root: Node3D, size: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	return _mesh(root, Blocks.box_mesh(size, material), at)


static func _turned(root: Node3D, outline: Array[Vector2], material: String) -> MeshInstance3D:
	return _mesh(root, Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 28), Vector3.ZERO)
