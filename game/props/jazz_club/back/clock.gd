extends LullBackProp
## The tall clock the band sets its watches by. Wound, it ticks a few times and stops.

const HOUR_REST := deg_to_rad(311) # Where the model's hands point when not turned.
const MINUTE_REST := deg_to_rad(222)
const TIME := 6420.0 # 1:47

var _hour: Node3D
var _minute: Node3D
var _busy := false


func _ready() -> void:
	_hour = find_child("*HourHand*", true, false) as Node3D
	_minute = find_child("*MinuteHand*", true, false) as Node3D
	_show(TIME)
	handle("Wind the clock", Vector3(0.44, 0.56, 0.1), Vector3(0, 1.75, 0.3), func(_player: Player) -> void: _wind())
	look("Look in the case", Vector3(0.4, 0.8, 0.1), Vector3(0, 0.95, 0.27), ["A card inside says, “Please set your watch by this clock. G. Lull.”"])


func _wind() -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_wind", Vector3(0, 1.7, 0.2), -8.0)
	await after(1.8)
	var tween := create_tween()
	for i: int in 6:
		tween.tween_callback(func() -> void: sound("clock_tick", Vector3(0, 1.7, 0.1), 0.0, 0.8))
		tween.tween_interval(1.0)
	await tween.finished
	_busy = false


func _show(seconds: float) -> void:
	if _hour != null and _minute != null:
		_hour.rotation.z = HOUR_REST - TAU * seconds / 43200.0
		_minute.rotation.z = MINUTE_REST - TAU * fmod(seconds, 3600.0) / 3600.0
