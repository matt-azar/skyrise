class_name LullKitchenLift
extends Prop
## A small rope lift to the cellar. Send something down and something else comes up.

const SHELF := 0.94
const WIDE := 0.62
const HIGH := 0.6
const COMES_UP: Array[Array] = [
	["peaches", "A jar of peaches", "Put up in August, by the label. “For pie. NOT FOR GUS.”", "#e8a050"],
	["cork", "One cork", "Dated 1928. Somebody has kept it dry.", ""],
	["note", "A note", "It says: “Whoever sent the biscuits: more biscuits.”", ""],
	["pickles", "A jar of pickles", "Sour enough to turn a page.", "#6a8a34"],
	["mute", "A trumpet mute", "Teddy has been looking for this since spring. It smells of plums.", ""],
	["syrup", "A small bottle, no label", "Dark, sweet, and strong enough to say so. For the syrup, no doubt.", "#5a2a10"],
]

var is_open := false
var is_down := false
var next := 0
## What stands in it, by its place in the list, or -1.
var holding := -1

var _door: Node3D
var _door_handle: Interactable
var _rope_handle: Interactable
var _rope: Node3D
var _car: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_door = pivot(Vector3(0, SHELF, 0.115))
	part(PenthouseLarder.cached("lull_lift_door", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(WIDE + 0.02, HIGH, 0.02), 0.004, "#cfd6b8 r0.5"), Vector3(0, HIGH / 2.0, 0)], [PenthouseLarder.slab(Vector3(WIDE - 0.14, HIGH - 0.16, 0.01), 0.004, "#bcc5a2 r0.5"), Vector3(0, HIGH / 2.0, 0.011)], [PenthouseLarder.slab(Vector3(0.2, 0.024, 0.03), 0.008, "#b8924e r0.32 m0.9"), Vector3(0, 0.05, 0.022)]])), Vector3.ZERO, _door)
	words("CELLAR", 0.05, Vector3(0, HIGH * 0.52, 0.0168), Color("18203f"), "deco", _door)
	_door_handle = handle("", Vector3(WIDE, HIGH, 0.07), Vector3(0, HIGH / 2.0, 0.01), func(_player: Player) -> void:
		if not _busy:
			_open(not is_open), _door)
	_car = pivot(Vector3(0, SHELF, -0.03))
	_rope = pivot(Vector3(0.4, 1.25, 0.16))
	for x: float in [-0.012, 0.012]:
		tube([Vector3(x, -0.42, 0), Vector3(x, 0.52, 0)], 0.0065, "#b89a68 r0.95", _rope)
	_rope_handle = handle("", Vector3(0.12, 0.8, 0.1), Vector3(0.4, 1.2, 0.16), func(_player: Player) -> void: pull())
	Blocks.light_from_probes(self)
	_show()


func _open(now: bool, instant := false) -> void:
	is_open = now
	if instant:
		_door.position.y = SHELF + (HIGH - 0.03 if now else 0.0)
	else:
		sound("jazz_kitchen_shutter", _door.position, -14.0, 1.4)
		create_tween().tween_property(_door, "position:y", SHELF + (HIGH - 0.03 if now else 0.0), 0.4).set_trans(Tween.TRANS_SINE)
	_show()


## Hauls the rope: the car goes down with whatever is in it, or comes up with something new.
func pull() -> void:
	if _busy:
		return
	if is_open:
		Captions.say(self, "Shut the door first. It’s a long way down for a spoon.")
		return
	_busy = true
	sound("jazz_kitchen_rope", _rope.position, -8.0, 0.9 if is_down else 1.0)
	var haul := create_tween()
	for i: int in 6:
		haul.tween_property(_rope, "position:y", 1.17, 0.18)
		haul.tween_property(_rope, "position:y", 1.25, 0.18)
	await haul.finished
	if not is_inside_tree():
		return
	_busy = false
	is_down = not is_down
	if is_down:
		holding = -1
		Captions.say(self, "Down it goes. Nobody is in the cellar. Give it a minute.")
	else:
		holding = next % COMES_UP.size()
		next += 1
		sound("order_bell", Vector3(0, 1.7, 0.1), -20.0, 1.3)
		Captions.say(self, "It comes up heavier.")
	_show()


func _show() -> void:
	_door_handle.prompt = "Slide the door down" if is_open else "Slide the door up"
	_rope_handle.prompt = "Bring it up" if is_down else "Send it down"
	for old: Node in _car.get_children():
		old.queue_free()
	if is_down:
		return
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_lift_car", func() -> Mesh: return PenthouseLarder.gather([
		[Blocks.box_mesh(Vector3(WIDE - 0.05, 0.02, 0.2), "#a87848 r0.8"), Vector3(0, 0.01, 0)], [Blocks.box_mesh(Vector3(0.02, HIGH - 0.02, 0.2), "#a87848 r0.8"), Vector3(-WIDE / 2.0 + 0.035, HIGH / 2.0, 0)], [Blocks.box_mesh(Vector3(0.02, HIGH - 0.02, 0.2), "#a87848 r0.8"), Vector3(WIDE / 2.0 - 0.035, HIGH / 2.0, 0)]])), Vector3.ZERO, _car)
	var stand := pivot(Vector3(0, 0.02, 0.02), _car)
	if holding >= 0:
		var held := _made(holding)
		stand.add_child(held)
		handle("Take " + String(COMES_UP[holding][1]).to_lower(), Vector3(0.16, 0.2, 0.14), Vector3(0, 0.1, 0), func(player: Player) -> void:
			Hands.of(player).take(held)
			holding = -1
			_show(), stand)
	Blocks.light_from_probes(_car)


static func _made(which: int) -> Held:
	var about: Array = COMES_UP[which]
	var held := Held.new(StringName("lull_lift_" + String(about[0])), about[1], Vector3(0.1, 0.14, 0.1))
	var line: String = about[2]
	held.verb = "Look at it"
	held.on_use = func(player: Player) -> void: Captions.say(player, line, 4.5)
	match String(about[0]):
		"peaches", "pickles":
			held.verb = "Eat one"
			held.on_use = func(player: Player) -> void:
				Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -8.0, 1.1)
				Captions.say(player, line, 4.5)
			var parts: Array = [[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.008), Vector2(0.045, 0.1), Vector2(0.034, 0.118), Vector2(0.034, 0.128)], "#cfe0dc r0.04 a0.28", 22), Vector3.ZERO], [PenthouseLarder.disc(0.037, 0.016, "#c9a45c r0.35 m0.8"), Vector3(0, 0.134, 0)], [Blocks.box_mesh(Vector3(0.05, 0.034, 0.002), "#efe6cc r0.9"), Vector3(0, 0.055, 0.045)]]
			for i: int in 9:
				parts.append([PenthouseLarder.orb(Vector3(0.036, 0.034, 0.034) if about[0] == "peaches" else Vector3(0.02, 0.07, 0.02), String(about[3]) + " r0.3", 10), Vector3(cos(i * 2.4) * 0.024, 0.022 + (i / 3) * 0.032 if about[0] == "peaches" else 0.048, sin(i * 2.4) * 0.024)])
			PenthouseLarder.show_mesh(PenthouseLarder.gather(parts), Vector3.ZERO, held)
		"cork":
			held.size = Vector3(0.05, 0.05, 0.05)
			PenthouseLarder.show_mesh(PenthouseLarder.turned([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.013, 0.04), Vector2(0, 0.04)], "#b88f5c r0.95", 14), Vector3.ZERO, held)
		"note":
			held.size = Vector3(0.12, 0.02, 0.09)
			PenthouseLarder.show_mesh(PenthouseLarder.gather([[Blocks.box_mesh(Vector3(0.12, 0.0015, 0.09), "#f3ead2 r0.95"), Vector3(0, 0.002, 0)], [Blocks.box_mesh(Vector3(0.09, 0.0017, 0.003), "#2c3a72 r0.9"), Vector3(0, 0.002, -0.02)], [Blocks.box_mesh(Vector3(0.08, 0.0017, 0.003), "#2c3a72 r0.9"), Vector3(-0.005, 0.002, 0)], [Blocks.box_mesh(Vector3(0.06, 0.0017, 0.003), "#2c3a72 r0.9"), Vector3(-0.015, 0.002, 0.02)]]), Vector3.ZERO, held)
		"mute":
			PenthouseLarder.show_mesh(PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.006), Vector2(0.044, 0.04), Vector2(0.02, 0.11), Vector2(0.014, 0.14), Vector2(0, 0.14)], "#b9bab4 r0.3 m0.9", 24), Vector3.ZERO], [PenthouseLarder.slab(Vector3(0.012, 0.05, 0.008), 0.003, "#b88f5c r0.95"), PenthouseLarder.tilted(Vector3(0.35, 0, 0), Vector3(0, 0.09, 0.028))]]), Vector3.ZERO, held)
		"syrup":
			PenthouseLarder.show_mesh(PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.006), Vector2(0.028, 0.08), Vector2(0.01, 0.105), Vector2(0.01, 0.13), Vector2(0, 0.13)], "#5a2a10 r0.05 a0.9", 18), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.011, 0.02), Vector2(0, 0.02)], "#b88f5c r0.95", 12), Vector3(0, 0.126, 0)]]), Vector3.ZERO, held)
	return held


func capture() -> Variant:
	return {"open": is_open, "down": is_down, "next": next, "holding": holding}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	is_down = bool(was.get("down", false))
	next = int(was.get("next", 0))
	holding = int(was.get("holding", -1))
	_open(bool(was.get("open", false)), true)
