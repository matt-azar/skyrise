extends Prop
## A chair made to fall apart. It goes to pieces when touched, and it is whole
## again once nobody is looking.

const PAINT := "#9a5a34 r0.6"

var broken := false

var _parts: Array[Node3D] = []
var _whole: Array[Transform3D] = []
var _fallen: Array[Transform3D] = []
var _handle: Interactable
var _unseen := 0.0


func _ready() -> void:
	_piece(Vector3(0, 0.45, 0), func(node: Node3D) -> void: AtticKit.rounded(node, Vector3(0.42, 0.035, 0.4), 0.012, Vector3.ZERO, PAINT),
			Transform3D(Basis.from_euler(Vector3(0.1, 0.5, 0)), Vector3(0.05, 0.05, 0.08)))
	var legs: Array[Vector3] = [Vector3(-0.18, 0.22, 0.17), Vector3(0.18, 0.22, 0.17), Vector3(-0.18, 0.22, -0.17), Vector3(0.18, 0.22, -0.17)]
	for i: int in 4:
		_piece(legs[i], func(node: Node3D) -> void: AtticKit.lathe(node, [Vector2(0.014, -0.22), Vector2(0.02, -0.1), Vector2(0.014, 0.0), Vector2(0.021, 0.1), Vector2(0.016, 0.215)], Vector3.ZERO, PAINT, Vector3.ZERO, 12),
				Transform3D(Basis.from_euler(Vector3(PI / 2.0, i * 1.3 + 0.4, 0)), Vector3([-0.33, 0.34, -0.12, 0.2][i], 0.025, [0.2, 0.05, -0.32, -0.28][i])))
	_piece(Vector3(0, 0.72, -0.18), func(node: Node3D) -> void:
		for x: float in [-0.18, 0.18]:
			AtticKit.lathe(node, [Vector2(0.016, -0.25), Vector2(0.019, 0.0), Vector2(0.014, 0.22), Vector2(0.02, 0.26), Vector2(0, 0.28)], Vector3(x, 0, 0), PAINT, Vector3.ZERO, 12)
		for y: float in [0.05, 0.18]:
			AtticKit.rounded(node, Vector3(0.36, 0.07, 0.016), 0.006, Vector3(0, y, 0), PAINT)
		for x: float in [-0.09, 0.0, 0.09]:
			AtticKit.tube(node, [Vector3(x, -0.25, 0), Vector3(x, 0.03, 0)], 0.008, PAINT, 6),
			Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.05, 0.3, 0)), Vector3(-0.1, 0.035, -0.3)))
	_handle = handle("Sit down, carefully", Vector3(0.5, 0.95, 0.5), Vector3(0, 0.48, 0), func(_by: Player) -> void:
		if not broken:
			_break())
	_show(true)


func _piece(at: Vector3, make: Callable, fallen: Transform3D) -> void:
	var node := pivot(at)
	make.call(node)
	AtticKit.fuse(node)
	_parts.append(node)
	_whole.append(node.transform)
	_fallen.append(fallen)


func _break() -> void:
	broken = true
	_unseen = 0.0
	sound("tv_attic_clatter", Vector3.UP * 0.3, -3.0)
	Captions.say(self, "Balsa wood. Nobody was hurt.", 2.5)
	_show(false)


func _show(instant: bool) -> void:
	_handle.enabled = not broken
	for i: int in _parts.size():
		var goal := _fallen[i] if broken else _whole[i]
		if instant:
			_parts[i].transform = goal
		else:
			var tween := create_tween()
			tween.tween_property(_parts[i], "transform", goal, 0.28 + 0.05 * i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(_parts[i], "position:y", goal.origin.y + 0.03, 0.06)
			tween.tween_property(_parts[i], "position:y", goal.origin.y, 0.07)


func _process(delta: float) -> void:
	if not broken:
		return
	_unseen = 0.0 if AtticKit.is_seen(self, global_position + Vector3.UP * 0.3) else _unseen + delta
	if _unseen > 3.0:
		broken = false
		_show(true)
