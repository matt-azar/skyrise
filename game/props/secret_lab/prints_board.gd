class_name LabPrintsBoard
extends Prop
## A cork board. Choose a notice, unpin it, move it and pin it again. The origin is
## the board's middle, on the wall.

const SIZE := Vector2(1.36, 0.86)
const SPEED := 0.42 # Meters a second.
const LEAN := 4.0 # Degrees, at most.

## The notices, by their names in tools/assets/lab_prints.py, and where each hangs.
@export var notices: Array = [["clocks", -0.5, 0.22], ["pictures", -0.17, 0.24], ["chairs", 0.17, 0.2], ["millimeter", 0.5, 0.24],
		["pie", -0.5, -0.2], ["carpool", -0.15, -0.21], ["bulb", 0.2, -0.2], ["bowling", 0.52, -0.21]]

var chosen := 0
var is_held := false

var _papers: Array[Node3D] = []
var _station: PropStation


func _ready() -> void:
	part(Blocks.box_mesh(Vector3(SIZE.x, SIZE.y, 0.012), "#a9824f r0.95"), Vector3(0, 0, 0.006))
	part(LabPrintsMade.mesh("cork"), Vector3(0, 0, 0.0145))
	for side: float in [-1.0, 1.0]:
		part(Blocks.rounded_mesh(Vector3(SIZE.x + 0.05, 0.025, 0.024), 0.004, "#b4b1a6 r0.45 m0.3"), Vector3(0, side * (SIZE.y / 2 + 0.0125), 0.012))
		part(Blocks.rounded_mesh(Vector3(0.025, SIZE.y, 0.024), 0.004, "#b4b1a6 r0.45 m0.3"), Vector3(side * (SIZE.x / 2 + 0.0125), 0, 0.012))
	for i: int in notices.size():
		_papers.append(_pin_up(notices[i], i))
	_station = station("Look at the notices", _hint(), Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 1.0), Vector3.ZERO)
	_station.pressed.connect(_on_key)
	_station.began.connect(func() -> void: _choose(chosen))
	_station.finished.connect(_put_back)
	set_physics_process(false)
	remember()


func _pin_up(entry: Array, index: int) -> Node3D:
	var id := "notice_" + String(entry[0])
	var paper := pivot(Vector3(entry[1], entry[2], _depth(index)))
	paper.rotation_degrees.z = (hash(entry[0]) % 100 / 50.0 - 1.0) * LEAN
	part(LabPrintsMade.mesh(id), Vector3.ZERO, paper).visibility_range_end = 30.0
	var pin := lathe([Vector2(0.007, 0.0), Vector2(0.007, 0.002), Vector2(0.004, 0.004), Vector2(0.004, 0.009), Vector2(0.0065, 0.012), Vector2(0.0, 0.014)],
			Vector3(0, LabPrintsMade.size_of(id).y / 2 - 0.013, 0), ["#d8d2be r0.4", "#5d6b73 r0.4", "#2d3a3f r0.4"][index % 3], paper)
	pin.rotation.x = PI / 2.0
	return paper


## Later ones lie over earlier ones.
static func _depth(order: int) -> float:
	return 0.0158 + 0.0012 * order


func _hint() -> String:
	return "[W][A][S][D]  Move it     [Space]  Pin it" if is_held else "[A] [D]  Next notice     [Space]  Unpin it     [Esc]  Leave"


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		if not is_held:
			_lift()
		else:
			_pin()
	elif not is_held:
		if event.is_action_pressed(&"right"):
			_choose(chosen + 1)
		elif event.is_action_pressed(&"left"):
			_choose(chosen - 1)


## Moves the camera in on one notice.
func _choose(which: int) -> void:
	chosen = posmod(which, _papers.size())
	sound("lab_prints_paper", _papers[chosen].position, -16.0, 1.2)
	_look_at_it(0.46)


func _look_at_it(away: float) -> void:
	var paper := _papers[chosen]
	var focus := to_global(Vector3(paper.position.x, paper.position.y, 0))
	_station.aim(Transform3D(Basis.looking_at(-global_basis.z, Vector3.UP), focus + global_basis.z * away))


func _lift() -> void:
	is_held = true
	sound("lab_prints_unpin", _papers[chosen].position, -5.0)
	_papers[chosen].position.z = 0.05
	_station.say_hint(_hint())
	_station.aim(Transform3D(Basis.looking_at(-global_basis.z, Vector3.UP), to_global(Vector3(0, 0, 1.0))))
	set_physics_process(true)


func _pin() -> void:
	is_held = false
	set_physics_process(false)
	var paper := _papers[chosen]
	# It goes on top.
	var order := range(_papers.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _papers[a].position.z < _papers[b].position.z)
	for i: int in order.size():
		_papers[order[i]].position.z = _depth(i)
	sound("lab_prints_pin", paper.position, -5.0)
	fact("lab_notice_moved")
	_station.say_hint(_hint())


func _put_back() -> void:
	if is_held:
		_pin()


func _physics_process(delta: float) -> void:
	var paper := _papers[chosen]
	var push := _station.stick()
	var room := (SIZE - LabPrintsMade.size_of("notice_" + String(notices[chosen][0]))) / 2.0
	paper.position.x = clampf(paper.position.x + push.x * SPEED * delta, -room.x, room.x)
	paper.position.y = clampf(paper.position.y - push.y * SPEED * delta, -room.y, room.y)


## Where each notice hangs, by name.
func capture() -> Dictionary:
	var spots := {}
	for i: int in _papers.size():
		var at := _papers[i].position
		spots[notices[i][0]] = [at.x, at.y, at.z]
	return spots


func restore(state: Dictionary) -> void:
	for i: int in _papers.size():
		var at: Array = state.get(notices[i][0], [])
		if at.size() == 3:
			_papers[i].position = Vector3(at[0], at[1], at[2])
