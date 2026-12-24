class_name MoonSuitsScale
extends MoonSuitsProp
## Steps weigh a sixth of what they do at home. The needle rides a spring, so it swings
## when somebody hops on.

const HOME := 174.0 # Pounds, on the Earth.
const FULL := 60.0 # At the end of the dial.

var pounds := 0.0

var _speed := 0.0
var _needle: Node3D
var _home: Label3D
var _player: Player
var _was_falling := 0.0


func _ready() -> void:
	_needle = needle(Vector3(0, 1.38, 0.13), 0.19, "LB")
	for i: int in 7:
		var a := deg_to_rad(SWEEP / 2.0 - SWEEP * i / 6.0)
		sign_words(str(i * 10), 0.028, Vector3(-sin(a) * 0.125, 1.38 + cos(a) * 0.125, 0.139))
	rounded(Vector3(0.42, 0.13, 0.03), 0.008, Vector3(0, 1.06, 0.135), SAGE_DARK)
	sign_words("AT HOME", 0.022, Vector3(0, 1.10, 0.152), PALE)
	_home = sign_words("- - -", 0.05, Vector3(0, 1.045, 0.152), Color("f0a070"))
	tape("YOU HAVE NOT LOST WEIGHT", 0.018, Vector3(0, 1.655, 0.12))
	var top := Area3D.new()
	top.position = Vector3(0, 0.3, 0.42)
	top.collision_layer = 0
	top.collision_mask = 4
	add_child(top)
	Blocks.add_shape(top, "Shape", Vector3(0.5, 0.5, 0.5), Vector3.ZERO)
	top.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_player = body
			set_physics_process(true))
	top.body_exited.connect(func(body: Node3D) -> void:
		if body == _player:
			_player = null)
	set_physics_process(false)


func weight() -> float:
	if _player == null:
		return 0.0
	var held := Hands.carried(self)
	return (HOME + (held.mass * 2.2 if held != null else 0.0)) / 6.0


func _physics_process(delta: float) -> void:
	var load_now := weight() if _player != null and _player.is_on_floor() else 0.0
	if _player != null:
		if _player.is_on_floor() and _was_falling > 0.4:
			_speed += _was_falling * 90.0
			sound("moon_suits_spring", Vector3(0, 0.2, 0.4), -10.0)
		_was_falling = 0.0 if _player.is_on_floor() else -_player.velocity.y
	_speed += ((load_now - pounds) * 95.0 - _speed * 4.2) * delta
	pounds += _speed * delta
	if pounds < 0.0:
		pounds = 0.0
		_speed = absf(_speed) * 0.2
	point(_needle, pounds / FULL)
	_home.text = "%d LB" % roundi(pounds * 6.0) if pounds > 1.0 else "- - -"
	if _player == null and pounds < 0.05 and absf(_speed) < 0.1:
		set_physics_process(false)
