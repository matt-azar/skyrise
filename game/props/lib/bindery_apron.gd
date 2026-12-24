extends Prop
## Wren's apron on its hook. It can be worn, though only the pockets show it.

var worn := false

var _cloth: Node3D
var _tap: Interactable


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3(0, 0, 0.05))
	var hide := "#5a4330 r0.8"
	part(Ironwork.join([
		[Shapes.prism(PackedVector2Array([Vector2(-0.27, 0.72), Vector2(-0.24, 0.7), Vector2(0.24, 0.7), Vector2(0.27, 0.72), Vector2(0.23, 1.2), Vector2(0.11, 1.32), Vector2(0.1, 1.58), Vector2(-0.1, 1.58), Vector2(-0.11, 1.32), Vector2(-0.23, 1.2)]), 0.01, Blocks.material(hide)), Vector3.ZERO],
		[Ironwork.box(Vector3(0.3, 0.17, 0.008), 0.003, "#4c3828 r0.85"), Vector3(0, 1.02, 0.008)], [Ironwork.box(Vector3(0.004, 0.17, 0.004), 0.0, "#2f231a r0.9"), Vector3(0.03, 1.02, 0.014)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.09, 1.57, 0), Vector3(-0.05, 1.67, 0.012), Vector3(0, 1.715, 0.02), Vector3(0.05, 1.67, 0.012), Vector3(0.09, 1.57, 0)]), 0.007, Blocks.material(hide), 6), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(-0.23, 1.2, 0), Vector3(-0.27, 1.05, 0.01), Vector3(-0.25, 0.86, 0.012)]), 0.004, Blocks.material("#c9b98f r1"), 5), Vector3.ZERO],
		[Ironwork.box(Vector3(0.022, 0.2, 0.005), 0.002, "#e9e0c8 r0.35"), Transform3D(Basis(Vector3.BACK, 0.1), Vector3(-0.07, 1.09, 0.007))], [Ironwork.box(Vector3(0.11, 0.09, 0.001), 0.0, "#16161a r0.8"), Vector3(0.12, 0.86, 0.006)],
	] as Array[Array]), Vector3.ZERO, _cloth)
	_tap = handle("Tie on the apron", Vector3(0.5, 1.0, 0.12), Vector3(0, 1.22, 0.06), func(_player: Player) -> void:
		worn = not worn
		sound("lib_bindery_rub", Vector3(0, 1.3, 0.05), -10.0, 0.6)
		_show()
		Captions.say(self, "It fits. In the pocket: string, a bone folder, half a cookie." if worn else "Back on its hook, no cleaner.", 3.0))
	_show()


func _show() -> void:
	_cloth.visible = not worn
	_tap.prompt = "Hang up the apron" if worn else "Tie on the apron"


func capture() -> Dictionary:
	return {"worn": worn}


func restore(state: Dictionary) -> void:
	worn = bool(state.get("worn", false))
	_show()
