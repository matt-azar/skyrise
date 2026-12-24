extends Prop
## A shower over a tub, with a curtain on a rail and steam.

var running := false
var drawn := true

var _water: Node3D
var _hiss: AudioStreamPlayer3D
var _curtain: Node3D
var _tap: Interactable
var _pull: Interactable
var _steam: Array[MeshInstance3D] = []
var _heat := 0.0


func _ready() -> void:
	_water = pivot(Vector3(-0.55, 2.0, 0))
	for i: int in 22:
		var drop := cylinder(0.0025, 1.55, Vector3(0.10 * sin(i * 2.4) * sqrt(i / 22.0), -0.82, 0.10 * cos(i * 2.4) * sqrt(i / 22.0)), "#cfe8ee r0.05 a0.35", _water)
		drop.rotation = Vector3(0.05 * cos(i * 2.4), 0, -0.05 * sin(i * 2.4))
		drop.visibility_range_end = 8.0
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hiss = loop("loop_reststop_shower", Vector3(-0.5, 1.2, 0), -9.0, 9.0)
	_curtain = pivot(Vector3(0.75, 0, 0.36))
	var folds := PackedVector2Array()
	for i: int in 41:
		folds.append(Vector2(-i / 40.0, 0.022 * sin(i * 1.6)))
	for i: int in 41:
		folds.append(Vector2(-1.0 + i / 40.0, 0.022 * sin((40 - i) * 1.6) - 0.004))
	var cloth := part(Shapes.prism(folds, 1.6, Blocks.material("#2aa09c r0.6 a0.86")), Vector3(0, 1.12, 0), _curtain)
	cloth.rotation.x = PI / 2.0
	for i: int in 4:
		_steam.append(RestStop.add_halo(self, Vector3(-0.4 + i * 0.3, 1.2 + 0.25 * i, 0.4), 1.6, Color(0.5, 0.55, 0.56, 0.0)))
	_tap = handle("", Vector3(0.2, 0.3, 0.26), Vector3(-0.72, 0.95, 0), func(_player: Player) -> void:
		running = not running
		sound("reststop_toggle", Vector3(-0.7, 1, 0), -10.0, 0.7)
		_show())
	_pull = handle("", Vector3(0.24, 1.2, 0.1), Vector3(-0.2, 1.2, 0.38), func(_player: Player) -> void:
		drawn = not drawn
		sound("reststop_curtain", Vector3(0, 1.8, 0.36), -8.0)
		_show())
	_show()


func _show() -> void:
	_water.visible = running
	_tap.prompt = "Turn off the shower" if running else "Turn on the shower"
	_pull.prompt = "Open the curtain" if drawn else "Close the curtain"
	_pull.position.x = -0.35 if drawn else 0.55
	create_tween().tween_property(_curtain, "scale:x", 1.12 if drawn else 0.24, 0.5).set_trans(Tween.TRANS_SINE)
	if running:
		_hiss.play()
	else:
		_hiss.stop()


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 1.0 if running else 0.0, delta / (9.0 if running else 20.0))
	for i: int in _steam.size():
		var t := Time.get_ticks_msec() * 0.0002 + i * 1.7
		_steam[i].visible = _heat > 0.01
		_steam[i].position.y = 1.0 + 0.3 * i + 0.15 * sin(t)
		_steam[i].set_instance_shader_parameter(&"tint", Color(0.55, 0.6, 0.62, _heat * 0.10))
