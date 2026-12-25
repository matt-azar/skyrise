extends Prop
## A column radiator under a window, with a valve that sets the pipes talking.

var _wheel: Node3D
var _hiss: AudioStreamPlayer3D
var _open := false


func _ready() -> void:
	_wheel = pivot(Vector3(0.78, 0.15, 0))
	part(Ironwork.join([[Ironwork.spun([Vector2(0.018, 0), Vector2(0.034, 0.004), Vector2(0.036, 0.014), Vector2(0.012, 0.018)] as Array[Vector2], "#5a3a22 r0.6", 10), Vector3.ZERO], [Ironwork.box(Vector3(0.05, 0.006, 0.01), 0.0, "#c39a4a r0.4 m0.8"), Vector3(0, 0.018, 0)]] as Array[Array], "lib_hall_valve"), Vector3.ZERO, _wheel)
	handle("Turn the valve", Vector3(0.2, 0.34, 0.24), Vector3(0.78, 0.16, 0), func(_player: Player) -> void: _turn())


func _turn() -> void:
	_open = not _open
	create_tween().tween_property(_wheel, "rotation:y", 2.4 if _open else 0.0, 0.5)
	sound("lib_hall_valve", _wheel.position, -10.0, 1.0 if _open else 0.9)
	if not _open:
		_hiss.stop()
		return
	if _hiss == null:
		_hiss = loop("loop_lib_hall_radiator", Vector3(0, 0.4, 0), -20.0, 6.0)
	_hiss.play()
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree() and _open:
		sound("lib_hall_knock", Vector3(-0.5, 0.2, 0), -9.0, randf_range(0.9, 1.1))
