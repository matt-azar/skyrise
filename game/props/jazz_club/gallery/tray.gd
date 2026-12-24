class_name LullGalleryTray
extends Prop
## The attendant's table: towels, combs and mints, and a dish for luck.

const TOP := 0.86
const COMBED: Array[String] = ["Better.", "A good part.", "No change, but it felt nice."]

var tips := 0
var towels := 6
var mints := 14

var _rolls: Array[MeshInstance3D] = []
var _sweets: Array[MeshInstance3D] = []
var _coins: Node3D


func _ready() -> void:
	remember()
	for i: int in 6: # A small pyramid of rolled towels, seen from their ends.
		@warning_ignore("integer_division")
		var row := 0 if i < 3 else 1 if i < 5 else 2
		var x := [-0.07, 0.0, 0.07, -0.035, 0.035, 0.0][i] as float
		var roll := cylinder(0.034, 0.19, Vector3(-0.29 + x, TOP + 0.036 + row * 0.059, 0), "#ebe4d4 r0.98")
		roll.rotation.x = PI / 2.0
		_rolls.append(roll)
	handle("Take a towel", Vector3(0.24, 0.2, 0.22), Vector3(-0.29, TOP + 0.09, 0), take_towel)
	var jar := pivot(Vector3(-0.07, TOP, 0.02))
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.13), Vector2(0.039, 0.135)], Vector3.ZERO, "#3f86c8 r0.05 a0.45", jar)
	for i: int in 4:
		var comb := rounded(Vector3(0.024, 0.16, 0.004), 0.0015, Vector3(-0.016 + i * 0.011, 0.095, -0.008 + (i % 2) * 0.014), ["#0e0d10 r0.2", "#6a3a1c r0.3"][i % 2], jar)
		comb.rotation.z = 0.12 - i * 0.08
	handle("Take a comb", Vector3(0.11, 0.2, 0.12), Vector3(-0.07, TOP + 0.1, 0.02), take_comb)
	var dice := RandomNumberGenerator.new()
	dice.seed = 44
	for i: int in 14:
		@warning_ignore("integer_division")
		var mint := part(Shapes.sphere(Vector3(0.021, 0.013, 0.021), Blocks.material("#eef3ea r0.5"), 10), Vector3(0.11, TOP + 0.022 + (i / 8) * 0.011, 0.02) + Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)) * 0.032)
		_sweets.append(mint)
	handle("Take a mint", Vector3(0.14, 0.09, 0.14), Vector3(0.11, TOP + 0.04, 0.02), func(_by: Player) -> void: eat())
	_coins = pivot(Vector3(0.3, TOP + 0.014, 0.02))
	handle("Leave a tip", Vector3(0.15, 0.08, 0.15), Vector3(0.3, TOP + 0.03, 0.02), tip)
	_show()


func capture() -> Variant:
	return {"tips": tips, "towels": towels, "mints": mints}


func restore(state: Variant) -> void:
	tips = int((state as Dictionary).get("tips", 0))
	towels = int((state as Dictionary).get("towels", 6))
	mints = int((state as Dictionary).get("mints", 14))
	_show()


func take_towel(by: Player) -> void:
	if Hands.has(self, "towel"):
		Hands.of(by).discard()
		Captions.say(self, "Into the hamper.")
		return
	towels = towels - 1 if towels > 1 else 6 # Somebody keeps up with it.
	sound("bowling_paper", Vector3(-0.29, TOP, 0), -14.0, 0.7)
	_show()
	var held := Held.new(&"towel", "Hand towel", Vector3(0.18, 0.05, 0.12))
	held.verb = "Dry your hands"
	var folded := MeshInstance3D.new()
	folded.mesh = Blocks.rounded_mesh(Vector3(0.19, 0.03, 0.13), 0.012, "#ebe4d4 r0.98")
	folded.position.y = 0.015
	held.add_child(folded)
	for x: float in [-0.07, 0.07]:
		var stripe := MeshInstance3D.new()
		stripe.mesh = Blocks.box_mesh(Vector3(0.008, 0.0012, 0.129), "#2f4a8a r0.95")
		stripe.position = Vector3(x, 0.0302, 0)
		held.add_child(stripe)
	held.on_use = func(_by: Player) -> void:
		Sounds.play(held, "bowling_paper", Vector3.ZERO, -14.0, 0.6)
		Captions.say(held, "Dry. The hamper is under the table.")
	Hands.of(by).take(held)


func take_comb(by: Player) -> void:
	if Hands.has(self, "comb"):
		Hands.of(by).discard()
		sound("click", Vector3(-0.07, TOP + 0.1, 0), -16.0, 1.5)
		return
	var held := Held.new(&"comb", "Pocket comb", Vector3(0.14, 0.02, 0.03))
	held.verb = "Comb your hair"
	var spine := MeshInstance3D.new()
	spine.mesh = Blocks.rounded_mesh(Vector3(0.14, 0.004, 0.01), 0.0015, "#0e0d10 r0.2")
	held.add_child(spine)
	var teeth := MultiMeshInstance3D.new()
	teeth.multimesh = MultiMesh.new()
	teeth.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	teeth.multimesh.mesh = Blocks.box_mesh(Vector3(0.0016, 0.002, 0.02), "#0e0d10 r0.2")
	teeth.multimesh.instance_count = 42
	for i: int in 42:
		teeth.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-0.066 + i * 0.0032, 0, 0.014)))
	held.add_child(teeth)
	held.on_use = func(_by: Player) -> void:
		Sounds.play(held, "subway_brush", Vector3.ZERO, -16.0, 1.8)
		Captions.say(held, COMBED.pick_random())
	held.pose = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(50)), Vector3(0.18, -0.24, -0.45))
	Hands.of(by).take(held)


func eat() -> void:
	mints = mints - 1 if mints > 0 else 14
	sound("jazz_gallery_mint", Vector3(0.11, TOP + 0.3, 0.2), -12.0)
	Captions.say(self, "Peppermint." if mints % 3 else "Two, if we're honest.")
	_show()


func tip(by: Player) -> void:
	if Hands.has(self, "nickel"):
		Hands.of(by).discard()
	tips += 1
	sound("hotel_coin", Vector3(0.3, TOP, 0), -8.0, 1.05)
	Captions.say(self, "Thank you, says nobody." if tips == 1 else "Much obliged.")
	_show()


func _show() -> void:
	for i: int in _rolls.size():
		_rolls[i].visible = i < towels
	for i: int in _sweets.size():
		_sweets[i].visible = i < mints
	while _coins.get_child_count() < mini(tips, 12):
		var i := _coins.get_child_count()
		var coin := cylinder(0.0106, 0.002, Vector3(0.026 * cos(i * 2.4) * (0.4 + i * 0.05), 0.0015 + i * 0.0012, 0.026 * sin(i * 2.4) * (0.4 + i * 0.05)), "#c9c8c4 r0.3 m1", _coins)
		coin.rotation = Vector3(0.06 * (i % 3), i, 0.05 * (i % 2))
