class_name HotelFood
## What the hotel kitchen can make, how it looks, and what tickets ask for.
## Things to eat are plain dictionaries, so they can be saved:
## {"id": "eggs", "count": 2, "done": 1.0}. `done` runs from 0 (raw) past 1
## (right) to 2 (very brown).

const DISHES: Dictionary[String, String] = {
	"eggs": "Fried eggs", "toast": "Toast", "soup": "Mushroom soup", "cake": "Chocolate cake", "plate": "Warm plate",
}
const DRINKS: Dictionary[String, String] = {"coffee": "Coffee", "tea": "Tea", "milk": "Glass of milk", "cup": "Empty cup"}
## What people upstairs ask for, in the order they usually ask.
const WANTED: Array[Dictionary] = [
	{"room": "2404", "dish": "eggs", "drink": "coffee", "words": "Two eggs, please.\nWe are in the bath."},
	{"room": "2506", "dish": "soup", "drink": "tea", "words": "The same as yesterday."},
	{"room": "2503", "dish": "plate", "drink": "", "words": "One plate. Warm.\nNothing on it."},
	{"room": "2405", "dish": "toast", "drink": "coffee", "words": "Very brown.  IVY"},
	{"room": "2502", "dish": "eggs", "drink": "tea", "words": "Four minutes.\nI will know."},
	{"room": "2505", "dish": "cake", "drink": "milk", "words": "For someone\nwho is asleep."},
	{"room": "2402", "dish": "toast", "drink": "tea", "words": "Please ring.\nPlease ring twice."},
	{"room": "2501", "dish": "cake", "drink": "coffee", "words": "I will make it\ndisappear."},
	{"room": "2401", "dish": "soup", "drink": "coffee", "words": "Not checked in yet.\nKeep it hot."},
	{"room": "2504", "dish": "eggs", "drink": "coffee", "words": ".esaelp ,sgge owT\n.htab eht ni era eW"},
	{"room": "2407", "dish": "cake", "drink": "tea", "words": "Two forks."},
]


# --- Small shapes


static func mesh(root: Node3D, shape: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node


static func box(root: Node3D, size: Vector3, at: Vector3, paint: String) -> MeshInstance3D:
	return mesh(root, Blocks.box_mesh(size, paint), at)


static func soft(root: Node3D, size: Vector3, radius: float, at: Vector3, paint: String) -> MeshInstance3D:
	return mesh(root, Blocks.rounded_mesh(size, radius, paint), at)


static func ball(root: Node3D, size: Vector3, at: Vector3, paint: String, sides := 16) -> MeshInstance3D:
	return mesh(root, Shapes.sphere(size, Blocks.material(paint), sides), at)


static func disc(root: Node3D, radius: float, height: float, at: Vector3, paint: String) -> MeshInstance3D:
	return mesh(root, Blocks.cylinder_mesh(Vector3(radius * 2.0, height, radius * 2.0), paint), at)


## Spins pairs of radius and height, given one after another.
static func turned(root: Node3D, outline: Array[float], at: Vector3, paint: String, sides := 28) -> MeshInstance3D:
	var points := PackedVector2Array()
	for i: int in range(0, outline.size(), 2):
		points.append(Vector2(outline[i], outline[i + 1]))
	return mesh(root, Shapes.lathe(points, Blocks.material(paint), sides), at)


static func bar(root: Node3D, path: Array[Vector3], radius: float, paint: String) -> MeshInstance3D:
	return mesh(root, Shapes.tube(PackedVector3Array(path), radius, Blocks.material(paint), 8))


static func model(root: Node3D, id: String, at := Vector3.ZERO, only: Array[String] = []) -> Node3D:
	var node := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	node.position = at
	if not only.is_empty():
		for part: Node in node.get_children():
			(part as Node3D).visible = part.name in only
			if (part as Node3D).visible:
				(part as Node3D).position = Vector3.ZERO
	root.add_child(node)
	Blocks.light_from_probes(node)
	return node


static func paper(root: Node3D, text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.modulate = color
	label.font = Lettering.font(font)
	label.position = at
	label.line_spacing = -8
	root.add_child(label)
	return label


## A slow wisp of steam. Switch it with `emitting`.
static func steam(root: Node3D, at: Vector3, width := 0.05, amount := 10, rise := 0.22) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.position = at
	puffs.amount = amount
	puffs.lifetime = 2.2
	puffs.preprocess = 1.0
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = width
	puffs.direction = Vector3.UP
	puffs.spread = 12.0
	puffs.gravity = Vector3.ZERO
	puffs.initial_velocity_min = rise * 0.6
	puffs.initial_velocity_max = rise
	puffs.scale_amount_min = 0.7
	puffs.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.16))
	puffs.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * maxf(width * 2.4, 0.09)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = Color(0.95, 0.88, 0.78)
	var round_fade := GradientTexture2D.new()
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.5)
	round_fade.fill_to = Vector2(1.0, 0.5)
	round_fade.width = 32
	round_fade.height = 32
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	round_fade.gradient = ramp
	material.albedo_texture = round_fade
	quad.material = material
	puffs.mesh = quad
	root.add_child(puffs)
	return puffs


## True if the player is within `reach` of a node and on the same storey.
static func is_near(node: Node3D, reach := 15.0) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var way := player.global_position - node.global_position
	return absf(way.y) < 3.0 and way.length() < reach


## Lets a prop's _process run only while the player is about.
static func rest_when_far(prop: Node3D, reach := 14.0) -> void:
	var timer := Timer.new()
	timer.autostart = true
	timer.wait_time = 0.7
	timer.timeout.connect(func() -> void: prop.set_process(is_near(prop, reach)))
	prop.add_child(timer)


# --- Food


static func title_of(food: Dictionary) -> String:
	var id: String = food.get("id", "")
	if id == "eggs" and int(food.get("count", 1)) == 1:
		return "Fried egg"
	return DISHES.get(id, DRINKS.get(id, id.capitalize()))


## A plate or bowl with something on it, its underside at the origin.
static func draw(root: Node3D, food: Dictionary) -> void:
	var done := float(food.get("done", 1.0))
	if food.get("eaten", false):
		_draw_eaten(root, food)
		return
	match String(food.id):
		"plate":
			plate(root)
		"bowl":
			_bowl(root)
		"eggs":
			plate(root)
			var count := int(food.get("count", 1))
			for i: int in count:
				var way := TAU * i / count + 0.6
				egg(root, done).position = Vector3(cos(way), 0, sin(way)) * (0.04 if count > 1 else 0.0) + Vector3.UP * (0.012 + 0.001 * i)
		"toast":
			plate(root)
			for i: int in int(food.get("count", 1)):
				var slice := toast(root, done)
				slice.position = Vector3(0.012 * i, 0.021 + 0.02 * i, 0.012 * i)
				slice.rotation = Vector3(-PI / 2.0, 0.35 * i + 0.3, 0)
			soft(root, Vector3(0.028, 0.012, 0.022), 0.003, Vector3(-0.07, 0.022, 0.04), "#f2d878 r0.35")
		"soup":
			_bowl(root)
			disc(root, 0.066, 0.002, Vector3(0, 0.043, 0), "#a07c50 r0.25")
			for i: int in 5:
				var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.014 * (i + 0.5)
				ball(root, Vector3(0.02, 0.006, 0.014), at + Vector3.UP * 0.044, "#6a4c30 r0.6", 8).rotation.y = i
			steam(root, Vector3(0, 0.06, 0), 0.03, 6, 0.12)
		"cake":
			plate(root)
			var slice := cake_slice(root)
			slice.position = Vector3(-0.055, 0.012, 0.0)


static func _draw_eaten(root: Node3D, food: Dictionary) -> void:
	if food.id == "soup":
		_bowl(root)
		disc(root, 0.04, 0.001, Vector3(0, 0.017, 0), "#a07c50 r0.25")
		return
	plate(root)
	if food.id == "plate":
		return
	var paint: String = {"eggs": "#e8a020 r0.3", "toast": "#a06a34 r0.9", "cake": "#3a2016 r0.7"}.get(food.id, "#a06a34 r0.9")
	for i: int in 11:
		var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i / 11.0) * 0.07
		ball(root, Vector3(0.004, 0.002, 0.005) * (1.0 + (i % 3)), at + Vector3.UP * 0.0125, paint, 6)


static func plate(root: Node3D) -> void:
	turned(root, [0.0, 0.0, 0.07, 0.0, 0.075, 0.004, 0.125, 0.018, 0.127, 0.021, 0.122, 0.021, 0.078, 0.011, 0.0, 0.011], Vector3.ZERO, "hotel_china")
	turned(root, [0.1145, 0.0194, 0.1185, 0.0206, 0.1185, 0.0212, 0.1145, 0.02], Vector3.ZERO, "hotel_gold")


static func _bowl(root: Node3D) -> void:
	turned(root, [0.0, 0.0, 0.07, 0.0, 0.11, 0.008, 0.108, 0.011, 0.0, 0.009], Vector3.ZERO, "hotel_china")
	turned(root, [0.0, 0.01, 0.035, 0.01, 0.06, 0.03, 0.078, 0.06, 0.074, 0.06, 0.055, 0.032, 0.0, 0.016], Vector3.ZERO, "hotel_china")
	turned(root, [0.0735, 0.0595, 0.0785, 0.0595, 0.0785, 0.062, 0.0735, 0.062], Vector3.ZERO, "hotel_gold")


## One fried egg. Its white sets, then browns from the edge.
static func egg(root: Node3D, done: float) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var set_by := clampf(done, 0.0, 1.0)
	var brown := clampf(done - 1.0, 0.0, 1.0)
	var white := Color("e6e4d4").lerp(Color("fbf8f0"), set_by).lerp(Color("c9a878"), brown * 0.5)
	white.a = lerpf(0.45, 1.0, set_by)
	var edge := white.lerp(Color("3a2010"), clampf(done - 0.7, 0.0, 1.3) * 0.75)
	turned(node, [0.0, 0.0, 0.04, 0.0, 0.052, 0.002, 0.047, 0.005, 0.0, 0.008], Vector3.ZERO, _paint(white, 0.35), 18).scale = Vector3(1.0, 1.0, 0.88)
	turned(node, [0.044, 0.0, 0.056, 0.001, 0.052, 0.004, 0.045, 0.005], Vector3.ZERO, _paint(edge, 0.5), 18).scale = Vector3(1.0, 1.0, 0.88)
	var yolk := Color("f8a818").lerp(Color("e8b050"), brown)
	ball(node, Vector3(0.034, 0.024 - 0.008 * brown, 0.034), Vector3(0.006, 0.009, -0.004), _paint(yolk, 0.12 + 0.5 * brown))
	return node


## One slice of bread, standing up with its foot at the origin.
static func toast(root: Node3D, done: float) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var face := Color("ecdcb8").lerp(Color("b87838"), clampf(done, 0.0, 1.0)).lerp(Color("2a180e"), clampf(done - 1.0, 0.0, 1.0))
	var outline: Array[Vector2] = []
	for i: int in 9:
		var way := PI * i / 8.0
		outline.append(Vector2(cos(way) * 0.054, 0.078 + sin(way) * 0.024))
	outline.append_array([Vector2(-0.047, 0.066), Vector2(-0.047, 0.0), Vector2(0.047, 0.0), Vector2(0.047, 0.066)])
	mesh(node, Shapes.prism(PackedVector2Array(outline), 0.013, Blocks.material(_paint(face.darkened(0.35), 0.9))))
	var inner := PackedVector2Array()
	for point: Vector2 in outline:
		inner.append(Vector2(point.x * 0.9, 0.05 + (point.y - 0.05) * 0.9))
	mesh(node, Shapes.prism(inner, 0.0145, Blocks.material(_paint(face, 0.9))))
	return node


## An eighth of a chocolate cake. Its point is at the origin and it reaches +X.
static func cake_slice(root: Node3D, size := 0.125) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var layers: Array = [[0.0, 0.026, "#4a281a r0.9"], [0.026, 0.034, "#f0dcc0 r0.6"], [0.034, 0.058, "#4a281a r0.9"], [0.058, 0.066, "#2c160e r0.35"]]
	for layer: Array in layers:
		var points := PackedVector2Array([Vector2.ZERO])
		for i: int in 6:
			points.append(Vector2.from_angle(PI / 4.0 * (i / 5.0) - PI / 8.0) * size)
		var piece := mesh(node, Shapes.prism(points, layer[1] - layer[0], Blocks.material(layer[2])), Vector3(0, (layer[0] + layer[1]) / 2.0, 0))
		piece.rotation.x = -PI / 2.0
	ball(node, Vector3(0.02, 0.018, 0.02), Vector3(size * 0.78, 0.072, 0), "#b01828 r0.2", 12)
	return node


static func parsley(root: Node3D, at: Vector3) -> void:
	for i: int in 7:
		ball(root, Vector3(0.012, 0.007, 0.011), at + Vector3(cos(i * 2.4) * 0.0035 * i ** 0.7, 0.003 + 0.002 * (i % 3), sin(i * 2.4) * 0.0035 * i ** 0.7), "#3f7a2c r0.7" if i % 2 == 0 else "#57943a r0.7", 7)
	bar(root, [at, at + Vector3(0.014, 0.001, 0.008), at + Vector3(0.026, 0.0, 0.01)], 0.001, "#6a9a48 r0.6")


## A cup or glass, its underside at the origin.
static func draw_drink(root: Node3D, drink: Dictionary) -> void:
	var id: String = drink.id
	var gone: bool = drink.get("eaten", false)
	if id == "milk":
		turned(root, [0.0, 0.0, 0.026, 0.0, 0.033, 0.11, 0.031, 0.11, 0.024, 0.006, 0.0, 0.006], Vector3.ZERO, "#dfeaea r0.05 a0.3")
		if not gone:
			turned(root, [0.0, 0.007, 0.0245, 0.007, 0.0295, 0.088, 0.0, 0.088], Vector3.ZERO, "#f8f4ea r0.4")
		else:
			disc(root, 0.024, 0.002, Vector3(0, 0.008, 0), "#f8f4ea r0.4")
		return
	turned(root, [0.0, 0.0, 0.04, 0.0, 0.072, 0.009, 0.072, 0.012, 0.03, 0.007, 0.0, 0.007], Vector3.ZERO, "hotel_china")
	turned(root, [0.0, 0.008, 0.022, 0.008, 0.024, 0.013, 0.038, 0.034, 0.042, 0.064, 0.0395, 0.064, 0.035, 0.036, 0.0, 0.016], Vector3.ZERO, "hotel_china")
	turned(root, [0.0392, 0.0635, 0.0424, 0.0635, 0.0424, 0.0655, 0.0392, 0.0655], Vector3.ZERO, "hotel_gold")
	bar(root, [Vector3(0.039, 0.054, 0), Vector3(0.056, 0.055, 0), Vector3(0.062, 0.043, 0), Vector3(0.053, 0.03, 0), Vector3(0.036, 0.029, 0)], 0.0028, "hotel_china")
	if id == "cup":
		return
	var paint := "#2a1509 r0.12" if id == "coffee" else "#a8561c r0.1"
	if gone:
		disc(root, 0.02, 0.001, Vector3(0, 0.017, 0), paint)
		return
	disc(root, 0.0375, 0.001, Vector3(0, 0.055, 0), paint)
	steam(root, Vector3(0, 0.07, 0), 0.016, 5, 0.1)


# --- Things to carry


static func held(id: String, title: String, size: Vector3, at := Vector3(0.12, -0.27, -0.48)) -> Held:
	var made := Held.new(StringName(id), title, size)
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.12), at)
	return made


## Makes a plated dish to carry. Its food is in `data.food`.
static func held_dish(food: Dictionary) -> Held:
	var made := held("bowl" if food.id == "bowl" else "plate" if food.id == "plate" else "dish:" + String(food.id), title_of(food) if food.id != "bowl" else "Soup bowl", Vector3(0.25, 0.05, 0.25))
	made.data = {"food": food.duplicate()}
	draw(made, food)
	if String(made.id).begins_with("dish:"):
		made.verb = "Taste it"
		made.on_use = func(player: Player) -> void: taste(player, food)
	return made


static func held_drink(id: String) -> Held:
	var made := held("cup" if id == "cup" else "drink:" + id, title_of({"id": id}), Vector3(0.14, 0.09, 0.14), Vector3(0.14, -0.24, -0.42))
	made.data = {"drink": {"id": id}}
	draw_drink(made, {"id": id})
	if id != "cup":
		made.verb = "Drink"
		made.on_use = func(player: Player) -> void:
			Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -10.0)
			swap(player, held_drink("cup"))
			Captions.say(player, {"coffee": "Strong enough to stay up with.", "tea": "Hot, and steeped just long enough.", "milk": "Cold. Very cold."}[id])
	return made


static func taste(player: Player, food: Dictionary) -> void:
	Sounds.play(player.camera, "slurp" if food.id == "soup" else "bite", Vector3(0, -0.1, -0.3), -10.0)
	var done := float(food.get("done", 1.0))
	var words: String = {"eggs": "Good. It wants salt.", "toast": "Crisp. Good butter.", "soup": "Mushroom, mostly.", "cake": "Dark, rich, and somebody's birthday."}.get(food.id, "Good.")
	if done > 1.45:
		words = "Mostly smoke. Some people like that."
	elif done < 0.75:
		words = "It could have used longer."
	Captions.say(player, words)


## Puts something new in the player's hands in place of what they hold.
static func swap(player: Player, new_item: Held) -> void:
	Hands.of(player).discard()
	Hands.of(player).take(new_item)


static func _paint(color: Color, rough: float) -> String:
	var words := "#%s r%.2f" % [color.to_html(false), rough]
	return words if color.a > 0.99 else words + " a%.2f" % color.a


# --- Tickets


## Something from the menu in words another area may have used, such as "Eggs".
static func dish_in(words: String) -> String:
	var lower := words.to_lower()
	for id: String in DISHES:
		if lower.contains(id.trim_suffix("s")):
			return id
	return ""


static func drink_in(words: String) -> String:
	for id: String in ["coffee", "tea", "milk"]:
		if words.to_lower().contains(id):
			return id
	return ""


## Draws a ticket hanging from its top edge.
static func draw_ticket(root: Node3D, ticket: Dictionary) -> void:
	box(root, Vector3(0.13, 0.19, 0.0012), Vector3(0, -0.095, 0), "#f3ead2 r0.95")
	box(root, Vector3(0.13, 0.022, 0.0014), Vector3(0, -0.011, 0), "#7a1c24 r0.8")
	var ink := Color("26221e")
	paper(root, "THE EVENHOLM", 0.0095, Vector3(0, -0.011, 0.0012), Color("f0dca8"), "deco")
	paper(root, ticket.room, 0.034, Vector3(0, -0.042, 0.0012), Color("7a1c24"), "deco")
	var wants: String = title_of({"id": ticket.dish, "count": 2}) if DISHES.has(ticket.dish) else String(ticket.dish).capitalize()
	if DRINKS.has(ticket.drink):
		wants += "\n" + title_of({"id": ticket.drink})
	paper(root, wants, 0.0125, Vector3(0, -0.082, 0.0012), ink, "typed")
	paper(root, ticket.get("words", ""), 0.015, Vector3(0, -0.137, 0.0012), Color("2c3a72"), "hand")
	if ticket.get("stamped", false):
		var mark := paper(root, "SERVED", 0.026, Vector3(0.008, -0.105, 0.0016), Color(0.72, 0.12, 0.12, 0.8), "deco")
		mark.rotation.z = 0.3


static func ticket_words(ticket: Dictionary) -> String:
	var wants := title_of({"id": ticket.dish, "count": 2})
	if DRINKS.has(ticket.drink):
		wants += " and " + title_of({"id": ticket.drink}).to_lower()
	return "Room %s. %s. %s" % [ticket.room, wants, String(ticket.get("words", "")).replace("\n", " ")]


static func held_ticket(ticket: Dictionary) -> Held:
	var made := held("ticket", "Ticket for " + String(ticket.room), Vector3(0.13, 0.01, 0.19))
	made.data = {"ticket": ticket}
	draw_ticket(made, ticket)
	for part: Node in made.get_children(): # Lying flat when put down.
		var shape := part as Node3D
		shape.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.002, -0.095)) * shape.transform
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.13, -0.14, -0.38))
	made.verb = "Read it"
	made.on_use = func(player: Player) -> void: Captions.say(player, ticket_words(ticket))
	return made
