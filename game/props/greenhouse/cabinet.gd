extends Prop
## Base for cabinets with a grid of little drawers or doors, one open at a time.
## All the fronts draw together. What is inside is only there while it is open.

const SECONDS := 0.55

var columns := 1
var rows := 1
## The middle of the front at the lower left, and the step to its neighbors.
var first := Vector3.ZERO
var step := Vector2.ONE
var front_size := Vector2(0.3, 0.1)
## The one that is open, or -1.
var open_one := -1

var _fronts: MultiMeshInstance3D
var _handles: Array[Interactable] = []
var _inside: Array[Node3D] = []


## Call from _ready() once the values above are set.
func _set_up(front: Mesh) -> void:
	remember()
	_fronts = MultiMeshInstance3D.new()
	_fronts.multimesh = MultiMesh.new()
	_fronts.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_fronts.multimesh.mesh = front
	_fronts.multimesh.instance_count = columns * rows
	_fronts.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_fronts)
	for i: int in columns * rows:
		_fronts.multimesh.set_instance_transform(i, _pose(i, 0.0))
		_inside.append(null)
		_handles.append(handle("", Vector3(front_size.x, front_size.y, 0.05), middle_of(i) + Vector3(0, 0, 0.025),
				func(_player: Player) -> void: open(-1 if open_one == i else i)))
		_name(i)


func middle_of(i: int) -> Vector3:
	return first + Vector3((i % columns) * step.x, floori(float(i) / columns) * step.y, 0)


## Opens one and closes whichever was open. -1 only closes.
func open(i: int, instant := false) -> void:
	if i == open_one:
		return
	var before := open_one
	open_one = i
	for changed: int in [before, i]:
		if changed < 0:
			continue
		_name(changed)
		if changed == i:
			if _inside[i] != null:
				_inside[i].free()
			_inside[i] = pivot(middle_of(i))
			_fill(i, _inside[i])
			Blocks.light_from_probes(_inside[i])
		if instant:
			_move(1.0 if changed == i else 0.0, changed)
			_moved(changed)
		else:
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_method(_move.bind(changed), 0.0 if changed == i else 1.0, 1.0 if changed == i else 0.0, SECONDS)
			tween.tween_callback(_moved.bind(changed))
	if not instant:
		_opened(i if i >= 0 else before, i >= 0)


func capture() -> Variant:
	return open_one


func restore(state: Variant) -> void:
	open(clampi(int(state), -1, columns * rows - 1), true)


func _move(amount: float, i: int) -> void:
	var pose := _pose(i, amount)
	_fronts.multimesh.set_instance_transform(i, pose)
	if _inside[i] != null:
		_slide(_inside[i], i, amount)


func _moved(i: int) -> void:
	if i != open_one and _inside[i] != null:
		_inside[i].queue_free()
		_inside[i] = null


func _name(i: int) -> void:
	_handles[i].prompt = ("Close " if i == open_one else "Open ") + _title(i)


## Where a front is, from 0 for shut to 1 for open.
func _pose(i: int, _amount: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, middle_of(i))


func _title(_i: int) -> String:
	return "the drawer"


## Puts things in `inside`, whose origin is the middle of the front when shut.
func _fill(_i: int, _inside_node: Node3D) -> void:
	pass


func _slide(_inside_node: Node3D, _i: int, _amount: float) -> void:
	pass


func _opened(_i: int, _now_open: bool) -> void:
	pass
