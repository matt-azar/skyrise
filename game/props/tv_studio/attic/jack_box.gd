extends Prop
## A jack-in-the-box. The jack is the station's evening star. It takes a few
## turns of the crank, and it never minds being put back.

var is_out := false

var _turns := 0
var _lid: Node3D
var _crank: Node3D
var _star: Node3D
var _spring: Node3D
var _handle: Interactable
var _bounce := 0.0
var _high := 0.0


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.222, -0.11))
	rounded(Vector3(0.24, 0.018, 0.24), 0.006, Vector3(0, 0.009, 0.11), AtticKit.TEAL, _lid)
	part(Shapes.prism(PackedVector2Array(AtticKit.star(0.07)), 0.004, Blocks.material(AtticKit.ORANGE)), Vector3(0, 0.0195, 0.11), _lid).rotation.x = -PI / 2.0
	_crank = pivot(Vector3(0.12, 0.12, 0))
	cylinder(0.009, 0.03, Vector3(0.014, 0, 0), AtticKit.BRASS, _crank).rotation.z = PI / 2.0
	box(Vector3(0.007, 0.07, 0.014), Vector3(0.03, 0.03, 0), AtticKit.BRASS, _crank)
	cylinder(0.011, 0.035, Vector3(0.05, 0.06, 0), "#c9652a r0.4", _crank).rotation.z = PI / 2.0
	_spring = pivot(Vector3(0, 0.03, 0))
	var coil: Array[Vector3] = []
	for i: int in 64:
		coil.append(Vector3(cos(i * 0.6) * 0.045, i * 0.0052, sin(i * 0.6) * 0.045))
	tube(coil, 0.005, "#c79a3a r0.6", _spring)
	_star = pivot(Vector3.ZERO)
	part(Shapes.prism(PackedVector2Array(AtticKit.star(0.105, 5, 0.55)), 0.05, Blocks.material("#e07a2c r0.8")), Vector3.ZERO, _star)
	AtticKit.lathe(_star, [Vector2(0.03, -0.075), Vector2(0.085, -0.062), Vector2(0.05, -0.05)], Vector3(0, -0.015, 0), "#e2d8c2 r0.9")
	for side: float in [-1.0, 1.0]:
		AtticKit.ball(_star, Vector3(0.022, 0.028, 0.012), Vector3(side * 0.026, 0.014, 0.026), "#14213d r0.2", Vector3.ZERO, 10)
		AtticKit.ball(_star, Vector3(0.02, 0.012, 0.006), Vector3(side * 0.046, -0.012, 0.025), "#c9502a r0.9", Vector3.ZERO, 10)
	tube([Vector3(-0.022, -0.016, 0.027), Vector3(0, -0.027, 0.028), Vector3(0.022, -0.016, 0.027)] as Array[Vector3], 0.003, "#14213d r0.4", _star)
	_handle = handle("Turn the crank", Vector3(0.3, 0.34, 0.28), Vector3(0.02, 0.17, 0), func(_by: Player) -> void: _use())
	_pose()


func capture() -> Variant:
	return is_out


func restore(state: Variant) -> void:
	is_out = bool(state)
	_high = 1.0 if is_out else 0.0
	_pose()


func _use() -> void:
	if is_out:
		is_out = false
		_turns = 0
		sound("tv_attic_box_shut", Vector3.UP * 0.2, -6.0)
		create_tween().tween_property(self, "_high", 0.0, 0.25)
	else:
		_turns += 1
		for i: int in 3:
			get_tree().create_timer(i * 0.2, false).timeout.connect(func() -> void:
				sound("tv_attic_music_note", Vector3.UP * 0.2, -8.0, pow(2.0, [0, 4, 7, 12][(_turns + i) % 4] / 12.0)))
		create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x - TAU * 0.75, 0.6)
		if _turns >= 4 or (_turns >= 2 and randf() < 0.4):
			is_out = true
			_handle.enabled = false
			get_tree().create_timer(0.75, false).timeout.connect(func() -> void:
				sound("tv_attic_boing", Vector3.UP * 0.3, -6.0)
				_bounce = 1.0
				_handle.enabled = true
				_pose()
				create_tween().tween_property(self, "_high", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	_pose()


func _process(delta: float) -> void:
	if _bounce <= 0.001 and is_equal_approx(_high, 1.0 if is_out else 0.0):
		return
	_bounce = lerpf(_bounce, 0.0, 1.0 - exp(-1.3 * delta))
	_pose()


func _pose() -> void:
	_handle.prompt = "Push the star back in" if is_out and _handle.enabled else "Turn the crank"
	_lid.rotation.x = -_high * 2.0
	_spring.scale.y = 0.2 + _high * 0.85
	var sway := sin(Time.get_ticks_msec() / 1000.0 * 11.0) * 0.35 * _bounce
	_spring.rotation.z = sway * 0.5
	_star.position = Vector3(-sin(sway * 0.5) * 0.3 * _high, 0.115 + _high * 0.31, 0)
	_star.rotation.z = sway
	_star.scale = Vector3.ONE * (0.8 + 0.2 * _high)
