class_name HauntedFrontClock
extends Prop
## A tall clock that runs backward. Wound, it strikes thirteen.

const HOUR_REST := deg_to_rad(311)
const MINUTE_REST := deg_to_rad(222)

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D
var _time := 0.0
var _rush := 1.0
var _busy := false


func _ready() -> void:
	_hour = find_child("*HourHand*", true, false) as Node3D
	_minute = find_child("*MinuteHand*", true, false) as Node3D
	_tick = loop("loop_hotel_tick", Vector3(0, 1.4, 0.1), -13.0, 8.0)
	handle("Wind the clock", Vector3(0.44, 0.7, 0.1), Vector3(0, 1.55, 0.28), wind)
	_time = 37640.0


func wind(_by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	fact("haunted_front_clock")
	sound("hotel_wind", Vector3(0, 1.6, 0.2), -6.0)
	var tween := create_tween()
	tween.tween_property(self, ^"_rush", 900.0, 1.2)
	tween.tween_property(self, ^"_rush", 1.0, 1.2)
	tween.tween_callback(func() -> void:
		Sounds.play(self, "haunted_front_thirteen", Vector3(0, 1.5, 0.2), -6.0))
	tween.tween_interval(18.1)
	tween.tween_callback(func() -> void: _busy = false)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 12.0:
		if _tick.playing:
			_tick.stop()
		return
	if not _tick.playing:
		_tick.play()
	_time = fposmod(_time - delta * _rush, 43200.0)
	# A quarter of a second a beat looks like clockwork, not a slide.
	var shown := floorf(_time * 2.0) / 2.0
	_minute.rotation.z = -shown / 3600.0 * TAU + MINUTE_REST
	_hour.rotation.z = -shown / 43200.0 * TAU + HOUR_REST
