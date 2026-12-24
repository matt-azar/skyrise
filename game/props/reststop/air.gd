extends Prop
## The air conditioner under a motel window. It has one note and holds it.

@export var on := true

var _hum: AudioStreamPlayer3D
var _handle: Interactable
var _ribbons: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	remember()
	_hum = loop("loop_reststop_room", Vector3(0, 0.4, 0.1), -17.0, 6.0)
	for i: int in 4:
		var ribbon := pivot(Vector3(-0.3 + i * 0.2, 0.52, 0.06))
		box(Vector3(0.008, 0.001, 0.12), Vector3(0, 0, 0.06), "#d8602c r0.8", ribbon)
		_ribbons.append(ribbon)
	_handle = handle("", Vector3(1.0, 0.5, 0.2), Vector3(0, 0.3, 0.06), func(_player: Player) -> void:
		on = not on
		sound("reststop_clunk", Vector3(0.3, 0.4, 0.1), -12.0, 1.2)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the air" if on else "Turn on the air"
	if on:
		_hum.play(randf() * 4.0)
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_time += delta
	for i: int in _ribbons.size():
		_ribbons[i].rotation.x = (-0.9 + 0.25 * sin(_time * (19.0 + i * 2.3))) if on else 1.2
