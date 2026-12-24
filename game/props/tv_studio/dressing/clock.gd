extends Prop
## A wall clock at one minute to six. The second hand climbs to the top and falls
## back. Setting it by hand does not last.

var _minute: Node3D
var _hour: Node3D
var _second: Node3D
var _last := -1
var _busy := false


func _ready() -> void:
	for i: int in 12:
		var ray := pivot(Vector3.ZERO)
		ray.rotation.z = -TAU * i / 12.0
		var spoke := rounded(Vector3(0.014, 0.13 if i % 3 == 0 else 0.08, 0.012), 0.005, Vector3(0, 0.21 if i % 3 == 0 else 0.19, 0.01), "#b08a45 r0.3 m1", ray)
		spoke.name = "Ray"
		ball(0.013, Vector3(0, 0.285 if i % 3 == 0 else 0.24, 0.01), ["#c9652a r0.4", "#c79a3a r0.4", "#2f6f73 r0.4"][i % 3], ray)
		box(Vector3(0.005, 0.02, 0.002), Vector3(0, 0.125, 0.0265), "#14213d r0.5", ray)
	for ring: Array in [[0.155, 0.03, "wood"], [0.142, 0.036, "#e2d8c2 r0.5"]]:
		cylinder(ring[0], ring[1], Vector3(0, 0, 0.008), ring[2]).rotation.x = PI / 2.0
	TvWeld.all(self)
	_hour = _hand(0.075, 0.009, 0.029, "#14213d r0.4")
	_minute = _hand(0.112, 0.006, 0.032, "#14213d r0.4")
	_second = _hand(0.118, 0.002, 0.035, "#c9652a r0.4")
	cylinder(0.008, 0.012, Vector3(0, 0, 0.034), "#b08a45 r0.3 m1").rotation.x = PI / 2.0
	_show_time(359.0)
	handle("Set the clock", Vector3(0.36, 0.36, 0.08), Vector3(0, 0, 0.03), _on_used)


func _hand(long: float, wide: float, out: float, tint: String) -> Node3D:
	var turn := pivot(Vector3(0, 0, out))
	rounded(Vector3(wide, long, 0.002), 0.0008, Vector3(0, long * 0.42, 0), tint, turn)
	return turn


## Minutes past noon.
func _show_time(minutes: float) -> void:
	_minute.rotation.z = -TAU * fmod(minutes, 60.0) / 60.0
	_hour.rotation.z = -TAU * minutes / 720.0


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("tv_makeup_ratchet", Vector3.ZERO, -14.0, 1.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(_show_time, 359.0, 360.0, 0.7)
	tween.tween_interval(2.5)
	tween.tween_method(_show_time, 360.0, 359.0, 0.12)
	tween.tween_callback(func() -> void:
		sound("tv_foley_tick", Vector3.ZERO, -10.0)
		_busy = false)


func _process(_delta: float) -> void:
	var second := int(Time.get_ticks_msec() / 1000.0) % 15
	if second != _last:
		_last = second
		# It never quite gets past the top.
		_second.rotation.z = -TAU * (45.0 + second) / 60.0
