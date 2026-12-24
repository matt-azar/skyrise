extends Prop
## A rocking horse, sized for somebody smaller. It carries on for a while after.

const Kit := preload("res://game/props/mall/east15/kit.gd")

var _station: PropStation
var _horse: Node3D
var _swing := 0.0 # How far it rocks.
var _clock := 0.0
var _creak := 0.0
var _miles := 0.0


func _ready() -> void:
	Kit.gather(self)
	_horse = pivot(Vector3.ZERO)
	var kit := Kit.new()
	var coat := "#f4ead8"
	kit.ball(Vector3(0.3, 0.34, 0.74), Kit.at(0, 0.74, 0), coat, 18)
	kit.ball(Vector3(0.18, 0.46, 0.26), Kit.turned(0, 1.0, -0.33, Vector3(-32, 0, 0)), coat, 14)
	kit.ball(Vector3(0.16, 0.18, 0.36), Kit.turned(0, 1.2, -0.52, Vector3(-28, 0, 0)), coat, 14)
	kit.ball(Vector3(0.12, 0.12, 0.13), Kit.at(0, 1.13, -0.65), "#e8b8a8", 12)
	for side: float in [-1.0, 1.0]:
		kit.prism([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0, 0.1)], 0.03, Kit.turned(side * 0.05, 1.28, -0.4, Vector3(-10, 0, -side * 10)), coat)
		kit.ball(Vector3.ONE * 0.032, Kit.at(side * 0.072, 1.23, -0.54), "#181418", 10)
		for z: float in [-0.24, 0.24]:
			kit.tube([Vector3(side * 0.1, 0.66, z), Vector3(side * 0.14, 0.42, z * 1.25), Vector3(side * 0.17, 0.14, z * 1.7)], 0.042, Transform3D.IDENTITY, coat)
			kit.rod(0.05, 0.07, Kit.at(side * 0.17, 0.14, z * 1.7), "#4a2246")
		var rocker: Array[Vector3] = []
		for n: int in 13:
			var angle := (n - 6) * 0.115
			rocker.append(Vector3(side * 0.18, 1.0 - cos(angle) * 0.965, sin(angle) * 0.965))
		kit.tube(rocker, 0.03, Transform3D.IDENTITY, "#d8443c")
		kit.box(Vector3(0.02, 0.2, 0.06), Kit.at(side * 0.165, 0.68, -0.02), "#1f8a86")
	kit.rod(0.018, 0.38, Kit.turned(0, 0.12, -0.42, Vector3(0, 0, 90)), "#d8443c")
	kit.rod(0.018, 0.38, Kit.turned(0, 0.12, 0.42, Vector3(0, 0, 90)), "#d8443c")
	kit.rod(0.016, 0.34, Kit.turned(0, 1.13, -0.4, Vector3(0, 0, 90)), "#f0b040")
	kit.soft(Vector3(0.26, 0.07, 0.34), 0.03, Kit.at(0, 0.91, 0.02), "#d8443c")
	kit.soft(Vector3(0.25, 0.12, 0.05), 0.02, Kit.at(0, 0.95, 0.2), "#d8443c")
	for n: int in 8: # Mane and tail.
		kit.ball(Vector3(0.07, 0.12, 0.09), Kit.turned(0.0, 1.27 - n * 0.055, -0.36 + n * 0.035, Vector3(-30, 0, 0)), "#c8783c", 8)
	kit.tube([Vector3(0, 0.84, 0.35), Vector3(0, 0.8, 0.47), Vector3(0, 0.62, 0.52), Vector3(0, 0.44, 0.5)], 0.045, Transform3D.IDENTITY, "#c8783c")
	part(kit.mesh(0.4), Vector3.ZERO, _horse)
	_station = station("Ride the horse", "[W] [S]  Rock", Vector3(0.4, 1.2, 1.1), Vector3(0, 0.7, 0), Vector3(0, 1.62, 0.2), Vector3(0, 1.25, -1.0))
	_station.finished.connect(func() -> void:
		if is_inside_tree() and _miles > 6.0:
			Captions.say(self, "You have ridden %d rocks and gone nowhere. Good horse." % roundi(_miles))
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
