extends Prop
## The grandfather clock. It stands at 9:40. Wound, it goes back ten minutes,
## runs until it reaches 9:40 again, strikes once and stops.

const STOPPED := 580.0 # Minutes after twelve.
const WOUND := 570.0
const RUN_SECONDS := 48.0
const TICK := 0.8

var minutes := STOPPED
var is_running := false

var _hour: Node3D
var _minute: Node3D
var _pendulum: Node3D
var _handle: Interactable
var _swing := 0.0
var _beat := 0
var _tween: Tween


func _ready() -> void:
	var face := Vector3(0, 1.82, 0.322)
	_hour = pivot(face)
	_minute = pivot(face + Vector3(0, 0, 0.004))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.03), Vector2(0.006, -0.03), Vector2(0.013, 0.075), Vector2(0, 0.115), Vector2(-0.013, 0.075)]), 0.003, Blocks.material("#14100e r0.4")), Vector3.ZERO, _hour)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.004, -0.04), Vector2(0.004, -0.04), Vector2(0.008, 0.13), Vector2(0, 0.175), Vector2(-0.008, 0.13)]), 0.003, Blocks.material("#14100e r0.4")), Vector3.ZERO, _minute)
	cylinder(0.012, 0.014, face + Vector3(0, 0, 0.006), "pent_brass").rotation.x = PI / 2.0
	words("ALDINE", 0.022, face + Vector3(0, 0.055, -0.001), Color("3a2c18"), "deco")
	_pendulum = pivot(Vector3(0, 1.46, 0.14))
	box(Vector3(0.012, 0.72, 0.004), Vector3(0, -0.36, 0), "pent_brass", _pendulum)
	cylinder(0.075, 0.018, Vector3(0, -0.7, 0), "pent_brass", _pendulum).rotation.x = PI / 2.0
	for i: int in 3:
		cylinder(0.055 - i * 0.017, 0.022 + i * 0.006, Vector3(0, -0.7, 0), "pent_walnut" if i % 2 == 0 else "pent_brass", _pendulum).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]: # The weights.
		cylinder(0.022, 0.17, Vector3(side * 0.1, 1.0 + side * 0.05, 0.1), "pent_brass")
		tube([Vector3(side * 0.1, 1.08 + side * 0.05, 0.1), Vector3(side * 0.1, 1.47, 0.1)], 0.002, "pent_brass")
	_handle = handle("Wind the clock", Vector3(0.5, 0.56, 0.14), Vector3(0, 1.82, 0.36), _wind)
	set_process(false)
	_show()


func _wind(_player: Player) -> void:
	if is_running or (_tween != null and _tween.is_running()):
		return
	_handle.enabled = false
	sound("penthouse_clock_wind", Vector3(0, 1.8, 0.3), -4.0)
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void:
		minutes = now
		_show(), STOPPED, WOUND, 1.5)
	_tween.tween_callback(func() -> void:
		is_running = true
		_swing = 0.0
		_beat = 0
		set_process(true))


func _process(delta: float) -> void:
	_swing += delta
	minutes = minf(WOUND + (STOPPED - WOUND) * _swing / RUN_SECONDS, STOPPED)
	var beat := floori(_swing / TICK)
	if beat != _beat:
		_beat = beat
		sound("penthouse_clock_tick", Vector3(0, 1.6, 0.2), -6.0, 1.0 if beat % 2 == 0 else 0.93)
	_show()
	if minutes >= STOPPED:
		is_running = false
		_handle.enabled = true
		set_process(false)
		sound("penthouse_clock_strike", Vector3(0, 1.6, 0.2), -2.0)
		create_tween().tween_property(_pendulum, ^"rotation:z", 0.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show() -> void:
	_minute.rotation.z = -TAU * fmod(minutes, 60.0) / 60.0
	_hour.rotation.z = -TAU * minutes / 720.0
	if is_running:
		var run := minf(_swing / 3.0, 1.0)
		_pendulum.rotation.z = sin(_swing / TICK * PI) * 0.075 * run
