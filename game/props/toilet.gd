extends Prop
## It flushes.

var _water: MeshInstance3D
var _busy := false


func _ready() -> void:
	_water = cylinder(0.12, 0.004, Vector3(0, 0.3, 0.14), "#a8d4e0 r0.03")
	handle("Flush", Vector3(0.44, 0.6, 0.3), Vector3(0, 0.72, -0.2), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("flush", Vector3(0, 0.4, 0), -6.0)
		var tween := create_tween()
		tween.tween_property(_water, "position:y", 0.2, 1.2)
		tween.tween_interval(1.4)
		tween.tween_property(_water, "position:y", 0.3, 1.8)
		tween.tween_callback(func() -> void: _busy = false))
