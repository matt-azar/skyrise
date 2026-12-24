class_name HauntedSleepClock
extends HauntedSleep
## The black mantel clock in Adelaide's room. It has to be wound, its hands can
## be turned, and it strikes the hours. The vigil runs it while she talks.

signal struck

const GROUP := &"haunted_sleep_clock"
const BETWEEN_STROKES := 1.25
const FACE := Vector3(0, 0.2, 0.082)

## What the hands show, in hours from 0 to 12.
var hour := 4.38
var going := false
## Somebody else moves the hands.
var held := false

var _long: Node3D
var _short: Node3D
var _station: PropStation
var _tick: AudioStreamPlayer3D
var _striking := false
var _last_notch := 0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	disc(DRAWN + "dial.png", 0.088, FACE)
	lathe([Vector2(0.088, 0), Vector2(0.1, 0.004), Vector2(0.1, 0.012), Vector2(0.09, 0.016), Vector2(0.086, 0.008)], FACE, "haunted_brass").rotation.x = PI / 2.0
	_short = _hand(0.045, 0.009, 0.004)
	_long = _hand(0.074, 0.006, 0.007)
	ball(0.006, FACE + Vector3(0, 0, 0.008), "haunted_brass")
	_station = station("Look to the clock", "", Vector3(0.36, 0.42, 0.2), Vector3(0, 0.2, 0), Vector3(0, 0.23, 0.46), Vector3(0, 0.18, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_say_hint)
	_tick = loop("loop_haunted_sleep_tick", FACE, -12.0, 10.0)
	tend(12.0)
	_show()


func capture() -> Variant:
	return {"hour": hour, "going": going}


func restore(state: Variant) -> void:
	hour = (state as Dictionary).hour
	_run((state as Dictionary).going)
	_show()


## Until the next hour. A clock right on the hour has all of it left.
func minutes_left() -> float:
	return (1.0 - fposmod(hour, 1.0)) * 60.0


func wind() -> void:
	sound(A + "wind", FACE, -8.0)
	_run(true)
	_say_hint()


func set_hour(now: float) -> void:
	hour = fposmod(now, 12.0)
	_show()


## Counts out the hour the hands are at, and then says so.
func strike() -> void:
	if _striking:
		return
	_striking = true
	var strokes := roundi(hour) % 12
	for i: int in 12 if strokes == 0 else strokes:
		sound(A + "strike", FACE, -2.0)
		if not await pause(BETWEEN_STROKES):
			return
	_striking = false
	struck.emit()


func _process(delta: float) -> void:
	var turn := _station.stick().x
	if turn != 0.0 and not held:
		set_hour(hour + turn * delta * 0.55)
		var notch := floori(hour * 12.0)
		if notch != _last_notch:
			_last_notch = notch
			sound(A + "hands", FACE, -18.0, randf_range(0.95, 1.05))
			_say_hint()
	elif going and not held:
		var before := hour
		set_hour(hour + delta / 3600.0)
		if floori(before) != floori(hour):
			strike()


func _run(now: bool) -> void:
	going = now
	if now and not _tick.playing:
		FloorManager.when_complete(_tick.play)
	elif not now:
		_tick.stop()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") or (event.is_action_pressed(&"fire") and not event.is_echo()):
		wind()


func _say_hint() -> void:
	if not going:
		_station.say_hint("It has stopped.     W winds it     A and D turn the hands")
	elif minutes_left() > HauntedVigil.NEAR:
		_station.say_hint("It is going.     A and D turn the hands     It is a long way to the hour")
	else:
		_station.say_hint("It is going, and nearly the hour.     Somebody ought to sit down")


func _hand(length: float, wide: float, out: float) -> Node3D:
	var hand := pivot(FACE + Vector3(0, 0, out))
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-wide / 3.0, -0.014), Vector2(wide / 3.0, -0.014), Vector2(wide / 2.0, length * 0.6), Vector2(0, length), Vector2(-wide / 2.0, length * 0.6)]), 0.0015, Blocks.material("#14100c r0.4")), Vector3.ZERO, hand)
	return hand


func _show() -> void:
	_long.rotation.z = -fposmod(hour, 1.0) * TAU
	_short.rotation.z = -hour / 12.0 * TAU
