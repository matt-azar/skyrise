extends Prop
## Somebody's spoken notes, one after another.

const NOTES := 6

var _voice: Voice
var _reels: Array[Node3D] = []
var _handle: Interactable
var _next := 0


func _ready() -> void:
	remember()
	for x: float in [-0.035, 0.035]:
		var reel := pivot(Vector3(x, 0.058, -0.015))
		cylinder(0.026, 0.006, Vector3.ZERO, "#3a2418 r0.4", reel)
		for i: int in 3:
			var spoke := pivot(Vector3(0, 0.004, 0), reel)
			spoke.rotation.y = TAU * i / 3.0
			box(Vector3(0.004, 0.002, 0.024), Vector3(0, 0, 0.01), "#e2d8c2 r0.5", spoke)
		_reels.append(reel)
	_voice = Voice.add_to(self, Vector3(0, 0.08, 0), -6.0)
	_voice.said.connect(func(_id: String) -> void:
		_next = (_next + 1) % NOTES
		sound("click", Vector3.ZERO, -10.0))
	_handle = handle("", Vector3(0.22, 0.12, 0.26), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -6.0)
		if _voice.is_speaking():
			_voice.quiet()
		else:
			_voice.speak("tv_tapes/note_%d" % (_next + 1)))


func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = clampi(int(state), 0, NOTES - 1)


func _process(delta: float) -> void:
	_handle.prompt = "Stop the dictaphone" if _voice.is_speaking() else "Play note %d" % (_next + 1)
	if _voice.is_speaking():
		for reel: Node3D in _reels:
			reel.rotate_y(-delta * 3.0)
