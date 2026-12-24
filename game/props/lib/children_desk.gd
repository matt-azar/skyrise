class_name LibChildrenDesk
extends Prop
## Mrs. Adeyemi's desk. Its long drawer holds the overdue notices the children wrote.
## The origin is on the floor, and she sits on the +Z side.

const FRONT := Vector3(0, 0.655, 0.235)
const OUT := 0.34
const NOTES := 6

var is_open := false

var _drawer: Node3D
var _hold: Interactable
var _notes: Array[Document] = []
var _slide := 0.0


func _ready() -> void:
	remember()
	_drawer = pivot(FRONT)
	box(Vector3(0.7, 0.105, 0.02), Vector3(0, 0, 0), "lib_oak_loose", _drawer)
	box(Vector3(0.66, 0.008, 0.38), Vector3(0, -0.044, -0.195), "#b98e58 r0.7", _drawer)
	for x: float in [-0.33, 0.33]:
		box(Vector3(0.01, 0.075, 0.38), Vector3(x, -0.01, -0.195), "#b98e58 r0.7", _drawer)
	for x: float in [-0.16, 0.16]:
		lathe([Vector2(0.008, 0), Vector2(0.007, 0.012), Vector2(0.016, 0.02), Vector2(0.012, 0.03), Vector2(0, 0.032)], Vector3(x, 0, 0.01), "lib_brass_loose", _drawer).rotation.x = PI / 2
	for i: int in NOTES:
		var note := Document.new()
		note.text = "lib_children/overdue_%d" % (i + 1)
		note.position = Vector3(-0.21 + (i % 3) * 0.21 + 0.01 * sin(i * 5.0), -0.036 + 0.001 * i, -0.105 - (i / 3) * 0.155)
		note.rotation.y = 0.12 * sin(i * 3.7)
		_drawer.add_child(note)
		_notes.append(note)
	_hold = handle("Open the drawer marked “Excuses”", Vector3(0.74, 0.13, 0.07), Vector3(0, 0, 0.02), func(_p: Player) -> void: open(not is_open), _drawer)
	words("EXCUSES", 0.022, Vector3(0, 0.0, 0.0112), Color("e8d9a8"), "typed", _drawer)
	open(false, true)


func open(on: bool, quietly := false) -> void:
	is_open = on
	_hold.prompt = "Close the drawer" if on else "Open the drawer marked “Excuses”"
	for note: Document in _notes:
		note.enabled = on
		note.collision_layer = Interactable.LAYER if on else 0
		note.visible = on or not quietly
	if quietly:
		_slide = 1.0 if on else 0.0
		_drawer.position = FRONT + Vector3(0, 0, OUT * _slide)
	else:
		sound("lib_children_drawer", FRONT, -7.0, 1.0 if on else 1.1)


func _process(delta: float) -> void:
	var goal := 1.0 if is_open else 0.0
	if _slide != goal:
		_slide = move_toward(_slide, goal, delta * 2.2)
		_drawer.position = FRONT + Vector3(0, 0, OUT * smoothstep(0.0, 1.0, _slide))
		if _slide == 0.0:
			for note: Document in _notes:
				note.visible = false


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	open(bool(state), true)
