class_name MobyMastheadLocker
extends Prop
## "Oh! the sail-needles are in the green locker!" says Captain Bildad on the way out. They are.

const DRAWERS := 3
const SAID: Array[String] = ["Fids, prickers and beeswax.", "Twine, by the pound. Every end saved.", "The sail-needles. He was right."]

var open: Array[bool] = [false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var green := "#3c5143 r0.75"
	var worn := "#5d6a55 r0.85"
	var brass := "#9a7a3e r0.4 m0.85"
	var body := BowlingAssembly.new()
	for x: float in [-1.0, 1.0]:
		body.box(Vector3(0.03, 0.9, 0.46), Vector3(x * 0.435, 0.45, 0), green)
		body.tube([Vector3(x * 0.452, 0.66, -0.08), Vector3(x * 0.49, 0.6, -0.06), Vector3(x * 0.49, 0.6, 0.06), Vector3(x * 0.452, 0.66, 0.08)], 0.012, "#8f7a55 r0.95", 6)
	body.box(Vector3(0.84, 0.9, 0.02), Vector3(0, 0.45, -0.22), green)
	for i: int in DRAWERS + 1:
		body.box(Vector3(0.84, 0.03, 0.44), Vector3(0, 0.045 + i * 0.27, 0), green)
	body.box(Vector3(0.96, 0.03, 0.52), Vector3(0, 0.9, 0.005), worn)
	body.box(Vector3(0.9, 0.06, 0.48), Vector3(0, 0.03, 0), "#2a3a30 r0.85")
	# On top: a cone of twine, a lump of wax and a palm for the other hand.
	body.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.046, 0.02), Vector2(0.022, 0.13), Vector2(0.012, 0.14), Vector2(0, 0.14)], Vector3(-0.3, 0.915, 0.02), "#c9bd9c r0.95", Vector3.ZERO, 14)
	body.rounded(Vector3(0.07, 0.035, 0.05), 0.012, Vector3(-0.16, 0.932, 0.1), "#b98e3e r0.5", Vector3(0, 25, 0))
	body.tube([Vector3(0.22, 0.93, 0.06), Vector3(0.3, 0.93, 0.0), Vector3(0.36, 0.93, 0.07), Vector3(0.3, 0.93, 0.13), Vector3(0.22, 0.93, 0.06)], 0.013, "#6b4a2c r0.8", 6)
	part(body.build(), Vector3.ZERO)
	Blocks.add_shape(self, "Body", Vector3(0.9, 0.92, 0.48), Vector3(0, 0.46, 0))
	for i: int in DRAWERS:
		var y := 0.735 - i * 0.27
		var slide := pivot(Vector3(0, y, 0))
		var art := BowlingAssembly.new()
		art.box(Vector3(0.82, 0.23, 0.02), Vector3(0, 0, 0.222), green)
		art.box(Vector3(0.74, 0.17, 0.006), Vector3(0, 0, 0.234), worn)
		art.box(Vector3(0.8, 0.012, 0.42), Vector3(0, -0.1, 0.005), "#8a7355 r0.9")
		for x: float in [-1.0, 1.0]:
			art.box(Vector3(0.014, 0.16, 0.42), Vector3(x * 0.4, -0.03, 0.005), "#8a7355 r0.9")
			art.tube([Vector3(x * 0.2 - 0.05, 0.01, 0.238), Vector3(x * 0.2 - 0.05, -0.005, 0.262), Vector3(x * 0.2 + 0.05, -0.005, 0.262), Vector3(x * 0.2 + 0.05, 0.01, 0.238)], 0.006, brass, 6)
		art.box(Vector3(0.8, 0.16, 0.014), Vector3(0, -0.03, -0.2), "#8a7355 r0.9")
		_fill(art, i)
		part(art.build(), Vector3.ZERO, slide)
		_drawers.append(slide)
		_handles.append(handle("Open the drawer", Vector3(0.82, 0.24, 0.08), Vector3(0, 0, 0.24), _pull.bind(i), slide))
	set_process(false)


func _fill(art: BowlingAssembly, i: int) -> void:
	var steel := "#a9acae r0.3 m0.85"
	match i:
		0:
			for k: int in 4: # Fids of lignum vitae and whalebone.
				art.lathe([Vector2(0, 0), Vector2(0.004, 0.01), Vector2(0.018, 0.22), Vector2(0.015, 0.24), Vector2(0, 0.245)], Vector3(-0.32 + k * 0.09, -0.075, 0.12), "#ddd2b8 r0.5" if k == 2 else "#3b2a1c r0.6", Vector3(-90, 0, 0), 10)
			for k: int in 3:
				art.rounded(Vector3(0.07, 0.035, 0.05), 0.012, Vector3(0.12 + k * 0.1, -0.075, 0.02 + 0.05 * (k % 2)), "#b98e3e r0.5", Vector3(0, k * 31, 0))
		1:
			for k: int in 8:
				art.lathe([Vector2(0.012, 0), Vector2(0.045, 0.004), Vector2(0.05, 0.03), Vector2(0.045, 0.056), Vector2(0.012, 0.06)], Vector3(-0.3 + (k % 4) * 0.2, -0.09, -0.06 + (k / 4) * 0.14), ["#c9bd9c r0.95", "#8f7a55 r0.95", "#4b3c2a r0.9"][k % 3], Vector3.ZERO, 14)
		2:
			for k: int in 9: # Largest to smallest, stuck in a roll of flannel.
				var long := 0.13 - k * 0.009
				art.lathe([Vector2(0, 0), Vector2(0.0022 - k * 0.0001, long * 0.2), Vector2(0.0024 - k * 0.0001, long * 0.6), Vector2(0.0014, long), Vector2(0, long + 0.002)], Vector3(-0.28 + k * 0.07, -0.066, 0.05), steel, Vector3(-90, 0, 0), 6)
			art.rounded(Vector3(0.7, 0.022, 0.2), 0.01, Vector3(0, -0.083, 0.0), "#6e2a22 r0.97")


func _pull(_player: Player, i: int) -> void:
	open[i] = not open[i]
	sound("moby_masthead_lid", _drawers[i].position, -10.0, 1.15 if open[i] else 1.3)
	if open[i]:
		Captions.say(self, SAID[i], 3.0)
	_name(i)
	set_process(true)


func _name(i: int) -> void:
	_handles[i].prompt = "Shut the drawer" if open[i] else "Open the drawer"


func _process(delta: float) -> void:
	var moving := false
	for i: int in DRAWERS:
		var goal := 0.27 if open[i] else 0.0
		_drawers[i].position.z = move_toward(_drawers[i].position.z, goal, delta * 0.9)
		moving = moving or _drawers[i].position.z != goal
	if not moving:
		set_process(false)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in mini(DRAWERS, (state as Array).size()):
		open[i] = bool(state[i])
		_name(i)
		_drawers[i].position.z = 0.27 if open[i] else 0.0
