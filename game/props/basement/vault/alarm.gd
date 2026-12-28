extends Prop
## The holdup button under a teller's counter. The gong rings, every shutter drops,
## and after a while it is quiet again.

const SECONDS := 14.0

var ringing := false

var _bell: AudioStreamPlayer3D
var _left := 0.0
var _handle: Interactable


func _ready() -> void:
	rounded(Vector3(0.09, 0.11, 0.02), 0.006, Vector3(0, -0.01, 0.01), "vault_bronze")
	for x: float in [-0.034, 0.034]:
		for y: float in [-0.055, 0.034]:
			cylinder(0.004, 0.004, Vector3(x, y, 0.021), "chrome").rotation.x = PI / 2.0
	var ring_path: Array[Vector3] = []
	for i: int in 25:
		ring_path.append(Vector3(cos(TAU * i / 24.0) * 0.03, sin(TAU * i / 24.0) * 0.03, 0.03))
	tube(ring_path, 0.005, "vault_bronze")
	for i: int in 3:
		cylinder(0.004, 0.012, Vector3(cos(TAU * i / 3.0 + 0.5) * 0.03, sin(TAU * i / 3.0 + 0.5) * 0.03, 0.024), "vault_bronze").rotation.x = PI / 2.0
	words("ALARM", 0.012, Vector3(0, -0.05, 0.021), Color("e9dfc4"), "sign")
	cylinder(0.02, 0.022, Vector3(0, 0, 0.028), "#a02c28 r0.35").rotation.x = PI / 2.0
	_bell = loop("loop_vault_alarm", Vector3(0, 2.0, 3.0), -2.0, 45.0)
	_handle = handle("Press the alarm", Vector3(0.14, 0.14, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: ring(not ringing))
	set_process(false)


func ring(now: bool) -> void:
	ringing = now
	_left = SECONDS
	set_process(now)
	_handle.prompt = "Stop the alarm" if now else "Press the alarm"
	sound("button", Vector3.ZERO, -6.0)
	if now:
		_bell.play()
	else:
		_bell.stop()
		Captions.say(self, "The gong stops.")
	get_tree().call_group(&"vault_shutters", &"roll", now)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		ring(false)
