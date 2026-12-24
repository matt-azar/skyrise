extends Prop
## A mantel clock that stopped at 9:40. Winding it does not help for long.

var _second: Node3D
var _busy := false


func _ready() -> void:
	_second = pivot(Vector3(0, 0.12, 0.062))
	box(Vector3(0.0015, 0.05, 0.001), Vector3(0, 0.018, 0), "#a03020", _second)
	handle("Wind the clock", Vector3(0.24, 0.2, 0.06), Vector3(0, 0.12, 0.08), _wind)


func _wind(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("penthouse_wind", Vector3(0, 0.1, 0.05), -10.0, 0.85)
	var tween := create_tween()
	tween.tween_interval(1.4)
	for i: int in 4: # Three ticks on, and one back.
		tween.tween_property(_second, "rotation:z", -0.105 * (i + 1) if i < 3 else 0.0, 0.07)
		tween.tween_callback(sound.bind("penthouse_metronome", Vector3(0, 0.1, 0), -18.0, 1.7))
		tween.tween_interval(0.93)
	tween.tween_callback(func() -> void: _busy = false)
