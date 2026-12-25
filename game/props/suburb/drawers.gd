class_name SuburbDrawers
extends Prop
## Drawers in a chest, a desk or a bench. Each face is [width, height, x, y, z].

@export var faces: Array = []
@export var deep := 0.36
@export var shape := "furniture/chests dresser_drawer" ## Its file and part.
@export var holds: Array = [] ## For each drawer: "cloth", "keys", "tools", "paper", "forks" or "".

var _open: Array[bool] = []
var _slides: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _insides: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in faces.size():
		var face: Array = faces[i]
		var size := Vector3(face[0], face[1], 0.02)
		var slide := pivot(Vector3(face[2], face[3], face[4]))
		part(SuburbKit.mesh(shape.get_slice(" ", 0), shape.get_slice(" ", 1)), Vector3.ZERO, slide)
		var inside := pivot(Vector3.ZERO, slide)
		_insides.append(inside)
		_fill(String(holds[i]) if i < holds.size() else "", inside, size)
		var made := handle("", size + Vector3(0, 0, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: pull(i, not _open[i]), slide)
		made.name = "Drawer%d" % (i + 1)
		_open.append(false)
		_slides.append(slide)
		_handles.append(made)
		pull(i, false, true)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _open.size()):
		pull(i, bool(state[i]), true)


func pull(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	_insides[i].visible = now or not instant
	var z := float(faces[i][4]) + (deep * 0.72 if now else 0.0)
	if instant:
		_slides[i].position.z = z
		return
	sound("drawer_open" if now else "drawer_close", _slides[i].position, -14.0, randf_range(0.95, 1.05))
	create_tween().tween_property(_slides[i], ^"position:z", z, 0.35).set_trans(Tween.TRANS_SINE)


func _fill(what: String, slide: Node3D, size: Vector3) -> void:
	if what.is_empty():
		return
	var low := Vector3(0, -size.y * 0.35 + 0.006, 0)
	if what == "cloth" and size.x < 0.8: # Two piles instead of three.
		for side: float in [-1.0, 1.0]:
			part(SuburbKit.mesh("things/bench", "cloth"), low + Vector3(side * size.x * 0.22 + 0.04, 0, 0), slide).scale = Vector3(0.7, 1, 1)
		return
	part(SuburbKit.mesh("things/bench", {"cloth": "cloths", "paper": "papers"}.get(what, what)), low, slide)
	if what == "keys": # Every house has the key to every house.
		for k: int in 4:
			words(["4", "6", "8", "10"][k], 0.022, low + Vector3((k - 1.5) * 0.06, 0.0065, -0.056), Color("#7a2a22"), "serif_bold", slide).rotation.x = -PI / 2.0
