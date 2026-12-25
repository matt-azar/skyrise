extends Prop
## An apothecary's chest: twelve small drawers that all open.

const SIZE := Vector3(0.262, 0.165, 0.3)

var _open: Array[bool] = []
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _insides: Array[Node3D] = []
var _names: Array[String] = []


func _ready() -> void:
	remember()
	var data: Array = Building.read_json("res://data/hospital/theater.json").drawers
	for i: int in 12:
		var name_of := String(data[i][0])
		var drawer := pivot(Vector3((i % 3 - 1) * 0.284, 1.36 - (i / 3) * 0.187, 0.0))
		rounded(Vector3(SIZE.x, SIZE.y, 0.02), 0.004, Vector3(0, 0, 0.2), "#4a2a18 r0.32", drawer)
		var inside := pivot(Vector3.ZERO, drawer) # Drawn only while the drawer is out.
		_insides.append(inside)
		box(Vector3(SIZE.x - 0.03, 0.006, SIZE.z), Vector3(0, -SIZE.y / 2.0 + 0.012, 0.045), "#7a5a3c r0.8", inside)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, SIZE.y - 0.03, SIZE.z), Vector3(side * (SIZE.x / 2.0 - 0.018), 0, 0.045), "#7a5a3c r0.8", inside)
		box(Vector3(SIZE.x - 0.03, SIZE.y - 0.03, 0.008), Vector3(0, 0, -0.1), "#7a5a3c r0.8", inside)
		if name_of != "LICORICE" and name_of != "SENNA":
			part(Shapes.sphere(Vector3(SIZE.x - 0.06, 0.05, 0.2), Blocks.material(["#b8a05a r1", "#6a5a8a r1", "", "#8a2a1a r0.8", "#4a2c1a r1", "#c8b48a r1", "#a89468 r1", "#5a6a4a r1", "#d0c4a8 r1", "#7a8a68 r1", "", "#a8a860 r1"][i] as String)), Vector3(0, -SIZE.y / 2.0 + 0.022, 0.04), inside)
		else:
			box(Vector3(0.08, 0.002, 0.05), Vector3(0.02, -SIZE.y / 2.0 + 0.017, 0.08), "#e8dfc6 r0.95", inside).rotation.y = 0.3
		ball(0.013, Vector3(0, -0.035, 0.222), "#ece9de r0.15", drawer)
		box(Vector3(0.17, 0.045, 0.003), Vector3(0, 0.03, 0.211), "#e8dfc6 r0.9", drawer)
		var label := words(name_of, 0.024, Vector3(0, 0.03, 0.2135), Color("2a2622"), "serif_bold", drawer)
		label.visibility_range_end = 7.0
		_names.append(name_of.to_lower())
		_open.append(false)
		_drawers.append(drawer)
		_handles.append(handle("", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(0, 0, 0.21), func(_by: Player) -> void:
			for other: int in range(i % 3, 12, 3): # An open drawer hides the ones below it.
				if other != i and _open[other]:
					_slide(other, false)
			_slide(i, not _open[i]), drawer))
		_slide(i, false, true)


func _slide(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = ("Close the drawer: " if now else "Open the drawer: ") + _names[i]
	var to := 0.2 if now else 0.0
	if instant:
		_drawers[i].position.z = to
		_insides[i].visible = now
		return
	sound("drawer_open" if now else "drawer_close", _drawers[i].position, -14.0, 1.35)
	_insides[i].show()
	var tween := create_tween()
	tween.tween_property(_drawers[i], ^"position:z", to, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _insides[i].visible = _open[i])


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == _open.size():
		for i: int in _open.size():
			_slide(i, bool(state[i]), true)
