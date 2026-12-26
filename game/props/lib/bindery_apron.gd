extends Prop
## Wren's apron on its hook. It can be worn, though only the pockets show it.

var worn := false

var _cloth: Node3D
var _tap: Interactable


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3(0, 0, 0.05))
	part(LibThings.mesh("apron", "Apron"), Vector3.ZERO, _cloth)
	_tap = handle("Tie on the apron", Vector3(0.5, 1.0, 0.12), Vector3(0, 1.22, 0.06), func(_player: Player) -> void:
		worn = not worn
		sound("lib_bindery_rub", Vector3(0, 1.3, 0.05), -10.0, 0.6)
		_show()
		Captions.say(self, "You put on the apron. There is a bone folder in the pocket." if worn else "You hang the apron on its hook.", 3.0))
	_show()


func _show() -> void:
	_cloth.visible = not worn
	_tap.prompt = "Hang up the apron" if worn else "Tie on the apron"


func capture() -> Dictionary:
	return {"worn": worn}


func restore(state: Dictionary) -> void:
	worn = bool(state.get("worn", false))
	_show()
