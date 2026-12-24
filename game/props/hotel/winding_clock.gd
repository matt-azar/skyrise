class_name HotelWindingClock
extends HotelStory
## The clock on Mr. Oriel's bench, with its key. Winding it starts them all.
## In 2504 the same clock runs backward and has its numbers the other way round.

@export var backward := false

var _key: Node3D
var _hour: Node3D
var _minute: Node3D
var _handle: Interactable
var _busy := false
var _began := 0.0


func _ready() -> void:
	var side := -1.0 if backward else 1.0
	var face := pivot(Vector3(0, 0.155, 0.062))
	cylinder(0.082, 0.004, Vector3(0, 0, -0.001), "hotel_china", face).rotation.x = PI / 2.0
	for i: int in 12:
		var angle := TAU * i / 12.0 * side
		var number_ := words(str(12 if i == 0 else i), 0.019, Vector3(sin(angle) * 0.066, cos(angle) * 0.066, 0.0025), Color("2a2622"), "deco", face)
		number_.scale.x = side
	_hour = pivot(Vector3(0, 0, 0.004), face)
	box(Vector3(0.006, 0.04, 0.001), Vector3(0, 0.017, 0), "marble_black", _hour)
	_minute = pivot(Vector3(0, 0, 0.006), face)
	box(Vector3(0.004, 0.06, 0.001), Vector3(0, 0.026, 0), "marble_black", _minute)
	_key = pivot(Vector3(0.105, 0.09, 0))
	cylinder(0.004, 0.03, Vector3(0.01, 0, 0), "hotel_gold", _key).rotation.z = PI / 2.0
	rounded(Vector3(0.008, 0.035, 0.022), 0.003, Vector3(0.028, 0, 0), "hotel_gold", _key)
	_handle = handle("Wind the clock", Vector3(0.3, 0.29, 0.18), Vector3(0.02, 0.14, 0), func(_by: Player) -> void: _wind())
	_began = HotelOrielClocks.now()
	var timer := Timer.new()
	timer.wait_time = 0.25 if backward else 2.0
	timer.autostart = true
	timer.timeout.connect(_turn)
	add_child(timer)
	begin_story()
	_turn()


func _turn() -> void:
	if backward and not inside:
		return
	var time := HotelOrielClocks.now()
	if backward: # Ten times as fast, so it shows.
		time = _began - fmod(Time.get_ticks_msec() / 360000.0, 12.0)
	elif not _going():
		return
	var side := 1.0 if not backward else -1.0
	_hour.rotation.z = -TAU * fposmod(time / 12.0, 1.0) * side
	_minute.rotation.z = -TAU * fposmod(time, 1.0) * side


func _going() -> bool:
	var others := _others()
	return others == null or others.running


func _others() -> HotelOrielClocks:
	for other: Node in get_parent().get_children():
		if other is HotelOrielClocks:
			return other as HotelOrielClocks
	return null


func _wind() -> void:
	if _busy:
		return
	if backward:
		sound("hotel_wind", Vector3(0.1, 0.1, 0), -12.0, 0.8)
		create_tween().tween_property(_key, "rotation:x", TAU * 1.5, 1.4).as_relative()
		Captions.say(self, "It winds you up a little.")
		return
	_busy = true
	sound("hotel_wind", Vector3(0.1, 0.1, 0), -8.0)
	create_tween().tween_property(_key, "rotation:x", -TAU * 1.5, 1.4).as_relative()
	await pause(1.7)
	var others := _others()
	if others != null and not others.running:
		others.wind()
		Captions.say(self, "And they all go on.")
	else:
		Captions.say(self, "Fully wound.")
	_busy = false
