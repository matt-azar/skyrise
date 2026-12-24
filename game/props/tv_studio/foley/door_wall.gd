extends Prop
## A freestanding wall of small doors, locks and bells. Each does what it looks
## like, and what is behind each door is smaller than it should be.

## Doors: name, hinge x, y, width, height, paint, sound, prompt.
const DOORS: Array[Array] = [
	["pantry", -1.42, 0.62, 0.5, 1.0, "#e2d8c2 r0.4", "tv_foley_door", "the pantry door"],
	["creaky", -0.72, 0.62, 0.5, 1.0, "walnut", "tv_foley_creak", "the creaking door"],
	["dusk", -0.02, 0.92, 0.42, 0.55, "#2f6f73 r0.4", "tv_foley_door", "the window shutter"],
]
const GADGETS: Array[Array] = [
	["bolt", 0.62, 1.62, "Throw the bolt", "tv_foley_bolt"],
	["lock", 0.62, 1.3, "Turn the key", "tv_foley_lock"],
	["knocker", 0.62, 0.95, "Use the knocker", "tv_foley_plank"],
	["shop", 1.0, 1.66, "Ring the shop bell", "tv_foley_bell"],
	["doorbell", 1.0, 1.3, "Press the doorbell", "tv_foley_doorbell"],
	["buzzer", 1.0, 0.98, "Press the buzzer", "tv_foley_buzzer"],
	["hinge", 1.34, 1.3, "Work the creaking hinge", "tv_foley_creak"],
]

var open_doors: Dictionary = {}

var _hinges: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _moving: Dictionary[String, Node3D] = {}
var _on: Dictionary[String, bool] = {}


func _ready() -> void:
	remember()
	for door: Array in DOORS:
		_place_door(self, door, 0.0)
	# Inside the creaking door is a smaller one, and inside that a smaller one still.
	_place_door(self, ["inner", -0.64, 0.7, 0.34, 0.68, "#e2d8c2 r0.4", "tv_foley_creak", "the smaller door"], -0.1)
	_place_door(self, ["inmost", -0.58, 0.78, 0.22, 0.44, "#c9652a r0.4", "tv_foley_creak", "the smallest door"], -0.15)
	_light_behind()
	for gadget: Array in GADGETS:
		_place_gadget(gadget)
	TvWeld.all(self)
	_show()


func capture() -> Variant:
	return open_doors.duplicate()


func restore(state: Variant) -> void:
	open_doors = (state as Dictionary).duplicate()
	_show()


func _place_door(on: Node3D, door: Array, back: float) -> void:
	var size := Vector3(door[3], door[4], 0.03)
	var hinge := pivot(Vector3(door[1], door[2], 0.055 + back), on)
	rounded(size, 0.006, Vector3(size.x / 2.0, size.y / 2.0, 0), door[5], hinge)
	for row: int in 2:
		rounded(Vector3(size.x * 0.68, size.y * 0.34, 0.038), 0.005, Vector3(size.x / 2.0, size.y * (0.27 + row * 0.46), 0), door[5], hinge)
	var knob := size.x * 0.05
	ball(knob, Vector3(size.x * 0.88, size.y * 0.48, 0.015 + knob), "#b08a45 r0.2 m1", hinge)
	var id: String = door[0]
	_hinges[id] = hinge
	_handles[id] = handle("", size + Vector3(0, 0, 0.03), size / 2.0 * Vector3(1, 1, 0), func(_player: Player) -> void:
		open_doors[id] = not open_doors.get(id, false)
		var creaks: bool = door[6] == "tv_foley_creak"
		var pitch := remap(size.y, 0.4, 1.0, 1.7, 1.0)
		if creaks:
			sound("tv_foley_creak", hinge.position, -6.0, pitch * (1.0 if open_doors[id] else 1.12))
		elif open_doors[id]:
			sound("door_open", hinge.position, -9.0, 1.2)
		if not open_doors[id]:
			get_tree().create_timer(1.0 if creaks else 0.28).timeout.connect(func() -> void:
				if is_inside_tree():
					sound("tv_foley_door", hinge.position, -3.0, pitch))
		var tween := create_tween().set_trans(Tween.TRANS_SINE if creaks else Tween.TRANS_CUBIC)
		tween.tween_property(hinge, "rotation:y", -2.0 if open_doors[id] else 0.0, 1.1 if creaks else 0.35)
		_describe(), hinge)
	_handles[id].set_meta(&"title", door[7])


func _show() -> void:
	for id: String in _hinges:
		_hinges[id].rotation.y = -2.0 if open_doors.get(id, false) else 0.0
	_describe()


func _describe() -> void:
	for id: String in _handles:
		_handles[id].prompt = ("Close " if open_doors.get(id, false) else "Open ") + String(_handles[id].get_meta(&"title"))


func _light_behind() -> void:
	# Pantry: three jars on a shelf. Shutter: a painted dusk with one lit window.
	for i: int in 3:
		cylinder(0.045, 0.13, Vector3(-1.3 + i * 0.13, 1.22, -0.03), ["#c79a3a r0.2", "#c9652a r0.2", "#2f6f73 r0.2"][i])
		cylinder(0.047, 0.02, Vector3(-1.3 + i * 0.13, 1.29, -0.03), "#b08a45 r0.3 m1")
	box(Vector3(0.48, 0.02, 0.14), Vector3(-1.17, 1.145, -0.03), "wood")
	var bands: Array[String] = ["#14213d r0.9 g0.35", "#3a3f63 r0.9 g0.35", "#8a5a5e r0.9 g0.4", "#c9652a r0.9 g0.5"]
	for i: int in 4:
		box(Vector3(0.41, 0.14, 0.004), Vector3(0.19, 1.4 - i * 0.135, -0.02), bands[i])
	for i: int in 7:
		var tall := 0.1 + 0.13 * absf(sin(i * 2.7))
		box(Vector3(0.052, tall, 0.006), Vector3(0.015 + i * 0.058, 0.925 + tall / 2.0, -0.012), "#0f1526 r0.9")
	box(Vector3(0.01, 0.012, 0.002), Vector3(0.189, 1.0, -0.008), "#ffd9a0 g3")
	# The smallest door has a night light behind it.
	box(Vector3(0.2, 0.42, 0.004), Vector3(-0.47, 1.0, -0.12), "#1a1c22 r0.9")
	ball(0.012, Vector3(-0.47, 0.95, -0.108), "#ffd9a0 g3")


func _place_gadget(gadget: Array) -> void:
	var id: String = gadget[0]
	var at := Vector3(gadget[1], gadget[2], 0.045)
	rounded(Vector3(0.27, 0.27, 0.018), 0.03, at, "#d9cfb8 r0.5")
	var out := at + Vector3(0, 0, 0.012)
	var move := pivot(out)
	_moving[id] = move
	match id:
		"bolt":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.02, 0.05, 0.03), 0.005, out + Vector3(side * 0.05, 0, 0.01), "metal_dark")
			cylinder(0.009, 0.17, Vector3(0, 0, 0.014), "chrome", move).rotation.z = PI / 2.0
			ball(0.013, Vector3(0.0, 0, 0.034), "#b08a45 r0.2 m1", move)
		"lock":
			rounded(Vector3(0.09, 0.14, 0.016), 0.01, out + Vector3(0, 0, 0.004), "#b08a45 r0.3 m1")
			cylinder(0.01, 0.004, Vector3(0, -0.02, 0.014), "#121316 r0.6", move).rotation.x = PI / 2.0
			box(Vector3(0.006, 0.006, 0.05), Vector3(0, -0.02, 0.035), "metal_dark", move)
			part(Shapes.sphere(Vector3(0.036, 0.03, 0.007), Blocks.material("metal_dark"), 14), Vector3(0, -0.02, 0.068), move)
		"knocker":
			ball(0.026, out + Vector3(0, 0.05, 0.012), "#b08a45 r0.3 m1")
			move.position += Vector3(0, 0.05, 0.03)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.042
			ring.outer_radius = 0.054
			ring.material = Blocks.material("#b08a45 r0.3 m1")
			part(ring, Vector3(0, -0.055, 0.004), move).rotation.x = PI / 2.0
			ball(0.013, out + Vector3(0, -0.055, 0.006), "#b08a45 r0.3 m1")
		"shop":
			tube([out + Vector3(-0.07, 0.02, 0.0), out + Vector3(-0.06, 0.09, 0.03), out + Vector3(0, 0.1, 0.06), out + Vector3(0.02, 0.075, 0.07)], 0.004, "metal_dark")
			move.position += Vector3(0.02, 0.075, 0.07)
			lathe([Vector2(0.046, 0), Vector2(0.034, 0.02), Vector2(0.026, 0.05), Vector2(0.012, 0.062), Vector2(0, 0.064)], Vector3(0, -0.075, 0), "#b08a45 r0.2 m1", move)
			ball(0.009, Vector3(0, -0.076, 0), "metal_dark", move)
		"doorbell", "buzzer":
			rounded(Vector3(0.09, 0.15, 0.02) if id == "doorbell" else Vector3(0.12, 0.12, 0.02), 0.012, out + Vector3(0, 0, 0.004), "#14213d r0.3")
			var button := cylinder(0.02, 0.014, Vector3(0, -0.02, 0.018), "#e2d8c2 r0.3 g0.3" if id == "doorbell" else "#c9652a r0.3", move)
			button.rotation.x = PI / 2.0
			for i: int in 4:
				box(Vector3(0.04, 0.003, 0.002), out + Vector3(0, 0.025 + i * 0.009, 0.0145), "#b08a45 r0.3 m1")
		"hinge":
			rounded(Vector3(0.06, 0.2, 0.012), 0.004, out + Vector3(-0.035, 0, 0.002), "#5b5e63 r0.4 m0.8")
			cylinder(0.011, 0.22, out + Vector3(0, 0, 0.01), "#5b5e63 r0.4 m0.8")
			move.position += Vector3(0, 0, 0.01)
			rounded(Vector3(0.09, 0.2, 0.01), 0.004, Vector3(0.05, 0, 0), "#7a5a40 r0.6 m0.5", move)
			ball(0.014, Vector3(0.085, 0, 0.016), "#c9652a r0.3", move)
	handle(gadget[3], Vector3(0.27, 0.27, 0.12), at + Vector3(0, 0, 0.05), func(_player: Player) -> void: _work(id, gadget[4]))


func _work(id: String, noise: String) -> void:
	var move := _moving[id]
	_on[id] = not _on.get(id, false)
	var on: bool = _on[id]
	if id == "knocker":
		for i: int in 3:
			get_tree().create_timer(0.12 + i * 0.24).timeout.connect(func() -> void:
				if is_inside_tree():
					sound(noise, move.position, -4.0, 1.35))
	else:
		sound(noise, move.position, -7.0, 1.3 if id == "hinge" and on else 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	match id:
		"bolt":
			tween.tween_property(move, "position:x", 0.62 + (0.06 if on else 0.0), 0.16)
		"lock":
			tween.tween_property(move, "rotation:z", PI / 2.0 if on else 0.0, 0.28)
		"knocker":
			for i: int in 3:
				tween.tween_property(move, "rotation:x", -0.8, 0.12)
				tween.tween_property(move, "rotation:x", 0.0, 0.12)
		"shop":
			tween.tween_method(func(done: float) -> void: move.rotation.z = sin(done * 34.0) * 0.5 * (1.0 - done), 0.0, 1.0, 1.2)
		"hinge":
			tween.tween_property(move, "rotation:y", -1.5 if on else 0.0, 1.1)
		_:
			tween.tween_property(move, "position:z", move.position.z - 0.006, 0.06)
			tween.tween_property(move, "position:z", 0.057, 0.12)
