extends Prop
## The holdup button under a teller's counter. The gong rings, every shutter drops,
## and after a while it is quiet again. Nobody comes.

const SECONDS := 14.0

var ringing := false

var _bell: AudioStreamPlayer3D
var _left := 0.0
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.09, 0.09, 0.02), Vector3(0, 0, 0.01), "vault_bronze")
	cylinder(0.022, 0.02, Vector3(0, 0, 0.026), "#a02c28 r0.35").rotation.x = PI / 2.0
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
		Captions.say(self, "Quiet again. In 1929 they came in four minutes.")
	get_tree().call_group(&"vault_shutters", &"roll", now)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		ring(false)
