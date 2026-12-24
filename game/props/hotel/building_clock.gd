class_name HotelBuildingClock
extends HotelStory
## A tall clock that keeps the building's time. Its dial has floors in place of
## hours. The gold hand is the player. The red hand is not.

var red := 1

var _gold: Node3D
var _red: Node3D
var _bob: Node3D
var _levels: Array[int] = []
var _clock := 0.0
var _beat := 0.0


func _ready() -> void:
	for stop: Dictionary in Building.stops_above_ground():
		_levels.append(int(stop.level))
	var face := pivot(Vector3(0, 1.86, 0.172))
	cylinder(0.2, 0.006, Vector3.ZERO, "hotel_china", face).rotation.x = PI / 2.0
	for i: int in _levels.size():
		var angle := _angle(_levels[i])
		words(str(_levels[i]), 0.034, Vector3(sin(angle) * 0.165, cos(angle) * 0.165, 0.004), Color("2a2622"), "deco", face)
	words("LEVEL", 0.02, Vector3(0, 0.07, 0.004), Color("7a5a2a"), "deco", face)
	_red = pivot(Vector3(0, 0, 0.007), face)
	box(Vector3(0.005, 0.125, 0.0015), Vector3(0, 0.055, 0), "#b02020 r0.4", _red)
	_gold = pivot(Vector3(0, 0, 0.0095), face)
	box(Vector3(0.01, 0.14, 0.002), Vector3(0, 0.06, 0), "hotel_gold", _gold)
	cylinder(0.012, 0.006, Vector3.ZERO, "hotel_gold", _gold).rotation.x = PI / 2.0
	_bob = pivot(Vector3(0, 1.5, 0.08))
	box(Vector3(0.012, 0.72, 0.004), Vector3(0, -0.36, 0), "hotel_brass", _bob)
	cylinder(0.075, 0.014, Vector3(0, -0.74, 0), "hotel_gold", _bob).rotation.x = PI / 2.0
	handle("Read the dial", Vector3(0.5, 0.52, 0.08), Vector3(0, 1.86, 0.19), func(_by: Player) -> void: _read())
	begin_story()
	red = _levels[0] if not _levels.is_empty() else 1
	_point()
	set_process(false)


func _angle(level: int) -> float:
	return TAU * _levels.find(level) / maxf(_levels.size(), 1.0)


func level_now() -> int:
	var floors := FloorManager.containing(self)
	return floors.level if floors != null else 25


func _show_kept() -> void:
	red = int(kept.get("red", red))
	_point()


## The red hand comes one floor nearer on every visit, and never arrives.
func _entered(visit: bool) -> void:
	set_process(true)
	if visit and count("visits") > 0:
		var step := _levels.find(red) + 1
		if step < _levels.find(level_now()) :
			red = _levels[step]
			kept["red"] = red
	if visit:
		tally("visits")
	_point()


func _left() -> void:
	set_process(false)


func _point() -> void:
	_gold.rotation.z = -_angle(level_now())
	_red.rotation.z = -_angle(red)


func _read() -> void:
	var near := absi(_levels.find(level_now()) - _levels.find(red))
	Captions.say(self, "The gold hand says %d. The red hand says %d%s" % [level_now(), red, ", and rising." if near > 1 else ". It has stopped there."])


func _process(delta: float) -> void:
	_clock += delta
	_bob.rotation.z = 0.075 * sin(_clock * PI / 2.0)
	_beat -= delta
	if _beat <= 0.0:
		_beat = 2.0
		sound("hotel_tock", Vector3(0, 1.4, 0.1), -9.0, 1.0 if int(_clock / 2.0) % 2 == 0 else 0.94)
