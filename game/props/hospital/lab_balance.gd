extends Prop
## A fine balance in a glass case. It weighs six small things, and nothing. The
## origin is on the bench top.

const THINGS: Array[Array] = [
	["a paper clip", "1.02 grams.", 0.5],
	["an empty envelope", "4.10 grams.", 0.7],
	["the envelope, with its letter", "8.31 grams.", 1.0],
	["the same letter, read", "8.32 grams. It always goes up a little.", 1.0],
	["a sugar lump", "3.40 grams. Somebody has licked it.", 0.65],
	["a feather", "0.01 grams. It took its time coming down.", 0.12],
	["nothing", "0.02 grams. Miss Vale has written: every night.", 0.15],
]
const LEFT := -0.115

var thing := -1

var _beam: Node3D
var _pans: Array[Node3D] = []
var _on_pan: Array[Node3D] = []
var _weights: Node3D
var _handle: Interactable
var _words: Label3D
var _busy := false


func _ready() -> void:
	remember()
	var frame: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.46, 0.05, 0.25), 0.006, "hospital_birch"), Vector3(0, 0.025, 0)],
		[Blocks.rounded_mesh(Vector3(0.46, 0.022, 0.25), 0.006, "hospital_birch"), Vector3(0, 0.409, 0)],
		[Blocks.box_mesh(Vector3(0.42, 0.35, 0.004), "glass"), Vector3(0, 0.224, -0.114)],
		[Blocks.box_mesh(Vector3(0.004, 0.35, 0.22), "glass"), Vector3(-0.22, 0.224, 0)],
		[Blocks.box_mesh(Vector3(0.004, 0.35, 0.22), "glass"), Vector3(0.22, 0.224, 0)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.028, 0.01), Vector2(0.009, 0.02), Vector2(0.007, 0.26), Vector2(0.012, 0.272), Vector2(0, 0.28)]), Blocks.material(HospitalLab.BRASS)), Vector3(0, 0.05, 0)],
		[Blocks.rounded_mesh(Vector3(0.09, 0.034, 0.004), 0.0015, "#f2eee0 r0.5"), Vector3(0, 0.088, 0.03)],
		[Blocks.rounded_mesh(Vector3(0.11, 0.024, 0.003), 0.001, HospitalLab.BRASS), Vector3(0, 0.026, 0.126)],
	]
	for x: float in [-0.22, 0.22]:
		for z: float in [-0.115, 0.115]:
			frame.append([Blocks.box_mesh(Vector3(0.016, 0.35, 0.016), "hospital_birch"), Vector3(x, 0.224, z)])
	for i: int in 11:
		frame.append([Blocks.box_mesh(Vector3(0.0008, 0.014 if i % 5 == 0 else 0.008, 0.0006), "#2a2622 r0.8"), Vector3((i - 5) * 0.0075, 0.093, 0.0324)])
	part(HospitalLab.joined(frame), Vector3.ZERO)
	words("PLEASE HOLD YOUR BREATH", 0.0066, Vector3(0, 0.026, 0.1282), HospitalLab.INK, "sign")
	_beam = pivot(Vector3(0, 0.325, 0.008))
	part(HospitalLab.joined([
		[Shapes.prism(PackedVector2Array([Vector2(-0.12, -0.002), Vector2(0, -0.012), Vector2(0.12, -0.002), Vector2(0.12, 0.003), Vector2(0, 0.014), Vector2(-0.12, 0.003)]), 0.005, Blocks.material(HospitalLab.BRASS)), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.0018, 0.215, 0.0018), "#1c1a19 r0.5"), Vector3(0, -0.115, 0.027)],
		[Blocks.cylinder_mesh(Vector3(0.014, 0.032, 0.014), HospitalLab.STEEL), HospitalLab.turned(Vector3(0, 0, 0.012), Vector3(90, 0, 0))],
	]), Vector3.ZERO, _beam)
	for side: float in [-1.0, 1.0]:
		var pan := pivot(Vector3(side * 0.115, 0, 0), _beam)
		_pans.append(pan)
		var pieces: Array[Array] = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.001), Vector2(0.04, 0.007), Vector2(0.041, 0.008), Vector2(0.0385, 0.008), Vector2(0.029, 0.003), Vector2(0, 0.002)]), Blocks.material(HospitalLab.BRASS)), Vector3(0, -0.21, 0)]]
		for way: float in [-1.0, 1.0]:
			pieces.append([Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(way * 0.039, -0.2, 0)]), 0.0009, Blocks.material(HospitalLab.BRASS), 4), Vector3.ZERO])
		part(HospitalLab.joined(pieces), Vector3.ZERO, pan)
	_make_things()
	_weights = pivot(Vector3(0, -0.207, 0), _pans[1])
	for i: int in 3:
		var size := 0.02 - 0.005 * i
		lathe([Vector2(0, 0), Vector2(size / 2.0, 0), Vector2(size / 2.0, size * 0.9), Vector2(size * 0.2, size), Vector2(size * 0.3, size * 1.35), Vector2(0, size * 1.4)], Vector3((i - 1) * 0.02, 0, 0.004 * i), HospitalLab.BRASS, _weights)
	_weights.hide()
	_handle = handle("", Vector3(0.46, 0.4, 0.26), Vector3(0, 0.22, 0), func(_player: Player) -> void: weigh((thing + 1) % THINGS.size()))
	_show()


func capture() -> int:
	return thing


func restore(state: Variant) -> void:
	thing = clampi(int(state), -1, THINGS.size() - 1)
	_show()


## Changes what is on the left pan and lets the beam settle.
func weigh(which: int) -> void:
	if _busy:
		return
	_busy = true
	thing = which
	_show()
	sound("clink", Vector3(LEFT, 0.12, 0), -20.0, 1.9)
	_weights.hide()
	var heavy: float = THINGS[which][2]
	var fall := create_tween().set_trans(Tween.TRANS_SINE)
	fall.tween_method(_tip, 0.0, 0.17 * heavy, 0.5)
	await fall.finished
	await get_tree().create_timer(0.35, false).timeout
	_weights.visible = heavy > 0.2
	sound("hospital_lab_glass", Vector3(-LEFT, 0.12, 0), -24.0, 2.0)
	var settle := create_tween()
	settle.tween_method(func(time: float) -> void: _tip(0.17 * heavy * exp(-time * 1.7) * cos(time * 5.0)), 0.0, 2.6, 2.6)
	await settle.finished
	_tip(0.0)
	Captions.say(self, String(THINGS[which][1]), 4.0)
	_busy = false


func _tip(by: float) -> void:
	_beam.rotation.z = by
	for pan: Node3D in _pans:
		pan.rotation.z = -by


func _show() -> void:
	for i: int in _on_pan.size():
		_on_pan[i].visible = i == thing
	if _handle != null:
		_handle.prompt = "Weigh " + String(THINGS[(thing + 1) % THINGS.size()][0])


func _make_things() -> void:
	for i: int in THINGS.size():
		var spot := pivot(Vector3(0, -0.206, 0), _pans[0])
		_on_pan.append(spot)
	var clip: Array[Vector3] = [Vector3(-0.012, 0.001, 0.003), Vector3(0.01, 0.001, 0.003), Vector3(0.012, 0.001, 0), Vector3(0.01, 0.001, -0.003), Vector3(-0.01, 0.001, -0.003), Vector3(-0.012, 0.001, 0), Vector3(-0.008, 0.001, 0.0015), Vector3(0.006, 0.001, 0.0015)]
	tube(clip, 0.0006, HospitalLab.STEEL, _on_pan[0])
	for i: int in [1, 2, 3]:
		var sheet := box(Vector3(0.056, 0.0012 * i, 0.034), Vector3(0, 0.006, 0), HospitalLab.PAPER, _on_pan[i])
		sheet.rotation.y = 0.2 * i
	box(Vector3(0.05, 0.001, 0.03), Vector3(0.004, 0.0095, 0.003), "#f6f0dc r0.9", _on_pan[3])
	rounded(Vector3(0.016, 0.012, 0.012), 0.002, Vector3(0, 0.007, 0), "#f6f4ee r0.9", _on_pan[4])
	var quill: Array[Vector3] = [Vector3(-0.026, 0.003, 0), Vector3(0, 0.007, 0.003), Vector3(0.028, 0.014, 0)]
	tube(quill, 0.0007, "#e8e0d0 r0.8", _on_pan[5])
	var vane := part(Shapes.sphere(Vector3(0.044, 0.001, 0.012), Blocks.material("#dfe4ee r0.9"), 12), Vector3(0.006, 0.0085, 0.002), _on_pan[5])
	vane.rotation.z = 0.2
