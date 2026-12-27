class_name MobyChapelPews
extends Prop
## What moves in the pews: their doors on the middle aisle, the boards to kneel on,
## and the books and cards on the ledges. The pews themselves are props of their own.
## The origin is on the floor under the front pew, in the middle of the aisle, and the
## congregation faces +Z.

const DEEP := 0.60 # A door, from the bench to the pew in front.
const DOOR_FROM := 0.005
const WOOD := "moby_beam_loose"
const FIELD := "#43271a r0.42"
const HIGH := 0.96

@export var rows := 8
@export var pitch := 1.13
## Half the aisle's width.
@export var half := 0.675
## How long the pews are, on the +X side and on the -X side.
@export var long_right := 3.05
@export var long_left := 2.40

var open: Dictionary[int, bool] = {} ## Doors standing open. Even numbers are on the -X side.
var down: Dictionary[int, bool] = {} ## Boards let down to kneel on.

var _hinges: Array[Node3D] = []
var _solids: Array[CollisionShape3D] = []
var _doors: Array[Interactable] = []
var _boards: Array[Node3D] = []
var _board_handles: Array[Interactable] = []
var _knees: Array[Seat] = []
var _book: Document


func _ready() -> void:
	remember()
	var leaf := _door_mesh()
	var padded := {-1.0: _board_mesh(long_left), 1.0: _board_mesh(long_right)}
	for i: int in rows * 2:
		var side := -1.0 if i % 2 == 0 else 1.0
		var back := -(i / 2) * pitch
		_make_door(i, side, back, leaf)
		_make_board(i, side, back, padded[side])
		var middle := side * (half + (long_left if side < 0.0 else long_right) / 2.0)
		var ledge := Vector3(middle, 0.86, back + 0.545)
		handle("Open the hymn book", Vector3(0.34, 0.16, 0.16), ledge + Vector3(-0.22, 0, 0), _read.bind(ledge + Vector3(-0.22, 0.03, 0)))
		handle("Look at the order of service", Vector3(0.30, 0.18, 0.16), ledge + Vector3(0.24, 0, 0), _ask)
	# One hymn book does for all of them, and is wherever it was opened last.
	_book = Document.new()
	_book.name = "HymnBook"
	_book.text = "moby_chapel/hymn"
	add_child(_book)
	_book.position = Vector3(-half - 0.55, 0.828, 0.55) # On the front ledge, by the aisle
	_book.scale = Vector3.ONE


func _read(player: Player, at: Vector3) -> void:
	_book.position = at
	_book.use(player)


func _ask(player: Player) -> void:
	var service := MobyChapelService.of(self)
	if service != null:
		sound("page", to_local(player.camera.global_position), -14.0)
		service.ask(player)


# --- Doors ------------------------------------------------------------------------------

func _door_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	var mesh := ArrayMesh.new()
	for look: Array in [[WOOD, [[Vector3(0.028, HIGH - 0.09, DEEP - 0.012), Vector3(0, (HIGH - 0.09) / 2.0 + 0.05, DEEP / 2.0)]]],
			[FIELD, [[Vector3(0.040, 0.52, DEEP - 0.20), Vector3(0, 0.50, DEEP / 2.0)], [Vector3(0.056, 0.035, DEEP - 0.006), Vector3(0, HIGH - 0.02, DEEP / 2.0)], [Vector3(0.05, 0.03, 0.03), Vector3(0, 0.72, DEEP - 0.07)]]]]:
		tool.clear()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece: Array in look[1]:
			tool.append_from(Shapes.loose(Blocks.box_mesh(piece[0], look[0])), 0, Transform3D(Basis.IDENTITY, piece[1]))
		tool.set_material(Blocks.material(look[0]))
		tool.commit(mesh)
	return mesh


func _make_door(i: int, side: float, back: float, leaf: Mesh) -> void:
	var hinge := pivot(Vector3(side * half, 0, back + DOOR_FROM)) # Hung on the end of its own bench
	part(leaf, Vector3.ZERO, hinge)
	var number := words(str(i + 1), 0.05, Vector3(-side * 0.0215, 0.83, DEEP / 2.0), Color("c9b98d"), "serif_bold", hinge)
	number.rotation.y = -side * PI / 2.0
	number.visibility_range_end = 6.0
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.03, HIGH, DEEP - 0.02)
	solid.shape = shape
	solid.position = Vector3(side * half, HIGH / 2.0, back + DOOR_FROM + DEEP / 2.0)
	add_child(solid)
	_hinges.append(hinge)
	_solids.append(solid)
	_doors.append(handle("Open the pew", Vector3(0.09, HIGH, DEEP), Vector3(0, HIGH / 2.0, DEEP / 2.0), func(_player: Player) -> void:
		set_door(i, not open.has(i)), hinge))


func set_door(i: int, now: bool, instant := false) -> void:
	if now:
		open[i] = true
	else:
		open.erase(i)
	# It folds right back against the end of the bench, out of the aisle.
	var side := -1.0 if i % 2 == 0 else 1.0
	var turn := -side * deg_to_rad(172.0) if now else 0.0
	_solids[i].disabled = now
	_doors[i].prompt = "Shut the pew" if now else "Open the pew"
	if instant:
		_hinges[i].rotation.y = turn
		return
	sound("moby_chapel_pew_door", _solids[i].position, -8.0, randf_range(0.92, 1.1))
	create_tween().tween_property(_hinges[i], ^"rotation:y", turn, 0.7).set_trans(Tween.TRANS_SINE)


# --- Kneeling -----------------------------------------------------------------------------

func _board_mesh(long: float) -> Mesh:
	var mesh := ArrayMesh.new()
	for piece: Array in [[Vector3(long - 0.5, 0.022, 0.19), Vector3(0, 0.011, -0.095), WOOD, 0.004], [Vector3(long - 0.56, 0.04, 0.16), Vector3(0, 0.038, -0.095), "#3d2a26 r0.95", 0.018]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.append_from(Shapes.loose(Blocks.rounded_mesh(piece[0], piece[3], piece[2])), 0, Transform3D(Basis.IDENTITY, piece[1]))
		tool.set_material(Blocks.material(piece[2]))
		tool.commit(mesh)
	return mesh


func _make_board(i: int, side: float, back: float, mesh: Mesh) -> void:
	var long := long_left if side < 0.0 else long_right
	var middle := side * (half + long / 2.0)
	var board := pivot(Vector3(middle, 0.13, back + 0.60))
	part(mesh, Vector3.ZERO, board).visibility_range_end = 8.0 # Down between the pews
	_boards.append(board)
	_board_handles.append(handle("Let down the kneeler", Vector3(long - 0.5, 0.2, 0.1), Vector3(middle, 0.22, back + 0.545), func(_player: Player) -> void:
		set_board(i, not down.has(i))))
	var knee := Seat.new()
	knee.name = "Kneeler%d" % (i + 1)
	knee.prompt = "Kneel"
	knee.size = Vector3(0.6, 0.36, 0.24)
	knee.position = Vector3(middle, 0.42, back + 0.36)
	add_child(knee)
	knee.prompt = "Kneel"
	_knees.append(knee)
	set_board(i, false, true)


func set_board(i: int, now: bool, instant := false) -> void:
	if now:
		down[i] = true
	else:
		down.erase(i)
	_board_handles[i].prompt = "Put up the kneeler" if now else "Let down the kneeler"
	_knees[i].enabled = now
	var turn := 0.0 if now else PI / 2.0 - 0.04
	if instant:
		_boards[i].rotation.x = turn
		return
	sound("moby_chapel_kneeler", _boards[i].position, -7.0, randf_range(0.93, 1.08))
	create_tween().tween_property(_boards[i], ^"rotation:x", turn, 0.35).set_trans(Tween.TRANS_BOUNCE if now else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return {"open": open.keys(), "down": down.keys()}


func restore(state: Variant) -> void:
	for i: Variant in (state as Dictionary).get("open", []):
		if int(i) < _hinges.size():
			set_door(int(i), true, true)
	for i: Variant in (state as Dictionary).get("down", []):
		if int(i) < _boards.size():
			set_board(int(i), true, true)
