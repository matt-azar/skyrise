extends Prop
## The cabinet of lost things under the hats. Six drawers, each with something nobody has
## come back for.

const FRONT := 0.192
const DRAWER := Vector3(0.7, 0.33, 0.34)
const INSIDE: Array[Dictionary] = [
	{"label": "Gloves", "line": "Forty left gloves. The right ones got home."},
	{"label": "Teeth", "line": "One set, smiling. They have heard the joke before."},
	{"label": "Keys", "line": "Eleven keys. None of them has ever missed a door."},
	{"label": "Letters", "line": "A bundle in ribbon. Each one begins: Dear nobody."},
	{"label": "Eyes", "line": "Two glass eyes, one brown, one blue. They are not a pair. They look well together."},
	{"label": "Empty", "line": "Somebody lost nothing, and Madame Rose has kept it for them."},
]

var open: Array[bool] = [false, false, false, false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in INSIDE.size():
		var drawer := pivot(Vector3((i % 3 - 1) * 0.74, 0.66 if i < 3 else 0.29, FRONT))
		var still := pivot(Vector3.ZERO, drawer)
		rounded(Vector3(DRAWER.x, DRAWER.y, 0.022), 0.006, Vector3.ZERO, "rest_wood_loose", still)
		box(Vector3(DRAWER.x - 0.06, 0.012, DRAWER.z), Vector3(0, -0.13, -DRAWER.z / 2.0), "#6a4a2c r0.8", still)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.012, 0.18, DRAWER.z), Vector3(side * (DRAWER.x / 2.0 - 0.036), -0.045, -DRAWER.z / 2.0), "#6a4a2c r0.8", still)
			_rod([Vector3(side * 0.31, -0.12, 0.013), Vector3(side * 0.325, 0.0, 0.016), Vector3(side * 0.28, 0.115, 0.016), Vector3(side * 0.12, 0.13, 0.014)], 0.006, "#b08a45 r0.34 m0.85", still)
		_rod([Vector3(-0.05, -0.05, 0.012), Vector3(-0.045, -0.07, 0.035), Vector3(0, -0.078, 0.042), Vector3(0.045, -0.07, 0.035), Vector3(0.05, -0.05, 0.012)], 0.006, "#b99a55 r0.28 m0.9", still)
		box(Vector3(0.15, 0.046, 0.003), Vector3(0, 0.035, 0.012), "#efe6cc r0.85", still)
		_fill(i, still)
		HotelPaper.merge(still)
		words(INSIDE[i].label, 0.032, Vector3(0, 0.036, 0.0145), Color("2a2018"), "script", drawer)
		_drawers.append(drawer)
		_handles.append(handle("", Vector3(DRAWER.x, DRAWER.y, 0.05), Vector3(0, 0, 0.012), func(_player: Player) -> void: _pull(i), drawer))
		_place(i)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	var saved: Array = state
	for i: int in mini(saved.size(), open.size()):
		open[i] = bool(saved[i])
		_place(i)


func _pull(i: int) -> void:
	open[i] = not open[i]
	sound("drawer_open" if open[i] else "drawer_close", _drawers[i].position, -10.0)
	create_tween().tween_property(_drawers[i], "position:z", FRONT + (0.27 if open[i] else 0.0), 0.4).set_trans(Tween.TRANS_SINE)
	_name_it(i)
	if open[i]:
		Captions.say(self, INSIDE[i].line, 4.0)


func _place(i: int) -> void:
	_drawers[i].position.z = FRONT + (0.27 if open[i] else 0.0)
	_name_it(i)


func _name_it(i: int) -> void:
	_handles[i].prompt = "Close the drawer" if open[i] else "Open the drawer"


func _fill(i: int, drawer: Node3D) -> void:
	var at := Vector3(0, -0.118, -0.16)
	match i:
		0:
			for k: int in 7:
				var where := at + Vector3(-0.24 + k * 0.08, 0.012 + 0.008 * (k % 2), 0.03 * sin(k * 2.0))
				_glove(drawer, Transform3D(Basis(Vector3.UP, sin(k * 1.7) * 0.4), where), ["#e8e2d4 r0.9", "#2a2420 r0.8", "#7a5a34 r0.8", "#4b2440 r0.8"][k % 4])
		1:
			for row: float in [0.0, 0.02]:
				for k: int in 11:
					var turn := (k - 5) * 0.27
					box(Vector3(0.008, 0.012, 0.007), at + Vector3(sin(turn) * 0.036, 0.02 + row, cos(turn) * 0.036), "#f4eedc r0.2", drawer).rotation.y = turn
				part(Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.034, 0.012), Vector2(0, 0.012)]), Blocks.material("#c06a62 r0.4"), 14), at + Vector3(0, 0.005 + row * 1.9, 0), drawer)
		2:
			for k: int in 11:
				var spot := at + Vector3(-0.22 + k * 0.044, 0.006, 0.05 * sin(k * 2.3))
				part(Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.012, 0.004), Vector2(0, 0.004)]), Blocks.material("#8a7a4a r0.4 m0.8"), 10), spot - Vector3(0, 0.002, 0), drawer)
				box(Vector3(0.005, 0.004, 0.06), spot + Vector3(0, 0, 0.035), "#8a7a4a r0.4 m0.8", drawer)
				box(Vector3(0.014, 0.004, 0.008), spot + Vector3(0.006, 0, 0.058), "#8a7a4a r0.4 m0.8", drawer)
		3:
			for k: int in 9:
				box(Vector3(0.15, 0.004, 0.1), at + Vector3(0.002 * sin(k * 3.0), 0.005 + k * 0.0045, 0), "#e8dcc0 r0.9" if k % 2 == 0 else "#dccba4 r0.9", drawer).rotation.y = sin(k * 2.1) * 0.06
			box(Vector3(0.012, 0.045, 0.106), at + Vector3(0, 0.022, 0), "#14565c r0.6", drawer)
		4:
			for k: int in 2:
				ball(0.014, at + Vector3(-0.03 + k * 0.06, 0.018, 0), "#f2eee6 r0.08", drawer)
				ball(0.0075, at + Vector3(-0.03 + k * 0.06, 0.0265, 0.003), "#5a3418 r0.1" if k == 0 else "#2f6a94 r0.1", drawer)
				ball(0.0035, at + Vector3(-0.03 + k * 0.06, 0.0325, 0.004), "#0c0a0a r0.1", drawer)
			rounded(Vector3(0.16, 0.008, 0.08), 0.004, at + Vector3(0, 0.004, 0), "#4b2440 r0.9", drawer)


## Thin rods need few sides.
func _rod(path: Array[Vector3], radius: float, material: String, parent: Node3D) -> void:
	part(Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), 6), Vector3.ZERO, parent)


func _glove(parent: Node3D, where: Transform3D, paint: String) -> void:
	for k: int in 4:
		var finger := part(Shapes.sphere(Vector3(0.0135, 0.012, 0.066), Blocks.material(paint), 6), where * Vector3((k - 1.5) * 0.0135, 0, 0.055), parent)
		finger.rotation = where.basis.get_euler()
	var palm := rounded(Vector3(0.056, 0.014, 0.09), 0.006, where * Vector3.ZERO, paint, parent)
	palm.rotation = where.basis.get_euler()
