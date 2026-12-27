class_name HospitalNightFood
## What comes out of the night kitchen: cups, bowls and plates to carry, eat, or put on
## a patient's tray. Each is made from its id, so a tray can remember what is on it.

const CUP := "#ece9de r0.2"
const RIM := "#17307f r0.22"
const KIND := "night_food:"
const BREAD := "res://art/models/food_bread_slice/food_bread_slice.gltf"
const THINGS := "res://art/models/hospital_things/hospital_things.glb"

## Name, what it does, and what the player finds.
const ALL: Dictionary[String, Array] = {
	"cup": ["Empty cup", "", ""],
	"coffee": ["Coffee", "Drink", ""],
	"milk": ["Warm milk", "Drink", ""],
	"broth": ["Chicken broth", "Drink", ""],
	"beef_tea": ["Beef tea", "Drink", ""],
	"honey_lemon": ["Honey and lemon", "Drink", ""],
	"toast": ["Toast", "Eat", ""],
	"rice_pudding": ["Rice pudding", "Eat", ""],
	"spinach": ["Spinach", "Eat", ""],
	"egg": ["Soft egg", "Eat", ""],
	"lunch": ["Mr. Lindqvist's lunch", "Look inside", "A ham sandwich and an apple."],
}
const COLORS: Dictionary[String, String] = {
	"coffee": "#2a150a r0.08", "milk": "#f4eede r0.15", "broth": "#c8963c r0.08", "beef_tea": "#4a2010 r0.08", "honey_lemon": "#e8c050 r0.08",
}


static func make(id: String) -> Held:
	var about: Array = ALL[id]
	var held := Held.new(KIND + id, about[0], Vector3(0.1, 0.1, 0.1))
	held.verb = about[1]
	match id:
		"toast":
			_plate(held)
			for i: int in 2:
				var slice := (load(BREAD) as PackedScene).instantiate() as Node3D
				slice.position = Vector3(0.01 * i, 0.021 + i * 0.013, 0.045 - 0.008 * i)
				slice.rotation = Vector3(-PI / 2.0, 0.3 * i, 0)
				slice.scale = Vector3.ONE * 0.88
				held.add_child(slice)
		"spinach":
			_bowl(held, "#24481c r0.6", 0.03)
			for i: int in 5:
				MadeModel.add(held, THINGS, "spinach", Vector3(sin(i * 1.3) * 0.012, 0.027 + i * 0.0015, cos(i * 1.3) * 0.012), Vector3(8, i * 74.0 + 180.0, 0), 0.5)
		"rice_pudding":
			_bowl(held, "#efe4c6 r0.5", 0.034)
			_add(held, Shapes.sphere(Vector3(0.05, 0.004, 0.05), Blocks.material("#8a5a2c r0.9"), 12), Vector3(0, 0.0365, 0))
		"broth":
			_bowl(held, COLORS.broth, 0.032)
		"egg":
			_lathe(held, [Vector2(0.018, 0), Vector2(0.02, 0.004), Vector2(0.008, 0.012), Vector2(0.008, 0.02), Vector2(0.022, 0.034), Vector2(0.024, 0.048), Vector2(0.021, 0.048), Vector2(0.0, 0.03)], RIM)
			_add(held, Shapes.sphere(Vector3(0.042, 0.056, 0.042), Blocks.material("#e2b890 r0.5"), 16), Vector3(0, 0.056, 0))
			_lathe(held, [Vector2(0.0235, 0.066), Vector2(0.0225, 0.078), Vector2(0.012, 0.09), Vector2(0, 0.093)], "#7a2018 r0.95")
			_add(held, Shapes.sphere(Vector3.ONE * 0.013, Blocks.material("#e9e5d8 r0.95"), 10), Vector3(0, 0.097, 0))
		"lunch":
			held.size = Vector3(0.17, 0.12, 0.11)
			_add(held, Blocks.rounded_mesh(Vector3(0.17, 0.1, 0.11), 0.012, "#17307f r0.3 m0.3"), Vector3(0, 0.05, 0))
			_add(held, Blocks.box_mesh(Vector3(0.09, 0.035, 0.002), "#ece4cc r0.9"), Vector3(0, 0.052, 0.0555))
			var label := Label3D.new()
			label.text = "LUNCH"
			label.font = Lettering.font("typed")
			label.font_size = 64
			label.pixel_size = 0.022 / 64.0
			label.outline_size = 0
			label.modulate = HospitalNight.INK
			label.position = Vector3(0, 0.052, 0.057)
			held.add_child(label)
		_:
			_cup(held, COLORS.get(id, ""))
	if id == "cup":
		held.data["water"] = 0.0
		held.verb = "Drink"
	held.on_use = func(player: Player) -> void: _use(held, id, player)
	held.mass = 0.25
	return held


## The id of the food the player carries, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).trim_prefix(KIND) if item != null and String(item.id).begins_with(KIND) else ""


## Gives the player something hot in the cup they hold, or in a clean one.
static func serve(player: Player, id: String) -> void:
	if carried(player) == "cup":
		Hands.of(player).discard()
	Hands.of(player).take(make(id))


static func _use(held: Held, id: String, player: Player) -> void:
	if id == "cup":
		var full := float(held.data["water"]) > 0.0
		if not full:
			Captions.say(player, "The cup is empty.", 2.0)
		if full:
			held.data["water"] = 0.0
			Sounds.play(player, "slurp", Vector3(0, 1.5, 0), -12.0)
		return
	if not String(ALL[id][2]).is_empty():
		Captions.say(player, String(ALL[id][2]))
	if id == "lunch":
		return
	var is_drink := String(ALL[id][1]) == "Drink"
	Sounds.play(player, "slurp" if is_drink else "bite", Vector3(0, 1.5, 0), -10.0)
	Facts.announce(&"device_used", "hospital_night_" + id)
	Hands.of(player).discard()
	if is_drink and id != "broth":
		Hands.of(player).take(make("cup"))


static func _cup(held: Held, inside: String) -> void:
	_lathe(held, [Vector2(0.024, 0), Vector2(0.03, 0.006), Vector2(0.038, 0.03), Vector2(0.04, 0.078), Vector2(0.037, 0.078), Vector2(0.034, 0.03), Vector2(0.0, 0.01)], CUP)
	_lathe(held, [Vector2(0.0395, 0.066), Vector2(0.0405, 0.066), Vector2(0.0408, 0.072), Vector2(0.0398, 0.072)], RIM)
	_add(held, Shapes.tube(PackedVector3Array([Vector3(0.037, 0.062, 0), Vector3(0.058, 0.06, 0), Vector3(0.062, 0.042, 0), Vector3(0.052, 0.026, 0), Vector3(0.037, 0.024, 0)]), 0.0045, Blocks.material(CUP), 8), Vector3.ZERO)
	if not inside.is_empty():
		_add(held, Blocks.cylinder_mesh(Vector3(0.071, 0.003, 0.071), inside), Vector3(0, 0.065, 0))


static func _bowl(held: Held, inside: String, high: float) -> void:
	_lathe(held, [Vector2(0.026, 0), Vector2(0.03, 0.005), Vector2(0.056, 0.026), Vector2(0.064, 0.046), Vector2(0.061, 0.046), Vector2(0.052, 0.027), Vector2(0.0, 0.008)], CUP)
	_lathe(held, [Vector2(0.061, 0.0455), Vector2(0.0648, 0.0455), Vector2(0.0648, 0.049), Vector2(0.061, 0.049)], RIM)
	_add(held, Blocks.cylinder_mesh(Vector3(0.108, 0.003, 0.108), inside), Vector3(0, high, 0))
	var spoon := _add(held, Shapes.tube(PackedVector3Array([Vector3(0.02, 0.03, 0.01), Vector3(0.06, 0.055, 0.02), Vector3(0.1, 0.075, 0.03)]), 0.0025, Blocks.material("chrome"), 6), Vector3.ZERO)
	spoon.rotation.y = -0.5


static func _plate(held: Held) -> void:
	_lathe(held, [Vector2(0.045, 0), Vector2(0.05, 0.004), Vector2(0.078, 0.013), Vector2(0.078, 0.016), Vector2(0.05, 0.009), Vector2(0, 0.008)], CUP)
	_lathe(held, [Vector2(0.074, 0.0145), Vector2(0.079, 0.0145), Vector2(0.079, 0.0175), Vector2(0.074, 0.0175)], RIM)


static func _lathe(held: Held, outline: Array[Vector2], material: String) -> void:
	_add(held, Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 20), Vector3.ZERO)


static func _add(held: Held, mesh: Mesh, at: Vector3, parent: Node3D = held) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.visibility_range_end = 12.0
	parent.add_child(node)
	return node
