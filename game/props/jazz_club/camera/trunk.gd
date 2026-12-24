class_name LullCameraTrunk
extends Prop
## The props trunk. Its lid opens, and inside are a fan, a ukulele and a straw boater
## for people who don't know what to do with their hands. The front is +Z.

const THINGS: Array[Array] = [
	[&"lull_fan", "Paper fan", "Flutter it", Vector3(-0.32, 0.5, 0.02), Vector3(0.24, 0.05, 0.2)],
	[&"lull_ukulele", "Ukulele", "Strum", Vector3(0.0, 0.48, 0.06), Vector3(0.2, 0.08, 0.5)],
	[&"lull_boater", "Straw boater", "Tip it", Vector3(0.32, 0.46, 0.0), Vector3(0.3, 0.1, 0.3)]]
const CHORDS: Array[String] = ["C", "Am", "F", "G7"]

var is_open := false

var _lid: Node3D
var _lying: Array[Node3D] = []
var _out: Array = [null, null, null]
var _handles: Array[Interactable] = []
var _lid_handle: Interactable
var _strums := 0


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.56, -0.27))
	rounded(Vector3(1.06, 0.13, 0.56), 0.02, Vector3(0, 0.065, 0.28), "#18203f r0.55", _lid)
	for x: float in [-0.36, 0.36]:
		box(Vector3(0.05, 0.135, 0.566), Vector3(x, 0.065, 0.28), "#8a4330 r0.5", _lid)
	for x: float in [-0.52, 0.52]:
		rounded(Vector3(0.03, 0.136, 0.57), 0.006, Vector3(x, 0.065, 0.28), "#b8924e r0.32 m0.9", _lid)
	rounded(Vector3(0.09, 0.07, 0.012), 0.003, Vector3(0, 0.02, 0.566), "#b8924e r0.32 m0.9", _lid)
	box(Vector3(1.0, 0.004, 0.5), Vector3(0, -0.001, 0.28), "#d9694f r0.8", _lid)
	LullCameraKit.merge(_lid)
	_lid_handle = handle("Open the trunk", Vector3(1.08, 0.2, 0.6), Vector3(0, 0.07, 0.28), func(_by: Player) -> void: _swing(not is_open), _lid)
	for i: int in THINGS.size():
		var home := pivot(THINGS[i][3])
		_make(i, home)
		home.rotation = [Vector3(1.2, 0.3, 0), Vector3(0, 0.5, 0), Vector3(0.25, 0, 0.1)][i]
		_lying.append(home)
		_handles.append(handle("Take the " + String(THINGS[i][1]).to_lower(), Vector3(0.32, 0.18, 0.46), Vector3(THINGS[i][3].x, 0.5, 0.0), _take.bind(i)))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_lid_handle.prompt = "Close the trunk" if now else "Open the trunk"
	for one: Interactable in _handles:
		one.enabled = now
		one.collision_layer = Interactable.LAYER if now else 0
	var to := -1.75 if now else 0.0
	if instant:
		_lid.rotation.x = to
		return
	sound("jazz_camera_trunk", Vector3(0, 0.5, 0), -12.0)
	create_tween().tween_property(_lid, ^"rotation:x", to, 0.6).set_trans(Tween.TRANS_SINE)


func _make(i: int, home: Node3D) -> void:
	match i:
		0: # A folded fan of paper leaves.
			for k: int in 13:
				var a := (k - 6) * 0.17
				var leaf := LullCameraKit.add(home, Shapes.prism(PackedVector2Array([Vector2(-0.003, 0), Vector2(0.003, 0), Vector2(0.0225, 0.21), Vector2(0, 0.216), Vector2(-0.0225, 0.21)]), 0.0008, Blocks.material("#e6dabd r0.8" if k % 2 == 0 else "#d9694f r0.8")), Vector3(0, 0, (k % 2) * 0.0015))
				leaf.rotation.z = -a
			LullCameraKit.add(home, Blocks.cylinder_mesh(Vector3(0.016, 0.01, 0.016), "#b8924e r0.32 m0.9"), Vector3(0, 0.004, 0.001), Vector3(PI / 2.0, 0, 0))
		1:
			var body := PackedVector2Array()
			for k: int in 32:
				var a := TAU * k / 32.0
				body.append(Vector2(sin(a) * (0.082 - 0.018 * exp(-pow((cos(a) - 0.12) * 4.5, 2.0)) - 0.012 * maxf(cos(a), 0.0)), -cos(a) * 0.115))
			LullCameraKit.add(home, Shapes.prism(body, 0.055, Blocks.material("#7a3f20 r0.35")), Vector3(0, 0.03, 0.1), Vector3(-PI / 2.0, PI, 0))
			LullCameraKit.add(home, Shapes.prism(body, 0.003, Blocks.material("#b0703a r0.3")), Vector3(0, 0.059, 0.1), Vector3(-PI / 2.0, PI, 0))
			LullCameraKit.add(home, Blocks.cylinder_mesh(Vector3(0.05, 0.002, 0.05), "#17110e r0.9"), Vector3(0, 0.0605, 0.075))
			LullCameraKit.block(home, Vector3(0.034, 0.02, 0.28), Vector3(0, 0.054, -0.11), "#5e2f1e r0.4", 0.004)
			LullCameraKit.block(home, Vector3(0.046, 0.014, 0.08), Vector3(0, 0.054, -0.275), "#5e2f1e r0.4", 0.004)
			LullCameraKit.block(home, Vector3(0.06, 0.008, 0.012), Vector3(0, 0.064, 0.15), "#5e2f1e r0.4", 0.002)
			for k: int in 4:
				LullCameraKit.rod(home, [Vector3(-0.012 + k * 0.008, 0.0675, 0.15), Vector3(-0.012 + k * 0.008, 0.0675, -0.255)], 0.0006, "#e9e6dc r0.4", 4)
				LullCameraKit.rod(home, [Vector3((-1.0 if k < 2 else 1.0) * 0.022, 0.054, -0.255 - (k % 2) * 0.03), Vector3((-1.0 if k < 2 else 1.0) * 0.04, 0.054, -0.255 - (k % 2) * 0.03)], 0.004, "#e6dabd r0.4")
			for k: int in 9:
				LullCameraKit.block(home, Vector3(0.034, 0.002, 0.0015), Vector3(0, 0.065, -0.235 + k * 0.026), LullCameraKit.NICKEL, 0.0005)
		2:
			LullCameraKit.add(home, Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.148, 0.0), Vector2(0.15, 0.003), Vector2(0.148, 0.006), Vector2(0.092, 0.007), Vector2(0.09, 0.078), Vector2(0.084, 0.084), Vector2(0, 0.085)]), Blocks.material("#d8bf86 r0.85"), 32), Vector3.ZERO)
			LullCameraKit.add(home, Shapes.lathe(PackedVector2Array([Vector2(0.091, 0.008), Vector2(0.0935, 0.009), Vector2(0.0925, 0.04), Vector2(0.09, 0.041)]), Blocks.material("#18203f r0.7"), 32), Vector3.ZERO)
			for k: int in 4:
				LullCameraKit.add(home, Shapes.lathe(PackedVector2Array([Vector2(0.10 + k * 0.012, 0.0065), Vector2(0.102 + k * 0.012, 0.0074), Vector2(0.104 + k * 0.012, 0.0065)]), Blocks.material("#b89a5e r0.9"), 32), Vector3.ZERO)
	LullCameraKit.merge(home)


func _take(by: Player, i: int) -> void:
	var hands := Hands.of(by)
	if is_instance_valid(_out[i]) and _out[i] != null:
		if hands.item == _out[i]:
			hands.discard()
			_back(i)
		return
	var held := Held.new(THINGS[i][0], THINGS[i][1], THINGS[i][4])
	var shape := pivot(Vector3.ZERO, held)
	_make(i, shape)
	match i:
		0:
			held.pose = Transform3D(Basis.from_euler(Vector3(-0.1, 0.15, -0.25)), Vector3(0.2, -0.32, -0.45))
		1:
			held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.35, 1.15)), Vector3(0.06, -0.27, -0.42))
		2:
			held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0, -0.25)), Vector3(0.24, -0.3, -0.5))
	held.verb = THINGS[i][2]
	held.on_use = _play.bind(i, held, shape)
	_out[i] = held
	_lying[i].hide()
	_handles[i].prompt = "Put it back"
	held.tree_exited.connect(func() -> void: _check.call_deferred(i))
	hands.take(held)
	sound("jazz_camera_set", THINGS[i][3], -16.0, 1.4)


func _check(i: int) -> void:
	if is_inside_tree() and (not is_instance_valid(_out[i]) or (_out[i] as Node).is_queued_for_deletion()):
		_back(i)


func _back(i: int) -> void:
	_out[i] = null
	_lying[i].show()
	_handles[i].prompt = "Take the " + String(THINGS[i][1]).to_lower()


func _play(by: Player, i: int, held: Held, shape: Node3D) -> void:
	var tween := held.create_tween()
	match i:
		0:
			Sounds.play(by, "jazz_camera_flutter", Vector3(0, 1.4, 0), -10.0)
			for k: int in 5:
				tween.tween_property(shape, ^"rotation:x", -0.5 if k % 2 == 0 else 0.25, 0.11).set_trans(Tween.TRANS_SINE)
			tween.tween_property(shape, ^"rotation:x", 0.0, 0.15)
		1:
			Sounds.play(by, "jazz_camera_uke_%d" % (_strums % CHORDS.size()), Vector3(0, 1.3, 0), -6.0)
			_strums += 1
			tween.tween_property(shape, ^"position:y", 0.012, 0.05)
			tween.tween_property(shape, ^"position:y", 0.0, 0.2)
		2:
			tween.tween_property(shape, ^"position", Vector3(-0.1, 0.24, -0.02), 0.3).set_trans(Tween.TRANS_SINE)
			tween.tween_interval(0.35)
			tween.tween_property(shape, ^"position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
