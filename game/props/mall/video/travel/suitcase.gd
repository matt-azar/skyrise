extends "res://game/props/mall/video/shop.gd"
## The suitcase in the window. It is packed, but not for anywhere in particular.
const Pieces := preload("res://game/props/mall/pieces.gd")

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.17, -0.21))
	part(Pieces.of("mall_goods", "CaseLid"), Vector3.ZERO, _lid)
	_handle = handle("Open the suitcase", Vector3(0.7, 0.32, 0.46), Vector3(0, 0.15, 0), func(_player: Player) -> void:
		_swing(not is_open)
		if is_open:
			Captions.say(self, "Two shirts, a street map and sunscreen."))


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
