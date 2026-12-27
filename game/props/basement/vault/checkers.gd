class_name VaultCheckers
extends Prop
## A checkerboard with a game going. You are black. The other side moves only when
## nobody is looking.

const CELL := 0.047
const NONE := 0
const MINE := 1
const THEIRS := 2 # Kings are these plus 2.
const EMPTY_MOVE := Vector2i(-1, -1)
const HINT := "[W] [A] [S] [D]  Move      [Space]  Pick up, put down      [Esc]  Leave"
const WAIT := "The other player moves while you are away.      [Esc]  Leave"

## 64 squares, row by row from the far side.
var board: Array[int] = []
var my_turn := true
var cursor := Vector2i(2, 5)
var picked := EMPTY_MOVE

var _station: PropStation
var _men: Array[Node3D] = []
var _mark: MeshInstance3D
var _jumping := false
var _unseen := 0.0
var _last: Array[Vector2i] = [] # Where the other side last moved from and to.


func _ready() -> void:
	remember()
	box(Vector3(CELL * 8 + 0.04, 0.012, CELL * 8 + 0.04), Vector3(0, 0.006, 0), "hotel_walnut")
	for i: int in 64:
		@warning_ignore("integer_division")
		var at := Vector2i(i % 8, i / 8)
		if (at.x + at.y) % 2 == 1:
			box(Vector3(CELL, 0.001, CELL), _spot(at) + Vector3(0, 0.0125, 0), "#2b2a28 r0.6")
		else:
			box(Vector3(CELL, 0.001, CELL), _spot(at) + Vector3(0, 0.0125, 0), "#a5392c r0.6")
	BarMesh.merge(self)
	_mark = box(Vector3(CELL, 0.001, CELL), Vector3.ZERO, "#e8c860 r0.4 g0.8")
	_station = station("Play checkers", HINT, Vector3(0.42, 0.08, 0.42), Vector3(0, 0.04, 0), Vector3(0, 0.62, 0.36), Vector3(0, 0, 0.01))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		picked = EMPTY_MOVE if not _jumping else picked
		_show())
	set_up()


func capture() -> Variant:
	return {"board": board, "mine": my_turn, "last": _last.map(func(at: Vector2i) -> int: return at.y * 8 + at.x)}


func restore(state: Variant) -> void:
	board.assign(((state as Dictionary).board as Array).map(func(value: Variant) -> int: return int(value)))
	my_turn = bool((state as Dictionary).mine)
	_last.clear()
	for square: Variant in (state as Dictionary).get("last", []) as Array:
		@warning_ignore("integer_division")
		_last.append(Vector2i(int(square) % 8, int(square) / 8))
	_tell_turn()
	_show()


func set_up() -> void:
	board.clear()
	for i: int in 64:
		@warning_ignore("integer_division")
		var row := i / 8
		var dark := (i % 8 + row) % 2 == 1
		board.append(THEIRS if dark and row < 3 else MINE if dark and row > 4 else NONE)
	my_turn = true
	picked = EMPTY_MOVE
	_jumping = false
	_last.clear()
	_tell_turn()
	_show()


func _tell_turn() -> void:
	_station.say_hint(HINT if my_turn else WAIT)


func piece(at: Vector2i) -> int:
	return board[at.y * 8 + at.x] if Rect2i(0, 0, 8, 8).has_point(at) else -1


## Where the piece on a square can go: [square, square jumped over or (-1, -1)].
func moves(at: Vector2i) -> Array[Array]:
	var made: Array[Array] = []
	var man := piece(at)
	if man <= 0:
		return made
	var mine := man % 2 == 1
	for way: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if man <= 2 and way.y != (-1 if mine else 1):
			continue
		var next := piece(at + way)
		if next == NONE:
			made.append([at + way, EMPTY_MOVE])
		elif next > 0 and (next % 2 == 1) != mine and piece(at + way * 2) == NONE:
			made.append([at + way * 2, at + way])
	return made


## Moves a piece. Returns true if it took another and can take again.
func move(from: Vector2i, to: Array) -> bool:
	var man := piece(from)
	var there := to[0] as Vector2i
	var over := to[1] as Vector2i
	board[from.y * 8 + from.x] = NONE
	if man <= 2 and there.y == (0 if man == MINE else 7):
		man += 2
	board[there.y * 8 + there.x] = man
	if over == EMPTY_MOVE:
		return false
	board[over.y * 8 + over.x] = NONE
	return moves(there).any(func(next: Array) -> bool: return next[1] != EMPTY_MOVE)


## The other side's turn.
func answer() -> void:
	var best := -INF
	var from := EMPTY_MOVE
	var to: Array = []
	for i: int in 64:
		@warning_ignore("integer_division")
		var at := Vector2i(i % 8, i / 8)
		if board[i] == NONE or board[i] % 2 == 1:
			continue
		for next: Array in moves(at):
			var kept := board.duplicate()
			var worth := randf() + (10.0 if next[1] != EMPTY_MOVE else 0.0)
			move(at, next)
			for j: int in 64: # Would it be taken?
				@warning_ignore("integer_division")
				if board[j] % 2 == 1 and moves(Vector2i(j % 8, j / 8)).any(func(reply: Array) -> bool: return reply[1] != EMPTY_MOVE):
					worth -= 4.0
			board.assign(kept)
			if worth > best:
				best = worth
				from = at
				to = next
	my_turn = true
	_tell_turn()
	if from == EMPTY_MOVE:
		Captions.say(self, "The other side has no moves left. You win.")
		set_up()
		return
	_last.assign([from, to[0]])
	var again := move(from, to)
	while again:
		from = to[0]
		to = moves(from).filter(func(next: Array) -> bool: return next[1] != EMPTY_MOVE)[0]
		again = move(from, to)
		_last[1] = to[0]
	sound("penthouse_chess", _spot(to[0]), -10.0)
	if not _has_moves():
		Captions.say(self, "You have no moves left. The other side wins.")
		set_up()
	_show()


func _has_moves() -> bool:
	for i: int in 64:
		@warning_ignore("integer_division")
		if board[i] % 2 == 1 and not moves(Vector2i(i % 8, i / 8)).is_empty():
			return true
	return false


func _physics_process(delta: float) -> void:
	if my_turn or _station.in_use():
		_unseen = 0.0
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var way := global_position - player.camera.global_position
	var seen := way.length() < 14.0 and way.normalized().dot(-player.camera.global_basis.z) > 0.55
	_unseen = 0.0 if seen else _unseen + delta
	if _unseen > 1.2:
		answer()


func _on_pressed(event: InputEvent) -> void:
	for pair: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"forward", Vector2i.UP], [&"back", Vector2i.DOWN]]:
		if event.is_action_pressed(pair[0]):
			cursor = (cursor + (pair[1] as Vector2i)).clamp(Vector2i.ZERO, Vector2i(7, 7))
			sound("vault_tick", _spot(cursor), -18.0, 1.4)
	if event.is_action_pressed(&"fire"):
		choose(cursor)
	_show()


## Picks up a piece, or puts the one picked up down here.
func choose(at: Vector2i) -> void:
	if not my_turn:
		Captions.say(self, "It is the other side's turn.")
		return
	if piece(at) % 2 == 1 and piece(at) > 0 and not _jumping:
		picked = at if picked != at else EMPTY_MOVE
		sound("penthouse_chess", _spot(at), -14.0, 1.2)
		if picked != EMPTY_MOVE and moves(picked).is_empty():
			Captions.say(self, "That piece cannot move yet.")
			picked = EMPTY_MOVE
		return
	if picked == EMPTY_MOVE:
		if piece(at) > 0:
			Captions.say(self, "You play the black pieces.")
		return
	for next: Array in moves(picked):
		if next[0] == at and (not _jumping or next[1] != EMPTY_MOVE):
			_jumping = move(picked, next)
			sound("penthouse_chess", _spot(at), -8.0)
			picked = at if _jumping else EMPTY_MOVE
			_last.clear()
			if _jumping:
				Captions.say(self, "This piece can take another.")
			else:
				my_turn = false
				_tell_turn()
				Captions.say(self, "It is the other side's turn.")
			_show()
			return
	Captions.say(self, "The piece must take another." if _jumping else "The piece cannot go there.")


func _spot(at: Vector2i) -> Vector3:
	return Vector3((at.x - 3.5) * CELL, 0, (at.y - 3.5) * CELL)


func _show() -> void:
	for man: Node3D in _men:
		man.queue_free()
	_men.clear()
	for i: int in 64:
		if board[i] == NONE:
			continue
		@warning_ignore("integer_division")
		var at := Vector2i(i % 8, i / 8)
		var mine := board[i] % 2 == 1
		var tall := 0.008 if board[i] <= 2 else 0.016
		var man := cylinder(0.018, tall, _spot(at) + Vector3(0, 0.013 + tall / 2.0 + (0.012 if at == picked else 0.0), 0), "#1d1c1b r0.4" if mine else "#d8b88a r0.45")
		_men.append(man)
	if _station.in_use():
		for at: Vector2i in _last: # What changed since the player last looked.
			_men.append(box(Vector3(CELL * 0.92, 0.0006, CELL * 0.92), _spot(at) + Vector3(0, 0.0131, 0), "#6a5a34 r0.6"))
		if picked != EMPTY_MOVE and my_turn:
			for next: Array in moves(picked):
				if not _jumping or next[1] != EMPTY_MOVE:
					_men.append(cylinder(0.007, 0.0012, _spot(next[0]) + Vector3(0, 0.0148, 0), "#e8c860 r0.4 g0.8"))
	_mark.visible = _station.in_use()
	_mark.position = _spot(cursor) + Vector3(0, 0.0135, 0)
