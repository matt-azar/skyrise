class_name HotelLongClock
extends Prop
## A grandfather clock that has stopped. Wound, it goes, and strikes one more
## than it should.

## Where the model's hands point when not turned, in radians past twelve.
const HOUR_REST := deg_to_rad(311)
const MINUTE_REST := deg_to_rad(222)
const STOPPED_AT := 38220.0 # 10:37
const BETWEEN := 1.7

var wound := false

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D
var _busy := false
var _last_hour := -1


func _ready() -> void:
	remember()
	_hour = find_child("*HourHand*", true, false) as Node3D
	_minute = find_child("*MinuteHand*", true, false) as Node3D
	_tick = loop("loop_hotel_tick", Vector3(0, 1.4, 0.1), -9.0, 11.0)
	handle("Wind the clock", Vector3(0.44, 0.6, 0.08), Vector3(0, 1.55, 0.3), _wind)
	HotelPaper.every(self, 1.0, _look_after)
	_show(STOPPED_AT)


func capture() -> Variant:
	return wound


func restore(state: Variant) -> void:
	wound = bool(state)
	_look_after()


func strokes() -> int:
	return _hour_now() + 1


func _hour_now() -> int:
	var hour := int(_now() / 3600.0) % 12
	return 12 if hour == 0 else hour


func _now() -> float:
	var clock := Time.get_time_dict_from_system()
	return clock.hour * 3600.0 + clock.minute * 60.0 + clock.second


func _wind(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_wind", Vector3(0, 1.6, 0.2), -6.0)
	var from := _now() if wound else STOPPED_AT
	var goal := _now()
	if goal < from:
		goal += 43200.0
	wound = true
	var tween := create_tween()
	tween.tween_interval(2.0)
	tween.tween_method(_show, from, goal, 2.0 if goal - from > 60.0 else 0.1).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_look_after()
	await _strike()
	_busy = false


func _strike() -> void:
	_last_hour = _hour_now()
	for i: int in strokes():
		sound("hotel_strike", Vector3(0, 1.7, 0.1), -3.0)
		await get_tree().create_timer(BETWEEN, false).timeout


func _look_after() -> void:
	var near := wound and HotelPaper.is_near(self, 11.0)
	if near != _tick.playing:
		_tick.playing = near
	if not wound:
		return
	_show(_now())
	if _last_hour >= 0 and _last_hour != _hour_now() and not _busy:
		_strike()


func _show(seconds: float) -> void:
	if _hour != null and _minute != null:
		_hour.rotation.z = HOUR_REST - TAU * seconds / 43200.0
		_minute.rotation.z = MINUTE_REST - TAU * fmod(seconds, 3600.0) / 3600.0
