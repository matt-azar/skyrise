extends Prop
## A toy telephone on wheels. There should be nobody on it.

const Kit := preload("res://game/props/mall/east15/kit.gd")

var calls := 0

var _receiver: Node3D
var _voice: Voice
var _up := false


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	kit.prism([Vector2(-0.1, 0.02), Vector2(0.1, 0.02), Vector2(0.075, 0.13), Vector2(-0.075, 0.13)], 0.12, Transform3D.IDENTITY, "#f4e3cc")
	kit.rod(0.05, 0.014, Kit.turned(0, 0.075, 0.064, Vector3(90, 0, 0)), "#3a5fb0", -1.0, 20)
	for n: int in 8:
		kit.rod(0.008, 0.018, Kit.turned(sin(n * TAU / 8) * 0.034, 0.075 + cos(n * TAU / 8) * 0.034, 0.064, Vector3(90, 0, 0)), "#fbf6ea", -1.0, 8)
	for x: float in [-0.075, 0.075]:
		for z: float in [-0.066, 0.066]:
			kit.rod(0.026, 0.016, Kit.turned(x, 0.026, z, Vector3(90, 0, 0)), "#d8443c")
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.026, 0.018, 0.012), Kit.at(side * 0.03, 0.112, 0.062), "#141218", 10)
	part(kit.mesh(0.35), Vector3.ZERO)
	_receiver = pivot(Vector3(0, 0.145, 0))
	var grip := Kit.new()
	grip.tube([Vector3(-0.08, 0, 0), Vector3(-0.05, 0.018, 0), Vector3(0.05, 0.018, 0), Vector3(0.08, 0, 0)], 0.013, Transform3D.IDENTITY, "#d8443c")
	for side: float in [-1.0, 1.0]:
		grip.rod(0.027, 0.022, Kit.at(side * 0.08, -0.006, 0), "#d8443c")
	part(grip.mesh(0.35), Vector3.ZERO, _receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0), -8.0)
	_voice.said.connect(func(_id: String) -> void: _hang_up())
	handle("Answer it", Vector3(0.24, 0.22, 0.2), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		if _up:
			_voice.quiet()
			_hang_up()
			return
		_up = true
		create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0.3, 0.2, 0.7)), Vector3(0.04, 0.28, 0.05)), 0.25)
		sound("mall_toys_tap", Vector3(0, 0.1, 0), -10.0, 1.8)
		_voice.speak("mall_east15/phone_%d" % (calls % 4))
		calls += 1)


func _hang_up() -> void:
	if not _up:
		return
	_up = false
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.145, 0)), 0.25)
	sound("mall_toys_tap", Vector3(0, 0.1, 0), -10.0, 1.5)
