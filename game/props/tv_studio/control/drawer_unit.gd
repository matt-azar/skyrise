extends Prop
## Three desk drawers. The top one can hold something to read.

@export var paper := ""

var open: Array[bool] = [false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var drawer := pivot(Vector3(0, 0.56 - i * 0.2, 0.25))
		rounded(Vector3(0.37, 0.185, 0.018), 0.004, Vector3.ZERO, "wood", drawer)
		rounded(Vector3(0.12, 0.014, 0.018), 0.005, Vector3(0, 0.03, 0.017), "#b08a45 r0.3 m1", drawer)
		box(Vector3(0.33, 0.006, 0.38), Vector3(0, -0.07, -0.2), "#3a2c20 r0.8", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, 0.12, 0.38), Vector3(side * 0.165, -0.01, -0.2), "#3a2c20 r0.8", drawer)
		box(Vector3(0.33, 0.12, 0.008), Vector3(0, -0.01, -0.39), "#3a2c20 r0.8", drawer)
		_drawers.append(drawer)
		var use := handle("Open the drawer", Vector3(0.37, 0.185, 0.05), Vector3(0, 0, 0.005), func(_player: Player) -> void: _slide(i, not open[i]), drawer)
		use.name = "Drawer%d" % (i + 1)
		_handles.append(use)
	if not paper.is_empty():
		var note := Document.new()
		note.text = paper
		note.position = Vector3(0, -0.062, -0.19)
		_drawers[0].add_child(note)
	for i: int in 4: # Pencils.
		var pencil := cylinder(0.0035, 0.17, Vector3(-0.09 + i * 0.022, -0.063, -0.15 - i * 0.008), ["#c79a3a r0.5", "#c79a3a r0.5", "#a02a20 r0.5", "#2f6f73 r0.5"][i], _drawers[1])
		pencil.rotation = Vector3(PI / 2.0, 0.1 * i, 0)
	cylinder(0.03, 0.022, Vector3(0.09, -0.056, -0.14), "#e2d8c2 r0.4", _drawers[1])
	for i: int in 3: # Tape reels in boxes.
		rounded(Vector3(0.19, 0.022, 0.12), 0.003, Vector3(0.02 - i * 0.006, -0.056 + i * 0.023, -0.13), ["#14213d r0.6", "#c9652a r0.6", "#2f6f73 r0.6"][i], _drawers[2])


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in 3:
		_slide(i, bool(state[i]), true)


func _slide(which: int, now: bool, instant := false) -> void:
	open[which] = now
	_handles[which].prompt = "Close the drawer" if now else "Open the drawer"
	var to := 0.25 + (0.3 if now else 0.0)
	if instant:
		_drawers[which].position.z = to
		return
	sound("door_open" if now else "door_close", _drawers[which].position, -18.0, 1.6)
	create_tween().tween_property(_drawers[which], "position:z", to, 0.35).set_trans(Tween.TRANS_SINE)
