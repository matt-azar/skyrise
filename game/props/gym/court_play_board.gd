extends Prop
## The coach's play board: a steel court with magnets to push around. Drag them, or
## pick one with Space and move it with the walking keys. The origin is the middle
## of the board, on a wall facing +Z.

const HALF := Vector2(0.68, 0.4)
const ROUND := 0.026
const START: Array[Vector2] = [Vector2(-0.2, 0.0), Vector2(-0.34, 0.2), Vector2(-0.34, -0.2), Vector2(-0.52, 0.13), Vector2(-0.52, -0.13),
	Vector2(-0.27, 0.0), Vector2(-0.41, 0.16), Vector2(-0.41, -0.16), Vector2(-0.58, 0.09), Vector2(-0.58, -0.09), Vector2(-0.17, 0.035)]

var spots: Array[Vector2] = START.duplicate()

var _magnets: Array[Node3D] = []
var _post: PropStation
var _picked := -1
var _dragging := false
var _marker: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in START.size():
		var node := pivot(Vector3.ZERO)
		var color := "#e4572e r0.4" if i < 5 else ("#1f57b8 r0.4" if i < 10 else "#f2b632 r0.4")
		var size := ROUND if i < 10 else 0.016
		cylinder(size, 0.012, Vector3(0, 0, 0.006), color, node).rotation.x = PI / 2.0
		if i < 10:
			words(str(i % 5 + 1), 0.03, Vector3(0, 0, 0.013), Color("f1ece0"), "bold", node)
		_magnets.append(node)
	_marker = part(Shapes.tube(GymCourtMeshes.circle(ROUND + 0.007, 0.0, 24), 0.0025, Blocks.material("#1c2b4a r0.5"), 5), Vector3.ZERO)
	_marker.rotation.x = PI / 2.0
	_marker.hide()
	_place()
	_post = station("Move the magnets", "Drag a magnet, or Space to pick one and walk keys to move it", Vector3(1.44, 0.9, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 0.98), Vector3.ZERO)
	_post.wants_mouse = true
	_post.field_of_view = 55.0
	_post.pressed.connect(_pressed)
	_post.began.connect(func() -> void: set_process(true))
	_post.finished.connect(func() -> void:
		_marker.hide()
		_dragging = false
		_picked = -1
		set_process(false))
	set_process(false)


func _place() -> void:
	for i: int in spots.size():
		_magnets[i].position = Vector3(spots[i].x, spots[i].y, 0.012 + i * 0.0002)


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			var at := _under((event as InputEventMouseButton).position)
			_picked = _nearest(at)
			_dragging = _picked >= 0
			_mark()
		else:
			if _dragging:
				sound("gym_court_magnet", Vector3(spots[_picked].x, spots[_picked].y, 0), -10.0)
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_move(_picked, _under((event as InputEventMouseMotion).position))
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		_picked = (_picked + 1) % spots.size()
		sound("gym_court_magnet", Vector3.ZERO, -14.0)
		_mark()


## Where on the board the pointer is.
func _under(pointer: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(pointer))
	var way := global_basis.inverse() * camera.project_ray_normal(pointer)
	if way.z > -0.001:
		return Vector2.INF
	var at := from + way * (-from.z / way.z)
	return Vector2(at.x, at.y)


func _nearest(at: Vector2) -> int:
	var best := -1
	var least := ROUND * 1.8
	for i: int in spots.size():
		if spots[i].distance_to(at) < least:
			least = spots[i].distance_to(at)
			best = i
	return best


func _move(i: int, to: Vector2) -> void:
	if i < 0 or not to.is_finite():
		return
	spots[i] = to.clamp(-HALF + Vector2.ONE * ROUND, HALF - Vector2.ONE * ROUND)
	_place()
	_mark()


func _mark() -> void:
	_marker.visible = _picked >= 0
	if _picked >= 0:
		_marker.position = Vector3(spots[_picked].x, spots[_picked].y, 0.013)


func _process(delta: float) -> void:
	var stick := _post.stick()
	if _picked >= 0 and not _dragging and stick != Vector2.ZERO:
		_move(_picked, spots[_picked] + Vector2(stick.x, -stick.y) * 0.35 * delta)


func capture() -> Variant:
	return spots.map(func(at: Vector2) -> Array: return [snappedf(at.x, 0.001), snappedf(at.y, 0.001)])


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), spots.size()):
		spots[i] = Vector2(state[i][0], state[i][1])
	_place()
