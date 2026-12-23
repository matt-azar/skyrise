extends Prop
## A chest of shallow specimen drawers. Each slides open on its own.

const DROP := 0.17
const FIRST := 0.82

var open: Array[bool] = [false, false, false, false]

var _trays: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 4:
		var tray := pivot(Vector3(0, FIRST - DROP * i, 0))
		rounded(Vector3(0.94, 0.15, 0.022), 0.005, Vector3(0, 0, 0.29), "museum_walnut", tray)
		box(Vector3(0.9, 0.01, 0.55), Vector3(0, -0.055, 0), "#2c4038 r0.95", tray)
		for x: float in [-0.45, 0.45]:
			box(Vector3(0.012, 0.08, 0.55), Vector3(x, -0.02, 0), "museum_walnut", tray)
		tube([Vector3(-0.05, -0.012, 0.305), Vector3(-0.04, -0.02, 0.325), Vector3(0.04, -0.02, 0.325), Vector3(0.05, -0.012, 0.305)], 0.005, "museum_brass", tray)
		box(Vector3(0.14, 0.035, 0.002), Vector3(0, 0.035, 0.302), "#efe8d6 r0.8", tray)
		words(["Shark teeth", "Ammonites", "Chips and crumbs", "Not ours"][i], 0.018, Vector3(0, 0.035, 0.304), Color("2a2622"), "typed", tray)
		_fill(i, tray)
		_trays.append(tray)
		_handles.append(handle("Open drawer", Vector3(0.92, 0.15, 0.06), Vector3(0, 0, 0.3), func(_player: Player) -> void: _slide(i, not open[i]), tray))


func capture() -> Array:
	return open


func restore(state: Array) -> void:
	for i: int in mini(state.size(), 4):
		_slide(i, bool(state[i]), true)


func _slide(index: int, now: bool, instant := false) -> void:
	open[index] = now
	_handles[index].prompt = "Close drawer" if now else "Open drawer"
	var to := 0.42 if now else 0.0
	if instant:
		_trays[index].position.z = to
		return
	sound("museum_lab_drawer", _trays[index].position, -12.0, randf_range(0.95, 1.05))
	create_tween().tween_property(_trays[index], "position:z", to, 0.5).set_trans(Tween.TRANS_SINE)
	if now and index == 3:
		Captions.say(self, "One left glove, a door key and a slice of toast, all tagged and dated.")


func _fill(index: int, tray: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = index + 4
	match index:
		0:
			for i: int in 5:
				var tooth := (load("res://art/models/museum_lab_shark/museum_lab_shark.gltf") as PackedScene).instantiate() as Node3D
				tray.add_child(tooth)
				tooth.position = Vector3(-0.32 + 0.16 * i, -0.048, 0.02 + 0.02 * (i % 2))
				tooth.scale = Vector3.ONE * (1.0 - 0.13 * i)
				tooth.rotation.y = random.randf_range(-0.2, 0.2)
			Blocks.light_from_probes(tray)
		1:
			for i: int in 10:
				var middle := Vector3(-0.34 + 0.17 * (i % 5), -0.04, -0.1 + 0.2 * floorf(i / 5.0))
				var path: Array[Vector3] = []
				for j: int in 40:
					var turn := j * 0.42
					path.append(Vector3(cos(turn), 0, sin(turn)) * (0.008 + j * 0.0011))
				var coil := tube(path, 0.0065, ["#8c7355 r0.5", "#6f6a62 r0.5", "#a08a68 r0.4"][i % 3], tray)
				coil.position = middle
				coil.rotation.y = random.randf() * TAU
		2:
			for i: int in 60:
				var size := random.randf_range(0.008, 0.03)
				box(Vector3(size, size * 0.6, size * 0.8), Vector3(random.randf_range(-0.4, 0.4), -0.045, random.randf_range(-0.22, 0.2)),
						["#7d7364 r0.95", "#94886f r0.95", "#5f5a52 r0.95"][i % 3], tray).rotation.y = random.randf() * TAU
		3:
			rounded(Vector3(0.09, 0.02, 0.16), 0.01, Vector3(-0.28, -0.04, 0), "#5a3a28 r0.8", tray)
			for i: int in 4:
				rounded(Vector3(0.018, 0.016, 0.07), 0.007, Vector3(-0.313 + i * 0.022, -0.04, -0.105), "#5a3a28 r0.8", tray)
			tube([Vector3(-0.03, -0.045, 0), Vector3(0.05, -0.045, 0)], 0.004, "museum_brass", tray)
			cylinder(0.014, 0.006, Vector3(-0.04, -0.045, 0), "museum_brass", tray)
			box(Vector3(0.006, 0.004, 0.014), Vector3(0.045, -0.045, 0.008), "museum_brass", tray)
			rounded(Vector3(0.11, 0.014, 0.1), 0.006, Vector3(0.27, -0.043, 0), "#b8823c r0.9", tray)
			for x: float in [-0.28, 0.0, 0.27]:
				box(Vector3(0.07, 0.001, 0.035), Vector3(x + 0.04, -0.049, 0.12), "#efe8d6 r0.8", tray)
