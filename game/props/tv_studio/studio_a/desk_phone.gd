extends Prop
## The phone on the news desk. It has one line and it goes to the control room.

const REACH := 2.4
const LINES := 4

var _handset: Node3D
var _tone: AudioStreamPlayer3D
var _voice: Voice
var _handle: Interactable
var _caller: Player
var _wait := 0.0
var _calls := 0
var _lamp: MeshInstance3D


func _ready() -> void:
	remember()
	const SHELL := "#c9652a"
	TelephoneParts.body(self, "keys", SHELL)
	_lamp = ball(0.005, Vector3(-0.058, 0.069, 0.043), "#4a2018 r0.3")
	_handset = pivot(TelephoneParts.REST.origin)
	TelephoneParts.handset(_handset, SHELL)
	var cord: Array[Vector3] = []
	for i: int in 45: # Coiled, off the side and back round.
		var along := i / 44.0
		var angle := i * 1.5
		cord.append(Vector3(-0.115 - sin(along * PI) * 0.05, 0.012 + 0.006 * sin(angle), -0.06 + along * 0.11 + 0.006 * cos(angle)))
	tube(cord, 0.0025, "#a85220 r0.4")
	_tone = loop("loop_tv_dial_tone", Vector3.ZERO, -16.0, 3.0, _handset)
	_voice = Voice.add_to(_handset, Vector3.ZERO, 0.0)
	_voice.said.connect(func(_id: String) -> void: _wait = 1.0)
	_handle = handle("Pick up the phone", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.07, 0), func(player: Player) -> void:
		if _caller == null:
			_lift(player)
		else:
			_hang_up())


func capture() -> Variant:
	return _calls


func restore(state: Variant) -> void:
	_calls = int(state)


func _lift(player: Player) -> void:
	_caller = player
	_wait = 1.6
	_handle.prompt = "Hang up"
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.01, Blocks.material("#ffae3c g2.5"))
	sound("tv_receiver", Vector3.ZERO, -4.0)
	_tone.play()
	fact("tv_desk_phone")


func _hang_up() -> void:
	_caller = null
	_tone.stop()
	_voice.quiet()
	_handle.prompt = "Pick up the phone"
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.01, Blocks.material("#4a2018 r0.3"))
	sound("tv_receiver", Vector3.ZERO, -4.0, 0.85)


func _process(delta: float) -> void:
	var home := Transform3D(Basis.IDENTITY, TelephoneParts.REST.origin)
	var goal := home
	if _caller != null:
		if _caller.camera.global_position.distance_to(global_position) > REACH:
			_hang_up()
			return
		# Held at the left ear, just in sight.
		var ear := _caller.camera.global_transform * Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 1.35)), Vector3(-0.27, -0.12, -0.36))
		goal = global_transform.affine_inverse() * ear
	elif _handset.transform.is_equal_approx(home):
		return
	_handset.transform = _handset.transform.interpolate_with(goal, 1.0 - exp(-12.0 * delta)) if not _handset.transform.origin.distance_to(goal.origin) < 0.001 else goal
	if _caller == null or _voice.is_speaking():
		return
	_wait -= delta
	if _wait <= 0.0 and _tone.playing:
		_tone.stop()
		_calls += 1
		_voice.speak("tv_studio_a/phone_%d" % ((_calls - 1) % LINES + 1))
	elif _wait <= 0.0:
		_tone.play()
		_wait = 6.0
