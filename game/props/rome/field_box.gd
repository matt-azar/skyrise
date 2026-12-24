class_name RomeFieldBox
extends Prop
## The box of Caesar's papers on the baggage cart. The will is in it, for whoever is sent.

var is_open := false

var _lid: Node3D
var _handle: Interactable
var _roll: Node3D


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.2, -0.15))
	rounded(Vector3(0.5, 0.04, 0.32), 0.01, Vector3(0, 0.02, 0.15), "#5b3b22 r0.65", _lid)
	for x: float in [-0.17, 0.17]:
		box(Vector3(0.03, 0.006, 0.33), Vector3(x, 0.043, 0.15), "#34322f r0.6 m0.6", _lid)
	_roll = pivot(Vector3(0.02, 0.09, 0.02))
	RomeFieldTent.scroll(self, _roll)
	_handle = handle("Open Caesar’s box", Vector3(0.52, 0.28, 0.34), Vector3(0, 0.14, 0), _on_used)
	remember()
	_show()


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	_show()


func _on_used(player: Player) -> void:
	if not is_open:
		is_open = true
		sound("rome_field_hinge")
	elif not RomeField.holds(self, "caesars_will"):
		var will := Held.new(&"caesars_will", "Caesar’s will", Vector3(0.22, 0.05, 0.05))
		RomeFieldTent.scroll(self, will)
		will.verb = "Read the outside"
		will.on_use = func(_by: Player) -> void:
			Captions.say(self, "“To every Roman citizen he gives,\nTo every several man, seventy-five drachmas.”")
		Hands.of(player).take(will)
		sound("card")
	else:
		is_open = false
		sound("lid", Vector3.ZERO, -6.0)
	_show()


func _show() -> void:
	create_tween().tween_property(_lid, "rotation:x", -1.9 if is_open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_handle.prompt = "Open Caesar’s box" if not is_open else "Take Caesar’s will" if not RomeField.holds(self, "caesars_will") else "Shut the box"
	_roll.visible = is_open
