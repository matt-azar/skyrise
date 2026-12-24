class_name DinerCounterCaddy
extends Prop
## What stands on every table and along the counter: napkins, sugar, ketchup, mustard, salt,
## an ashtray with matches, and the menu, which opens to read.

const MENU := "res://art/textures/diner_counter/menu.jpg"
const MENU_FRONT := "res://art/textures/diner_counter/menu_front.jpg"
const SUGAR: Array[String] = ["One for the cup.", "Two. Somebody has a sweet tooth.", "Three. Dot saw that.", "The spoon stands up by itself."]

static var _paper: Array[StandardMaterial3D] = []

var station_view: PropStation

var _open: Node3D
var _leaves: Array[Node3D] = []
var _pour: Node3D
var _flame: MeshInstance3D
var _closed: Array[Node3D] = []


func _ready() -> void:
	part(DinerCounterMesh.once("caddy", _build), Vector3.ZERO)
	_pour = pivot(Vector3(0.03, 0.012, 0.03))
	part(DinerCounterMesh.once("sugar", _build_sugar), Vector3.ZERO, _pour)
	for i: int in 2:
		var card := pivot(Vector3(-0.035 + i * 0.012, 0.012, -0.052 - i * 0.012))
		card.rotation = Vector3(-0.16, 0.0, 0.0)
		var front := part(_leaf_mesh(), Vector3(0, 0.105, 0), card)
		front.scale = Vector3(0.154 / 0.22, 0.21 / 0.3, 1)
		front.material_override = _sheet(2)
		_closed.append(card)
	handle("Take a napkin", Vector3(0.09, 0.15, 0.1), Vector3(-0.13, 0.08, 0.03), _take_napkin)
	handle("Ketchup", Vector3(0.05, 0.17, 0.06), Vector3(0.095, 0.1, -0.02), _squirt.bind("ketchup"))
	handle("Mustard", Vector3(0.05, 0.14, 0.05), Vector3(0.145, 0.09, 0.0), _squirt.bind("mustard"))
	handle("Pour sugar", Vector3(0.055, 0.14, 0.06), Vector3(0.03, 0.08, 0.035), _sugar)
	handle("Shake some salt", Vector3(0.06, 0.08, 0.04), Vector3(0.12, 0.05, 0.055), func(_player: Player) -> void:
		sound("diner_counter_shake", Vector3(0.12, 0.08, 0.05), -12.0, 1.4)
		Captions.say(self, "A pinch over the left shoulder, to be safe." if randf() < 0.3 else "Salted."))
	handle("Strike a match", Vector3(0.1, 0.05, 0.08), Vector3(-0.03, 0.03, 0.115), _strike)
	_flame = part(Shapes.sphere(Vector3(0.007, 0.02, 0.007), Blocks.material("#ffb04a g4"), 10), Vector3(-0.012, 0.045, 0.115))
	_flame.hide()
	station_view = station("Read the menu", "Walk to put it back", Vector3(0.17, 0.2, 0.03), Vector3(-0.03, 0.12, -0.06), Vector3(0, 0.44, 0.36), Vector3(0, 0.15, -0.02))
	station_view.field_of_view = 44.0
	station_view.began.connect(_show_menu.bind(true))
	station_view.finished.connect(_show_menu.bind(false))
	station_view.pressed.connect(func(event: InputEvent) -> void:
		for way: StringName in [&"left", &"right", &"forward", &"back", &"interact"]:
			if event.is_action_pressed(way):
				station_view.leave()
				return)


static func _build(mesh: DinerCounterMesh) -> void:
	# A wire tray with a clip for the menus
	mesh.rounded(Vector3(0.2, 0.006, 0.1), 0.003, Vector3(0.075, 0.004, 0.01), "chrome")
	mesh.tube([Vector3(-0.022, 0.03, 0.058), Vector3(0.172, 0.03, 0.058), Vector3(0.172, 0.03, -0.04), Vector3(-0.022, 0.03, -0.04), Vector3(-0.022, 0.03, 0.058)], 0.0022, "chrome", 5)
	for z: float in [-0.045, -0.085]:
		mesh.tube([Vector3(-0.1, 0.0, z), Vector3(-0.1, 0.06, z - 0.004), Vector3(0.04, 0.06, z - 0.004), Vector3(0.04, 0.0, z)], 0.0022, "chrome", 5)
	# Ketchup and mustard
	mesh.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.0265, 0.004), Vector2(0.0265, 0.075), Vector2(0.024, 0.09), Vector2(0.013, 0.115), Vector2(0.0115, 0.14), Vector2(0, 0.14)], Vector3(0.095, 0.007, -0.01), "#9c1713 r0.12", Vector3.ZERO, 18)
	mesh.lathe([Vector2(0.0145, 0), Vector2(0.0145, 0.018), Vector2(0.012, 0.021), Vector2(0, 0.021)], Vector3(0.095, 0.14, -0.01), "#f4f1e8 r0.4", Vector3.ZERO, 16)
	mesh.label("ketchup", Vector2(0.06, 0.05), Vector3(0.095, 0.05, 0.0168), Vector3.ZERO, 0.0268)
	mesh.lathe([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.024, 0.004), Vector2(0.0235, 0.08), Vector2(0.018, 0.092), Vector2(0, 0.092)], Vector3(0.147, 0.007, -0.008), "#e2b11c r0.25", Vector3.ZERO, 18)
	mesh.lathe([Vector2(0.019, 0), Vector2(0.019, 0.012), Vector2(0.012, 0.018), Vector2(0.004, 0.045), Vector2(0, 0.045)], Vector3(0.147, 0.097, -0.008), "#c4202b r0.35", Vector3.ZERO, 16)
	mesh.label("mustard", Vector2(0.05, 0.05), Vector3(0.147, 0.052, 0.0163), Vector3.ZERO, 0.0243)
	# Salt and pepper
	for i: int in 2:
		var x := 0.1 + i * 0.04
		mesh.lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.0155, 0.003), Vector2(0.013, 0.05), Vector2(0, 0.05)], Vector3(x, 0.007, 0.04), "#f3f0ea r0.15" if i == 0 else "#4a4038 r0.15", Vector3.ZERO, 12)
		mesh.lathe([Vector2(0.0135, 0), Vector2(0.0145, 0.006), Vector2(0.011, 0.015), Vector2(0, 0.018)], Vector3(x, 0.056, 0.04), "chrome", Vector3.ZERO, 12)
	# Napkins, in their box
	mesh.rounded(Vector3(0.078, 0.135, 0.088), 0.012, Vector3(-0.13, 0.0685, 0.02), "chrome")
	mesh.rounded(Vector3(0.05, 0.09, 0.004), 0.0015, Vector3(-0.13, 0.066, 0.065), "#fbf8f0 r0.95")
	mesh.box(Vector3(0.036, 0.05, 0.002), Vector3(-0.13, 0.07, 0.069), "#ffffff r0.95", Vector3(-8, 0, 4))
	mesh.label("napkins", Vector2(0.082, 0.041), Vector3(-0.1705, 0.07, 0.02), Vector3(0, -90, 0))
	mesh.label("napkins", Vector2(0.082, 0.041), Vector3(-0.0895, 0.07, 0.02), Vector3(0, 90, 0))
	# The ashtray, and matches in it
	mesh.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.046, 0.006), Vector2(0.049, 0.02), Vector2(0.046, 0.021), Vector2(0.04, 0.009), Vector2(0, 0.007)], Vector3(-0.03, 0, 0.115), "#2f9c95 r0.12", Vector3.ZERO, 20)
	mesh.box(Vector3(0.036, 0.004, 0.036), Vector3(-0.036, 0.011, 0.112), "#c4202b r0.6", Vector3(0, 24, 0))
	mesh.label("matches", Vector2(0.035, 0.035), Vector3(-0.036, 0.0132, 0.112), Vector3(-90, 24, 0))


static func _build_sugar(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.025, 0), Vector2(0.027, 0.004), Vector2(0.027, 0.055), Vector2(0, 0.055)], Vector3.ZERO, "#fbfaf6 r0.7", Vector3.ZERO, 16)
	mesh.lathe([Vector2(0.0275, 0.002), Vector2(0.0285, 0.05), Vector2(0.026, 0.092)], Vector3.ZERO, "glass", Vector3.ZERO, 16)
	mesh.lathe([Vector2(0.027, 0), Vector2(0.0285, 0.004), Vector2(0.027, 0.014), Vector2(0.012, 0.032), Vector2(0, 0.036)], Vector3(0, 0.09, 0), "chrome", Vector3.ZERO, 16)
	mesh.tube([Vector3(0, 0.12, 0), Vector3(0.008, 0.13, 0), Vector3(0.018, 0.133, 0)], 0.005, "chrome", 8)


static func _leaf_mesh() -> Mesh:
	return BarMesh.shared("diner menu leaf", func() -> Mesh:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.22, 0.3)
		return quad)


## The menu's left page, its right page and its front.
static func _sheet(which: int) -> StandardMaterial3D:
	if _paper.is_empty():
		for i: int in 3:
			var paint := StandardMaterial3D.new()
			paint.albedo_texture = load(MENU_FRONT if i == 2 else MENU) as Texture2D
			paint.roughness = 0.4
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if i < 2:
				paint.uv1_scale = Vector3(0.5, 1, 1)
				paint.uv1_offset = Vector3(0.5 * i, 0, 0)
			_paper.append(paint)
	return _paper[which]


func _rustle() -> void:
	if is_inside_tree():
		sound("diner_counter_paper", Vector3(0, 0.2, 0), -14.0, 0.9)


func _show_menu(now: bool) -> void:
	_closed[0].visible = not now
	if not now:
		_open.hide()
		_rustle.call_deferred() # The floor may be leaving with its reader.
		return
	if _open == null: # Made for the first who asks.
		_open = pivot(Vector3(0, 0.215, 0.045))
		_open.rotation.x = deg_to_rad(-52)
		for i: int in 2:
			var hinge := pivot(Vector3.ZERO, _open)
			var leaf := part(_leaf_mesh(), Vector3(-0.11 if i == 0 else 0.11, 0, 0), hinge)
			leaf.material_override = _sheet(i)
			_leaves.append(hinge)
	_open.show()
	sound("diner_counter_paper", Vector3(0, 0.2, 0), -10.0)
	var tween := create_tween().set_parallel()
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		_leaves[i].rotation.y = side * 1.4
		tween.tween_property(_leaves[i], "rotation:y", side * 0.08, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _take_napkin(player: Player) -> void:
	sound("diner_counter_napkin", Vector3(-0.13, 0.08, 0.06), -10.0)
	Hands.of(player).take(napkin())


static func napkin() -> Held:
	var mesh := DinerCounterMesh.once("napkin", func(made: DinerCounterMesh) -> void:
		made.box(Vector3(0.11, 0.003, 0.11), Vector3(0, 0.002, 0), "#fbf8f0 r0.95")
		made.box(Vector3(0.108, 0.003, 0.104), Vector3(0.003, 0.005, 0.002), "#ffffff r0.95", Vector3(1, 3, 2))
		made.label("napkins", Vector2(0.07, 0.035), Vector3(0, 0.0077, 0.01), Vector3(-90, 0, 0)))
	var held := DinerCounterMesh.item(&"diner_napkin", "Napkin", Vector3(0.12, 0.02, 0.12), mesh)
	held.verb = "Wipe your hands"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, -0.2, 0)), Vector3(0.14, -0.2, -0.42))
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "diner_counter_napkin", Vector3(0, -0.2, -0.3), -12.0, 0.8)
		Captions.say(player, "Clean enough for company.", 2.5)
		Hands.of(player).discard()
	return held


## Goes on whatever dish the player carries, and stays in its `data` for whoever draws or eats it.
func _squirt(player: Player, what: String) -> void:
	var dish := Hands.of(player).item as DinerDish
	if dish == null or dish.is_drink() or dish.data.get("eaten", false):
		Captions.say(self, "It wants something to go on." if dish == null or not dish.is_drink() else "Not in a drink. Dot has rules.")
		return
	sound("diner_counter_squirt", Vector3(0.12, 0.1, 0), -9.0, 0.85 if what == "ketchup" else 1.1)
	if dish.data.get(what, false):
		Captions.say(self, "That is plenty of %s." % what)
		return
	dish.data[what] = true
	dish.show_it()
	Captions.say(self, "Ketchup. It comes slowly, then all at once." if what == "ketchup" else "A stripe of mustard.")


func _sugar(player: Player) -> void:
	sound("diner_counter_shake", Vector3(0.03, 0.12, 0.03), -8.0)
	var tween := create_tween()
	tween.tween_property(_pour, "rotation:z", -0.9, 0.2)
	tween.parallel().tween_property(_pour, "position:y", 0.05, 0.2)
	tween.tween_interval(0.35)
	tween.tween_property(_pour, "rotation:z", 0.0, 0.25)
	tween.parallel().tween_property(_pour, "position:y", 0.012, 0.25)
	var dish := Hands.of(player).item as DinerDish
	if dish != null and String(dish.data.get("item", "")) == "coffee" and not dish.data.get("eaten", false):
		var spoons := int(dish.data.get("sugar", 0)) + 1
		dish.data["sugar"] = spoons
		Captions.say(self, SUGAR[mini(spoons, SUGAR.size()) - 1])


func _strike(_player: Player) -> void:
	if _flame.visible:
		return
	sound("diner_counter_match", Vector3(-0.03, 0.04, 0.11), -8.0)
	_flame.show()
	var tween := create_tween()
	for i: int in 9:
		tween.tween_property(_flame, "scale", Vector3(randf_range(0.8, 1.1), randf_range(0.8, 1.3) * (1.0 - i * 0.07), randf_range(0.8, 1.1)), 0.35)
	tween.tween_callback(_flame.hide)
