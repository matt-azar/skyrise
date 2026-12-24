extends Prop
## Twelve lockers. Most are empty. Number 11 wants its key.

const DOOR := Vector2(0.37, 0.856)
const NAMES: Array[String] = ["GUS", "BEA", "LEN", "RAY", "OTTO", "RUTH", "JUNE", "WALT", "SAL", "LEW", "IVY", ""]
const LOCKED := 11

var is_open: Array[bool] = []
var unlocked := false

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _filled: Array[bool] = []


func _ready() -> void:
	remember()
	is_open.resize(12)
	_filled.resize(12)
	for i: int in 12:
		var corner := _corner(i)
		var hinge := pivot(corner + Vector3(0.0, 0, 0.2))
		part(_door(i), Vector3.ZERO, hinge)
		_hinges.append(hinge)
		_handles.append(handle("", Vector3(DOOR.x, DOOR.y, 0.05), Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0.01), _use.bind(i), hinge))
		_show(i)
		await FloorManager.breathe(self)


func capture() -> Variant:
	return {"open": is_open, "unlocked": unlocked}


func restore(state: Variant) -> void:
	is_open.assign(state.open)
	unlocked = bool(state.unlocked)
	for i: int in 12:
		_show(i)
		_hinges[i].rotation.y = -1.9 if is_open[i] else 0.0
		if is_open[i]:
			_fill(i)


## The lower left corner of a door. Number 1 is at the top left.
func _corner(i: int) -> Vector3:
	return Vector3((i % 6 - 3) * 0.394 + 0.012, 0.1 if i >= 6 else 0.98, 0)


func _door(i: int) -> Mesh:
	var paint := "#1d6b6e r0.38" if (i % 6 + i / 6) % 2 == 0 else "#d4622a r0.38"
	var door := BowlingAssembly.new()
	var middle := Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0)
	door.rounded(Vector3(DOOR.x, DOOR.y, 0.018), 0.004, middle, paint)
	for j: int in 5:
		for y: float in [0.09, DOOR.y - 0.17]:
			door.box(Vector3(0.2, 0.0075, 0.007), Vector3(middle.x, y + j * 0.021, 0.0095), paint, Vector3(35, 0, 0))
			door.box(Vector3(0.196, 0.005, 0.001), Vector3(middle.x, y - 0.007 + j * 0.021, 0.0092), "#101414 r0.9")
	door.lathe([Vector2(0.036, 0), Vector2(0.036, 0.003), Vector2(0.032, 0.005), Vector2(0, 0.005)], Vector3(middle.x, 0.585, 0.009), "#23211f r0.4", Vector3(90, 0, 0), 24)
	door.text(str(i + 1), 0.048, Vector3(middle.x, 0.585, 0.0147), "#efe2c6 r0.5", "bold")
	door.rounded(Vector3(0.12, 0.034, 0.004), 0.0015, Vector3(middle.x, 0.52, 0.0105), "#b08a3c r0.28 m1")
	door.box(Vector3(0.108, 0.024, 0.001), Vector3(middle.x, 0.52, 0.0128), "#efe8d6 r0.9")
	if not NAMES[i].is_empty():
		door.text(NAMES[i], 0.022, Vector3(middle.x, 0.52, 0.0137), "#25356b r0.8", "typed")
	door.rounded(Vector3(0.03, 0.12, 0.006), 0.002, Vector3(DOOR.x - 0.035, 0.42, 0.011), "chrome")
	door.rounded(Vector3(0.014, 0.075, 0.018), 0.005, Vector3(DOOR.x - 0.035, 0.42, 0.021), "chrome")
	if i + 1 == LOCKED:
		door.cylinder(0.011, 0.006, Vector3(DOOR.x - 0.035, 0.335, 0.011), "chrome", Vector3(90, 0, 0))
		door.box(Vector3(0.002, 0.011, 0.002), Vector3(DOOR.x - 0.035, 0.335, 0.0142), "#101010 r0.9")
	return door.build()


func _show(i: int) -> void:
	_handles[i].prompt = ("Close locker %d" if is_open[i] else "Open locker %d") % (i + 1)


func _use(_player: Player, i: int) -> void:
	if i + 1 == LOCKED and not unlocked:
		if not Hands.has(self, "bowling_key:11"):
			sound("bowling_locked", _hinges[i].position + Vector3(0.3, 0.4, 0), -8.0)
			Captions.say(self, "Locked. The only one that is.")
			return
		unlocked = true
		Hands.of(_player).discard()
		sound("bowling_key", _hinges[i].position + Vector3(0.3, 0.35, 0), -4.0)
		await get_tree().create_timer(0.7, false).timeout
	is_open[i] = not is_open[i]
	_fill(i)
	_show(i)
	sound("bowling_locker_open" if is_open[i] else "bowling_locker_close", _hinges[i].position + Vector3(0.2, 0.4, 0), -9.0, 1.0 + 0.02 * (i % 4))
	create_tween().tween_property(_hinges[i], "rotation:y", -1.9 if is_open[i] else 0.0, 0.5 if is_open[i] else 0.35).set_trans(Tween.TRANS_SINE)


## What is inside is made the first time its door opens.
func _fill(i: int) -> void:
	if _filled[i]:
		return
	_filled[i] = true
	var root := pivot(_corner(i) + Vector3(DOOR.x / 2.0, 0, -0.04))
	var things := BowlingAssembly.new()
	match i + 1:
		2:
			things.lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.041, 0.05), Vector2(0.037, 0.05), Vector2(0.036, 0.034), Vector2(0, 0.036)], Vector3(0.02, 0.71, 0.03), "#1d6b6e r0.4 m0.4")
			things.ball(Vector3(0.05, 0.028, 0.045), Vector3(0.02, 0.746, 0.03), "#f4f1ea r1")
			var dust := _puff(root, Vector3(0.02, 0.78, 0.1))
			handle("Chalk your hands", Vector3(0.12, 0.12, 0.14), Vector3(0.02, 0.76, 0.04), func(player: Player) -> void:
				dust.restart()
				Sounds.play(player, "bowling_brush", Vector3(0, 1.2, 0), -14.0, 1.5)
				Captions.say(self, "Better grip. Somebody else's fingerprints."), root)
		4:
			_bag(things, Vector3(0, 0.002, 0.01))
			handle("Unzip the bag", Vector3(0.32, 0.3, 0.26), Vector3(0, 0.15, 0.02), func(player: Player) -> void:
				Sounds.play(player, "bowling_paper", Vector3(0, 0.8, 0), -10.0, 0.7)
				Captions.say(self, "No ball. The bag has kept its shape."), root)
		5:
			things.tube([Vector3(-0.13, 0.6, 0), Vector3(0, 0.655, 0), Vector3(0.13, 0.6, 0), Vector3(-0.13, 0.6, 0)], 0.0022, "chrome", 5)
		6:
			var photo := BowlingPicture.make("photo_pin_pals", Vector2(0.15, 0.122), "Look at the photograph", "First place, and it only took nine years.")
			root.add_child(photo)
			photo.position = Vector3(-0.02, 0.42, -0.158)
			photo.rotation.z = 0.05
			things.rounded(Vector3(0.05, 0.02, 0.001), 0.0004, Vector3(-0.02, 0.54, -0.156), "#e8dcb0 r0.5")
		7:
			_shirt(things, "June", "#1d6b6e r0.85", "#efe2c6 r0.85")
		8:
			things.lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.04, 0.2), Vector2(0.034, 0.215), Vector2(0.03, 0.217), Vector2(0.03, 0.265), Vector2(0.0, 0.27)], Vector3(-0.09, 0.002, 0), "#7a2a22 r0.4 m0.3")
			things.cylinder(0.031, 0.045, Vector3(-0.09, 0.243, 0), "#c9c2b2 r0.4 m0.6")
			for fold: int in 4:
				things.rounded(Vector3(0.15, 0.022, 0.2 - fold * 0.008), 0.01, Vector3(0.07, 0.014 + fold * 0.023, 0.01), "#efe8d6 r0.95" if fold % 2 else "#d9cfb8 r0.95")
			handle("Open the thermos", Vector3(0.1, 0.28, 0.1), Vector3(-0.09, 0.14, 0), func(player: Player) -> void:
				Sounds.play(player, "slurp", Vector3(0, 1.4, 0), -12.0)
				Captions.say(self, "Coffee. Still hot. Two sugars."), root)
		9:
			things.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.044, 0.13), Vector2(0.04, 0.15), Vector2(0.026, 0.178), Vector2(0.026, 0.186), Vector2(0.02, 0.19), Vector2(0.02, 0.215), Vector2(0, 0.218)], Vector3(0.06, 0.71, 0.0), "chrome")
			for side: float in [-1.0, 1.0]:
				things.prism(PackedVector2Array([Vector2(0, -0.006), Vector2(side * 0.05, -0.022), Vector2(side * 0.05, 0.022), Vector2(0, 0.006)]), 0.01, Vector3(-0.08, 0.735, 0.06), "#5c1a1c r0.7")
			things.rounded(Vector3(0.014, 0.017, 0.014), 0.004, Vector3(-0.08, 0.735, 0.061), "#5c1a1c r0.7")
		10:
			_shirt(things, "Lew", "#d4622a r0.85", "#efe2c6 r0.85")
		LOCKED:
			_shirt(things, "Ivy", "#d4622a r0.85", "#efe2c6 r0.85", true)
			var note := Document.new()
			note.text = "bowling/shirt"
			note.lying = false
			root.add_child(note)
			note.position = Vector3(-0.075, 0.33, 0.06)
			note.rotation.z = 0.06
			things.ball(Vector3(0.007, 0.007, 0.007), Vector3(-0.078, 0.376, 0.064), "#b02a22 r0.3")
		12:
			things.box(Vector3(0.16, 0.22, 0.004), Vector3(0, 0.44, -0.156), "#dfe6e8 r0.02 m1")
			handle("Look in the mirror", Vector3(0.2, 0.26, 0.04), Vector3(0, 0.44, -0.14), func(_player: Player) -> void:
				Captions.say(self, "The locker room, mostly."), root)
	var made := things.build()
	if made.get_surface_count() > 0:
		part(made, Vector3.ZERO, root)


func _puff(parent: Node3D, at: Vector3) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.position = at
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 24
	dust.lifetime = 1.2
	dust.explosiveness = 0.9
	dust.spread = 80.0
	dust.initial_velocity_min = 0.1
	dust.initial_velocity_max = 0.35
	dust.gravity = Vector3(0, -0.12, 0)
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 2.0
	dust.mesh = Shapes.sphere(Vector3.ONE * 0.014, Blocks.material("#ffffff r1 a0.18"), 6)
	parent.add_child(dust)
	return dust


func _bag(to: BowlingAssembly, at: Vector3) -> void:
	to.rounded(Vector3(0.29, 0.2, 0.2), 0.07, at + Vector3(0, 0.1, 0), "#efe2c6 r0.5")
	to.rounded(Vector3(0.296, 0.075, 0.206), 0.036, at + Vector3(0, 0.045, 0), "#1d6b6e r0.45")
	to.box(Vector3(0.23, 0.004, 0.012), at + Vector3(0, 0.2, 0), "#b08a3c r0.28 m1")
	for z: float in [-0.05, 0.05]:
		to.tube([at + Vector3(-0.07, 0.17, z * 1.9), at + Vector3(-0.065, 0.235, z), at + Vector3(-0.04, 0.262, z * 0.6), at + Vector3(0.04, 0.262, z * 0.6), at + Vector3(0.065, 0.235, z), at + Vector3(0.07, 0.17, z * 1.9)], 0.007, "#1d6b6e r0.45")


## A bowling shirt on a hanger, its name stitched over the pocket.
func _shirt(to: BowlingAssembly, name_on_it: String, main: String, trim: String, new := false) -> void:
	var top := 0.63
	to.tube([Vector3(0, top + 0.05, 0), Vector3(0.012, top + 0.04, 0), Vector3(0, top + 0.025, 0), Vector3(0, top, 0)], 0.0022, "chrome", 6)
	to.tube([Vector3(-0.13, top - 0.045, 0), Vector3(0, top + 0.002, 0), Vector3(0.13, top - 0.045, 0)], 0.007, "bowling_walnut", 6)
	var half: Array[Vector2] = [Vector2(0.035, 0.0), Vector2(0.09, -0.018), Vector2(0.135, -0.042), Vector2(0.162, -0.15), Vector2(0.118, -0.165), Vector2(0.108, -0.115), Vector2(0.112, -0.4)]
	var outline := PackedVector2Array(half)
	for i: int in range(half.size() - 1, -1, -1):
		outline.append(half[i] * Vector2(-1, 1))
	to.prism(outline, 0.05, Vector3(0, top, 0.012), main)
	to.prism(PackedVector2Array([Vector2(0.036, -0.004), Vector2(0.05, -0.395), Vector2(-0.05, -0.395), Vector2(-0.036, -0.004), Vector2(0, -0.055)]), 0.054, Vector3(0, top, 0.012), trim)
	for side: float in [-1.0, 1.0]:
		to.prism(PackedVector2Array([Vector2(side * 0.034, 0.006), Vector2(side * 0.064, -0.03), Vector2(side * 0.03, -0.07), Vector2(0, -0.05)]), 0.064, Vector3(0, top, 0.014), main)
		to.box(Vector3(0.056, 0.012, 0.052), Vector3(side * 0.139, top - 0.153, 0.013), trim, Vector3(0, 0, side * -19))
	to.box(Vector3(0.002, 0.34, 0.001), Vector3(0, top - 0.225, 0.0395), main)
	for i: int in 5:
		to.cylinder(0.0045, 0.003, Vector3(0.007, top - 0.085 - i * 0.068, 0.0402), "#b08a3c r0.28 m1", Vector3(90, 0, 0), 10)
	to.text(name_on_it, 0.05, Vector3(0.08, top - 0.12, 0.0385), trim, "script")
	if new: # Still has the store's tag on.
		to.tube([Vector3(-0.15, top - 0.16, 0.03), Vector3(-0.152, top - 0.2, 0.045)], 0.0008, "#efe8d6 r0.9", 4)
		to.box(Vector3(0.028, 0.045, 0.001), Vector3(-0.152, top - 0.222, 0.046), "#efe8d6 r0.9", Vector3(0, 0, 6))
