class_name SuburbTape
extends Prop
## The tape recorder on the sales desk. It gives the tour.

const PARTS := 6

var part_on := 0
var playing := false

var _reels: Array[Node3D] = []
var _voice: Voice
var _handle: Interactable
var _key: Node3D
var _pause := 0.0


func _ready() -> void:
	remember()
	part(SuburbKit.mesh("things/desk", "tape"), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.085, 0.108, -0.05))
		part(SuburbKit.mesh("things/desk", "reel_full" if side < 0.0 else "reel_half"), Vector3(0, -0.0035, 0), reel)
		_reels.append(reel)
	_key = pivot(Vector3(0, 0.104, 0.1))
	part(SuburbKit.mesh("things/desk", "key"), Vector3.ZERO, _key)
	words("TOUR", 0.02, Vector3(0.075, 0.1025, 0.1), Color("#2b2d33"), "sign").rotation.x = -PI / 2.0
	_handle = handle("", Vector3(0.4, 0.2, 0.34), Vector3(0, 0.1, 0), func(_player: Player) -> void: play(not playing))
	_voice = Voice.add_to(self, Vector3(0, 0.12, 0.1), -5.0)
	_voice.said.connect(func(_id: String) -> void: _pause = 1.6)
	play(false, true)


func capture() -> Variant:
	return part_on


func restore(state: Variant) -> void:
	part_on = int(state) % PARTS


func play(now: bool, quiet := false) -> void:
	playing = now
	_key.position.y = 0.098 if now else 0.104
	_handle.prompt = "Stop the tour" if now else "Play the tour"
	if not quiet:
		sound("suburb_tape", Vector3(0, 0.1, 0), -8.0)
	_pause = 0.8
	if not now:
		_voice.quiet()
	set_process(now)


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotation.y -= delta * 1.3
	if _voice.is_speaking():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if part_on >= PARTS:
		part_on = 0
		play(false)
		return
	part_on += 1
	_pause = 60.0
	_voice.speak("suburb/tour_%d" % part_on)
