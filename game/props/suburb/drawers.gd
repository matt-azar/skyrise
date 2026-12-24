class_name SuburbDrawers
extends Prop
## Drawers in a chest, a desk or a bench. Each face is [width, height, x, y, z].

@export var faces: Array = []
@export var deep := 0.36
@export var material := "#f0ece0 r0.45"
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
		rounded(size, 0.005, Vector3.ZERO, material, slide)
		for side: float in ([-0.25, 0.25] if size.x > 0.6 else [0.0]):
			ball(0.014, Vector3(size.x * side, 0, 0.022), "brass", slide)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.01, size.y * 0.7, deep), Vector3(side * (size.x / 2 - 0.02), 0, -deep / 2), "#b99a72 r0.8", slide)
		box(Vector3(size.x - 0.04, size.y * 0.7, 0.01), Vector3(0, 0, -deep), "#b99a72 r0.8", slide)
		box(Vector3(size.x - 0.04, 0.008, deep), Vector3(0, -size.y * 0.35, -deep / 2), "#b99a72 r0.8", slide)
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
	var low := -size.y * 0.35 + 0.006
	match what:
		"cloth":
			for k: int in 3:
				rounded(Vector3(size.x * 0.27, size.y * 0.42, deep * 0.7), 0.02, Vector3((k - 1) * size.x * 0.3, low + size.y * 0.21, -deep / 2), ["#e7e2d4 r0.95", "#a9c0d9 r0.95", "#e7e2d4 r0.95"][k], slide)
		"paper":
			for k: int in 3:
				box(Vector3(0.2, 0.004, 0.27), Vector3(0.01 * k, low + 0.004 * k, -deep / 2), "#efe8d6 r0.9", slide).rotation.y = 0.1 * k
			tube([Vector3(-0.08, low + 0.02, -0.12), Vector3(0.08, low + 0.02, -0.14)], 0.004, "#d8a824 r0.5", slide)
		"forks":
			for k: int in 8:
				box(Vector3(0.012, 0.005, 0.17), Vector3((k - 3.5) * 0.034, low + 0.006, -deep / 2), "#d4d6d8 r0.25 m0.9", slide)
		"keys": # Every house has the key to every house.
			for k: int in 4:
				var x := (k - 1.5) * 0.06
				tube([Vector3(x, low + 0.006, -0.12), Vector3(x, low + 0.006, -0.17)], 0.004, "brass", slide)
				cylinder(0.013, 0.005, Vector3(x, low + 0.006, -0.11), "brass", slide)
				box(Vector3(0.03, 0.004, 0.045), Vector3(x, low + 0.004, -0.06), "#efe8d6 r0.9", slide)
				words(["4", "6", "8", "10"][k], 0.022, Vector3(x, low + 0.008, -0.06), Color("#7a2a22"), "serif_bold", slide).rotation.x = -PI / 2.0
		"tools":
			for k: int in 3:
				var x := (k - 1) * 0.09
				tube([Vector3(x, low + 0.014, -0.08), Vector3(x, low + 0.014, -0.17)], 0.011, ["#b3322c r0.4", "#d8a824 r0.4", "#3a7a55 r0.4"][k], slide)
				tube([Vector3(x, low + 0.012, -0.17), Vector3(x, low + 0.012, -0.28)], 0.004, "chrome", slide)
