class_name RomeStreetVessel
## The cookshop's bowls, cups and dishes, and what goes in them.

const CLAY := "#a5613c r0.8"
const DISH := "#8d4630 r0.45"


## An empty bowl for stew.
static func bowl() -> Held:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0.006), Vector2(0.035, 0.0), Vector2(0.04, 0.004), Vector2(0.075, 0.035), Vector2(0.086, 0.065), Vector2(0.09, 0.066), Vector2(0.083, 0.066), Vector2(0.07, 0.036), Vector2(0.035, 0.012), Vector2(0, 0.01)], Vector3.ZERO, CLAY, Vector3.ZERO, 24)
	made.tube([Vector3(0.05, 0.03, 0.02), Vector3(0.1, 0.075, 0.045)], 0.005, "#7a5632 r0.7") # A spoon.
	return _vessel(&"rome_bowl", "Bowl", "Eat", 5, made, 0.05, 0.073, "slurp")


static func cup() -> Held:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0.004), Vector2(0.026, 0), Vector2(0.028, 0.004), Vector2(0.022, 0.012), Vector2(0.036, 0.03), Vector2(0.04, 0.08), Vector2(0.043, 0.09), Vector2(0.038, 0.088), Vector2(0.032, 0.03), Vector2(0, 0.018)], Vector3.ZERO, CLAY, Vector3.ZERO, 22)
	made.tube([Vector3(0.036, 0.075, 0), Vector3(0.062, 0.07, 0), Vector3(0.06, 0.04, 0), Vector3(0.036, 0.034, 0)], 0.005, CLAY)
	return _vessel(&"rome_cup", "Cup", "Drink", 4, made, 0.074, 0.036, "slurp")


static func dish() -> Held:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0.004), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.07, 0.018), Vector2(0.074, 0.03), Vector2(0.068, 0.028), Vector2(0.03, 0.01), Vector2(0, 0.008)], Vector3.ZERO, DISH, Vector3.ZERO, 22)
	return _vessel(&"rome_dish", "Dish", "Eat an olive", 6, made, 0.0, 0.05, "bite")


static func _vessel(id: StringName, title: String, verb: String, bites: int, made: BowlingAssembly, top: float, wide: float, noise: String) -> Held:
	var holder: Array[Held] = [] # Filled in below, for the picture of what is left.
	var item := RomeStreet.food(id, title, verb, bites, Vector3(0.18, 0.09, 0.18), func(left: float) -> void:
		if is_instance_valid(holder[0]):
			_level(holder[0], left), [], noise)
	holder.append(item)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.18, 0.4, 0)), Vector3(0.17, -0.23, -0.44))
	var mesh := MeshInstance3D.new()
	mesh.mesh = made.build()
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
			olive.position.y = 0.018 if i < 5 else 0.03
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
		food.position.y = lerpf(top * 0.35, top, left)
		var shrink := lerpf(0.6, 1.0, left)
		food.scale = Vector3(shrink, 1, shrink)
	if left <= 0.0:
		item.title = {&"rome_bowl": "Empty bowl", &"rome_cup": "Empty cup", &"rome_dish": "Dish of pits"}[item.id]
