extends "res://game/props/mall/video/shop.gd"
## A tape rewinder in the shape of a sports car. It goes nowhere, fast.

const Tapes := preload("res://game/props/mall/video/tapes.gd")
const BAY := Vector3(0, 0.1, 0.0)

var _inside: Dictionary = {}
var _ready_at := -1.0
var _wheels: Array[Node3D] = []
var _lid: Node3D
var _tape: Node3D
var _beams: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _whir: AudioStreamPlayer3D
var _handle: Interactable
var _running := false


func _ready() -> void:
	# The car points to the left. Its roof is the lid.
	var body: Array[Vector2] = []
	for point: Vector2 in [Vector2(-0.25, 0.03), Vector2(0.24, 0.03), Vector2(0.25, 0.1), Vector2(0.21, 0.115), Vector2(-0.04, 0.105), Vector2(-0.22, 0.075), Vector2(-0.255, 0.05)]:
		body.append(point)
	part(Shapes.prism(PackedVector2Array(body), 0.2, Blocks.material("#c81e2c r0.15")), Vector3.ZERO)
	_lid = pivot(Vector3(0.17, 0.112, 0))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.24, 0), Vector2(0, 0), Vector2(-0.03, 0.055), Vector2(-0.14, 0.055)]), 0.17, Blocks.material("#12141c r0.08")), Vector3.ZERO, _lid)
	boxes([[Vector3(0.5, 0.012, 0.206), Vector3(0, 0.052, 0), "#f2e6d6 r0.3"], [Vector3(0.05, 0.008, 0.2), Vector3(0.235, 0.15, 0), "#c81e2c r0.15"],
			[Vector3(0.012, 0.035, 0.012), Vector3(0.235, 0.13, 0.07), "#12141c r0.3"], [Vector3(0.012, 0.035, 0.012), Vector3(0.235, 0.13, -0.07), "#12141c r0.3"],
			[Vector3(0.005, 0.02, 0.17), Vector3(0.252, 0.08, 0), "#ff3020 r0.4 g0.6"]])
	for x: float in [-0.16, 0.16]:
		for side: float in [-1.0, 1.0]:
			var wheel := pivot(Vector3(x, 0.036, side * 0.1))
			cylinder(0.036, 0.022, Vector3.ZERO, "#141416 r0.7", wheel).rotation.x = PI / 2.0
			box(Vector3(0.045, 0.012, 0.026), Vector3.ZERO, "chrome", wheel)
			_wheels.append(wheel)
	for side: float in [-1.0, 1.0]:
		var beam := box(Vector3(0.006, 0.018, 0.035), Vector3(-0.246, 0.062, side * 0.068), "#fff2c0 r0.3 g2.5")
		beam.hide()
		_beams.append(beam)
	_light = lamp(Vector3(-0.36, 0.08, 0), Color("fff0c0"), 0.0, 0.8)
	_tape = pivot(BAY + Vector3(0.05, 0.0, 0))
	box(Vector3(0.158, 0.026, 0.105), Vector3.ZERO, "#101014 r0.4", _tape)
	_tape.hide()
	weld()
	_whir = loop("loop_mall_v_tape_wind", Vector3(0, 0.1, 0), -6.0, 9.0)
	_handle = handle("Rewind a tape", Vector3(0.54, 0.2, 0.26), Vector3(0, 0.1, 0), _use)
	set_process(false)


func _use(player: Player) -> void:
	if _running:
		return
	if not _inside.is_empty():
		_open(true)
		await wait(0.25)
		if _inside.is_empty():
			return
		var held := Tapes.hold(_inside.tape, 0.0)
		_inside = {}
		_tape.hide()
		_open(false)
		sound("mall_v_tape_take", BAY, -8.0)
		Hands.of(player).take(held)
		_handle.prompt = "Rewind a tape"
		return
	var held := Hands.carried(self)
	if held == null or not String(held.id).begins_with("tape:"):
		sound("mall_v_horn", BAY, -8.0)
		Captions.say(self, "It wants a tape. That was the horn.")
		return
	if held.data.tape == "tuesday":
		Captions.say(self, "The tape does not turn. It is already where it starts.")
		return
	_inside = held.data.duplicate()
	Hands.of(player).discard()
	_open(true)
	await wait(0.25)
	_tape.show()
	sound("mall_v_tape_in", BAY, -8.0, 1.2)
	_open(false)
	await wait(0.4)
	var seconds := 1.2 + 4.5 * minf(float(_inside.at) / 36.0, 1.0)
	_running = true
	_handle.prompt = "Rewinding"
	_ready_at = seconds
	set_process(true)
	_whir.pitch_scale = 0.7
	_whir.play()
	for beam: MeshInstance3D in _beams:
		beam.show()
	_light.light_energy = 0.8


func _process(delta: float) -> void:
	_ready_at -= delta
	_whir.pitch_scale = minf(_whir.pitch_scale + delta * 0.25, 1.9)
	for wheel: Node3D in _wheels:
		wheel.rotation.z += delta * 22.0 * _whir.pitch_scale
	position.y = position.y
	if _ready_at <= 0.0:
		_finish()


func _finish() -> void:
	set_process(false)
	_running = false
	_whir.stop()
	sound("mall_v_tape_click", BAY, -4.0)
	sound("mall_v_horn", BAY, -12.0, 1.3)
	for beam: MeshInstance3D in _beams:
		beam.hide()
	_light.light_energy = 0.0
	if _inside.has("at"):
		_inside["at"] = 0.0
	_handle.prompt = "Take the rewound tape"


func _open(now: bool) -> void:
	create_tween().tween_property(_lid, "rotation:z", -0.9 if now else 0.0, 0.22).set_trans(Tween.TRANS_SINE)
