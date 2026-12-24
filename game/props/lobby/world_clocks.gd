extends Prop
## Four clocks over the front desk. The fourth has lost its name, and runs back.

const SEEN := 30.0
const HEARD := 5.0
const SPACE := 0.84
const FACE := 0.27

## Hours ahead of London in winter, and whose summer time it keeps.
const PLACES: Array[Dictionary] = [
	{"name": "NEW YORK", "hours": -5, "summer": "america"},
	{"name": "LONDON", "hours": 0, "summer": "europe"},
	{"name": "TOKYO", "hours": 9, "summer": ""},
	{"name": "", "hours": 0, "summer": ""},
]

var _hands: Array[Array] = []
var _began := 0.0


func _ready() -> void:
	_began = Time.get_unix_time_from_system()
	rounded(Vector3(3.44, 0.92, 0.05), 0.012, Vector3(0, 0, 0.025), "wood")
	for i: int in PLACES.size():
		var at := Vector3((i - 1.5) * SPACE, 0.07, 0.05)
		var rim := part(Shapes.lathe(PackedVector2Array([Vector2(FACE, 0), Vector2(FACE + 0.022, 0.004), Vector2(FACE + 0.022, 0.03), Vector2(FACE + 0.008, 0.04), Vector2(FACE, 0.034), Vector2(FACE, 0)]), Blocks.material(Lobby.BRASS), 56), at)
		rim.rotation.x = PI / 2.0
		var dial := cylinder(FACE, 0.012, at + Vector3(0, 0, 0.006), "#0d0e0e r0.18")
		dial.rotation.x = PI / 2.0
		for mark: int in 12:
			var long := 0.052 if mark % 3 == 0 else 0.03
			var tick := box(Vector3(0.012 if mark % 3 == 0 else 0.006, long, 0.004), Vector3.ZERO, Lobby.BRASS)
			tick.transform = Transform3D(Basis(Vector3.BACK, -TAU * mark / 12.0), at + Vector3(0, 0, 0.014)) \
					* Transform3D(Basis.IDENTITY, Vector3(0, FACE - 0.018 - long / 2.0, 0))
		if not PLACES[i].name.is_empty():
			box(Vector3(0.42, 0.075, 0.006), Vector3(at.x, -0.36, 0.053), Lobby.BRASS)
		else: # Two empty screw holes.
			for side: float in [-1.0, 1.0]:
				cylinder(0.004, 0.003, Vector3(at.x + side * 0.19, -0.36, 0.0505), Lobby.BLACK).rotation.x = PI / 2.0
	Lobby.merge(self)
	for i: int in PLACES.size():
		var at := Vector3((i - 1.5) * SPACE, 0.07, 0.066)
		words(PLACES[i].name, 0.05, Vector3(at.x, -0.36, 0.057), Color("17130b"), "deco")
		var trio: Array[Node3D] = []
		for hand: Array in [[0.014, 0.14, "#e8dfc8 r0.4"], [0.009, 0.215, "#e8dfc8 r0.4"], [0.004, 0.23, "#2f8a62 r0.4"]]:
			var turner := pivot(at + Vector3(0, 0, 0.004 * trio.size()))
			box(Vector3(hand[0], hand[1], 0.002), Vector3(0, hand[1] / 2.0 - 0.03, 0), hand[2], turner)
			trio.append(turner)
		_hands.append(trio)
	var second := Timer.new()
	second.timeout.connect(_tick)
	add_child(second)
	second.start(1.0)
	_show()


## Seconds since midnight at a place, from the real time.
static func seconds_at(place: Dictionary, unix: float) -> float:
	var hours := float(place.hours)
	if place.summer != "" and is_summer(place.summer, unix):
		hours += 1.0
	return fposmod(unix + hours * 3600.0, 86400.0)


## American summer time runs from the second Sunday of March to the first of
## November, at 2:00. Europe's runs between the last Sundays of March and October.
static func is_summer(rule: String, unix: float) -> bool:
	var year := int(Time.get_datetime_dict_from_unix_time(int(unix)).year)
	if rule == "america":
		return unix >= _sunday(year, 3, 8) + 7 * 3600 and unix < _sunday(year, 11, 1) + 6 * 3600
	return unix >= _sunday(year, 3, 25) + 3600 and unix < _sunday(year, 10, 25) + 3600


## Midnight of the first Sunday on or after a date.
static func _sunday(year: int, month: int, day: int) -> int:
	var start := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0})
	var weekday := int(Time.get_datetime_dict_from_unix_time(start).weekday)
	return start + (7 - weekday) % 7 * 86400


func _tick() -> void:
	if not Lobby.player_near(self, SEEN):
		return
	_show()
	if Lobby.player_near(self, HEARD):
		sound("clock_tick", Vector3.ZERO, -20.0, 0.8)


func _show() -> void:
	var now := Time.get_unix_time_from_system()
	for i: int in PLACES.size():
		var time := seconds_at(PLACES[i], now)
		if PLACES[i].name.is_empty():
			time = fposmod(seconds_at(PLACES[0], 2.0 * _began - now), 86400.0)
		_hands[i][0].rotation.z = -TAU * fmod(time / 43200.0, 1.0)
		_hands[i][1].rotation.z = -TAU * fmod(time / 3600.0, 1.0)
		_hands[i][2].rotation.z = -TAU * floorf(fmod(time, 60.0)) / 60.0
