extends Prop
## Warm air for as long as it feels like.

var _air: AudioStreamPlayer3D


func _ready() -> void:
	_air = loop("loop_dryer", Vector3(0, 0, 0.1), -6.0)
	handle("Dry your hands", Vector3(0.34, 0.34, 0.2), Vector3(0, 0.12, 0.1), func(_player: Player) -> void:
		if _air.playing:
			return
		_air.play()
		await get_tree().create_timer(6.0, false).timeout
		_air.stop())
