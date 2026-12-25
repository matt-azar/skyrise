class_name RomeStreetVessel
## The cookshop's bowls, cups and dishes, and what goes in them.

## An empty bowl for stew.
static func bowl() -> Held:
	var item := _vessel(&"rome_bowl", "Bowl", "Eat", 5, "bowl_clay", 1.05, 0.049, 0.076, "slurp")
	var spoon := MeshInstance3D.new()
	spoon.mesh = Shapes.tube(PackedVector3Array([Vector3(0.05, 0.03, 0.02), Vector3(0.1, 0.075, 0.045)]), 0.005, Blocks.material("#7a5632 r0.7"))
	item.add_child(spoon)
	return item


static func cup() -> Held:
	return _vessel(&"rome_cup", "Cup", "Drink", 4, "cup_tall", 0.62, 0.1, 0.031, "slurp")


static func dish() -> Held:
	return _vessel(&"rome_dish", "Dish", "Eat an olive", 6, "bowl_red", 0.8, 0.0, 0.05, "bite")


## `find` is the scanned pot. `top` is how high it is filled, and `wide` its radius there.
static func _vessel(id: StringName, title: String, verb: String, bites: int, find: String, scale: float, top: float, wide: float, noise: String) -> Held:
	var holder: Array[Held] = [] # Filled in below, for the picture of what is left.
	var item := RomeStreet.food(id, title, verb, bites, Vector3(0.18, 0.09, 0.18), func(left: float) -> void:
		if is_instance_valid(holder[0]):
			_level(holder[0], left), [], noise)
	holder.append(item)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.18, 0.4, 0)), Vector3(0.17, -0.23, -0.44))
	var mesh := MeshInstance3D.new()
	mesh.mesh = RomeFinds.mesh(find)
	mesh.scale = Vector3.ONE * scale
	item.add_child(mesh)
	item.data["top"] = top
	item.data["wide"] = wide
	item.data.left = 0
	item.verb = ""
	return item


## Puts food in: `paint` is its color, and `bits` things floating in it.
static func serve(item: Held, title: String, paint: String, bits: Array, lines: Array, hot := false) -> void:
	var old := item.get_node_or_null(^"Food")
	if old != null:
		old.free()
	var food := Node3D.new()
	food.name = "Food"
	item.add_child(food)
	var made := BowlingAssembly.new()
	var wide := float(item.data.wide)
	if item.id == &"rome_dish":
		for i: int in 6:
			var olive := MeshInstance3D.new()
			olive.mesh = Shapes.sphere(Vector3(0.018, 0.017, 0.024), Blocks.material(["#3a3b1c r0.3", "#5b6128 r0.3", "#2a1a22 r0.3"][i % 3]), 10)
			olive.position = Vector3.ZERO if i == 5 else Vector3(cos(i * 1.26), 0, sin(i * 1.26)) * 0.024
			olive.position.y = 0.024 if i < 5 else 0.036
			olive.rotation.y = i * 1.1
			food.add_child(olive)
	else:
		made.cylinder(wide, 0.002, Vector3.ZERO, paint, Vector3.ZERO, 24)
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for i: int in bits.size() * 4:
			var at := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * wide * 0.8
			made.ball(Vector3(0.016, 0.009, 0.013), Vector3(at.x, 0.001, at.y), bits[i % bits.size()], Vector3(0, dice.randf() * 180, 0), 8)
		var mesh := MeshInstance3D.new()
		mesh.mesh = made.build()
		food.add_child(mesh)
		if hot:
			RomeStreet.steam(food, Vector3(0, 0.01, 0))
	item.data["title"] = title
	RomeStreet.fill(item, title, lines, func(left: float) -> void: _level(item, left))
	Blocks.light_from_probes(food)


static func _level(item: Held, left: float) -> void:
	var food := item.get_node_or_null(^"Food") as Node3D
	if food == null:
		return
	if item.id == &"rome_dish":
		for i: int in food.get_child_count():
			(food.get_child(i) as Node3D).visible = i < roundi(left * food.get_child_count())
	else:
		food.visible = left > 0.0
		var top := float(item.data.top)
		food.position.y = lerpf(top * 0.4, top, left)
		var shrink := lerpf(0.6, 1.0, left)
		food.scale = Vector3(shrink, 1, shrink)
	if left <= 0.0:
		item.title = {&"rome_bowl": "Empty bowl", &"rome_cup": "Empty cup", &"rome_dish": "Dish of pits"}[item.id]
