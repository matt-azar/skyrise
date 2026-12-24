extends Prop
## The autoclave: turn the wheel, watch the needle, and mind the steam. It is meant
## for instruments. The still parts are in the prop's data.

const DOOR := Vector3(0, 1.0, 0.31)
const SECONDS := 9.0

enum Step { READY, COOKING, DONE, OPEN }

var step := Step.READY
var pressure := 0.0
var potatoes := 3

var _wheel: Node3D
var _door: Node3D
var _needle: Node3D
var _handle: Interactable
var _take: Interactable
var _hiss: AudioStreamPlayer3D
var _steam: ShaderMaterial
var _puff: MeshInstance3D
var _baked: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	set_process(false)
	_door = pivot(DOOR + Vector3(-0.27, 0, 0))
	part(HospitalLab.joined([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.25, 0.01), Vector2(0.245, 0.03), Vector2(0.18, 0.05), Vector2(0, 0.062)]), Blocks.material(HospitalLab.STEEL), 36), HospitalLab.turned(Vector3(0.27, 0, 0), Vector3(90, 0, 0))],
		[Blocks.rounded_mesh(Vector3(0.07, 0.09, 0.03), 0.008, HospitalLab.BRASS), Vector3(0.015, 0, 0.012)],
	]), Vector3.ZERO, _door)
	_wheel = pivot(Vector3(0.27, 0, 0.1), _door)
	var rim := PackedVector3Array()
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.115)
	var spokes: Array[Array] = [
		[Shapes.tube(rim, 0.011, Blocks.material(HospitalLab.COBALT), 8), Vector3.ZERO],
		[Blocks.cylinder_mesh(Vector3(0.05, 0.05, 0.05), HospitalLab.BRASS), HospitalLab.turned(Vector3(0, 0, -0.012), Vector3(90, 0, 0))],
	]
	for i: int in 3:
		spokes.append([Blocks.cylinder_mesh(Vector3(0.012, 0.22, 0.012), HospitalLab.STEEL), HospitalLab.turned(Vector3.ZERO, Vector3(0, 0, 60.0 * i))])
	part(HospitalLab.joined(spokes), Vector3.ZERO, _wheel)
	_needle = pivot(Vector3(0, 1.448, 0.122))
	box(Vector3(0.004, 0.05, 0.002), Vector3(0, 0.02, 0), "#8a1f18", _needle)
	words("STEAM", 0.013, Vector3(0, 1.417, 0.1215), HospitalLab.INK, "sign")
	box(Vector3(0.2, 0.1, 0.001), Vector3(0.0, 0.58, 0.262), HospitalLab.PAPER)
	words("Instruments ONLY.\n(3 potatoes. Cass)", 0.024, Vector3(0.0, 0.58, 0.263), HospitalLab.BLUE_INK, "hand")
	for i: int in 3:
		var potato := part(Shapes.sphere(Vector3(0.1, 0.06, 0.065), Blocks.material("#c8ccd0 r0.35 m0.7"), 14), Vector3((i - 1) * 0.12, 0.905, 0.1 + 0.02 * (i % 2)))
		potato.rotation = Vector3(0, 0.5 * i, 0.1)
		_baked.append(potato)
	_handle = handle("", Vector3(0.52, 0.52, 0.16), Vector3(0.27, 0, 0.06), func(_player: Player) -> void: _use(), _door)
	_take = handle("Take a baked potato", Vector3(0.36, 0.16, 0.2), Vector3(0, 0.93, 0.14), _take_potato)
	_hiss = loop("loop_waiting_hiss", DOOR, -22.0, 8.0)
	_steam = HospitalLab.shader("steam")
	_puff = part(null, DOOR + Vector3(0, 0.25, 0.1))
	var cloud := QuadMesh.new()
	cloud.size = Vector2(0.7, 0.9)
	_puff.mesh = cloud
	_puff.material_override = _steam
	_puff.hide()
	_show()


func capture() -> Dictionary:
	return {"step": step, "potatoes": potatoes}


func restore(state: Dictionary) -> void:
	var was := int(state.get("step", 0))
	step = Step.OPEN if was == Step.OPEN else (Step.DONE if was in [Step.COOKING, Step.DONE] else Step.READY)
	potatoes = clampi(int(state.get("potatoes", 3)), 0, 3)
	pressure = 1.0 if step == Step.DONE else 0.0
	_door.rotation.y = -1.9 if step == Step.OPEN else 0.0
	_show()


func _use() -> void:
	match step:
		Step.READY:
			step = Step.COOKING
			potatoes = 3
			sound("greenhouse_valve", DOOR, -8.0)
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU, 1.1)
			_hiss.play()
			set_process(true)
		Step.COOKING:
			Captions.say(self, "Not while it is thinking.", 2.5)
		Step.DONE:
			step = Step.OPEN
			sound("greenhouse_valve", DOOR, -8.0, 1.2)
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_wheel, "rotation:z", _wheel.rotation.z + TAU, 0.8)
			tween.tween_callback(func() -> void:
				sound("deep_steam", DOOR, -10.0, 1.4)
				_blow())
			tween.tween_property(_door, "rotation:y", -1.9, 0.7)
			create_tween().tween_property(self, "pressure", 0.0, 0.8)
			set_process(true)
		Step.OPEN:
			step = Step.READY
			sound("lid", DOOR, -8.0, 0.8)
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", 0.0, 0.6)
	_show()


func _blow() -> void:
	_puff.show()
	create_tween().tween_method(func(part_left: float) -> void:
		_steam.set_shader_parameter(&"amount", part_left)
		_puff.visible = part_left > 0.02, 2.2, 0.0, 3.0)


func _process(delta: float) -> void:
	if step == Step.COOKING:
		pressure = minf(pressure + delta / SECONDS, 1.0)
		if pressure >= 1.0:
			step = Step.DONE
			_hiss.stop()
			sound("desk_bell", DOOR, -6.0, 0.9)
			_show()
	_needle.rotation.z = 2.1 - 4.2 * pressure + 0.03 * sin(pressure * 130.0)
	if step != Step.COOKING and (step == Step.DONE or pressure <= 0.0):
		set_process(false)


func _show() -> void:
	_handle.prompt = ["Turn the wheel and start the steam", "Wait for the bell", "Open the autoclave", "Shut the autoclave"][step]
	_needle.rotation.z = 2.1 - 4.2 * pressure
	_take.collision_layer = Interactable.LAYER if step == Step.OPEN and potatoes > 0 else 0
	for i: int in _baked.size():
		_baked[i].visible = i < potatoes


func _take_potato(player: Player) -> void:
	potatoes -= 1
	var held := Held.new(&"hospital_lab_potato", "Baked potato, sterile", Vector3(0.1, 0.06, 0.07))
	held.verb = "Eat"
	var skin := MeshInstance3D.new()
	skin.mesh = Shapes.sphere(Vector3(0.1, 0.06, 0.065), Blocks.material("#c8ccd0 r0.35 m0.7"), 14)
	skin.position.y = 0.03
	held.add_child(skin)
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "bite", Vector3(0, 1.5, 0), -8.0, 0.9)
		Hands.of(by).discard()
		Captions.say(by, "The cleanest potato there has ever been.", 3.0)
	Hands.of(player).take(held)
	sound("rustle", DOOR, -14.0)
	_show()
