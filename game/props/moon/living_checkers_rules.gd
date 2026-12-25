class_name MoonCheckers
extends RefCounted
## American checkers: whose turn it is, what may be moved, and an opponent who thinks a little ahead.
## Squares count from 0 at the far left to 63 at the near right. The visitor's men move up the board.

const EMPTY := 0
const MAN := 1 # The visitor's. The machine's are negative.
const KING := 2

var board := PackedInt32Array()
var turn := 1
## The man that has to go on jumping, or -1.
var must := -1


func _init(fresh := true) -> void:
	if fresh:
		start()


func start() -> void:
	board.resize(64)
	board.fill(EMPTY)
	turn = 1
	must = -1
	for square: int in 64:
		if (square / 8 + square % 8) % 2 == 1:
			if square / 8 < 3:
				board[square] = -MAN
			elif square / 8 > 4:
				board[square] = MAN


## Every move allowed now as [from, to, the square jumped over or -1]. Jumps must be taken.
func moves() -> Array[Vector3i]:
	var plain: Array[Vector3i] = []
	var jumps: Array[Vector3i] = []
	for from: int in 64:
		if signi(board[from]) != turn or (must >= 0 and from != must):
			continue
		for way: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			if absi(board[from]) == MAN and way.y != -turn:
				continue
			var x := from % 8 + way.x
			var y := from / 8 + way.y
			if x < 0 or x > 7 or y < 0 or y > 7:
				continue
			var next := y * 8 + x
			if board[next] == EMPTY:
				plain.append(Vector3i(from, next, -1))
			elif signi(board[next]) == -turn:
				var far_x := x + way.x
				var far_y := y + way.y
				if far_x >= 0 and far_x < 8 and far_y >= 0 and far_y < 8 and board[far_y * 8 + far_x] == EMPTY:
					jumps.append(Vector3i(from, far_y * 8 + far_x, next))
	return jumps if not jumps.is_empty() or must >= 0 else plain


## Plays a move. True if the same man has to jump again.
func play(move: Vector3i) -> bool:
	var man := board[move.x]
	board[move.x] = EMPTY
	board[move.y] = man
	var crowned := false
	if move.z >= 0:
		board[move.z] = EMPTY
	if absi(man) == MAN and move.y / 8 == (0 if turn == 1 else 7):
		board[move.y] = turn * KING
		crowned = true
	must = -1
	if move.z >= 0 and not crowned:
		must = move.y
		if not moves().is_empty():
			return true
		must = -1
	turn = -turn
	return false


func count(side: int) -> int:
	var found := 0
	for man: int in board:
		if signi(man) == side:
			found += 1
	return found


## The machine's best move, looking `depth` moves ahead.
func think(depth := 3) -> Vector3i:
	var best := -INF
	var chosen := Vector3i(-1, -1, -1)
	for move: Vector3i in moves():
		var after: RefCounted = _copy()
		var again: bool = after.call(&"play", move)
		var worth: float = float(after.call(&"_worth", depth - 1, turn, -INF, INF)) + (0.05 if again else 0.0) + randf() * 0.12
		if worth > best:
			best = worth
			chosen = move
	return chosen


func _copy() -> RefCounted:
	var twin := (get_script() as GDScript).new(false) as RefCounted
	twin.set(&"board", board.duplicate())
	twin.set(&"turn", turn)
	twin.set(&"must", must)
	return twin


func _worth(depth: int, side: int, low: float, high: float) -> float:
	var ways := moves()
	if ways.is_empty():
		return -100.0 - depth if turn == side else 100.0 + depth
	if depth <= 0:
		var sum := 0.0
		for square: int in 64:
			var man := board[square]
			if man != 0:
				var row := square / 8
				var forward := (7 - row if man > 0 else row) * 0.03
				sum += signi(man) * (1.0 + forward if absi(man) == MAN else 1.7)
		return sum * side
	for move: Vector3i in ways:
		var after: RefCounted = _copy()
		after.call(&"play", move)
		var worth: float = after.call(&"_worth", depth - 1, side, low, high)
		if turn == side:
			low = maxf(low, worth)
		else:
			high = minf(high, worth)
		if low >= high:
			break
	return low if turn == side else high
