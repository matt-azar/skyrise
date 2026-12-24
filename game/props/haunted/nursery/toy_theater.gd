class_name HauntedToyTheater
extends HauntedNursery
## A toy theater with a paper cast. It gives one play, "The House That Would Not
## Go", in five short scenes. The origin is the middle of the stage's front edge.

const WIDE := 0.86
const TALL := 0.6
const DEEP := 0.34
const INK := "#1a1412 r0.9"
const CUES: Array[String] = ["play_1", "play_2", "play_3", "play_4", "play_5", "play_6"]

var is_playing := false

var _curtains: Array[Node3D] = []
var _cast: Dictionary[String, Node3D] = {}
var _handle: Interactable
var _voice: Voice
var _light: OmniLight3D


func _ready() -> void:
	set_process(false)
	_build_stage()
	for side: float in [-1.0, 1.0]:
		var drape := pivot(Vector3(side * WIDE / 2.0, TALL, -0.03))
		var hung := part(pleated(WIDE / 2.0 + 0.01, TALL - 0.005, 7, 0.012, cloth("haunted_velvet_plum")), Vector3.ZERO, drape)
		hung.scale.x = -side
		_curtains.append(drape)
	_paint_cast()
	_light = lamp(Vector3(0, 0.2, 0.05), Color("ffb868"), 0.0, 0.9)
	_light.hide()
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0))
	_handle = handle("Raise the curtain", Vector3(WIDE + 0.2, TALL + 0.3, 0.12), Vector3(0, TALL / 2.0, 0.02), func(_by: Player) -> void: play())


## The wings are narrower than what waits in them.
func _process(_delta: float) -> void:
	_mind_the_wings()


func _mind_the_wings() -> void:
	for id: String in _cast:
		_cast[id].visible = absf(_cast[id].position.x) < (0.41 if id.begins_with("tower") else 0.47)


func play() -> void:
	if is_playing:
		say("Hush. It has started.", 1.6)
		return
	is_playing = true
	set_process(true)
	_handle.prompt = "Watch"
	_home()
	_light.show()
	create_tween().tween_property(_light, ^"light_energy", 0.7, 1.0)
	sound("hotel_bell_3", Vector3(0, 0.6, 0), -16.0, 1.4)
	_part_curtains(true)
	if not await pause(1.6):
		return
	for i: int in CUES.size():
		_scene(i)
		_voice.speak("haunted_nursery/" + CUES[i])
		await _voice.said
		if not is_instance_valid(self) or not is_inside_tree() or not await pause(0.7):
			return
	_part_curtains(false)
	create_tween().tween_property(_light, ^"light_energy", 0.0, 1.6)
	sound(N + "claps", Vector3(0, 0, 1.6), -10.0) # From behind the audience.
	if not await pause(2.0):
		return
	_light.hide()
	is_playing = false
	set_process(false)
	_handle.prompt = "Raise the curtain"
	fact("haunted_toy_theater")


## Moves the paper about. Each slides on its own wire.
func _scene(i: int) -> void:
	match i:
		0: # A house, a lawn, a daughter.
			_slide("house", Vector3(0, 0, -0.16))
			_slide("adelaide", Vector3(0.16, 0, -0.07))
		1: # Men with hats and a paper.
			for j: int in 3:
				_slide("man_%d" % j, Vector3(-0.3 + j * 0.085, 0, -0.1 + 0.02 * (j % 2)), 1.6 + j * 0.3)
		2: # She will not sell.
			_slide("adelaide", Vector3(0.0, 0, -0.05), 1.0)
			create_tween().tween_property(_cast["adelaide"], ^"rotation:z", 0.0, 1.2).from(0.18).set_trans(Tween.TRANS_ELASTIC)
		3: # So they built round it, and up.
			for j: int in 3:
				_slide("man_%d" % j, Vector3(-0.62, 0, -0.1), 1.2)
			_slide("tower_left", Vector3(-0.2, 0, -0.12), 2.4)
			_slide("tower_right", Vector3(0.2, 0, -0.12), 2.4)
		4: # The house went with it.
			_slide("house", Vector3(0, 0.21, -0.16), 4.0)
			_slide("adelaide", Vector3(0.0, 0.21, -0.13), 4.0)
		5: # And somebody came to see.
			_slide("visitor", Vector3(0.0, 0, -0.04), 2.2)


func _home() -> void:
	for id: String in _cast:
		_cast[id].position = {"house": Vector3(0, -0.45, -0.16), "adelaide": Vector3(0.62, 0, -0.07), "visitor": Vector3(0.62, 0, -0.04), "tower_left": Vector3(-0.72, 0, -0.12), "tower_right": Vector3(0.72, 0, -0.12)}.get(id, Vector3(-0.62, 0, -0.1))
	_mind_the_wings()


func _slide(id: String, to: Vector3, seconds := 1.6) -> void:
	create_tween().tween_property(_cast[id], ^"position", to, seconds).set_trans(Tween.TRANS_SINE)
	sound(N + "block", to, -26.0, 0.6)


func _part_curtains(now: bool) -> void:
	sound("hotel_curtain", Vector3(0, 0.4, 0), -14.0, 1.5)
	for drape: Node3D in _curtains:
		create_tween().tween_property(drape, ^"scale:x", 0.16 if now else 1.0, 1.4).set_trans(Tween.TRANS_SINE)


func _build_stage() -> void:
	var root := pivot(Vector3.ZERO)
	var red := "#6a1d22 r0.6"
	var gold := "#c09a4c r0.4 m0.6"
	box(Vector3(WIDE + 0.24, 0.05, DEEP + 0.16), Vector3(0, -0.026, -DEEP / 2.0 + 0.05), "haunted_wood", root)
	box(Vector3(WIDE, 0.004, DEEP), Vector3(0, 0.001, -DEEP / 2.0), "#6a5234 r0.8", root)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, TALL + 0.12, DEEP), Vector3(side * (WIDE / 2.0 + 0.012), TALL / 2.0, -DEEP / 2.0), "haunted_wood", root)
		rounded(Vector3(0.1, TALL, 0.03), 0.004, Vector3(side * (WIDE / 2.0 + 0.055), TALL / 2.0, 0.02), red, root)
		lathe([Vector2(0.034, 0), Vector2(0.034, 0.02), Vector2(0.022, 0.035), Vector2(0.02, TALL - 0.07), Vector2(0.03, TALL - 0.04), Vector2(0.036, TALL - 0.02), Vector2(0.036, TALL)], Vector3(side * (WIDE / 2.0 + 0.055), 0, 0.045), gold, root)
	# A painted pediment with a moth on it.
	var top := PackedVector2Array([Vector2(-WIDE / 2.0 - 0.13, 0), Vector2(WIDE / 2.0 + 0.13, 0), Vector2(WIDE / 2.0 + 0.13, 0.06)])
	for i: int in 13:
		var t := i / 12.0
		top.append(Vector2(lerpf(WIDE / 2.0 + 0.06, -WIDE / 2.0 - 0.06, t), 0.07 + 0.15 * sin(t * PI) + 0.012 * absf(sin(t * PI * 6.0))))
	top.append(Vector2(-WIDE / 2.0 - 0.13, 0.06))
	part(HauntedShapes.prism(top, 0.04, Blocks.material(red)), Vector3(0, TALL, 0.02), root)
	box(Vector3(WIDE + 0.28, 0.018, 0.07), Vector3(0, TALL + 0.005, 0.03), gold, root)
	box(Vector3(WIDE + 0.24, TALL + 0.1, 0.01), Vector3(0, TALL / 2.0, -DEEP), "#28324a r0.9", root)
	box(Vector3(WIDE + 0.02, 0.012, DEEP), Vector3(0, TALL + 0.05, -DEEP / 2.0), "haunted_wood", root)
	part(HauntedShapes.prism(moth(0.1), 0.012, Blocks.material(gold)), Vector3(0, TALL + 0.12, 0.044), root)
	for i: int in 7: # Footlights.
		part(HauntedShapes.sphere(Vector3(0.03, 0.03, 0.012), Blocks.material(gold), 10), Vector3((i - 3) * 0.12, 0.012, 0.028), root)
	for i: int in 24: # Stars on the backdrop.
		box(Vector3(0.005, 0.005, 0.001), Vector3(sin(i * 7.7) * 0.4, 0.3 + 0.25 * absf(sin(i * 3.1)), -DEEP + 0.006), "#e8dcb0 g0.5", root)
	fuse(root)


## A moth with its wings spread, `half` a wing wide.
static func moth(half: float) -> PackedVector2Array:
	var right: Array[Vector2] = [Vector2(0.03, 0.3), Vector2(0.16, 0.62), Vector2(0.1, 0.34), Vector2(0.45, 0.62), Vector2(1.0, 0.6), Vector2(0.9, 0.2), Vector2(0.55, 0.0), Vector2(0.72, -0.25), Vector2(0.5, -0.55), Vector2(0.2, -0.4), Vector2(0.07, -0.62)]
	var made := PackedVector2Array()
	for point: Vector2 in right:
		made.append(point * half)
	made.append(Vector2(0, -0.68) * half)
	for i: int in right.size():
		var point := right[right.size() - 1 - i]
		made.append(Vector2(-point.x, point.y) * half)
	return made


func _paint_cast() -> void:
	var home := _figure("house")
	_paper(home, [Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.13, 0.15), Vector2(0.155, 0.15), Vector2(0.08, 0.23), Vector2(0.035, 0.23), Vector2(0.035, 0.29), Vector2(0, 0.36), Vector2(-0.035, 0.29), Vector2(-0.035, 0.23), Vector2(-0.08, 0.23), Vector2(-0.155, 0.15), Vector2(-0.13, 0.15)], "#4a4e5c r0.9")
	for at: Vector2 in [Vector2(-0.085, 0.09), Vector2(0.085, 0.09), Vector2(-0.085, 0.03), Vector2(0.085, 0.03), Vector2(-0.03, 0.1), Vector2(0.03, 0.1), Vector2(0, 0.25)]:
		box(Vector3(0.026, 0.036, 0.002), Vector3(at.x, at.y + 0.018, 0.003), "#ffc870 g1.2", home)
	box(Vector3(0.036, 0.07, 0.002), Vector3(0, 0.035, 0.003), "#3a1a1c r0.8", home)
	var lady := _figure("adelaide")
	_paper(lady, [Vector2(-0.042, 0), Vector2(0.05, 0), Vector2(0.018, 0.075), Vector2(0.024, 0.115), Vector2(0.06, 0.09), Vector2(0.064, 0.097), Vector2(0.018, 0.132), Vector2(0.012, 0.14), Vector2(0.018, 0.155), Vector2(0.014, 0.17), Vector2(0.03, 0.172), Vector2(0.028, 0.178), Vector2(0.012, 0.18), Vector2(0, 0.194), Vector2(-0.016, 0.18), Vector2(-0.028, 0.176), Vector2(-0.014, 0.166), Vector2(-0.012, 0.14), Vector2(-0.024, 0.128), Vector2(-0.02, 0.075)], INK)
	box(Vector3(0.018, 0.004, 0.002), Vector3(0, 0.135, 0.003), "#d8c8b0 r0.9", lady)
	for j: int in 3:
		var man := _figure("man_%d" % j)
		var tall := 1.0 + 0.08 * j
		var outline: Array[Vector2] = []
		for point: Vector2 in [Vector2(-0.028, 0), Vector2(-0.006, 0), Vector2(0, 0.07), Vector2(0.008, 0), Vector2(0.03, 0), Vector2(0.024, 0.09), Vector2(0.03, 0.13), Vector2(0.07, 0.1), Vector2(0.074, 0.108), Vector2(0.026, 0.15), Vector2(0.01, 0.155), Vector2(0.015, 0.182), Vector2(0.03, 0.182), Vector2(0.03, 0.187), Vector2(0.016, 0.188), Vector2(0.017, 0.226), Vector2(-0.017, 0.226), Vector2(-0.016, 0.188), Vector2(-0.03, 0.187), Vector2(-0.03, 0.182), Vector2(-0.015, 0.182), Vector2(-0.01, 0.155), Vector2(-0.026, 0.148), Vector2(-0.03, 0.09)]:
			outline.append(point * tall)
		_paper(man, outline, INK)
		box(Vector3(0.028, 0.036, 0.001), Vector3(0.082, 0.112 * tall, 0.003), "#e8e0cc r0.9", man)
	for side: String in ["left", "right"]:
		var tower := _figure("tower_" + side)
		_paper(tower, [Vector2(-0.075, 0), Vector2(0.075, 0), Vector2(0.075, 0.48), Vector2(0.05, 0.48), Vector2(0.05, 0.55), Vector2(-0.05, 0.55), Vector2(-0.05, 0.48), Vector2(-0.075, 0.48)], "#77705f r0.9")
		for i: int in 40:
			box(Vector3(0.012, 0.022, 0.001), Vector3((i % 5 - 2) * 0.027, 0.03 + i / 5 * 0.055, 0.003), "#ffd890 g0.9" if (i * 7) % 5 < 2 else "#2a3040 r0.6", tower)
	var you := _figure("visitor")
	_paper(you, [Vector2(-0.03, 0), Vector2(-0.006, 0), Vector2(0, 0.075), Vector2(0.006, 0), Vector2(0.03, 0), Vector2(0.026, 0.09), Vector2(0.036, 0.075), Vector2(0.044, 0.08), Vector2(0.03, 0.15), Vector2(0.01, 0.16), Vector2(0.018, 0.176), Vector2(0.014, 0.2), Vector2(0, 0.206), Vector2(-0.014, 0.2), Vector2(-0.018, 0.176), Vector2(-0.01, 0.16), Vector2(-0.03, 0.15), Vector2(-0.044, 0.08), Vector2(-0.036, 0.075), Vector2(-0.026, 0.09)], "#8c2a2a r0.9")
	_home()


func _figure(id: String) -> Node3D:
	var made := pivot(Vector3.ZERO)
	_cast[id] = made
	tube([Vector3(0, 0.02, -0.004), Vector3(0, TALL + 0.02, -0.006)], 0.0012, "haunted_iron", made)
	return made


func _paper(parent: Node3D, outline: Array[Vector2], paint: String) -> void:
	part(HauntedShapes.prism(PackedVector2Array(outline), 0.003, Blocks.material(paint)), Vector3.ZERO, parent)
