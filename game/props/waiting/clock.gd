extends Prop
## The right time, as long as nobody looks. Watched, it holds its second hand
## where it is, and catches up behind your back.

const FACE := 0.0545

var _hands: Array[Node3D] = []
var _held := -1.0
var _behind := 0.0
var _last := -1


func _ready() -> void:
	var dots: Array = []
	for i: int in 12:
		var way := TAU * i / 12.0
		dots.append([Blocks.box_mesh(Vector3(0.006, 0.024 if i % 3 == 0 else 0.014, 0.001), "#2a2520 r0.6"), WaitingKit.at(sin(way) * 0.145, cos(way) * 0.145, FACE, Vector3(0, 0, -way))])
	part(WaitingKit.join(dots), Vector3.ZERO)
	for hand: Array in [[0.008, 0.085, "#2a2520 r0.6"], [0.006, 0.13, "#2a2520 r0.6"], [0.0025, 0.14, "#b8452e r0.5"]]:
		var middle := pivot(Vector3(0, 0, FACE + 0.003 * (_hands.size() + 1)))
		box(Vector3(hand[0], hand[1], 0.0015), Vector3(0, float(hand[1]) / 2.0 - 0.015, 0), hand[2], middle)
		_hands.append(middle)
	handle("Watch the clock", Vector3(0.36, 0.36, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		Captions.say(self, ["(It has stopped. It will go on when you do.)", "(A watched clock.)", "(You look at each other.)"].pick_random()))


func _process(_delta: float) -> void:
	var now := _now()
	if WaitingKit.is_watched(self, global_position + global_basis.z * 0.1) and _is_close():
		if _held < 0.0:
			_held = now
		_behind = now - _held
		_point(_held + sin(now * 22.0) * 0.06)
		return
	if _held >= 0.0:
		_held = -1.0
		_behind = 0.0
	var second := int(now)
	if second != _last:
		_last = second
		_point(second)
		if _is_close():
			sound("waiting_clack", Vector3.ZERO, -20.0, 1.0 if second % 2 == 0 else 0.93)


## How many seconds it owes, for tests.
func owed() -> float:
	return _behind


func _is_close() -> bool:
	var player := WaitingKit.player(self)
	return player != null and player.global_position.distance_to(global_position) < 11.0


static func _now() -> float:
	var time := Time.get_time_dict_from_system()
	return time.hour * 3600.0 + time.minute * 60.0 + time.second


func _point(seconds: float) -> void:
	_hands[0].rotation.z = -TAU * seconds / 43200.0
	_hands[1].rotation.z = -TAU * seconds / 3600.0
	_hands[2].rotation.z = -TAU * seconds / 60.0
