extends "res://game/props/mall/video/shop.gd"
## The suitcase in the window. It is packed, but not for anywhere in particular.

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.17, -0.21))
	rounded(Vector3(0.66, 0.09, 0.42), 0.025, Vector3(0, 0.045, 0.21), "#b8583a r0.5", _lid)
	boxes([[Vector3(0.05, 0.094, 0.426), Vector3(-0.2, 0.045, 0.21), "#7a3420 r0.5"], [Vector3(0.05, 0.094, 0.426), Vector3(0.2, 0.045, 0.21), "#7a3420 r0.5"],
			[Vector3(0.6, 0.004, 0.36), Vector3(0, -0.001, 0.21), "#e8b8a0 r0.9"], [Vector3(0.11, 0.004, 0.08), Vector3(0.03, 0.0925, 0.2), "#1f8a86 r0.5"],
			[Vector3(0.09, 0.004, 0.09), Vector3(-0.1, 0.0925, 0.28), "#f0b040 r0.5"], [Vector3(0.08, 0.004, 0.06), Vector3(0.11, 0.0925, 0.32), "#f4ecd8 r0.5"]], _lid)
	weld(_lid)
	_handle = handle("Open the suitcase", Vector3(0.7, 0.32, 0.46), Vector3(0, 0.15, 0), func(_player: Player) -> void:
		_swing(not is_open)
		if is_open:
			Captions.say(self, "Six left shoes, a map of a hallway, and sunscreen."))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the suitcase" if now else "Open the suitcase"
	if instant:
		_lid.rotation.x = -1.75 if now else 0.0
		return
	sound("mall_v_latch", Vector3(0, 0.2, 0.2), -6.0)
	create_tween().tween_property(_lid, "rotation:x", -1.75 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
