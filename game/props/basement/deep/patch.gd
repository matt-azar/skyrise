class_name DeepPatch
extends Prop
## An upturned boat on trestles with a leaking seam. Scrape off the old paint, drive
## in oakum, heat the pitch and pay the seam with it. Under the paint is a name.
## The hull lies along x, keel up, and the pitch pot stands at its +X end.

const STEPS: Array[String] = ["Scrape off the old paint", "Hammer in the oakum", "Light the fire under the pitch", "Brush pitch over the seam", "Knock on the hull"]
const STROKES: Array[int] = [5, 5, 1, 4, 0]
const DONE := 4

var step := 0
var strokes := 0
var hot := 0.0

var _hull: Node3D
var _seams: Array[MeshInstance3D] = []
var _flakes: Array[MeshInstance3D] = []
var _name: Label3D
var _fire: MeshInstance3D
var _glow: OmniLight3D
var _handles: Array[Interactable] = []
var _tool: Node3D
var _bubbles: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for x: float in [-0.95, 0.95]:
		box(Vector3(0.1, 0.08, 1.3), Vector3(x, 0.66, 0), "deep_wood_own")
		for z: float in [-0.5, 0.5]:
			for lean: float in [-1.0, 1.0]:
				var leg := box(Vector3(0.06, 0.7, 0.06), Vector3(x + lean * 0.12, 0.33, z), "deep_wood_own")
				leg.rotation.z = lean * 0.3
	Blocks.add_shape(self, "Hull", Vector3(3.4, 1.3, 1.3), Vector3(0, 0.65, 0))
	_hull = pivot(Vector3(0, 1.05, 0))
	_hull.rotation = Vector3(PI, PI / 2.0, 0)
	part(DeepHull.skin("deep_wood_own", "deep_wood_own"), Vector3.ZERO, _hull)
	for i: int in 9: # Paint that has to come off.
		_flakes.append(rounded(Vector3(0.42, 0.012, 0.3), 0.005, Vector3(-1.1 + i * 0.27, 1.02 - absf(i - 4) * 0.006, 0.36), "#5a6f66 r0.75"))
		_flakes[-1].rotation.x = 0.82
	for i: int in 5:
		_seams.append(box(Vector3(0.46, 0.02, 0.03), Vector3(-0.92 + i * 0.46, 1.045, 0.335), "#0c0b0a r0.9"))
		_seams[-1].rotation.x = 0.8
	_name = words("I V Y", 0.15, Vector3(0.05, 0.9, 0.56), Color("d8cda8"), "serif_bold")
	_name.rotation.x = -0.5
	# The pitch pot over its fire.
	var at := Vector3(2.3, 0, 0.2)
	for i: int in 3:
		var turn := i * TAU / 3.0
		tube([at + Vector3(cos(turn) * 0.26, 0, sin(turn) * 0.26), at + Vector3(cos(turn) * 0.17, 0.42, sin(turn) * 0.17)] as Array[Vector3], 0.012, "#1c1f20 r0.55 m0.6")
	lathe([Vector2(0, 0.3), Vector2(0.13, 0.31), Vector2(0.19, 0.42), Vector2(0.18, 0.56), Vector2(0.2, 0.58), Vector2(0.17, 0.57), Vector2(0.17, 0.5), Vector2(0, 0.5)] as Array[Vector2], at, "#1c1f20 r0.6 m0.5")
	cylinder(0.165, 0.01, at + Vector3(0, 0.51, 0), "#0b0908 r0.08")
	for i: int in 4:
		cylinder(0.03, 0.34, at + Vector3(0, 0.05, 0), "#4a3826 r0.9").rotation = Vector3(PI / 2.0, i * 0.8, 0)
	Blocks.add_shape(self, "Pot", Vector3(0.45, 0.6, 0.45), at + Vector3(0, 0.3, 0))
	_fire = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0.05), Vector2(0.07, 0.16), Vector2(0, 0.3)]), Blocks.material("#ff8a30 r1 g4"), 12), at + Vector3(0, 0.03, 0))
	_glow = lamp(at + Vector3(0.1, 0.5, 0.3), Color("ff9040"), 1.6, 5.0)
	_bubbles = loop("loop_deep_pitch", at + Vector3(0, 0.5, 0), -14.0, 8.0)
	_tool = pivot(Vector3(0.6, 1.2, 0.5))
	_handles.append(handle("", Vector3(3.0, 0.7, 0.7), Vector3(0, 0.95, 0.45), _on_hull))
	_handles.append(handle("", Vector3(0.5, 0.7, 0.5), at + Vector3(0, 0.35, 0), _on_pot))
	Blocks.light_from_probes(self)
	_show()


func _on_hull(_player: Player) -> void:
	match step:
		0:
			_stroke("deep_scrape")
		1:
			_stroke("deep_mallet")
		2:
			Captions.say(self, "The seam is packed. It wants hot pitch now.")
		3:
			if hot < 1.0:
				Captions.say(self, "The pitch is still stiff. Give the fire a minute.")
			else:
				_stroke("deep_brush")
		_:
			sound("deep_mallet", Vector3(0, 1, 0.4), -8.0, 0.8)
			Captions.say(self, "Tight as a drum. She'd float.")


func _on_pot(_player: Player) -> void:
	if step < 2:
		Captions.say(self, "Cold pitch. The seam has to be packed first.")
	elif step == 2:
		if DeepMatches.ready(self):
			_next_step()
	else:
		Captions.say(self, "It bubbles slowly." if hot >= 1.0 else "It is starting to run.")


func _stroke(id: String) -> void:
	strokes += 1
	sound(id, Vector3(-1.0 + strokes * 0.4, 1, 0.4), -6.0, randf_range(0.9, 1.1))
	if strokes >= STROKES[step]:
		_next_step()
	_show()


func _next_step() -> void:
	step += 1
	strokes = 0
	match step:
		1:
			Captions.say(self, "There is a name under the paint.")
		3:
			fact("deep_pitch")
		DONE:
			fact("deep_patched_boat")
			DeepWaters.of(self).note("patched")
			Captions.say(self, "That will hold. She only wants somebody to row her.", 4.0)
	_show()


func _process(delta: float) -> void:
	if step >= 3 and hot < 1.0:
		hot = minf(hot + delta / 6.0, 1.0)
		if hot >= 1.0:
			_show()
	if _fire.visible:
		_fire.scale.y = 0.9 + sin(Time.get_ticks_msec() * 0.015) * 0.15


func _show() -> void:
	for i: int in _flakes.size():
		_flakes[i].visible = step == 0 and i >= strokes * 2 - 1
	_name.visible = step > 0 or strokes >= 3
	for i: int in _seams.size():
		var packed := step > 1 or (step == 1 and i < strokes)
		var paid := step > 3 or (step == 3 and i <= strokes and strokes > 0)
		_seams[i].material_override = Blocks.material("#080706 r0.12" if paid else ("#a08a5c r1" if packed else "#0c0b0a r0.9"))
		_seams[i].scale = Vector3(1, 1, 2.6 if paid else 1.0)
	_fire.visible = step >= 3
	_glow.visible = step >= 3
	if _bubbles.playing != (step >= 3):
		_bubbles.playing = step >= 3
	_handles[0].prompt = STEPS[step] if step != 2 else "Look at the seam"
	_handles[1].prompt = STEPS[2] if step == 2 else "Look in the pitch pot"


func capture() -> Dictionary:
	return {"step": step, "strokes": strokes}


func restore(state: Dictionary) -> void:
	step = int(state.step)
	strokes = int(state.strokes)
	hot = 1.0 if step >= 3 else 0.0
	_show()
