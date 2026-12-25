extends Prop
## It flushes.

var _busy := false


func _ready() -> void:
	var lever := pivot(Vector3(0, 1.3, 0.09))
	rounded(Vector3(0.018, 0.018, 0.1), 0.006, Vector3(0, 0, 0.05), "#c9c8c4 r0.25 m1", lever)
	handle("Flush", Vector3(0.24, 0.24, 0.2), Vector3(0, 1.3, 0.14), func(_by: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("hotel_flush", Vector3(0, 0.8, 0.1), -9.0, 1.25)
		var tween := create_tween()
		tween.tween_property(lever, ^"rotation:x", 0.5, 0.12)
		tween.tween_property(lever, ^"rotation:x", 0.0, 0.5)
		tween.tween_interval(2.5)
		tween.tween_callback(func() -> void: _busy = false))
