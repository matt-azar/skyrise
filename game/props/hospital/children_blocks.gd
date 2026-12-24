class_name HospitalChildrenBlocks
extends HospitalChildrenProp
## Alphabet blocks to stack inside the railway. The next block swings from side to side:
## let it go over the tower. A crooked tower comes down, which is the other half of the fun.

const SIDE := 0.068
const COUNT := 14
const REACH := 0.13

var tower: Array[float] = [] ## How far each block is off the middle.
var best := 0

var _station: PropStation
var _blocks: Array[MeshInstance3D] = []
var _next: MeshInstance3D
var _best: Label3D
var _time := 0.0
var _is_busy := false


func _ready() -> void:
	remember()
	var paint := picture("blocks.png", 0.6, 0.04)
	for i: int in COUNT:
		var one := part(_block(i, paint), Vector3.ZERO)
		_blocks.append(one)
	_station = station("Stack the blocks", "", Vector3(0.36, 0.36, 0.3), Vector3(0, 0.17, 0), Vector3(0, 0.42, 0.98), Vector3(0, 0.24, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var click := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed()
		if click or (event.is_action_pressed(&"fire") and not event.is_echo()):
			drop())
	_station.began.connect(func() -> void:
		_station.field_of_view = 55.0
		_say_hint()
		_take()
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		_lay_out())
	_best = words("", 0.03, Vector3(0, 0.003, 0.17), INK, "hand")
	_best.rotation.x = -PI / 2.0
	_best.visibility_range_end = 5.0
	_lay_out()
	set_process(false)


func capture() -> Variant:
	return {"tower": tower, "best": best}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	tower.assign(saved.get("tower", []))
	tower.resize(mini(tower.size(), COUNT - 1))
	best = int(saved.get("best", 0))
	_lay_out()


## Lets go of the block.
func drop() -> void:
	if _is_busy or _next == null:
		return
	_is_busy = true
	var top := 0.0 if tower.is_empty() else tower[-1]
	var at := _next.position.x
	var level := tower.size()
	var fall := create_tween()
	fall.tween_property(_next, "position:y", _height(level), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await fall.finished
	sound(P + "block", _next.position, -4.0, randf_range(0.9, 1.15))
	tower.append(at)
	if (level > 0 and absf(at - top) > SIDE * 0.52) or _leans():
		await _tumble()
	elif tower.size() > best:
		best = tower.size()
	if tower.size() >= COUNT - 1:
		say("Every block. Nobody has ever needed the ceiling moved before, but they are thinking about it.")
		fact("hospital_children_tower")
		await get_tree().create_timer(1.6, false).timeout
		await _tumble()
	_is_busy = false
	_say_hint()
	if _station.in_use():
		_take()
	else:
		_lay_out()


## True if the blocks above any block hang over its edge.
func _leans() -> bool:
	for i: int in tower.size() - 1:
		var middle := 0.0
		for j: int in range(i + 1, tower.size()):
			middle += tower[j]
		if absf(middle / (tower.size() - 1 - i) - tower[i]) > SIDE * 0.5:
			return true
	return false


func _tumble() -> void:
	sound(P + "tumble", Vector3(0, 0.05, 0), -2.0)
	var fall := create_tween().set_parallel()
	for i: int in tower.size():
		var one := _blocks[i]
		var way := Vector2.from_angle(i * 2.4) * randf_range(0.1, 0.2)
		fall.tween_property(one, "position", Vector3(way.x, SIDE / 2.0, way.y * 0.9), 0.25 + 0.03 * i).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		fall.tween_property(one, "rotation", Vector3(PI / 2.0 * (i % 4), randf_range(-1.0, 1.0), 0), 0.3)
	await fall.finished
	if tower.size() < COUNT - 1:
		say(["Again!", "That was the good part.", "A sound this ward has heard before."].pick_random())
	tower.clear()
	await get_tree().create_timer(0.9, false).timeout


func _take() -> void:
	_lay_out()
	_next = _blocks[tower.size()]
	_next.rotation = Vector3.ZERO


func _say_hint() -> void:
	_station.say_hint("Click or [Space]  Let go      Tallest: %d" % best)


func _height(level: int) -> float:
	return SIDE * (level + 0.5)


func _lay_out() -> void:
	_next = null
	for i: int in COUNT:
		if i < tower.size():
			_blocks[i].transform = Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 5.0)), Vector3(tower[i], _height(i), 0))
		else: # The rest wait at the back.
			_blocks[i].transform = Transform3D(Basis(Vector3.UP, 0.3 * sin(i * 3.0)), Vector3((i % 5 - 2) * 0.085, SIDE * (0.5 + i / 5), -0.17 - 0.012 * (i / 5)))
	_best.text = "Tallest: %d\nWinnie: 11" % best if best > 0 else "Winnie: 11"


func _process(delta: float) -> void:
	_time += delta * (2.0 + 0.09 * tower.size())
	if _next != null and not _is_busy:
		_next.position = Vector3(sin(_time) * REACH, _height(tower.size()) + 0.075, 0)
	var high := _height(tower.size())
	var eye := Vector3(0, 0.42 + high * 0.5, 0.98 + high * 0.35)
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(0, 0.12 + high * 0.6, 0) - eye), eye))


## A cube with six different pictures from the sheet.
func _block(which: int, paint: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var marks := PackedVector2Array()
	var indices := PackedInt32Array()
	var ways: Array[Basis] = [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0)]
	for face: int in 6:
		var cell := which % 8 if face == 0 else 8 + (which + face) % 8 if face % 2 == 1 else (which + face * 3) % 8
		var corner := Vector2(cell % 4, cell / 4) / 4.0
		for at: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(ways[face] * Vector3((at.x - 0.5) * SIDE, (0.5 - at.y) * SIDE, SIDE / 2.0))
			normals.append(ways[face].z)
			marks.append(corner + (at * 0.98 + Vector2(0.01, 0.01)) / 4.0)
		for corner_index: int in [0, 1, 2, 0, 2, 3]:
			indices.append(face * 4 + corner_index)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = marks
	surface[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	made.surface_set_material(0, paint)
	return made
