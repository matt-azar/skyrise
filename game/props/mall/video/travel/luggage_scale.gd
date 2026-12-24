extends "res://game/props/mall/video/shop.gd"
## A scale for luggage, and for whatever is being carried.

var _dial: Node3D
var _shown := 0.0


func _ready() -> void:
	_dial = pivot(Vector3(0, 0.95, 0.033))
	box(Vector3(0.008, 0.11, 0.002), Vector3(0, 0.045, 0), "#c84a38 r0.4", _dial)
	cylinder(0.014, 0.006, Vector3.ZERO, "#1d1f24 r0.4", _dial).rotation.x = PI / 2.0
	for i: int in 11:
		var way := deg_to_rad(-120.0 + 24.0 * i)
		words(str(i * 10), 0.024, Vector3(-sin(-way) * 0.115, 0.95 + cos(way) * 0.115, 0.032), Color("1d1f24"), "sign")
	_dial.rotation.z = deg_to_rad(120.0)
	handle("Weigh it", Vector3(0.46, 0.3, 0.46), Vector3(0, 0.16, 0.16), _weigh)
	handle("Read the dial", Vector3(0.36, 0.36, 0.1), Vector3(0, 0.95, 0.04), _weigh)


func _weigh(_player: Player) -> void:
	var held := Hands.carried(self)
	var pounds := 0.0
	if held != null:
		pounds = snappedf(held.size.x * held.size.y * held.size.z * 2600.0 + 0.2, 0.1)
		Captions.say(self, "%s: %.1f pounds. %s" % [held.title, pounds, "Carry-on." if pounds < 6.0 else "That will have to go under the plane."])
	else:
		Captions.say(self, "Nothing. The needle is right about that.")
	sound("mall_v_scale", Vector3(0, 0.3, 0.1), -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 4:
		tween.tween_property(_dial, "rotation:z", deg_to_rad(120.0 - minf(pounds + (9.0 - i * 2.4) * (1 if i % 2 == 0 else -0.3), 100.0) * 2.4), 0.2)
	tween.tween_property(_dial, "rotation:z", deg_to_rad(120.0 - minf(pounds, 100.0) * 2.4), 0.3)
