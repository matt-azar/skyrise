extends Prop
## The waiters' dresser: two drawers of silver, two doors with plates behind them, and
## a pair of candelabra.

const FRONT := 0.24
const WOOD := "rest_wood_loose"
const GILT := "#b08a45 r0.34 m0.85"
const SILVER := "#c9c8c2 r0.22 m0.95"

var open: Array[bool] = [false, false, false, false] # Two drawers, then two doors.
var lit: Array[bool] = [true, true]

var _moving: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _flames: Array[Node3D] = []
var _candles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 2:
		_add_drawer(i)
	for i: int in 2:
		_add_door(i)
	await FloorManager.breathe(self)
	for i: int in 2:
		_add_candles(i)
	Blocks.light_from_probes(self)
	_show(true)


func _add_drawer(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	var drawer := pivot(Vector3(side * 0.415, 0.7, 0))
	rounded(Vector3(0.8, 0.17, 0.024), 0.008, Vector3(0, 0.087, FRONT), WOOD, drawer)
	box(Vector3(0.76, 0.012, 0.42), Vector3(0, 0.012, 0.02), "#14565c r0.9", drawer)
	for x: float in [-0.38, 0.38]:
		box(Vector3(0.012, 0.1, 0.42), Vector3(x, 0.056, 0.02), WOOD, drawer)
	tube([Vector3(-0.1, 0.1, FRONT + 0.012), Vector3(-0.06, 0.075, FRONT + 0.035), Vector3(0, 0.07, FRONT + 0.04), Vector3(0.06, 0.075, FRONT + 0.035), Vector3(0.1, 0.1, FRONT + 0.012)], 0.007, GILT, drawer)
	for k: int in 9: # Silver in rows.
		var x := -0.3 + 0.075 * k
		box(Vector3(0.012, 0.004, 0.2), Vector3(x, 0.022, 0.03), SILVER, drawer)
		if i == 0:
			box(Vector3(0.024, 0.004, 0.06), Vector3(x, 0.022, -0.09), SILVER, drawer)
		else:
			part(Shapes.sphere(Vector3(0.032, 0.008, 0.05), Blocks.material(SILVER), 8), Vector3(x, 0.022, -0.09), drawer)
	_moving.append(drawer)
	_handles.append(handle("", Vector3(0.78, 0.16, 0.08), Vector3(0, 0.087, FRONT + 0.02), func(_player: Player) -> void: _toggle(i), drawer))


func _add_door(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	var door := pivot(Vector3(side * 0.825, 0.1, FRONT))
	var wide := 0.8
	rounded(Vector3(wide, 0.56, 0.024), 0.008, Vector3(-side * wide / 2.0, 0.28, 0), WOOD, door)
	# A lily on each, its stem curling toward the other.
	var stem: Array[Vector3] = [Vector3(-0.3, -0.2, 0), Vector3(-0.12, -0.16, 0), Vector3(0.03, -0.04, 0), Vector3(0.0, 0.1, 0), Vector3(0.12, 0.19, 0), Vector3(0.27, 0.16, 0), Vector3(0.28, 0.06, 0), Vector3(0.21, 0.05, 0)]
	for k: int in stem.size():
		stem[k] = Vector3(-side * (wide / 2.0 + stem[k].x), 0.28 + stem[k].y, 0.016)
	tube(stem, 0.009, GILT, door)
	for k: int in 5:
		rounded(Vector3(0.026, 0.09, 0.012), 0.005, Vector3(-side * (wide / 2.0 - 0.02) + (k - 2) * 0.026, 0.4 - 0.008 * absf(k - 2), 0.017), GILT, door).rotation.z = -(k - 2) * 0.35
	ball(0.014, Vector3(-side * (wide - 0.05), 0.3, 0.03), GILT, door)
	_moving.append(door)
	_handles.append(handle("", Vector3(wide * 0.92, 0.5, 0.06), Vector3(-side * wide / 2.0, 0.28, 0.01), func(_player: Player) -> void: _toggle(2 + i), door))
	for pile: int in 2: # Plates by the pile, waiting for the eight o'clock seating.
		for k: int in 7 - 3 * pile:
			lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.13, 0.012), Vector2(0.131, 0.015), Vector2(0.08, 0.005), Vector2(0, 0.005)], Vector3(side * (0.23 + 0.32 * pile), 0.1 + 0.011 * k, 0.03), RestDish.PLATE)


func _add_candles(i: int) -> void:
	var at := Vector3(-0.55 if i == 0 else 0.55, 0.915, 0.03)
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.065, 0.01), Vector2(0.016, 0.03), Vector2(0.011, 0.14), Vector2(0.02, 0.16), Vector2(0.009, 0.2), Vector2(0, 0.2)], at, SILVER)
	var flames := pivot(at)
	for k: int in 3:
		var x := (k - 1) * 0.1
		var y := 0.24 if k == 1 else 0.2
		if k != 1:
			tube([Vector3(at.x, at.y + 0.13, at.z), Vector3(at.x + x * 0.6, at.y + 0.11, at.z), Vector3(at.x + x, at.y + 0.15, at.z), Vector3(at.x + x, at.y + y, at.z)], 0.006, SILVER)
		lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.02, 0.008), Vector2(0, 0.008)], at + Vector3(x, y - 0.04 if k == 1 else y - 0.005, 0), SILVER)
		cylinder(0.009, 0.1, at + Vector3(x, y + 0.045, 0), "#f4ecd8 r0.6")
		part(Shapes.sphere(Vector3(0.011, 0.032, 0.011), Blocks.material("#ffc46a r1 g4"), 8), Vector3(x, y + 0.112, 0), flames).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.append(flames)
	_candles.append(handle("", Vector3(0.26, 0.38, 0.12), at + Vector3.UP * 0.19, func(_player: Player) -> void:
		lit[i] = not lit[i]
		sound("hotel_match" if lit[i] else "hotel_snuff", at, -10.0)
		_show(true)))


func _toggle(i: int) -> void:
	open[i] = not open[i]
	if i < 2:
		sound("drawer_open" if open[i] else "drawer_close", _moving[i].position, -8.0)
	else:
		sound("cupboard_open" if open[i] else "cupboard_close", _moving[i].position, -8.0)
	_show(false)


func capture() -> Variant:
	return {"open": open, "lit": lit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	for i: int in mini(4, (saved.get("open", []) as Array).size()):
		open[i] = bool(saved.open[i])
	for i: int in mini(2, (saved.get("lit", []) as Array).size()):
		lit[i] = bool(saved.lit[i])
	_show(true)


func _show(instant: bool) -> void:
	if _candles.size() < 2: # Still being built.
		return
	for i: int in 4:
		var what := "drawer" if i < 2 else "door"
		_handles[i].prompt = ("Close the " if open[i] else "Open the ") + what
		var property := "position:z" if i < 2 else "rotation:y"
		var to := (0.3 if open[i] else 0.0) if i < 2 else (0.0 if not open[i] else -1.7 if i == 2 else 1.7)
		if instant:
			_moving[i].set_indexed(property, to)
		else:
			create_tween().tween_property(_moving[i], property, to, 0.5).set_trans(Tween.TRANS_SINE)
	for i: int in 2:
		_flames[i].visible = lit[i]
		_candles[i].prompt = "Snuff the candles" if lit[i] else "Light the candles"
