extends Prop
## The racks behind the instruments, with a tape recorder that turns.

const REELS: Array[Vector3] = [Vector3(-0.43, 1.62, 0.262), Vector3(-0.17, 1.62, 0.262)]

var is_running := true

var _reels: Array[Node3D] = []
var _handle: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for at: Vector3 in REELS:
		var reel := pivot(at)
		part(MoonLabParts.of("racks", "Reel"), Vector3.ZERO, reel)
		_reels.append(reel)
	_handle = handle("", Vector3(0.54, 0.6, 0.1), Vector3(-0.3, 1.54, 0.28), func(_player: Player) -> void:
		sound("click", Vector3(-0.3, 1.3, 0.3), -8.0, 0.8)
		_run(not is_running))
	_hum = loop("loop_moon_lab_drum", Vector3(-0.3, 1.5, 0.2), -26.0, 5.0)
	_run(true)


func _run(now: bool) -> void:
	is_running = now
	_handle.prompt = "Stop the tape recorder" if now else "Start the tape recorder"
	set_process(now)
	if now:
		_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotation.z -= delta * 0.9


func capture() -> Variant:
	return is_running


func restore(state: Variant) -> void:
	_run(bool(state))
