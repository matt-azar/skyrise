extends Prop
## A rocking horse, sized for somebody smaller. It carries on for a while after.

const Pieces := preload("res://game/props/mall/pieces.gd")

var _station: PropStation
var _horse: Node3D
var _swing := 0.0 # How far it rocks.
var _clock := 0.0
var _creak := 0.0
var _miles := 0.0


func _ready() -> void:
	_horse = pivot(Vector3.ZERO)
	part(Pieces.of("mall_rocking_horse", "mall_rocking_horse"), Vector3.ZERO, _horse)
	_station = station("Ride the horse", "[W] [S]  Rock", Vector3(0.4, 1.2, 1.1), Vector3(0, 0.7, 0), Vector3(0, 1.62, 0.2), Vector3(0, 1.25, -1.0))
	_station.finished.connect(func() -> void:
		if is_inside_tree() and _miles > 6.0:
			Captions.say(self, "You rocked %d times." % roundi(_miles))
		_miles = 0.0)


func _process(delta: float) -> void:
	if _station.in_use():
		var push := -_station.stick().y
		if absf(push) > 0.1 and signf(push) == -signf(cos(_clock)): # Lean with it, as on a swing.
			_swing = minf(_swing + delta * 0.3, 0.3)
		_swing = maxf(_swing, 0.05)
		_station.aim(global_transform * _horse.transform * Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(0, 1.62, 0.2)))
	elif _swing <= 0.0:
		return
	_swing = move_toward(_swing, 0.0, delta * 0.03)
	var before := cos(_clock)
	_clock += delta * 3.1
	_horse.rotation.x = sin(_clock) * _swing
	if signf(before) != signf(cos(_clock)) and _swing > 0.04:
		_miles += 0.5
		sound("mall_toys_tap", Vector3(0, 0.1, 0), -22.0 + _swing * 40.0, 0.6 + 0.1 * signf(before))
