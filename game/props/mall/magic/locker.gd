extends Prop
## Locker 6, for things taken off customers. Its key is in the key cabinet.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const KEY := "mall_key:2"

var unlocked := false
var is_open := false

var _hinge: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.2, 0.92, 0.23))
	var join := Kit.Join.new()
	join.rounded(Vector3(0.4, 1.76, 0.02), 0.004, Vector3(0.2, 0, 0), "#d86c9c r0.45")
	for i: int in 4:
		join.box(Vector3(0.2, 0.012, 0.006), Vector3(0.2, 0.68 - i * 0.035, 0.012), "#8a3a60 r0.6")
	join.rounded(Vector3(0.03, 0.12, 0.02), 0.006, Vector3(0.35, 0.02, 0.018), "chrome")
	join.cylinder(0.012, 0.01, Vector3(0.35, 0.12, 0.014), "brass", Vector3(PI / 2.0, 0, 0))
	part(join.done(), Vector3.ZERO, _hinge)
	words("6", 0.07, Vector3(0.2, 0.5, 0.013), Color("4a2246"), "bold", _hinge)
	words("CONFISCATED", 0.032, Vector3(0.2, 0.4, 0.013), Color("4a2246"), "sign", _hinge)
	_handle = handle("Open locker 6", Vector3(0.4, 1.76, 0.06), Vector3(0.2, 0, 0.01), _use, _hinge)


func capture() -> Variant:
	return {"unlocked": unlocked, "open": is_open}


func restore(state: Variant) -> void:
	unlocked = bool(state.get("unlocked", false))
	_swing(bool(state.get("open", false)), true)


func _use(_player: Player) -> void:
	if not unlocked:
		if not Hands.has(self, KEY):
			sound("wrong", Vector3(0.1, 1, 0.2), -16.0)
			Captions.say(self, "Locked. The key will be in the key cabinet, on the wall.")
			return
		unlocked = true
		sound("mall_magic_keys", Vector3(0.1, 1, 0.2), -8.0)
		Captions.say(self, "It fits.")
	_swing(not is_open)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close locker 6" if now else "Open locker 6"
	var angle := deg_to_rad(-110.0) if now else 0.0
	if instant:
		_hinge.rotation.y = angle
		return
	sound("door_open" if now else "door_close", Vector3(0, 1, 0.2), -12.0, 1.4)
	create_tween().tween_property(_hinge, "rotation:y", angle, 0.5).set_trans(Tween.TRANS_SINE)
