extends Prop
## One clock from the row on the wall. Most keep the real time of their city.
## HERE is always a little wrong, and the one with no name stopped long ago.

enum Kind {CITY, HERE, NAMELESS}

const DAY := 86400.0
const RUNS_FOR := 26.0

## Which clock of "clocks" in the data, from 0. 90 is HERE and 91 the nameless one.
@export var place := 0

var kind := Kind.CITY
## Seconds away from the right time.
var wrong := 0.0
## Seconds that the nameless clock still has in it.
var wound := 0.0

var _drift := -0.03
var _shown := 0.0
var _station: PropStation
var _hands: Array[Node3D] = []
var _plate: Label3D
var _tick: Timer
var _loop: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	kind = Kind.HERE if place == 90 else Kind.NAMELESS if place == 91 else Kind.CITY
	for i: int in 12:
		var way := TAU * i / 12.0
		var mark := box(Vector3(0.008 if i % 3 else 0.014, 0.022, 0.002), Vector3(sin(way), cos(way), 0) * 0.128 + Vector3(0, 0, 0.034), "#2a2018 r0.6")
		mark.rotation.z = -way
	for shape: Array in [[0.012, 0.078, "#2a2018 r0.5"], [0.008, 0.115, "#2a2018 r0.5"], [0.003, 0.125, "#b8532a r0.4"]]:
		var hand := pivot(Vector3(0, 0, 0.037 + _hands.size() * 0.003))
		box(Vector3(shape[0], shape[1] + 0.02, 0.002), Vector3(0, shape[1] / 2.0 - 0.01, 0), shape[2], hand)
		_hands.append(hand)
	cylinder(0.007, 0.012, Vector3(0, 0, 0.044), "chrome").rotation.x = PI / 2.0
	_plate = words(name_of(), 0.03, Vector3(0, -0.2075, 0.0345), Color("f0dca8"), "sign")
	var hint := "[A] [D]  Turn the hands      [Space]  Wind it"
	_station = station("Set the clock" if kind != Kind.NAMELESS else "Look at the stopped clock", hint,
			Vector3(0.38, 0.5, 0.1), Vector3(0, -0.04, 0.05), Vector3(0, -0.03, 0.62), Vector3(0, -0.03, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(_put_right)
	_loop = loop("loop_radio_clock", Vector3.ZERO, -16.0, 5.0)
	_tick = Timer.new()
	add_child(_tick)
	_tick.timeout.connect(_on_tick)
	_tick.start(1.0)
	if kind == Kind.HERE:
		wrong = -247.0
		_loop.play()
	elif kind == Kind.NAMELESS:
		wrong = 0.0
	_show()
	set_process(false)


func name_of() -> String:
	return "HERE" if kind == Kind.HERE else "" if kind == Kind.NAMELESS else String(RadioNews.data().clocks[place][0])


## Seconds since midnight that the hands show.
func showing() -> float:
	return fposmod(_shown, DAY)


## Seconds since midnight in this clock's city, right now.
func right_time(unix := Time.get_unix_time_from_system()) -> float:
	var zone: Array = RadioNews.data().clocks[place if kind == Kind.CITY else 1]
	return fposmod(unix + (float(zone[1]) + (1.0 if is_summer(zone[2], unix) else 0.0)) * 3600.0, DAY)


## Summer time in the United States or Europe, close enough for a wall.
static func is_summer(rule: String, unix: float) -> bool:
	if rule.is_empty():
		return false
	var year := int(Time.get_datetime_dict_from_unix_time(int(unix)).year)
	if rule == "us":
		return unix >= _sunday(year, 3, 8) + 7 * 3600 and unix < _sunday(year, 11, 1) + 6 * 3600
	return unix >= _sunday(year, 3, 25) + 3600 and unix < _sunday(year, 10, 25) + 3600


## The first Sunday on or after a day.
static func _sunday(year: int, month: int, day: int) -> float:
	var start := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0})
	return start + (7 - int(Time.get_datetime_dict_from_unix_time(start).weekday)) % 7 * 86400.0


func capture() -> Variant:
	return {"wrong": wrong if kind != Kind.CITY else 0.0, "drift": _drift}


func restore(state: Variant) -> void:
	wrong = float(state.wrong)
	_drift = float(state.drift)
	_show()


func wind() -> void:
	sound("radio_clock_wind", Vector3.ZERO, -8.0)
	match kind:
		Kind.CITY:
			Captions.say(self, "It was right already.")
		Kind.HERE:
			_drift = -_drift
			Captions.say(self, "Now it is wrong the other way.")
		Kind.NAMELESS:
			wound = RUNS_FOR
			_loop.play()
			_plate.text = "IVY"
			_plate.modulate.a = 0.0
			create_tween().tween_property(_plate, "modulate:a", 0.8, 6.0).set_delay(3.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		wind()


func _process(delta: float) -> void:
	var turn := _station.stick().x
	if turn != 0.0:
		wrong += turn * delta * 1500.0
		_show()


## City clocks go back to the right time when nobody is holding them.
func _put_right() -> void:
	set_process(false)
	if kind == Kind.CITY and wrong != 0.0 and is_inside_tree():
		var tween := create_tween()
		tween.tween_method(func(left: float) -> void:
			wrong = left
			_show(), wrong, 0.0, 2.5).set_trans(Tween.TRANS_CUBIC).set_delay(1.0)


func _on_tick() -> void:
	if kind == Kind.HERE:
		wrong += _drift
		if randi() % 23 == 0: # It reconsiders.
			wrong += 2.0 * signf(_drift)
	elif kind == Kind.NAMELESS:
		if wound <= 0.0:
			return
		wound -= 1.0
		wrong += 1.0
		if wound <= 0.0:
			_run_down()
	_show()


func _run_down() -> void:
	_loop.stop()
	create_tween().tween_property(_plate, "modulate:a", 0.0, 2.0)
	var tween := create_tween()
	tween.tween_method(func(left: float) -> void:
		wrong = left
		_show(), wrong, 0.0, 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _show() -> void:
	if kind == Kind.NAMELESS:
		var stopped: Array = RadioNews.data().stopped_at
		_shown = float(stopped[0]) * 3600.0 + float(stopped[1]) * 60.0 + wrong
	else:
		_shown = right_time() + wrong
	var now := showing()
	_hands[0].rotation.z = -now / 43200.0 * TAU
	_hands[1].rotation.z = -now / 3600.0 * TAU
	_hands[2].rotation.z = -floorf(now) / 60.0 * TAU
