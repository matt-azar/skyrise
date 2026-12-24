extends "res://game/props/mall/video/shop.gd"
## Clocks for places around the world. All of them are right.

const ZONES: Array[Array] = [["NEW YORK", -5.0], ["LISBON", 0.0], ["NAIROBI", 3.0], ["OSAKA", 9.0], ["AUCKLAND", 13.0], ["OVER THERE", 5.75]]
const GAP := 0.44

var _hands: Array[Node3D] = []
var _next := 0.0


func _ready() -> void:
	var rims := []
	for i: int in ZONES.size():
		var at := Vector3((i - (ZONES.size() - 1) / 2.0) * GAP, 0, 0)
		var rim := cylinder(0.15, 0.035, at + Vector3(0, 0, 0.018), "chrome")
		rim.rotation.x = PI / 2.0
		var face := cylinder(0.136, 0.004, at + Vector3(0, 0, 0.036), "#f6f0e0 r0.4")
		face.rotation.x = PI / 2.0
		for hour: int in 12:
			var way := TAU * hour / 12.0
			var long := 0.03 if hour % 3 == 0 else 0.016
			rims.append([Vector3(0.007, long, 0.002), at + Vector3(sin(way), cos(way), 0) * (0.128 - long / 2.0) + Vector3(0, 0, 0.0385), "#1d1f24 r0.4", Basis(Vector3.BACK, -way)])
		for hand: Array in [[0.012, 0.075, "#1d1f24 r0.4"], [0.008, 0.11, "#1d1f24 r0.4"], [0.003, 0.12, "#c84a38 r0.4"]]:
			var turn := pivot(at + Vector3(0, 0, 0.041 + _hands.size() % 3 * 0.002))
			box(Vector3(hand[0], hand[1], 0.0015), Vector3(0, float(hand[1]) / 2.0 - 0.012, 0), hand[2], turn)
			_hands.append(turn)
		words(ZONES[i][0], 0.045, at + Vector3(0, -0.21, 0.012), Color("4a2246"), "sign")
	boxes(rims)
	weld()
	_set_hands()


func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0 and is_near(12.0):
		_next = 1.0
		_set_hands()


func _set_hands() -> void:
	for i: int in ZONES.size():
		var now := fposmod(Time.get_unix_time_from_system() + float(ZONES[i][1]) * 3600.0, 86400.0)
		_hands[i * 3].rotation.z = -TAU * now / 43200.0
		_hands[i * 3 + 1].rotation.z = -TAU * fmod(now, 3600.0) / 3600.0
		_hands[i * 3 + 2].rotation.z = -TAU * fmod(floorf(now), 60.0) / 60.0
