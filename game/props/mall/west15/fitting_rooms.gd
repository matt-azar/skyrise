extends Prop
## Four fitting rooms with curtains. A pair of shoes was left in the third.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const COUNT := 4
const WIDE := 1.3
const SHOES_IN := 2
const RAIL := 2.06

## Which curtains are open.
var open: Array = [true, false, false, false]

var _curtains: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var curtain := Stock.model("curtain", self, Vector3(_x(i), RAIL, 0.72))
		curtain.material_override = Blocks.material("#6a2a5a r0.95" if i % 2 == 0 else "#1f7a78 r0.95")
		_curtains.append(curtain)
		_handles.append(handle("", Vector3(WIDE - 0.1, 1.9, 0.12), Vector3(_x(i), 1.08, 0.74), _pull.bind(i)))
	Stock.model("pair_pump_red", self, Vector3(_x(SHOES_IN) + 0.1, 0.012, 0.66), 6)
	_show(true)


func capture() -> Variant:
	return {"open": open}


func restore(state: Variant) -> void:
	open = (state as Dictionary).open
	_show(true)


func _pull(_player: Player, i: int) -> void:
	open[i] = not open[i]
	sound("curtain", Vector3(_x(i), 1.4, 0.7), -10.0, randf_range(1.15, 1.3))
	_show(false)


func _show(at_once: bool) -> void:
	for i: int in COUNT:
		_handles[i].prompt = "Close the curtain" if open[i] else "Open the curtain"
		var wide := 0.24 if open[i] else WIDE - 0.1
		var x := _x(i) - (WIDE / 2.0 - 0.17 if open[i] else 0.0)
		var shape := _handles[i].get_node(^"Shape") as CollisionShape3D
		(shape.shape as BoxShape3D).size.x = 0.34 if open[i] else WIDE - 0.1
		_handles[i].position.x = x
		if at_once:
			_curtains[i].scale.x = wide
			_curtains[i].position.x = x
		else:
			var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_curtains[i], "scale:x", wide, 0.6)
			tween.tween_property(_curtains[i], "position:x", x, 0.6)


func _x(i: int) -> float:
	return (i - (COUNT - 1) / 2.0) * WIDE
