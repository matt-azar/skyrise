class_name HauntedTop
extends HauntedNursery
## A tin humming top. It slows and falls, as long as you watch it. Look away and
## it goes on.

const SECONDS := 13.0

var speed := 0.0

var _top: Node3D
var _hum: AudioStreamPlayer3D
var _lean := 0.42
var _around := 0.0


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	var bands: Array[String] = ["#7a2622 r0.3 m0.3", "#c8a04c r0.3 m0.4", "#24506a r0.3 m0.3"]
	lathe([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.008, 0.012), Vector2(0.03, 0.03)], Vector3.ZERO, "haunted_iron", _top)
	lathe([Vector2(0.03, 0.03), Vector2(0.055, 0.05), Vector2(0.062, 0.062)], Vector3.ZERO, bands[0], _top)
	lathe([Vector2(0.062, 0.062), Vector2(0.064, 0.07), Vector2(0.06, 0.08)], Vector3.ZERO, bands[1], _top)
	lathe([Vector2(0.06, 0.08), Vector2(0.045, 0.094), Vector2(0.02, 0.104), Vector2(0.006, 0.108)], Vector3.ZERO, bands[2], _top)
	lathe([Vector2(0.004, 0.106), Vector2(0.004, 0.15), Vector2(0.012, 0.156), Vector2(0.012, 0.166), Vector2(0, 0.17)], Vector3.ZERO, "haunted_wood", _top)
	for i: int in 6:
		var angle := TAU * i / 6.0
		ball(0.006, Vector3(cos(angle) * 0.061, 0.071, sin(angle) * 0.061), "#e8dcc0 r0.5", _top)
	fuse(_top)
	_hum = loop("loop_" + N + "hum", Vector3(0, 0.08, 0), -14.0, 9.0)
	handle("Spin the top", Vector3(0.17, 0.2, 0.17), Vector3(0, 0.09, 0), func(_by: Player) -> void: spin())
	_top.rotation = Vector3(0, 0.6, _lean * 2.6)
	_top.position = Vector3(0, 0.024, 0)
	set_process(false)


func spin() -> void:
	speed = 1.0
	sound("hotel_wind", Vector3.ZERO, -16.0, 1.6)
	if not _hum.playing:
		_hum.play()
	set_process(true)


func _process(delta: float) -> void:
	var player_near := away() < 9.0
	if is_watched(Vector3(0, 0.08, 0)) or not player_near:
		speed = maxf(speed - delta / SECONDS, 0.0)
	_around += delta * (3.0 + 5.0 * speed)
	var wobble := pow(1.0 - speed, 3.0) * _lean
	_top.position = Vector3(sin(_around * 0.23) * 0.02, 0.0, cos(_around * 0.19) * 0.02)
	_top.basis = Basis(Vector3(cos(_around), 0, sin(_around)), wobble) * Basis(Vector3.UP, fposmod(_around * 7.0, TAU))
	_hum.pitch_scale = 0.55 + 0.5 * speed
	_hum.volume_db = -14.0 - 16.0 * (1.0 - speed)
	if speed <= 0.0:
		_hum.stop()
		sound(N + "block", Vector3.ZERO, -12.0, 1.2)
		var over := create_tween().set_parallel()
		over.tween_property(_top, ^"rotation", Vector3(0, 0.6, _lean * 2.6), 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		over.tween_property(_top, ^"position", Vector3(0, 0.024, 0), 0.3)
		set_process(false)
