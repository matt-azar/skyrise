extends PenthouseTerraceProp
## The potting bench: a drawer of seeds, a pot to press them into, a hygrometer
## to tap. What is sown and watered shows itself on the next visit.

const CAN := preload("res://game/props/penthouse/terrace_can.gd")
const POT := Vector3(0.34, 0.9, 0.08)
const DRAWER := Vector3(-0.42, 0.74, 0.29)
const DIAL := Vector3(-0.35, 1.62, -0.24)

## 0 empty, 1 sown, 2 watered, 3 up, 4 in leaf.
var stage := 0

var _open := false
var _sprout: Node3D
var _pot: Interactable
var _needle: Node3D
var _soil: MeshInstance3D


func _ready() -> void:
	remember()
	_make_drawer()
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.082, 0.11), Vector2(0.092, 0.112), Vector2(0.094, 0.14), Vector2(0.083, 0.14), Vector2(0.08, 0.12)], POT, "#9a6244 r0.85")
	_soil = cylinder(0.08, 0.004, POT + Vector3(0, 0.122, 0), "#33261b r1")
	_sprout = pivot(POT + Vector3(0, 0.12, 0))
	part(PenthouseGreens.grow("sprout", 9, 0.05), Vector3.ZERO, _sprout)
	_pot = handle("", Vector3(0.22, 0.24, 0.22), POT + Vector3(0, 0.1, 0), func(player: Player) -> void: _tend(player))
	cylinder(0.075, 0.03, DIAL, "pent_brass").rotation.x = PI / 2.0
	cylinder(0.064, 0.004, DIAL + Vector3(0, 0, 0.0155), "#efe6d0 r0.5").rotation.x = PI / 2.0
	for i: int in 11:
		var angle := deg_to_rad(210.0 - i * 24.0)
		var tick := box(Vector3(0.0015, 0.008, 0.001), DIAL + Vector3(cos(angle) * 0.054, sin(angle) * 0.054, 0.018), "#2a2622 r0.8")
		tick.rotation.z = angle - PI / 2.0
	words("HUMID", 0.011, DIAL + Vector3(0, -0.028, 0.0185), Color("2a2622"), "deco")
	_needle = pivot(DIAL + Vector3(0, 0, 0.02))
	box(Vector3(0.0025, 0.05, 0.001), Vector3(0, 0.02, 0), "#a03020 r0.5", _needle)
	_needle.rotation.z = -0.35
	handle("Tap the hygrometer", Vector3(0.16, 0.16, 0.06), DIAL + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("click", DIAL, -12.0, 1.8)
		var kick := create_tween().set_trans(Tween.TRANS_SINE)
		kick.tween_property(_needle, "rotation:z", 0.1, 0.07)
		kick.tween_property(_needle, "rotation:z", -0.42, 0.14)
		kick.tween_property(_needle, "rotation:z", -0.35, 0.2)
		Captions.say(self, "Sixty-one. Somebody has been breathing in here."))
	_show()


func capture() -> Variant:
	return stage


## Seeds that were watered come up while nobody is looking.
func restore(state: Variant) -> void:
	stage = int(state)
	if stage in [2, 3]:
		stage += 1
	_show()


func _show() -> void:
	_sprout.visible = stage >= 3
	_sprout.scale = Vector3.ONE * (0.8 if stage == 3 else 1.6)
	_soil.material_override = Blocks.material("#1a130d r0.7") if stage >= 2 else null


func _make_drawer() -> void:
	var drawer := pivot(DRAWER)
	rounded(Vector3(0.44, 0.13, 0.02), 0.006, Vector3.ZERO, "pent_walnut", drawer)
	box(Vector3(0.4, 0.012, 0.36), Vector3(0, -0.05, -0.19), "wood", drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.09, 0.36), Vector3(side * 0.2, -0.015, -0.19), "wood", drawer)
	tube([Vector3(-0.05, 0, 0.008), Vector3(-0.045, -0.004, 0.028), Vector3(0.045, -0.004, 0.028), Vector3(0.05, 0, 0.008)], 0.005, "pent_brass", drawer)
	var packets := pivot(Vector3(0, -0.03, -0.12), drawer)
	for i: int in 6:
		var packet := pivot(Vector3(-0.15 + i * 0.06, 0.012, 0.015 * (i % 2)), packets)
		packet.rotation = Vector3(-1.1, 0.1 * (i % 3) - 0.1, 0)
		rounded(Vector3(0.056, 0.078, 0.004), 0.0015, Vector3.ZERO, ["pent_cream", "#d8c090 r0.9", "#c8b48a r0.9"][i % 3], packet)
		words(["MOON-\nFLOWER", "NIGHT\nSTOCK", "IVY"][i % 3], 0.011, Vector3(0, 0.012, 0.0024), Color("2f4a34"), "deco", packet)
	var seeds := handle("Take a packet of seeds", Vector3(0.38, 0.08, 0.2), Vector3(0, 0.03, -0.13), func(player: Player) -> void:
		var held := Held.new(&"seeds", "Moonflower seeds", Vector3(0.056, 0.01, 0.078))
		held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.15, -0.16, -0.4))
		rounded(Vector3(0.056, 0.004, 0.078), 0.0015, Vector3(0, 0.002, 0), "pent_cream", held)
		words("MOON-\nFLOWER", 0.011, Vector3(0, 0.0045, -0.01), Color("2f4a34"), "deco", held).rotation.x = -PI / 2.0
		Hands.of(player).take(held)
		sound("page", DRAWER, -12.0, 1.6), drawer)
	seeds.enabled = false
	var front := handle("Open the drawer", Vector3(0.44, 0.14, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: pass, drawer)
	front.used.connect(func(_player: Player) -> void:
		_open = not _open
		front.prompt = "Close the drawer" if _open else "Open the drawer"
		seeds.enabled = _open
		sound("door_open" if _open else "door_close", DRAWER, -18.0, 1.7)
		create_tween().tween_property(drawer, "position:z", DRAWER.z + (0.26 if _open else 0.0), 0.35).set_trans(Tween.TRANS_SINE))


func _tend(player: Player) -> void:
	if stage == 0 and Hands.has(self, "seeds"):
		Hands.of(player).discard()
		stage = 1
		sound("click", POT, -14.0, 0.6)
	elif stage >= 1 and Hands.has(self, "watering_can"):
		if CAN.pour(self, POT) and stage == 1:
			stage = 2
			fact("terrace_sown")
			Captions.say(self, "Now it needs you to go away for a while.")
	else:
		Captions.say(self, ["Good dark soil. Nothing in it yet.", "Dry soil, one seed.", "Something is thinking about it.", "Two leaves.", "It is up, and it leans toward the door."][stage])
	_show()


func _process(_delta: float) -> void:
	if not near(3.0):
		return
	_pot.prompt = "Look at the pot"
	if stage == 0 and Hands.has(self, "seeds"):
		_pot.prompt = "Press in the seeds"
	elif stage >= 1 and Hands.has(self, "watering_can"):
		_pot.prompt = "Water the pot"
