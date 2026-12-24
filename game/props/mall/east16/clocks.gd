extends Prop
## Every clock in the shop. The tall one in the middle is the master: turn its
## hands and the others hurry after it, the nearest first. One runs backward.

signal struck(hours: int)

const Stock := preload("res://game/props/mall/east16/stock.gd")
const HALF_DAY := 43200.0
const SEEN_FROM := 15.0
const HINT := "[A] [D]  Turn the hands     [W]  Put it right     [E]  Strike the hour"
const STRIKES: Array[String] = ["mall_strike_0", "mall_strike_1", "mall_strike_2", "mall_strike_3"]

## Each is {"at": [x, y, z], "r": radius, "face", "yaw", "hands": color, and
## "late" seconds, "utc" hours or "back"}. The first two are the master's faces.
@export var clocks: Array = []
@export var master := Vector3(0, 0, 0)
@export var eye := Vector3(-0.9, 1.95, 0)

## Seconds the shop is ahead of the real time.
var ahead := 0.0
var striking := false
## True while every clock holds its breath.
var hushed := false

var _hands: MultiMesh
var _shown: Array[float] = []
var _seats: Array[Transform3D] = []
var _pace: Array[float] = []
var _turning := 0.0
var _last_second := -1
var _last_hour := -1
var _settled := false
var _meeting := 0.0 # The time the backward clock turned around at.
var _station: PropStation
var _ticks: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	remember()
	add_to_group(&"mall_clocks")
	var faces := Stock.new("clocks")
	var bars: Array[Transform3D] = []
	var colors: Array[Color] = []
	_meeting = _real()
	for clock: Dictionary in clocks:
		var at := Vector3(clock.at[0], clock.at[1], clock.at[2])
		var turn := Basis(Vector3.UP, deg_to_rad(clock.yaw))
		var radius := float(clock.r)
		faces.put("face_" + String(clock.face), Vector3(radius * 2, radius * 2, 0.03), at + turn * Vector3(0, 0, 0.012), turn, Color(String(clock.get("rim", "#3a2a24"))))
		_seats.append(Transform3D(turn, at + turn * Vector3(0, 0, 0.032)))
		_shown.append(_target(_shown.size()))
		_pace.append(9.0 / (1.0 + at.distance_to(master) * 0.9))
		for i: int in 3:
			bars.append(Transform3D.IDENTITY)
			colors.append(Color(String(clock.get("hands", "#1d1613"))) if i < 2 else Color(String(clock.get("sweep", "#c03a2c"))))
	faces.done(self, true)
	var node := Stock.boxes(self, bars, colors)
	_hands = node.multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(master - Vector3(6, 1, 6), Vector3(12, 5, 12))
	_station = station("Set the master clock", HINT, Vector3(0.5, 0.5, 0.5), master + Vector3(0, -0.72, 0), eye, master)
	_station.basis = Basis(Vector3.UP, -PI / 2)
	_station.view.global_transform = global_transform * Transform3D(Basis.looking_at(master - eye), eye)
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_let_go)
	for at: Vector3 in [Vector3(-1.5, 2.2, -4.0), Vector3(1.0, 2.2, 3.4)]:
		_ticks.append(loop("loop_mall_ticking", at, -13.0, 9.0))
		_ticks[-1].play.call_deferred()
	for i: int in clocks.size():
		_draw_hands(i)


func capture() -> float:
	return ahead


func restore(state: Variant) -> void:
	ahead = float(state)
	for i: int in _shown.size():
		_shown[i] = _target(i)
		_draw_hands(i)


## Seconds since midnight or noon, as the master has it.
func time_now() -> float:
	return fposmod(_real() + ahead, HALF_DAY)


## Turns the master's hands by some seconds, striking any hour they pass.
func turn_hands(seconds: float) -> void:
	var before := floori((_real() + ahead) / 3600.0)
	ahead += seconds
	_settled = false
	var after := floori((_real() + ahead) / 3600.0)
	if before != after:
		_chime(posmod(maxi(before, after) - 1, 12) + 1, 1)
		_last_hour = after


## Strikes the hour on every clock that can. The nearest player hears four.
func strike() -> void:
	if striking:
		return
	striking = true
	var hours := posmod(floori(time_now() / 3600.0) - 1, 12) + 1
	struck.emit(hours)
	for i: int in hours:
		if not is_inside_tree():
			return
		_chime(hours, 4)
		await get_tree().create_timer(1.15, false).timeout
	striking = false


func _chime(_hours: int, many: int) -> void:
	for i: int in many:
		sound(STRIKES[i], Vector3(-3.0 + i * 2.2, 2.0, -3.8 if i % 2 else 3.2) if many > 1 else master, -7.0 if many > 1 else -14.0, randf_range(0.995, 1.005))


func _process(delta: float) -> void:
	if not Stock.near(self, SEEN_FROM):
		return
	if _station.in_use() and not hushed:
		var push := _station.stick().x
		_turning = move_toward(_turning, push * 3600.0, delta * (2600.0 if push != 0.0 else 9000.0))
		if _turning != 0.0:
			turn_hands(_turning * delta)
	if hushed:
		return
	var second := floori(_real())
	if _settled and second == _last_second:
		return
	if second != _last_second:
		_last_second = second
		if Stock.near(self, 6.0):
			sound("mall_tick" if second % 2 else "mall_tock", master, -20.0)
		var hour := floori((_real() + ahead) / 3600.0)
		if _last_hour >= 0 and hour != _last_hour and not _station.in_use():
			strike()
		_last_hour = hour
	_settled = true
	for i: int in _shown.size():
		var gap := wrapf(_target(i) - _shown[i], -HALF_DAY / 2, HALF_DAY / 2)
		if absf(gap) <= 1.5 or i < 2:
			_shown[i] = _target(i)
		else:
			_shown[i] = fposmod(move_toward(_shown[i] + gap * (1.0 - exp(-_pace[i] * delta)), _shown[i] + gap, 45.0 * delta), HALF_DAY)
			_settled = false
		_draw_hands(i)


func _real() -> float:
	var now := Time.get_time_dict_from_system()
	return float(int(now.hour) * 3600 + int(now.minute) * 60 + int(now.second))


func _target(i: int) -> float:
	var clock: Dictionary = clocks[i]
	if clock.get("back", false):
		return fposmod(2.0 * _meeting - _real(), HALF_DAY)
	if clock.has("utc"):
		return fposmod(floorf(fmod(Time.get_unix_time_from_system(), 86400.0)) + ahead + float(clock.utc) * 3600.0, HALF_DAY)
	return fposmod(_real() + ahead - float(clock.get("late", 0.0)), HALF_DAY)


func _draw_hands(i: int) -> void:
	var radius := float(clocks[i].r)
	var time := _shown[i]
	var parts: Array = [[time / HALF_DAY, 0.5, 0.075], [fmod(time, 3600.0) / 3600.0, 0.76, 0.05], [fmod(floorf(time), 60.0) / 60.0, 0.82, 0.018]]
	for part_number: int in 3:
		var hand: Array = parts[part_number]
		var long := radius * float(hand[1])
		var turn := Basis(Vector3.BACK, -TAU * float(hand[0]))
		var size := Vector3(maxf(radius * float(hand[2]), 0.003), long * 1.18, 0.003)
		_hands.set_instance_transform(i * 3 + part_number, _seats[i] * Transform3D(turn * Basis.from_scale(size), turn * Vector3(0, long * 0.41, part_number * 0.004)))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _station._armed:
		strike()
	elif event.is_action_pressed(&"forward"):
		ahead = 0.0
		_settled = false
		sound("mall_winding", master, -10.0)


func _let_go() -> void:
	_turning = 0.0
	if absf(ahead) > 30.0:
		Facts.put("mall_east16.clocks")
	for i: int in clocks.size():
		if clocks[i].get("back", false) and absf(wrapf(_target(i) - time_now(), -HALF_DAY / 2, HALF_DAY / 2)) < 240.0:
			_hush()


## When the shop agrees with the clock that runs the other way, nothing ticks.
func _hush() -> void:
	hushed = true
	for speaker: AudioStreamPlayer3D in _ticks:
		speaker.stream_paused = true
	await get_tree().create_timer(5.7, false).timeout
	hushed = false
	_settled = false
	for speaker: AudioStreamPlayer3D in _ticks:
		speaker.stream_paused = false
