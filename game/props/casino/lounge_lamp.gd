extends Prop
## A table lamp: a red bullet tail light on a chrome fin, with a switch on the cord.

@export var on := true

var _lens: MeshInstance3D


func _ready() -> void:
	remember()
	_lens = lathe([Vector2(0.034, 0), Vector2(0.036, 0.02), Vector2(0.03, 0.07), Vector2(0.016, 0.105), Vector2(0, 0.115)], Vector3(0, 0.13, 0), "#ff4a38 r0.3 g2")
	handle("Switch the lamp", Vector3(0.14, 0.28, 0.14), Vector3(0, 0.13, 0), func(_player: Player) -> void:
		on = not on
		sound("click", Vector3.ZERO, -10.0)
		_show())
	_show()


func _show() -> void:
	_lens.material_override = Blocks.material("#ff5a42 r0.3 g2.2" if on else "#7a1a14 r0.2")


func capture() -> Variant:
	return {"on": on}


func restore(state: Variant) -> void:
	on = bool(state.get("on", on))
	_show()
