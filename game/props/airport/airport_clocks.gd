class_name AirportClocks
extends Prop
## Five clocks. Four keep time from 3:40 in the morning in their own cities. The one
## marked Concourse D runs the other way.

const CITIES: Array = [["NEW YORK", 0], ["LONDON", 5], ["TOKYO", 14], ["SYDNEY", 16], ["CONCOURSE D", 0]]
const START := 3 * 3600 + 40 * 60
const RADIUS := 0.2

var _hands: Array[Array] = []
var _gone := 0.0
var _last := -1


func _ready() -> void:
	var weld := Office80Weld.new()
	var glow := Office80Weld.new()
	for i: int in CITIES.size():
		var at := Vector3((i - 2) * 0.62, 0, 0.03)
		weld.cylinder(RADIUS + 0.02, 0.05, at, "#1b1c1e r0.4", Vector3(90, 0, 0))
		glow.cylinder(RADIUS, 0.004, at + Vector3(0, 0, 0.026), "#efeadb r0.5 g0.12", Vector3(90, 0, 0))
		for hour: int in 12:
			var a := TAU * hour / 12.0
			weld.box(Vector3(0.012 if hour % 3 == 0 else 0.006, 0.032, 0.002), at + Vector3(sin(a) * 0.172, cos(a) * 0.172, 0.029), "#1b1c1e r0.4", Vector3(0, 0, -rad_to_deg(a)))
		words(CITIES[i][0], 0.062, at + Vector3(0, -0.3, 0.0), Color("23272b"), "sign")
		var set_of: Array[Node3D] = []
		for hand: Array in [[Vector3(0.013, 0.115, 0.003), "#1b1c1e r0.4", 0.032], [Vector3(0.009, 0.165, 0.003), "#1b1c1e r0.4", 0.036], [Vector3(0.004, 0.18, 0.002), "#b8231c r0.4", 0.04]]:
			var arm := pivot(at + Vector3(0, 0, hand[2]))
			var size: Vector3 = hand[0]
			box(size, Vector3(0, size.y / 2.0 - 0.02, 0), hand[1], arm)
			set_of.append(arm)
		_hands.append(set_of)
	part(weld.done(), Vector3.ZERO)
	part(glow.done(), Vector3.ZERO)
	_set_hands(0)


## Seconds past midnight on a clock after `ticks` seconds.
static func time_on(clock: int, ticks: int) -> int:
	var way := -1 if clock == CITIES.size() - 1 else 1
	return posmod(START + int(CITIES[clock][1]) * 3600 + ticks * way, 86400)


func _set_hands(ticks: int) -> void:
	for i: int in _hands.size():
		var now := time_on(i, ticks)
		(_hands[i][0] as Node3D).rotation.z = -TAU * now / 43200.0
		(_hands[i][1] as Node3D).rotation.z = -TAU * (now % 3600) / 3600.0
		(_hands[i][2] as Node3D).rotation.z = -TAU * (now % 60) / 60.0


func _process(delta: float) -> void:
	_gone += delta
	var tick := int(_gone)
	if tick == _last:
		return
	_last = tick
	_set_hands(tick)
	var player := AirportKit.player(self)
	if player != null and player.global_position.distance_to(global_position) < 6.0:
		sound("airport_tick", Vector3(1.24, 0, 0.05), -24.0, 0.9 if tick % 2 == 0 else 1.0)
