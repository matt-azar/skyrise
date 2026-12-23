extends Prop
## Six clocks that tell the time around the world. One has stopped.

## City, and hours from Greenwich. None of the running ones change their clocks in summer.
const CITIES: Array[Array] = [["HONOLULU", -10.0], ["NEW YORK", INF], ["REYKJAVIK", 0.0], ["NAIROBI", 3.0], ["DELHI", 5.5], ["TOKYO", 9.0]]
const SPACING := 0.86
const STOPPED := 5.0 * 3600 + 17.0 * 60 + 40.0

var _hands: Array[Array] = []
var _second := -1


func _ready() -> void:
	for i: int in CITIES.size():
		var middle := Vector3((i - (CITIES.size() - 1) / 2.0) * SPACING, 0, 0.075)
		words(CITIES[i][0], 0.055, middle + Vector3(0, -0.37, -0.03), Color("d8b878"), "deco")
		var hour := pivot(middle)
		var minute := pivot(middle + Vector3(0, 0, 0.005))
		var second := pivot(middle + Vector3(0, 0, 0.01))
		box(Vector3(0.018, 0.13, 0.003), Vector3(0, 0.05, 0), "#16181a", hour)
		box(Vector3(0.012, 0.2, 0.003), Vector3(0, 0.08, 0), "#16181a", minute)
		box(Vector3(0.004, 0.22, 0.003), Vector3(0, 0.07, 0), "#8a2a20", second)
		_hands.append([hour, minute, second])
		_set_clock(i, STOPPED)
	handle("Look at the clocks", Vector3(SPACING * 6.0, 0.8, 0.1), Vector3(0, -0.05, 0.05), func(_player: Player) -> void:
		Captions.say(self, "All of them are right but New York."))


func _process(_delta: float) -> void:
	var now := int(Time.get_unix_time_from_system())
	if now == _second:
		return
	_second = now
	for i: int in CITIES.size():
		if is_finite(CITIES[i][1]):
			_set_clock(i, fposmod(now + CITIES[i][1] * 3600.0, 86400.0))
	sound("museum_tick", Vector3.ZERO, -26.0, 1.0 if now % 2 == 0 else 0.92)


## The seconds since midnight that a clock shows, within its 12 hours.
func shown(index: int) -> float:
	return fposmod(-(_hands[index][0] as Node3D).rotation.z / TAU * 43200.0, 43200.0)


func _set_clock(index: int, seconds: float) -> void:
	(_hands[index][0] as Node3D).rotation.z = -TAU * fposmod(seconds / 43200.0, 1.0)
	(_hands[index][1] as Node3D).rotation.z = -TAU * fposmod(seconds / 3600.0, 1.0)
	(_hands[index][2] as Node3D).rotation.z = -TAU * fposmod(seconds / 60.0, 1.0)
