extends PenthouseRoom
## A jewelry box. While its lid is up, a dancer turns to a small waltz.

const RUNS := 41.5 # Three times through before the spring runs down.

var _dancer: Node3D
var _tune: AudioStreamPlayer3D
var _left := 0.0
var _speed := 0.0


func _ready() -> void:
	remember()
	var lid := pivot(Vector3(0, 0.1, -0.07))
	rounded(Vector3(0.24, 0.018, 0.16), 0.006, Vector3(0, 0.009, 0.08), "pent_walnut", lid)
	rounded(Vector3(0.18, 0.012, 0.11), 0.004, Vector3(0, 0.022, 0.08), "pent_walnut", lid)
	rounded(Vector3(0.12, 0.01, 0.07), 0.004, Vector3(0, 0.032, 0.08), "pent_brass", lid)
	box(Vector3(0.21, 0.002, 0.13), Vector3(0, -0.001, 0.08), "#8d928f r0.12 m1", lid)
	rounded(Vector3(0.03, 0.014, 0.01), 0.004, Vector3(0, 0.004, 0.163), "pent_brass", lid)
	merge_parts(lid)
	_dancer = pivot(Vector3(0.0, 0.072, -0.02))
	var figure := "#e9dfc8 r0.35"
	cylinder(0.02, 0.004, Vector3(0, 0.002, 0), "pent_brass", _dancer)
	tube([Vector3(0, 0, 0), Vector3(0.001, 0.03, 0), Vector3(0, 0.052, 0)], 0.0022, figure, _dancer) # On one toe.
	tube([Vector3(0, 0.05, 0), Vector3(0.012, 0.04, -0.012), Vector3(0.004, 0.028, -0.008)], 0.002, figure, _dancer)
	part(folded([Vector2(0.027, 0.046), Vector2(0.018, 0.053), Vector2(0.006, 0.058)], Vector2.ONE, 9, 0.12, cloth("pent_rust")), Vector3.ZERO, _dancer)
	lathe([Vector2(0.0055, 0.056), Vector2(0.0045, 0.064), Vector2(0.007, 0.074), Vector2(0.002, 0.079), Vector2(0.002, 0.083)], Vector3.ZERO, "pent_rust", _dancer)
	ball(0.0052, Vector3(0, 0.088, 0), figure, _dancer)
	ball(0.0028, Vector3(0, 0.094, -0.002), "#2a1c14 r0.5", _dancer)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.006, 0.075, 0), Vector3(side * 0.015, 0.086, 0.004), Vector3(side * 0.004, 0.1, 0.002)], 0.0014, figure, _dancer)
	merge_parts(_dancer)
	_tune = loop("loop_" + S + "music_box", Vector3(0, 0.08, 0), -9.0, 13.0)
	var one := Moving.new()
	one.node = lid
	one.property = ^"rotation:x"
	one.open_at = -1.75
	one.title = "the jewelry box"
	one.open_sound = S + "piece_up"
	one.shut_sound = S + "card_slide"
	one.handle = handle("", Vector3(0.28, 0.18, 0.2), Vector3(0, 0.08, 0), func(_player: Player) -> void: move(one, not one.is_open))
	one.changed = func(now: bool, instant: bool) -> void:
		_dancer.visible = now
		if now and not instant:
			_left = RUNS
			_speed = 1.0
			_tune.play()
			fact("music_box")
		elif not now:
			_tune.stop()
			_speed = 0.0
		set_process(_speed > 0.0)
	moving.append(one)
	move(one, false, true)


func _process(delta: float) -> void:
	_left -= delta
	_speed = clampf(_left / 6.0, 0.0, 1.0)
	_dancer.rotation.y += delta * 1.9 * _speed
	_tune.pitch_scale = lerpf(0.72, 1.0, _speed)
	if _left <= 0.0:
		_tune.stop()
		set_process(false)
		if near(4.0):
			Captions.say(self, "It stops one note short. It always does.")
