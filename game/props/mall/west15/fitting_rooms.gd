extends Prop
## Four fitting rooms with curtains. One of them is taken.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const COUNT := 4
const WIDE := 1.3
const TAKEN := 2
const RAIL := 2.06

## Which curtains are open.
var open: Array = [true, false, false, false]
## True while shoes show under the third curtain.
var occupied := true
var asked := false

var _curtains: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _shoes: Node3D
var _quiet := 0.0


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var curtain := Stock.model("curtain", self, Vector3(_x(i), RAIL, 0.72))
		curtain.material_override = Blocks.material("#6a2a5a r0.95" if i % 2 == 0 else "#1f7a78 r0.95")
		_curtains.append(curtain)
		_handles.append(handle("", Vector3(WIDE - 0.1, 1.9, 0.12), Vector3(_x(i), 1.08, 0.74), _pull.bind(i)))
	_shoes = pivot(Vector3(_x(TAKEN) + 0.1, 0.012, 0.66))
	Stock.model("pair_pump_red", _shoes, Vector3.ZERO, 6)
	_show(true)


func capture() -> Variant:
	return {"open": open, "occupied": occupied}


func restore(state: Variant) -> void:
	open = (state as Dictionary).open
	occupied = (state as Dictionary).occupied
	get_tree().call_group(Stock.FOLK, &"wear_red", not occupied)
	_show(true)


func _pull(_player: Player, i: int) -> void:
	if i == TAKEN and occupied:
		if not asked: # It is only polite.
			asked = true
			Captions.say(self, "Somebody clears their throat.")
			var shuffle := create_tween()
			for side: float in [0.02, -0.015, 0.0]:
				shuffle.tween_property(_shoes, "position:x", _x(TAKEN) + 0.1 + side, 0.09)
			sound("mall_w15_step_heel_0", Vector3(_x(i), 0.1, 0.5), -20.0, 0.9)
			return
		occupied = false
		_step_back()
		await get_tree().create_timer(0.55, false).timeout
		if not is_inside_tree():
			return
		get_tree().call_group(Stock.FOLK, &"wear_red", true)
	open[i] = not open[i]
	_quiet = 0.0
	sound("curtain", Vector3(_x(i), 1.4, 0.7), -10.0, randf_range(1.15, 1.3))
	_show(false)


## The toes draw back behind the curtain.
func _step_back() -> void:
	var tween := create_tween()
	tween.tween_property(_shoes, "position:z", 0.42, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_shoes.hide)
	sound("mall_w15_step_heel_1", Vector3(_x(TAKEN), 0.1, 0.4), -16.0, 0.9)
	await get_tree().create_timer(0.25, false).timeout
	sound("mall_w15_step_heel_2", Vector3(_x(TAKEN), 0.1, 0.2), -20.0, 0.9)


## Leave the third curtain closed for a while and it will be taken again.
func _process(delta: float) -> void:
	if occupied or open[TAKEN]:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_in_frustum(_shoes.global_position):
		return
	_quiet += delta
	if _quiet > 25.0:
		occupied = true
		asked = false
		get_tree().call_group(Stock.FOLK, &"wear_red", false)
		_show(true)


func _show(at_once: bool) -> void:
	if occupied:
		_shoes.show()
		_shoes.position = Vector3(_x(TAKEN) + 0.1, 0.012, 0.66)
	elif at_once:
		_shoes.hide()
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
