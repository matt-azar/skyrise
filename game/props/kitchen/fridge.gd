extends KitchenProp
## The office fridge. Everything in it belongs to someone.

const WHITE := "white_gloss"
const NAG_SECONDS := 25.0

var _lamp: OmniLight3D
var _glow: Dictionary[String, MeshInstance3D] = {}
var _hum: AudioStreamPlayer3D
var _open_for := 0.0


func _ready() -> void:
	remember()
	watch(4.5)
	_hum = loop("loop_fridge", Vector3(0, 0.3, -0.2), -20.0, 6.0)
	_lamp = lamp(Vector3(0, 1.0, 0.1), Color(1.0, 0.95, 0.86), 0.6, 1.1)
	_lamp.light_specular = 0.0
	_lamp.hide()
	var fridge := leaf("fridge", "fridge", "right", Vector3(0.79, 1.12, 0.06), Vector3(0, 0.62, 0.3), WHITE, Vector2(0.26, 0.42), "fridge")
	var freezer := leaf("freezer", "freezer", "right", Vector3(0.79, 0.64, 0.06), Vector3(0, 1.52, 0.3), WHITE, Vector2(-0.12, 0.3), "freezer")
	fridge.opened = func(_now: bool) -> void: _light_up()
	freezer.opened = func(_now: bool) -> void: _light_up()
	for id: String in ["fridge", "freezer"]:
		var strip := box(Vector3(0.4, 0.012, 0.05), Vector3(0, 1.158 if id == "fridge" else 1.8, 0.0), "#fff2dc g3.0")
		strip.hide()
		_glow[id] = strip
	# Shelves on the inside of the door.
	var bins := Kitchen.model("fridge_bins", func(root: Node3D) -> void:
		for y: float in [-0.44, -0.06]:
			Kitchen.box(root, Vector3(0.62, 0.01, 0.1), Vector3(0, y, -0.08), "#e8ecec r0.3")
			Kitchen.box(root, Vector3(0.62, 0.07, 0.006), Vector3(0, y + 0.035, -0.128), "#dfe8ea r0.1 a0.4")
			for side: float in [-1.0, 1.0]:
				Kitchen.box(root, Vector3(0.006, 0.07, 0.1), Vector3(side * 0.31, y + 0.035, -0.08), "#e8ecec r0.3"))
	bins.position.x = -0.395
	fridge.move.add_child(bins)
	for entry: Array in [["milk", -0.6, -0.434], ["pickle_water", -0.46, -0.434], ["plonk", -0.33, -0.434], ["plonk", -0.24, -0.434], ["pickle_water", -0.56, -0.054], ["night_shift", -0.4, -0.054], ["night_shift", -0.3, -0.054]]:
		place(fridge, "food:" + String(entry[0]), Vector3(entry[1], entry[2], -0.08), PI, fridge.move)
	for entry: Array in [["curry", -0.2, 0.846], ["sandwich", 0.2, 0.846], ["cake", 0.0, 0.546], ["salad", -0.23, 0.546], ["yogurt", 0.24, 0.546],
			["soup", -0.21, 0.256], ["apple", 0.06, 0.256], ["apple", 0.16, 0.256], ["yogurt", 0.28, 0.256]]:
		place(fridge, "food:" + String(entry[0]), Vector3(entry[1], entry[2], 0.06), 0.1 * signf(-float(entry[1])))
	for entry: Array in [["lasagna", -0.18, 1.216], ["ice_cream", 0.2, 1.216], ["snowball", 0.14, 1.516], ["lasagna", -0.18, 1.516]]:
		place(freezer, "food:" + String(entry[0]), Vector3(entry[1], entry[2], 0.06))
	_add_note(freezer, "kitchen/fridge_rules", Vector3(-0.31, 0.06, 0.034))
	_add_note(fridge, "kitchen/fridge_reply", Vector3(-0.36, 0.3, 0.034))


func _add_note(on: Leaf, text: String, at: Vector3) -> void:
	var note := Document.new()
	note.text = text
	note.lying = false
	note.position = at
	on.move.add_child(note)
	var high := note.size().y / 2.0 - 0.001
	_add_magnet(at + Vector3(0, high, 0.004), on.move)


func _add_magnet(at: Vector3, parent: Node3D) -> void:
	var magnet := cylinder(0.01, 0.007, at, "#d88a28 r0.4", parent)
	magnet.rotation.x = PI / 2.0


func _light_up() -> void:
	var low := leaves["fridge"].open if leaves.has("fridge") else false
	var high := leaves["freezer"].open if leaves.has("freezer") else false
	_glow["fridge"].visible = low
	_glow["freezer"].visible = high
	_lamp.visible = low or high
	_lamp.position.y = 0.95 if low else 1.6
	_open_for = 0.0


func _swing_sound(made: Leaf, now: bool) -> void:
	sound("fridge_open" if now else "fridge_close", made.move.position, -7.0)


func _near_changed() -> void:
	if near:
		_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	super(delta)
	if not _lamp.visible:
		return
	_open_for += delta
	if _open_for > NAG_SECONDS:
		_open_for = NAG_SECONDS - 6.0
		sound("beep", Vector3(0, 1.4, 0.3), -14.0, 1.2)


func capture() -> Variant:
	return capture_leaves()


func restore(state: Variant) -> void:
	restore_leaves(state)
