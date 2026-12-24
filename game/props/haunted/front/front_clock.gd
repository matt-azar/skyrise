class_name HauntedFrontClock
extends Prop
## A tall clock that runs backward. Wound, it strikes thirteen, and at the
## last stroke the whole hall holds its breath. Tells the house "clock".

const HOUR_REST := deg_to_rad(311)
const MINUTE_REST := deg_to_rad(222)
const STROKES := 13

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D
var _time := 0.0
var _rush := 1.0
var _busy := false
var _voice: Voice


func _ready() -> void:
	_hour = find_child("*HourHand*", true, false) as Node3D
	_minute = find_child("*MinuteHand*", true, false) as Node3D
	_tick = loop("loop_hotel_tick", Vector3(0, 1.4, 0.1), -13.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 3.6, 0.5), -3.0)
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
		Sounds.play(self, "haunted_front_thirteen", Vector3(0, 1.5, 0.2), -2.0))
	tween.tween_interval(14.9)
	tween.tween_callback(func() -> void:
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 11.0, 5.0)
			house.tell(&"clock", {"strokes": STROKES}))
	tween.tween_interval(3.2)
	tween.tween_callback(func() -> void:
		_busy = false
		var house := HauntedHouse.of(self)
		if house == null or not house.is_at_peace():
			_voice.speak("haunted_front/late"))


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
