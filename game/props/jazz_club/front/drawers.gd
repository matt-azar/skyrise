class_name LullFrontDrawers
extends Prop
## A bank of small drawers of notions. Each opens, and shows what is in it.
## The origin is on the floor at the middle of the back, and the fronts face +Z.

const KINDS: Array[String] = ["BUTTONS", "RIBBON", "SPOOLS", "HOOKS", "LACE", "BUCKLES", "THIMBLES"]
const FINDS: Dictionary[int, String] = {
	1: "Ribbon. One end is tied in a bow around nothing.",
	4: "Lace. And one opera glove, left hand.",
	6: "Thimbles. They have been used as shot glasses.",
	9: "Spools. Most of them are corks.",
	13: "A trumpet mute, filed under Thimbles.",
}

@export var columns := 7
@export var wide := 5.2
@export var low := 0.1
@export var high := 0.8
@export var front := 0.33

var open: Array[bool] = []

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _filled: Array[bool] = []


func _ready() -> void:
	remember()
	var cell := Vector2(wide / columns, (high - low) / 2.0)
	var labels: Array[Array] = []
	for i: int in columns * 2:
		var at := Vector3(-wide / 2.0 + (i % columns + 0.5) * cell.x, high - cell.y * (floori(float(i) / columns) + 1), front)
		var drawer := pivot(at)
		rounded(Vector3(cell.x - 0.014, cell.y - 0.014, 0.022), 0.005, Vector3(0, cell.y / 2.0, 0.0), LullFront.WOOD, drawer)
		rounded(Vector3(0.12, 0.05, 0.006), 0.002, Vector3(0, cell.y * 0.68, 0.013), LullFront.BRASS, drawer)
		box(Vector3(0.105, 0.037, 0.002), Vector3(0, cell.y * 0.68, 0.0165), "#e8dfc6 r0.8", drawer)
		tube([Vector3(-0.045, cell.y * 0.36, 0.01), Vector3(-0.035, cell.y * 0.31, 0.03), Vector3(0.035, cell.y * 0.31, 0.03), Vector3(0.045, cell.y * 0.36, 0.01)], 0.005, LullFront.BRASS, drawer)
		box(Vector3(cell.x - 0.05, 0.008, 0.28), Vector3(0, 0.02, -0.15), "#cbb98f r0.9", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.01, cell.y * 0.62, 0.28), Vector3(side * (cell.x / 2.0 - 0.03), cell.y * 0.32, -0.15), "#cbb98f r0.9", drawer)
		LullFront.merge(drawer)
		var name_of := KINDS[i % KINDS.size()]
		drawer.add_child(_flat(LullFront.lettering([[name_of, 0.017, Vector3(0, cell.y * 0.68, 0.0178)]], "#1e2136 r0.9", "bold")))
		_handles.append(handle("Open the drawer", Vector3(cell.x - 0.02, cell.y - 0.02, 0.05), Vector3(0, cell.y / 2.0, 0.015), func(_player: Player) -> void: _toggle(i), drawer))
		_drawers.append(drawer)
		open.append(false)
		_filled.append(false)


func _flat(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 6.0
	return node


func _toggle(i: int) -> void:
	_show(i, not open[i])
	sound("drawer_open" if open[i] else "drawer_close", _drawers[i].position, -10.0, 1.15)
	if open[i] and FINDS.has(i):
		Captions.say(self, FINDS[i])


func _show(i: int, now: bool, instant := false) -> void:
	open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	if now and not _filled[i]:
		_fill(i)
	var to := front + (0.24 if now else 0.0)
	if instant:
		_drawers[i].position.z = to
	else:
		create_tween().tween_property(_drawers[i], "position:z", to, 0.32).set_trans(Tween.TRANS_SINE)


## Made only when the drawer is first opened.
func _fill(i: int) -> void:
	_filled[i] = true
	var dice := RandomNumberGenerator.new()
	dice.seed = i + 44
	var root := pivot(Vector3(0, 0.03, -0.15), _drawers[i])
	var room := Vector2(wide / columns / 2.0 - 0.08, 0.105)
	var tints: Array[String] = ["#d9694f r0.4", "#e6dabd r0.4", "#3b4d86 r0.4", "#2c2622 r0.3", "#c9a24a r0.35 m0.5", "#6f8a6a r0.4", "#a5b4c4 r0.3"]
	match i % KINDS.size():
		0:
			for n: int in 90:
				var button := cylinder(dice.randf_range(0.007, 0.014), 0.004, Vector3(dice.randf_range(-room.x, room.x), 0.004 + dice.randf() * 0.022, dice.randf_range(-room.y, room.y)), tints[dice.randi() % tints.size()], root)
				button.rotation = Vector3(dice.randf_range(-0.5, 0.5), 0, dice.randf_range(-0.5, 0.5))
		1, 4:
			for n: int in 10:
				var at := Vector3(-room.x + 0.03 + (n % 5) * (room.x * 2 - 0.06) / 4.0, 0.0, -0.05 + floori(n / 5.0) * 0.1)
				cylinder(0.042, 0.03, at + Vector3(0, 0.015, 0), tints[(n * 3 + i) % tints.size()] if i % 7 == 1 else ["#efe6cf r0.95", "#e2d3ae r0.95"][n % 2], root)
				cylinder(0.014, 0.032, at + Vector3(0, 0.016, 0), "#cdbb93 r0.9", root)
		2:
			for n: int in 14:
				var at := Vector3(-room.x + 0.02 + (n % 7) * (room.x * 2 - 0.04) / 6.0, 0, -0.05 + floori(n / 7.0) * 0.1)
				cylinder(0.018, 0.05, at + Vector3(0, 0.025, 0), "#c8a878 r0.8", root)
				cylinder(0.02, 0.034, at + Vector3(0, 0.026, 0), tints[(n * 2 + i) % tints.size()], root)
		_:
			for n: int in 26:
				var at := Vector3(dice.randf_range(-room.x, room.x), 0.006, dice.randf_range(-room.y, room.y))
				if i % KINDS.size() == 6:
					lathe([Vector2(0.01, 0), Vector2(0.0085, 0.018), Vector2(0.005, 0.022), Vector2(0, 0.0225)], at - Vector3(0, 0.004, 0), LullFront.NICKEL, root)
				else:
					var bent: Array[Vector3] = [Vector3(-0.01, 0, 0), Vector3(-0.008, 0, 0.012), Vector3(0.008, 0, 0.012), Vector3(0.01, 0, 0), Vector3(0.0, 0, -0.006), Vector3(-0.01, 0, 0)]
					var hook := tube(bent, 0.0014, LullFront.NICKEL if n % 3 else LullFront.BRASS, root)
					hook.position = at
					hook.rotation.y = dice.randf() * TAU
	if i == 13:
		part(Shapes.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.052, 0.07), Vector2(0.056, 0.1), Vector2(0.03, 0.115), Vector2(0, 0.116)]), Blocks.material(LullFront.COPPER)), Vector3(0.0, 0.045, 0.05), root).rotation.x = -PI / 2.0
	if i == 4:
		for finger: int in 5:
			rounded(Vector3(0.012, 0.008, 0.05 if finger < 4 else 0.035), 0.004, Vector3(0.1 + finger * 0.013, 0.04, 0.02 if finger < 4 else 0.05), "#f0e8d6 r0.9", root)
		rounded(Vector3(0.056, 0.01, 0.1), 0.004, Vector3(0.124, 0.04, 0.09 - 0.03), "#f0e8d6 r0.9", root)
	LullFront.merge(root)


func capture() -> Array:
	return open


func restore(state: Array) -> void:
	for i: int in mini(state.size(), open.size()):
		_show(i, bool(state[i]), true)
