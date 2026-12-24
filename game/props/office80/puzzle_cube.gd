extends Prop
## A scrambled puzzle cube. Each use makes one turn of the way back, and once it
## is solved the next use scrambles it again.

const PIECE := 0.019
const COLORS: Array[String] = ["#b03a24", "#d8742c", "#e8dfc8", "#d8b02c", "#2c7a4a", "#2c4f8a"]
const FACES: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const MIX := 14

## The turns made so far, each an index into FACES. Undoing them all solves it.
var turns: Array[int] = []

var _cube: Node3D
var _pieces: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	remember()
	_cube = pivot(Vector3(0, PIECE * 1.5, 0))
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			for z: int in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					_pieces.append(_piece(Vector3(x, y, z)))
	_mix()
	handle("Turn the cube", Vector3.ONE * PIECE * 3.6, Vector3(0, PIECE * 1.5, 0), func(_player: Player) -> void: step())


func solved() -> bool:
	return turns.is_empty()


func step() -> void:
	if _busy:
		return
	if solved():
		_mix()
		sound("office80_ratchet_tick", Vector3.ZERO, -10.0, 0.8)
		return
	_busy = true
	var face: int = turns.pop_back()
	var hub := pivot(Vector3.ZERO, _cube)
	for piece: Node3D in _layer(face):
		piece.reparent(hub)
	sound("office80_ratchet_tick", Vector3.ZERO, -8.0, 1.2)
	var move := create_tween()
	move.tween_property(hub, ^"quaternion", Quaternion(FACES[face], -PI / 2.0), 0.22).set_trans(Tween.TRANS_SINE)
	await move.finished
	for piece: Node in hub.get_children():
		piece.reparent(_cube)
		_settle(piece as Node3D)
	hub.queue_free()
	_busy = false
	if solved():
		Captions.say(self, "Solved. Under it somebody has written: again.", 3.5)


func capture() -> Dictionary:
	return {"turns": turns.duplicate()}


func restore(state: Dictionary) -> void:
	while not turns.is_empty():
		_quick(turns.pop_back(), -1.0)
	for face: Variant in state.get("turns", []):
		turns.append(clampi(int(face), 0, FACES.size() - 1))
		_quick(turns.back(), 1.0)


func _mix() -> void:
	var last := -1
	while turns.size() < MIX:
		var face := randi_range(0, FACES.size() - 1)
		if last >= 0 and face / 2 == last / 2:
			continue
		last = face
		turns.append(face)
		_quick(face, 1.0)


func _layer(face: int) -> Array[Node3D]:
	return _pieces.filter(func(piece: Node3D) -> bool: return piece.position.dot(FACES[face]) > PIECE * 0.5)


func _quick(face: int, way: float) -> void:
	var around := Basis(FACES[face], way * PI / 2.0)
	for piece: Node3D in _layer(face):
		piece.transform = Transform3D(around, Vector3.ZERO) * piece.transform
		_settle(piece)


## Puts a piece exactly on the grid, so that errors never add up.
func _settle(piece: Node3D) -> void:
	piece.position = (piece.position / PIECE).round() * PIECE
	piece.basis = Basis(piece.basis.x.round(), piece.basis.y.round(), piece.basis.z.round())


func _piece(cell: Vector3) -> Node3D:
	var made := pivot(cell * PIECE, _cube)
	box(Vector3.ONE * PIECE * 0.97, Vector3.ZERO, "#17140f r0.4", made)
	for i: int in FACES.size():
		if cell.dot(FACES[i]) > 0.5:
			var flat := Vector3.ONE - FACES[i].abs()
			box(flat * PIECE * 0.8 + FACES[i].abs() * 0.0008, FACES[i] * PIECE * 0.49, COLORS[i] + " r0.35", made)
	Office80Brandt.fuse(made)
	return made
