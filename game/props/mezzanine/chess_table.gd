extends Prop
## A chess table with nobody on the other side. Black's pieces move by
## themselves. White sits at +Z.

const SQUARE := 0.058
const TOP := 0.7
const COLORS: Array[String] = ["#d9b779 r0.35", "#2a1a12 r0.3"]
const NAMES: Array[String] = ["", "pawn", "knight", "bishop", "rook", "queen", "king"]
## Outlines of the turned pieces, in thousandths of a metre, from a pawn up.
const OUTLINES: Array[Array] = [
	[],
	[[0, 0], [15, 0], [15, 5], [9, 9], [6, 20], [10, 23], [5, 26], [9, 32], [8, 39], [0, 43]],
	[[0, 0], [18, 0], [18, 6], [12, 10], [11, 18], [0, 18]],
	[[0, 0], [18, 0], [18, 6], [11, 11], [6, 32], [12, 36], [6, 39], [11, 49], [8, 58], [2, 64], [3, 67], [0, 69]],
	[[0, 0], [18, 0], [18, 6], [12, 11], [10, 34], [15, 38], [15, 48], [11, 48], [11, 43], [0, 43]],
	[[0, 0], [20, 0], [20, 7], [12, 13], [7, 46], [14, 50], [8, 54], [15, 70], [10, 72], [4, 74], [5, 78], [0, 81]],
	[[0, 0], [21, 0], [21, 7], [13, 13], [8, 50], [15, 55], [8, 59], [14, 75], [9, 80], [0, 82]],
]
const KNIGHT_HEAD: Array[Vector2] = [
	Vector2(-0.011, 0.016), Vector2(0.011, 0.016), Vector2(0.008, 0.032), Vector2(0.018, 0.038), Vector2(0.016, 0.047),
	Vector2(0.004, 0.058), Vector2(0.001, 0.064), Vector2(-0.006, 0.055), Vector2(-0.014, 0.036),
]

static var _shapes: Dictionary[int, Mesh] = {}

var rules := ChessRules.new()
var wins := 0
## Seconds the other side likes to think for.
var patience := 1.6

var _station: PropStation
var _pieces: Dictionary[int, Node3D] = {}
var _taken: Array[int] = []
var _tray: Node3D
var _cursor := 12
var _picked := -1
var _marker: MeshInstance3D
var _hints: Array[MeshInstance3D] = []
var _busy := false
var _over := false
var _game := 0 # Goes up with each new game, so an old thought is dropped.


func _ready() -> void:
	remember()
	_tray = pivot(Vector3.ZERO)
	_marker = box(Vector3(SQUARE, 0.0015, SQUARE), Vector3.ZERO, "#d8a040 r0.4 g0.9 a0.6")
	_marker.hide()
	_station = station("Play chess", "[WASD]  Choose      [Space]  Pick up, put down      [Q]  New game      [Esc]  Leave",
			Vector3(0.56, 0.14, 0.56), Vector3(0, TOP + 0.05, 0), Vector3(0, TOP + 0.55, 0.47), Vector3(0, TOP, 0.03))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_marker.show()
		_point_at(_cursor)
		if not rules.white and not _busy and not _over: # It waited for you.
			_answer())
	_station.finished.connect(func() -> void:
		_put_back()
		_marker.hide())
	_set_out()


func capture() -> Variant:
	return {"rules": rules.to_data(), "taken": _taken, "wins": wins}


func restore(state: Variant) -> void:
	rules = ChessRules.from_data(state.rules)
	wins = int(state.wins)
	_taken.assign((state.taken as Array).map(func(piece: Variant) -> int: return int(piece)))
	_over = not rules.ending().is_empty()
	_set_out()


func place_of(square: int) -> Vector3:
	return Vector3((square % 8 - 3.5) * SQUARE, TOP + 0.002, (3.5 - square / 8) * SQUARE)


func new_game() -> void:
	_game += 1
	rules = ChessRules.new()
	_taken.clear()
	_over = false
	_busy = false
	_picked = -1
	sound("mezzanine/chess_take", Vector3(0, TOP, 0), -8.0, 0.8)
	_set_out()
	_point_at(12)


## Tries to play for white. Returns false if the move is not allowed.
func play_white(move: Vector2i) -> bool:
	if _busy or _over or not rules.white or not move in rules.moves():
		return false
	_busy = true
	await _carry_out(move)
	if not _finish_if_over():
		await _answer()
	return true


func _on_pressed(event: InputEvent) -> void:
	for way: Array in [[&"left", -1], [&"right", 1], [&"forward", 8], [&"back", -8]]:
		if event.is_action_pressed(way[0], true):
			var to: int = _cursor + way[1]
			if to >= 0 and to < 64 and (absi(way[1]) == 8 or to / 8 == _cursor / 8):
				_point_at(to)
	if event.is_action_pressed(&"extra"):
		new_game()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_choose()


func _choose() -> void:
	if _over:
		new_game()
		return
	if _busy or not rules.white:
		return
	if _picked < 0:
		if rules.squares[_cursor] <= 0:
			return
		_picked = _cursor
		sound("mezzanine/chess_move", place_of(_cursor), -18.0, 1.3)
		create_tween().tween_property(_pieces[_picked], "position:y", TOP + 0.045, 0.12)
		for move: Vector2i in rules.moves():
			if move.x == _picked:
				_hints.append(cylinder(0.009, 0.0016, place_of(move.y) + Vector3.UP * 0.0005, "#3f8f62 r0.5 g0.8"))
		return
	var move := Vector2i(_picked, _cursor)
	if move in rules.moves():
		_drop_hints()
		_picked = -1
		play_white(move)
	else:
		_put_back()


func _put_back() -> void:
	if _picked < 0:
		return
	if _pieces.has(_picked):
		create_tween().tween_property(_pieces[_picked], "position:y", TOP + 0.002, 0.12)
		sound("mezzanine/chess_move", place_of(_picked), -16.0)
	_picked = -1
	_drop_hints()


func _drop_hints() -> void:
	for dot: MeshInstance3D in _hints:
		dot.queue_free()
	_hints.clear()


func _point_at(square: int) -> void:
	_cursor = square
	_marker.position = place_of(square) - Vector3.UP * 0.0008


## Black thinks on another thread, so the game never stalls.
func _answer() -> void:
	_busy = true
	var game := _game
	var thinker := rules.copy()
	var found: Array[Vector2i] = [Vector2i(-1, -1)]
	var task := WorkerThreadPool.add_task(func() -> void: found[0] = thinker.think(3))
	await get_tree().create_timer(patience * randf_range(0.7, 1.5), false).timeout
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if game != _game:
		return
	await _carry_out(found[0])
	if game == _game and not _finish_if_over():
		_busy = false
		if rules.in_check():
			Captions.say(self, "Check.")


## Moves the pieces themselves, one after the other as a hand would.
func _carry_out(move: Vector2i) -> void:
	var piece := rules.squares[move.x]
	var rook := ChessRules.rook_move(move) if absi(piece) == ChessRules.KING and absi(move.y - move.x) == 2 else Vector2i(-1, -1)
	var before := rules.squares.duplicate()
	var square := rules.play(move)
	var game := _game
	if square >= 0:
		var gone := _pieces[square]
		_pieces.erase(square)
		_taken.append(before[square])
		var side := _tray_place(_taken.size() - 1)
		var away := create_tween().set_trans(Tween.TRANS_SINE)
		away.tween_property(gone, "position", (gone.position + side) / 2.0 + Vector3.UP * 0.09, 0.2)
		away.tween_property(gone, "position", side, 0.2)
	await _slide(move)
	if game != _game:
		return
	sound("mezzanine/chess_take" if square >= 0 else "mezzanine/chess_move", place_of(move.y), -7.0, randf_range(0.94, 1.06))
	if rook.x >= 0:
		await _slide(rook)
		sound("mezzanine/chess_move", place_of(rook.y), -9.0)
	if rules.squares[move.y] != piece and _pieces.has(move.y):
		_pieces[move.y].queue_free()
		_pieces[move.y] = _make(rules.squares[move.y], place_of(move.y))


func _slide(move: Vector2i) -> void:
	var piece := _pieces[move.x]
	_pieces.erase(move.x)
	_pieces[move.y] = piece
	var from := piece.position
	var to := place_of(move.y)
	var lift := 0.085 if absi(rules.squares[move.y]) == ChessRules.KNIGHT else 0.03
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(along: float) -> void:
		piece.position = from.lerp(to, along) + Vector3.UP * sin(along * PI) * lift, 0.0, 1.0, 0.35 + from.distance_to(to) * 0.7)
	await tween.finished


func _finish_if_over() -> bool:
	var ending := rules.ending()
	if ending.is_empty():
		return false
	_over = true
	_busy = false
	match ending:
		"mate":
			var loser := ChessRules.KING if rules.white else -ChessRules.KING
			var king := _pieces[rules.squares.find(loser)]
			create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(king, "rotation:z", 1.45, 0.7)
			sound("mezzanine/chess_take", king.position, -4.0, 0.7)
			if not rules.white:
				wins += 1
				Facts.put("mezzanine.chess_won", wins)
			Captions.say(self, "Checkmate. Nobody takes it badly." if not rules.white else "Checkmate. Nobody wins.", 5.0)
		"stalemate":
			Captions.say(self, "Stalemate. Nobody can move.", 5.0)
		_:
			Captions.say(self, "A draw.", 5.0)
	_station.say_hint("[Space]  Play again      [Esc]  Leave")
	return true


## Puts every piece where the rules say, at once.
func _set_out() -> void:
	for piece: Node3D in _pieces.values():
		piece.queue_free()
	for old: Node in _tray.get_children():
		old.queue_free()
	_pieces.clear()
	_drop_hints()
	for square: int in 64:
		if rules.squares[square] != 0:
			_pieces[square] = _make(rules.squares[square], place_of(square))
	for i: int in _taken.size():
		_make(_taken[i], _tray_place(i), _tray)


## Taken pieces line up beside the board.
func _tray_place(number: int) -> Vector3:
	return Vector3((-1.0 if number % 2 == 0 else 1.0) * (0.268 + 0.036 * (number / 16)), TOP + 0.002, -0.21 + (number / 2 % 8) * 0.052)


func _make(piece: int, at: Vector3, parent: Node3D = self) -> Node3D:
	if not _shapes.has(piece):
		_shapes[piece] = _turn(absi(piece), Blocks.material(COLORS[0 if piece > 0 else 1]))
	var made := part(_shapes[piece], at, parent)
	made.name = NAMES[absi(piece)].capitalize()
	made.rotation.y = PI / 2.0 if piece > 0 else -PI / 2.0
	made.visibility_range_end = 16.0
	return made


static func _turn(kind: int, material: Material) -> Mesh:
	var outline := PackedVector2Array()
	for point: Array in OUTLINES[kind]:
		outline.append(Vector2(point[0], point[1]) / 1000.0 * 1.12)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.append_from(Shapes.loose(Shapes.lathe(outline, material, 16)), 0, Transform3D.IDENTITY)
	if kind == ChessRules.KNIGHT:
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array(KNIGHT_HEAD), 0.014, material)), 0, Transform3D.IDENTITY)
	elif kind == ChessRules.KING:
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array([Vector2(-0.002, 0.09), Vector2(0.002, 0.09), Vector2(0.002, 0.108), Vector2(-0.002, 0.108)]), 0.004, material)), 0, Transform3D.IDENTITY)
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array([Vector2(-0.007, 0.099), Vector2(0.007, 0.099), Vector2(0.007, 0.103), Vector2(-0.007, 0.103)]), 0.004, material)), 0, Transform3D.IDENTITY)
	return tool.commit()
