class_name RestPastryDrawers
extends Prop
## The island's three drawers: cutters, spare tips for the piping bag, and matches.

const SHAPES: Array[String] = ["Star cutter", "Heart cutter", "Lily cutter", "Moon cutter"]
const WIDE := 0.8

var open: Array[bool] = [false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _inside: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		_drawers.append(_make(i))
	await FloorManager.breathe(self)
	for i: int in 4:
		var at := Vector3(-0.27 + 0.18 * i, 0.03, -0.12)
		var cutter := _cutter(_drawers[0], i)
		cutter.position = at
		_inside.append(handle("Take the " + SHAPES[i].to_lower(), Vector3(0.15, 0.07, 0.15), at, func(player: Player) -> void: _take_cutter(player, i), _drawers[0]))
		KeptPlace.of(_inside[i], [cutter], "cutter:%d" % i)
	for i: int in 7:
		lathe([Vector2(0.014, 0), Vector2(0.015, 0.002), Vector2(0.004, 0.04), Vector2(0, 0.04)], Vector3(-0.27 + 0.09 * i, 0.014, -0.12 + 0.05 * (i % 2)), "#c9c8c2 r0.25 m0.9", _drawers[1])
	_inside.append(handle("Look through the piping tips", Vector3(0.7, 0.07, 0.2), Vector3(0, 0.03, -0.12), func(_player: Player) -> void:
		sound("penthouse_bedroom_glass", Vector3(0, 0.75, 0.6), -16.0, 1.5)
		Captions.say(self, "There are seven tips: a star, a leaf, a rose, a basket and three plain ones."), _drawers[1]))
	for i: int in 3:
		rounded(Vector3(0.09, 0.02, 0.055), 0.003, Vector3(-0.2 + 0.12 * i, 0.024, -0.12), "#1f6468 r0.7", _drawers[2])
		words("MATCHES", 0.011, Vector3(-0.2 + 0.12 * i, 0.0346, -0.12), Color("e4d8bb"), "deco", _drawers[2]).rotation.x = -PI / 2.0
	_inside.append(handle("Take some matches", Vector3(0.5, 0.07, 0.2), Vector3(-0.05, 0.03, -0.12), func(player: Player) -> void:
		var made := Held.new("matches", "Box of matches", Vector3(0.09, 0.02, 0.055))
		made.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.4, 0)), Vector3(0.16, -0.2, -0.42))
		rounded(Vector3(0.09, 0.02, 0.055), 0.003, Vector3(0, 0.01, 0), "#1f6468 r0.7", made)
		sound("penthouse_bedroom_card_slide", Vector3(1, 0.75, 0.6), -14.0)
		Hands.of(player).take(made), _drawers[2]))
	Blocks.light_from_probes(self)
	_show(true)


func _make(i: int) -> Node3D:
	var made := pivot(Vector3(-0.95 + 0.95 * i, 0.7, 0.55))
	rounded(Vector3(WIDE, 0.13, 0.018), 0.005, Vector3(0, 0.065, 0), "#7fa89c r0.5", made)
	box(Vector3(WIDE - 0.06, 0.008, 0.34), Vector3(0, 0.01, -0.18), "#c39a66 r0.7", made)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.07, 0.34), Vector3(side * (WIDE / 2.0 - 0.03), 0.04, -0.18), "#c39a66 r0.7", made)
	tube([Vector3(-0.07, 0.07, 0.008), Vector3(-0.05, 0.06, 0.03), Vector3(0.05, 0.06, 0.03), Vector3(0.07, 0.07, 0.008)], 0.006, "#b8924a r0.3 m0.85", made)
	_handles.append(handle("", Vector3(WIDE, 0.13, 0.05), Vector3(0, 0.065, 0.015), func(_player: Player) -> void:
		open[i] = not open[i]
		sound("drawer_open" if open[i] else "drawer_close", made.position, -10.0)
		_show(), made))
	return made


func _cutter(root: Node3D, shape: int) -> Node3D:
	var made := pivot(Vector3.ZERO, root)
	var path: Array[Vector3] = []
	for point: Vector2 in RestPastryDough.outline(shape, 0.042):
		path.append(Vector3(point.x, 0, -point.y))
	path.append(path[0])
	for y: float in [0.002, 0.009, 0.016]:
		var ring := tube(path, 0.0036, "#c9b48a r0.3 m0.85", made)
		ring.position.y = y - 0.008
	return made


func _take_cutter(player: Player, shape: int) -> void:
	var made := Held.new("cutter:%d" % shape, SHAPES[shape], Vector3(0.09, 0.03, 0.09))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.14, -0.2, -0.42))
	made.data = {"shape": shape}
	_cutter(made, shape).position.y = 0.01
	sound("hotel_clink", Vector3(-0.9, 0.75, 0.6), -18.0, 1.2)
	Hands.of(player).take(made)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in 3:
		open[i] = bool(was[i]) if i < was.size() else false
	_show(true)


func _show(at_once := false) -> void:
	const NAMES: Array[String] = ["cutters", "piping tips", "odds and ends"]
	for i: int in 3:
		_handles[i].prompt = ("Close the drawer" if open[i] else "Open the drawer of " + NAMES[i])
		var goal := 0.55 + (0.27 if open[i] else 0.0)
		if at_once:
			_drawers[i].position.z = goal
		else:
			create_tween().tween_property(_drawers[i], "position:z", goal, 0.3).set_trans(Tween.TRANS_SINE)
	for i: int in _inside.size(): # Out of reach while the drawer is shut.
		_inside[i].collision_layer = 2 if open[0 if i < 4 else i - 3] else 0
