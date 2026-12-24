class_name HauntedStudyClock
extends Prop
## The library's long clock. It stopped at ten past four in 1931. Wound, it
## strikes thirteen, and after that keeps real time.

const MODEL := "res://art/models/vintage_grandfather_clock_01/vintage_grandfather_clock_01.gltf"
const LIFT := 0.12
const STOPPED := 4.0 + 10.0 / 60.0

var is_wound := false

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D
var _striking := false
var _last_hour := -1


func _ready() -> void:
	remember()
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.position.y = LIFT
	add_child(model)
	Blocks.light_from_probes(model)
	_hour = model.find_child("*HourHand", true, false) as Node3D
	_minute = model.find_child("*MinuteHand", true, false) as Node3D
	handle("Wind the clock", Vector3(0.5, 0.75, 0.2), Vector3(0, 1.6, 0.24), func(_player: Player) -> void: wind())
	_tick = loop("loop_hotel_tick", Vector3(0, 1.2, 0.2), -8.0, 9.0)
	_set_hands(STOPPED)
	var timer := Timer.new()
	timer.wait_time = 2.0
	timer.autostart = true
	timer.timeout.connect(_keep_time)
	add_child(timer)


func capture() -> Variant:
	return is_wound


func restore(state: Variant) -> void:
	is_wound = bool(state)
	if is_wound:
		_tick.play()
		_keep_time()


func wind() -> void:
	if _striking:
		return
	sound("penthouse_clock_wind", Vector3(0, 1.5, 0.2), -4.0)
	if is_wound:
		Captions.say(self, "Fully wound. It says so itself, every second.")
		return
	_striking = true
	is_wound = true
	fact("haunted_study_clock")
	HauntedStudy.tell(self, &"library_clock")
	await get_tree().create_timer(1.8, false).timeout
	if not is_inside_tree():
		return
	_tick.play()
	_keep_time()
	await _strike(13)
	if is_inside_tree():
		_striking = false
		Captions.say(self, "Thirteen. It has some catching up to do.")


func _strike(times: int) -> void:
	for i: int in times:
		await get_tree().create_timer(1.25, false).timeout
		if not is_inside_tree():
			return
		sound("penthouse_clock_strike", Vector3(0, 1.7, 0.1), -7.0, 0.78)
	var house := HauntedHouse.of(self)
	if house != null and times == 13:
		house.gutter(global_position + Vector3.UP, 9.0, 2.2)


func _keep_time() -> void:
	if not is_wound:
		return
	var now := Time.get_time_dict_from_system()
	_set_hands(now.hour + now.minute / 60.0)
	if _last_hour >= 0 and now.hour != _last_hour and not _striking and HauntedStudy.is_near(self, 14.0):
		_strike(12 if int(now.hour) % 12 == 0 else int(now.hour) % 12)
	_last_hour = now.hour


func _set_hands(time: float) -> void:
	_hour.rotation.z = -TAU * fposmod(time / 12.0, 1.0)
	_minute.rotation.z = -TAU * fposmod(time, 1.0)
