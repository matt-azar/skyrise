extends Prop
## Five sheep in the shop window and a fence for them to jump. The board counts.

const Pieces := preload("res://game/props/mall/pieces.gd")

var count := 4812

var _sheep: Array[Node3D] = []
var _order: Array[int] = [0, 1, 2, 3, 4]
var _board: Label3D
var _busy := false


func _ready() -> void:
	remember()
	var fleece := Pieces.of("mall_sheep", "Sheep")
	for i: int in 5:
		var one := pivot(_home(i))
		one.rotation.y = PI / 2.0
		part(fleece, Vector3.ZERO, one).visibility_range_end = 0.0
		_sheep.append(one)
	_board = words("", 0.13, Vector3(0.62, 1.98, -0.035), Color("ffd890"), "terminal")
	_board.double_sided = false
	var back := words("", 0.13, Vector3(0.62, 1.98, 0.035), Color("ffd890"), "terminal")
	back.name = "Back"
	back.rotation.y = 0.0
	_board.rotation.y = PI
	handle("Count a sheep", Vector3(0.16, 0.16, 0.14), Vector3(-1.75, 1.06, -0.27), func(_player: Player) -> void: _jump())
	_count()


func capture() -> Variant:
	return {"count": count, "order": _order}


func restore(state: Variant) -> void:
	count = int(state.count)
	_order.assign((state.order as Array).map(func(n: Variant) -> int: return int(n)))
	for i: int in 5:
		_sheep[_order[i]].position = _home(i)
	_count()


## Three wait on the left and two have been over.
func _home(place: int) -> Vector3:
	return Vector3([-0.42, -0.95, -1.48, 1.55, 0.95][place], 0.36, 0.0)


func _jump() -> void:
	sound("button", Vector3(-1.75, 1.0, -0.2), -6.0)
	if _busy:
		return
	_busy = true
	var jumper := _sheep[_order[0]]
	var from := jumper.position
	var leap := create_tween()
	leap.tween_method(func(t: float) -> void:
		jumper.position = Vector3(lerpf(from.x, 0.5, t), from.y + sin(t * PI) * 0.62, from.z)
		jumper.rotation = Vector3(lerpf(-0.5, 0.45, t), PI / 2.0, 0), 0.0, 1.0, 0.75)
	sound("mall_beds_baa", Vector3(-0.3, 0.8, 0), -6.0, randf_range(0.85, 1.2))
	await leap.finished
	jumper.rotation = Vector3(0, PI / 2.0, 0)
	sound("mall_beds_counter", Vector3(0.6, 2, 0), -4.0)
	count += 1
	_count()
	# The queue closes up, and the first one over goes round the back.
	var last := _sheep[_order[3]]
	last.position = Vector3(-2.0, 0.36, 0)
	var next := [_order[1], _order[2], _order[3], _order[4], _order[0]]
	_order.assign(next)
	var walk := create_tween().set_parallel()
	for i: int in 5:
		walk.tween_property(_sheep[_order[i]], "position", _home(i), 0.7).set_trans(Tween.TRANS_SINE)
	await walk.finished
	_busy = false


func _count() -> void:
	_board.text = str(count)
	(get_node(^"Back") as Label3D).text = str(count)
