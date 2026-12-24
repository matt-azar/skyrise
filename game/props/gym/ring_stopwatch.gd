extends GymRingProp
## Rooster's stopwatch. One press starts it, one stops it, one more sets it back.

var seconds := 0.0
var running := false

var _hand: Node3D
var _small: Node3D
var _handle: Interactable


func _ready() -> void:
	var face := pivot(Vector3(0, 0.016, 0))
	for i: int in 12:
		var way := Vector3(sin(TAU * i / 12.0), 0, -cos(TAU * i / 12.0))
		box(Vector3(0.0015, 0.0006, 0.005), way * 0.024, "#1c2b4a r0.6", face).rotation.y = -TAU * i / 12.0
	_hand = pivot(Vector3(0, 0.0012, 0), face)
	box(Vector3(0.001, 0.0006, 0.026), Vector3(0, 0, -0.009), "#e4572e r0.5", _hand)
	_small = pivot(Vector3(0, 0.0008, 0.011), face)
	box(Vector3(0.0008, 0.0006, 0.007), Vector3(0, 0, -0.003), "#1c2b4a r0.6", _small)
	_handle = handle("Start the stopwatch", Vector3(0.1, 0.05, 0.12), Vector3(0, 0.015, 0), func(_by: Player) -> void: press())
	set_process(false)


func press() -> void:
	sound(S + "stopwatch", Vector3.ZERO, -8.0)
	if running:
		running = false
		tell("%d:%04.1f" % [floori(seconds / 60.0), fmod(seconds, 60.0)], 3.0)
	elif seconds > 0.0:
		seconds = 0.0
	else:
		running = true
	set_process(running)
	_handle.prompt = "Stop the stopwatch" if running else ("Set it back to zero" if seconds > 0.0 else "Start the stopwatch")
	_turn()


func _process(delta: float) -> void:
	seconds += delta
	_turn()


func _turn() -> void:
	_hand.rotation.y = -floorf(fmod(seconds, 60.0) * 5.0) / 300.0 * TAU
	_small.rotation.y = -seconds / 1800.0 * TAU
