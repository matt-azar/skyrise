extends Prop
## Grilles of green iron over a bookcase, two leaves to a bay. Origin on the floor
## in front of the case, whose books face +Z.

@export var bays := 3
@export var bottom := 0.16
@export var top := 2.7

const BAY := 1.2

var _leaves: Array[Node3D] = []
var _open: Array[bool] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for bay: int in bays:
		_open.append(bay == bays / 2)
		for side: int in [-1, 1]:
			var leaf := pivot(Vector3((bay - (bays - 1) / 2.0) * BAY + side * (BAY / 2.0 - 0.01), 0, 0))
			part(_leaf(side), Vector3.ZERO, leaf)
			_leaves.append(leaf)
			var hold := handle("Open the grille", Vector3(BAY / 2.0 - 0.03, top - bottom - 0.1, 0.03), Vector3(-side * (BAY / 4.0 - 0.005), (top + bottom) / 2.0, 0), _use.bind(bay), leaf)
			_handles.append(hold)
		_turn(bay, true)


func capture() -> Dictionary:
	return {"open": _open}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("open", [])
	for bay: int in bays:
		if bay < saved.size():
			_open[bay] = bool(saved[bay])
		_turn(bay, true)


func is_open(bay: int) -> bool:
	return _open[bay]


func _use(_player: Player, bay: int) -> void:
	_open[bay] = not _open[bay]
	sound("lib_rare_gate", Vector3((bay - (bays - 1) / 2.0) * BAY, 1.3, 0), -14.0, 1.7)
	_turn(bay, false)


func _turn(bay: int, now: bool) -> void:
	var swing := null if now else create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for side: int in 2:
		var i := bay * 2 + side
		_handles[i].prompt = "Close the grille" if _open[bay] else "Open the grille"
		var goal := (deg_to_rad(94.0) * (-1.0 if side == 0 else 1.0)) if _open[bay] else 0.0
		if now:
			_leaves[i].rotation.y = goal
		else:
			swing.tween_property(_leaves[i], "rotation:y", goal, 0.7)


## A frame with a net of diamonds, joined to one mesh and shared by all.
func _leaf(side: int) -> ArrayMesh:
	var key := "lib_rare_grille %d %.2f %.2f" % [side, bottom, top]
	if Ironwork.has(key):
		return Ironwork.kept(key)
	var iron := "#4a6b60 r0.6 m0.4"
	var wide := BAY / 2.0 - 0.02
	var tall := top - bottom
	var pieces: Array[Array] = []
	for x: float in [0.012, wide - 0.012]:
		pieces.append([Ironwork.box(Vector3(0.024, tall, 0.02), 0.0, iron), Vector3(-side * x, bottom + tall / 2.0, 0)])
	for y: float in [bottom + 0.012, bottom + tall * 0.5, top - 0.012]:
		pieces.append([Ironwork.box(Vector3(wide, 0.024, 0.02), 0.0, iron), Vector3(-side * wide / 2.0, y, 0)])
	var step := 0.14
	var from := -tall
	while from < tall:
		for way: int in [-1, 1]:
			# The part of a slanted wire that is inside the frame
			var a := Vector2(0.0, from) if way > 0 else Vector2(0.0, from + wide * 1.5)
			var b := Vector2(wide, from + wide * 1.5) if way > 0 else Vector2(wide, from)
			var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array([Vector2(0, 0), Vector2(wide, 0), Vector2(wide, tall), Vector2(0, tall)]))
			for line: PackedVector2Array in cut:
				if line.size() >= 2 and line[0].distance_to(line[-1]) > 0.02:
					pieces.append([Ironwork.rod(Vector3(-side * line[0].x, bottom + line[0].y, 0), Vector3(-side * line[-1].x, bottom + line[-1].y, 0), 0.0022, iron, 4), Vector3.ZERO])
		from += step
	pieces.append([Shapes.sphere(Vector3(0.026, 0.026, 0.03), Blocks.material("lib_brass_loose"), 10), Vector3(-side * (wide - 0.012), bottom + tall * 0.5, 0.02)])
	return Ironwork.join(pieces, key)
