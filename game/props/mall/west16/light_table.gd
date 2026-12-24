extends Prop
## Where prints are looked at. The last roll lies here in rows. Any of them can
## be picked up and hung on the wall.

const Photos := preload("res://game/props/mall/west16/photos.gd")
const COLUMNS := 5
const PAPER := Vector2(0.2, 0.15)
const STEP := Vector2(0.215, 0.165)
const TOP := 0.905

var chosen := 0

var _station: PropStation
var _sheets: Array[MeshInstance3D] = []
var _prints: Array[Dictionary] = []


func _ready() -> void:
	_station = station("Look at the pictures", "[A] [D] [W] [S]  Choose      [Space]  Take this one      [Esc]  Leave", Vector3(1.2, 0.2, 0.66), Vector3(0, 0.95, 0), Vector3(0, 1.62, 0.34), Vector3(0, TOP, 0.0))
	_station.pressed.connect(_on_key)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			_arrange())
	_lay_out.call_deferred()


func count() -> int:
	return _prints.size()


func _begin() -> void:
	if Hands.has(self, Photos.ENVELOPE):
		Hands.of(_station.player).discard()
		sound("page", Vector3(0, 0.9, 0), -6.0)
	_lay_out()
	if _prints.is_empty():
		Captions.say(self, "There are no prints on it. Have a camera developed first.")


func _on_key(event: InputEvent) -> void:
	if _prints.is_empty():
		return
	var before := chosen
	if event.is_action_pressed(&"right", true):
		chosen += 1
	elif event.is_action_pressed(&"left", true):
		chosen -= 1
	elif event.is_action_pressed(&"back", true):
		chosen += COLUMNS
	elif event.is_action_pressed(&"forward", true):
		chosen -= COLUMNS
	elif event.is_action_pressed(&"fire"):
		take()
		return
	chosen = clampi(chosen, 0, _prints.size() - 1)
	if chosen != before:
		sound("page", Vector3(0, 0.9, 0), -14.0, 1.2)
		_arrange()


func take() -> void:
	if _prints.is_empty() or not _station.in_use():
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(Photos.held(_prints[chosen]))


func _lay_out() -> void:
	_prints = Photos.last_roll()
	for old: MeshInstance3D in _sheets:
		old.queue_free()
	_sheets.clear()
	for print_: Dictionary in _prints:
		var quad := QuadMesh.new()
		quad.size = PAPER
		var sheet := Photos.paper()
		Photos.put_on(sheet, print_)
		quad.material = sheet
		var node := part(quad, Vector3.ZERO)
		node.visibility_range_end = 9.0
		_sheets.append(node)
	chosen = clampi(chosen, 0, maxi(_prints.size() - 1, 0))
	_arrange()


func _arrange() -> void:
	for i: int in _sheets.size():
		var at := Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, TOP + 0.002 + i * 0.0003, (i / COLUMNS - 1) * STEP.y)
		var flat := Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, ((i * 7) % 5 - 2) * 0.02)
		if i == chosen and _station.in_use(): # Held up to the eye.
			at = Vector3(0, 1.36, 0.17)
			flat = Basis.looking_at(Vector3(0, -0.72, -0.34)) # Its face is +Z, toward the eye.
		create_tween().tween_property(_sheets[i], "transform", Transform3D(flat, at), 0.16)
