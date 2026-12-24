extends Prop
## Drawers that slide out, side by side or stacked. The first may hold a note.

@export var drawer_size := [0.5, 0.18, 0.4]
@export var first_at := [0, 0.5, 0.2] ## The middle of the first drawer's face.
@export var step_by := [0.55, 0, 0]
@export var count := 2
@export var material := "wood"
@export var note := ""
@export var note_at := 0

var drawer: Vector3
var first: Vector3
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = []


func _ready() -> void:
	remember()
	drawer = AtticKit.vec(drawer_size)
	first = AtticKit.vec(first_at)
	var step := AtticKit.vec(step_by)
	for i: int in count:
		var box_node := pivot(first + step * i)
		AtticKit.rounded(box_node, Vector3(drawer.x, drawer.y, 0.018), 0.005, Vector3(0, 0, 0.009), material)
		AtticKit.rounded(box_node, Vector3(minf(drawer.x * 0.35, 0.16), 0.014, 0.02), 0.005, Vector3(0, 0.0, 0.03), AtticKit.BRASS)
		AtticKit.box(box_node, Vector3(drawer.x - 0.04, 0.008, drawer.z), Vector3(0, -drawer.y / 2.0 + 0.02, -drawer.z / 2.0), "#8a6a48 r0.9")
		for side: float in [-1.0, 1.0]:
			AtticKit.box(box_node, Vector3(0.01, drawer.y * 0.7, drawer.z), Vector3(side * (drawer.x / 2.0 - 0.02), -drawer.y * 0.1, -drawer.z / 2.0), "#8a6a48 r0.9")
		AtticKit.fuse(box_node)
		if i == note_at and not note.is_empty():
			var page := Document.new()
			page.text = note
			page.position = Vector3(0, -drawer.y / 2.0 + 0.026, -drawer.z * 0.48)
			page.name = "Note"
			box_node.add_child(page)
		_drawers.append(box_node)
		_open.append(false)
		_handles.append(handle("Open the drawer", Vector3(drawer.x, drawer.y, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void: _slide(i, not _open[i]), box_node))


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), count):
		_slide(i, bool(state[i]), true)


func _slide(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	var goal := first.z + (drawer.z * 0.72 if now else 0.0)
	if instant:
		_drawers[i].position.z = goal
		return
	sound("tv_attic_drawer", first, -8.0, 1.05 if now else 0.92)
	create_tween().tween_property(_drawers[i], "position:z", goal, 0.4).set_trans(Tween.TRANS_SINE)
