class_name AtticItems
## Small things on the green room's tables and the prop store's shelves: how each
## one looks, and what happens when the player uses it.

const MODELS := "res://art/models/"
const STUDIO := MODELS + "studio_things/studio_things.glb"
const ITEMS: Dictionary[String, Dictionary] = {
	"apple": {"title": "Apple", "size": Vector3(0.09, 0.09, 0.09), "bites": 4},
	"pear": {"title": "Pear", "size": Vector3(0.07, 0.09, 0.07), "bites": 3},
	"lemon": {"title": "Lemon", "size": Vector3(0.07, 0.07, 0.09), "bites": 2, "end": "Sour."},
	"banana": {"title": "Banana", "size": Vector3(0.16, 0.05, 0.08), "bites": 4},
	"sandwich": {"title": "Sandwich", "size": Vector3(0.12, 0.05, 0.08), "bites": 3, "end": "Egg and cress."},
	"cookie": {"title": "Star cookie", "size": Vector3(0.07, 0.02, 0.07), "bites": 2},
	"coffee": {"title": "Cup of coffee", "size": Vector3(0.1, 0.08, 0.08), "drink": "#3a1f12 r0.1"},
	"tea": {"title": "Cup of tea", "size": Vector3(0.1, 0.08, 0.08), "drink": "#a85a1e r0.1"},
	"soda": {"title": "Orange soda", "size": Vector3(0.06, 0.2, 0.06), "drink": "#e8872a r0.1"},
	"chicken": {"title": "Roast chicken", "size": Vector3(0.24, 0.14, 0.18), "fake": "Painted foam."},
	"lobster": {"title": "Lobster", "size": Vector3(0.16, 0.06, 0.3), "fake": "Rubber."},
	"cake": {"title": "Wedding cake", "size": Vector3(0.24, 0.3, 0.24), "fake": "Painted plaster."},
	"grapes": {"title": "Bunch of grapes", "size": Vector3(0.12, 0.12, 0.1), "fake": "Wax."},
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
	Captions.say(by, "Sugar glass.")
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
			MadeModel.add(root, "res://art/models/white_room_table/white_room_table.glb", "pear")
		"banana":
			MadeModel.add(root, STUDIO, "banana")
		"sandwich":
			MadeModel.add(root, STUDIO, "sandwich")
		"cookie":
			MadeModel.add(root, STUDIO, "cookie")
		"coffee", "tea":
			_cup(root)
			_drink(root, [Vector2(0.026, 0.0), Vector2(0.033, 0.045), Vector2(0, 0.046)], 0.01, ITEMS[item].drink)
		"empty_cup":
			_cup(root)
		"soda":
			_drink(root, [Vector2(0.023, 0.0), Vector2(0.023, 0.1), Vector2(0.011, 0.14), Vector2(0, 0.141)], 0.005, ITEMS[item].drink)
			AtticKit.lathe(root, [Vector2(0.026, 0), Vector2(0.027, 0.01), Vector2(0.027, 0.105), Vector2(0.0255, 0.119), Vector2(0.0205, 0.134), Vector2(0.0145, 0.147), Vector2(0.012, 0.16), Vector2(0.012, 0.19)], Vector3.ZERO, "#f4d8b0 r0.05 a0.28", Vector3.ZERO, 32)
			AtticKit.lathe(root, [Vector2(0.0275, 0.035), Vector2(0.0275, 0.085)], Vector3.ZERO, "#14213d r0.5", Vector3.ZERO, 32)
			AtticKit.lathe(root, [Vector2(0.0278, 0.055), Vector2(0.0278, 0.065)], Vector3.ZERO, "#e2d8c2 r0.5", Vector3.ZERO, 32)
			AtticKit.lathe(root, [Vector2(0.0145, 0.186), Vector2(0.0145, 0.194), Vector2(0, 0.196)], Vector3.ZERO, "#c79a3a r0.3 m1", Vector3.ZERO, 24)
		"chicken":
			AtticKit.lathe(root, [Vector2(0.09, 0), Vector2(0.15, 0.012), Vector2(0.15, 0.016), Vector2(0, 0.006)], Vector3.ZERO, "#c8c8c4 r0.25 m1", Vector3.ZERO, 24, Vector2(1.0, 0.72))
			MadeModel.add(root, STUDIO, "chicken", Vector3(-0.012, 0.007, 0), Vector3.ZERO, 0.92)
		"lobster":
			MadeModel.add(root, STUDIO, "lobster")
		"cake":
			MadeModel.add(root, STUDIO, "cake")
		"grapes":
			_model(root, "food_grapes", Vector3(0, 0.035, -0.075), Vector3(-PI / 2.0, 0, 0))
		"bottle":
			AtticKit.lathe(root, [Vector2(0, 0), Vector2(0.036, 0.002), Vector2(0.038, 0.01), Vector2(0.038, 0.15), Vector2(0.0365, 0.163), Vector2(0.031, 0.175), Vector2(0.0215, 0.186), Vector2(0.0155, 0.198), Vector2(0.014, 0.212), Vector2(0.0135, 0.265), Vector2(0.017, 0.267), Vector2(0.017, 0.28)], Vector3.ZERO, "#3f7a4a r0.06 a0.72", Vector3.ZERO, 36)
			AtticKit.lathe(root, [Vector2(0.0385, 0.05), Vector2(0.0385, 0.12)], Vector3.ZERO, "#e2d8c2 r0.8", Vector3.ZERO, 36)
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
	MadeModel.add(root, STUDIO, "cup")


static func _drink(root: Node3D, outline: Array[Vector2], y: float, paint: String) -> void:
	AtticKit.lathe(root, outline, Vector3(0, y, 0), paint, Vector3.ZERO, 32).name = "Drink"
