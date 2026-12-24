extends Prop
## A box marked HEART. "They could not find a heart within the beast."

var _lid: Node3D
var _voice: Voice
var _open := false
var _use: Interactable


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.15, -0.1))
	part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.3, 0.02, 0.21), Vector3(0, 0.01, 0.105), "#5a3a22"], [RomeTiringShapes.block(0.02, 0.024, 0.212), Vector3(-0.1, 0.01, 0.105), "#34322f"], [RomeTiringShapes.block(0.02, 0.024, 0.212), Vector3(0.1, 0.01, 0.105), "#34322f"]]), Vector3.ZERO, _lid)
	words("HEART", 0.05, Vector3(0, 0.08, 0.1035), Color("e6d6b0"), "serif_bold")
	words("beast's, one", 0.03, Vector3(0, 0.035, 0.1035), Color("e6d6b0"), "hand")
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0))
	_use = handle("Open the box marked HEART", Vector3(0.32, 0.22, 0.24), Vector3(0, 0.1, 0.02), func(_player: Player) -> void:
		_open = not _open
		sound("rome_tiring_lid", Vector3(0, 0.1, 0), -10.0, 1.4)
		create_tween().tween_property(_lid, "rotation:x", -1.9 if _open else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		_use.prompt = "Shut the box" if _open else "Open the box marked HEART"
		if _open:
			_voice.speak("rome_tiring/heart"))
