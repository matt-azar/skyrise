extends Prop
## A wooden chest with a lid. Inside are twine, packets and one good intention.

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var model := Ironwork.model_in(self)
	_lid = pivot(Vector3(0, 0.312, -0.19))
	for id: String in ["wooden_crate_01_lid", "wooden_crate_01_latch"]:
		var piece := model.find_child(id, true, false) as Node3D
		piece.reparent(_lid)
	_handle = handle("", Vector3(0.84, 0.4, 0.5), Vector3(0, 0.2, 0.01), func(_player: Player) -> void:
		_swing(not is_open)
		if is_open:
			Captions.say(self, "Twine, seed packets, and a list of things to do today."))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the chest" if now else "Open the chest"
	var turn := deg_to_rad(-108) if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("greenhouse_chest", Vector3(0, 0.3, 0), -8.0, 1.0 if now else 0.88)
	create_tween().tween_property(_lid, "rotation:x", turn, 0.6).set_trans(Tween.TRANS_SINE)
