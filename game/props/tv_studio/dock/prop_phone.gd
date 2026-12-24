extends Prop
## A prop telephone. It is not connected to anything, and it rings.

const LINES: Array[String] = ["phone_prop", "phone_moons", "phone_scene", "phone_six"]

var _receiver: Node3D
var _rest: Transform3D
var _voice: Voice
var _handle: Interactable
var _wait := 22.0
var _rings := 0
var _next := 0
var _is_up := false


func _ready() -> void:
	const SHELL := "#c9652a r0.3"
	AtticKit.cut(self, [Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.095, 0.03), Vector2(0.02, 0.095), Vector2(-0.05, 0.1), Vector2(-0.09, 0.05)], 0.19, Vector3.ZERO, SHELL, Vector3(0, -PI / 2.0, 0))
	for side: float in [-1.0, 1.0]:
		AtticKit.rounded(self, Vector3(0.02, 0.05, 0.03), 0.006, Vector3(side * 0.05, 0.11, -0.03), SHELL)
	AtticKit.fuse(self)
	var dial := pivot(Vector3(0, 0.066, 0.052))
	dial.rotation.x = -0.86
	AtticKit.lathe(dial, [Vector2(0.056, 0), Vector2(0.056, 0.006), Vector2(0, 0.008)], Vector3.ZERO, "#e2d8c2 r0.3")
	for i: int in 10:
		var angle := 0.6 + i * 0.5
		AtticKit.lathe(dial, [Vector2(0.008, 0), Vector2(0.008, 0.002), Vector2(0, 0.0021)], Vector3(cos(angle) * 0.04, 0.0072, sin(angle) * 0.04), "#14213d r0.5", Vector3.ZERO, 10)
	AtticKit.fuse(dial)
	_receiver = pivot(Vector3(0, 0.142, -0.03))
	AtticKit.tube(_receiver, [Vector3(-0.09, 0, 0), Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), Vector3(0.09, 0, 0)], 0.013, SHELL)
	for side: float in [-1.0, 1.0]:
		AtticKit.lathe(_receiver, [Vector2(0, -0.026), Vector2(0.028, -0.024), Vector2(0.03, -0.006), Vector2(0.014, 0.01), Vector2(0, 0.012)], Vector3(side * 0.095, 0, 0), SHELL, Vector3.ZERO, 16)
	AtticKit.fuse(_receiver)
	_rest = _receiver.transform
	_voice = Voice.add_to(self, Vector3.UP * 0.2, -2.0)
	_voice.said.connect(func(_id: String) -> void: _hang_up())
	_handle = handle("Pick up the phone", Vector3(0.28, 0.22, 0.26), Vector3(0, 0.1, 0), func(_by: Player) -> void:
		if _is_up:
			_voice.quiet()
			_hang_up()
		else:
			answer())
	handle("Read the tag", Vector3(0.1, 0.06, 0.06), Vector3(0.14, 0.03, 0.08), func(_by: Player) -> void:
		Captions.say(self, "PROP. NOT CONNECTED. DO NOT ANSWER."))
	box(Vector3(0.07, 0.002, 0.035), Vector3(0.14, 0.003, 0.08), "#e8dcae r0.9")


func answer() -> void:
	_rings = 0
	_wait = randf_range(100.0, 160.0)
	_is_up = true
	_handle.prompt = "Hang up"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -4.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.9)), Vector3(0.06, 0.32, 0.1)), 0.3).set_trans(Tween.TRANS_SINE)
	_voice.speak("tv_attic/" + LINES[_next % LINES.size()])
	_next += 1


func _hang_up() -> void:
	if not _is_up:
		return
	_is_up = false
	_handle.prompt = "Pick up the phone"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -5.0, 0.85)
	create_tween().tween_property(_receiver, "transform", _rest, 0.25).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _is_up:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or absf(player.global_position.y - global_position.y) > 3.0 or player.global_position.distance_to(global_position) > 9.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 3.4
		_rings += 1
		if _rings > 6: # It gives up, for now.
			_rings = 0
			_wait = randf_range(80.0, 140.0)
			return
		sound("tv_attic_phone_ring", Vector3.UP * 0.1, -3.0)
		var shake := create_tween()
		for i: int in 10:
			shake.tween_property(_receiver, "position:y", _rest.origin.y + (0.006 if i % 2 == 0 else 0.0), 0.08)
