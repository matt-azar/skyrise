class_name ChessRules
extends RefCounted
## A game of chess: whose turn it is, what may move where, and a modest player.
##
## Squares count from white's queen's rook: 0 to 7 along the first rank, then the
## second. White pieces are positive and black ones negative. Pawns always
## become queens.

const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6
const WORTH: Array[int] = [0, 100, 310, 325, 500, 900, 20000]
const STRAIGHT: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SLANTED: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const JUMPS: Array[Vector2i] = [
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
	Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2),
]
const LOST := 1000000

var squares := PackedInt32Array()
var white := true
## Which rooks may still castle: 1 and 2 for white's king's and queen's side, 4 and 8 for black's.
var castling := 15
## The square a pawn has just jumped over, or -1.
var passing := -1
## Moves by either side since a capture or a pawn's move.
var quiet := 0


func _init() -> void:
	squares.resize(64)
	var back: Array[int] = [ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK]
	for file: int in 8:
		squares[file] = back[file]
		squares[8 + file] = PAWN
		squares[48 + file] = -PAWN
		squares[56 + file] = -back[file]


func copy() -> ChessRules:
	var other := ChessRules.new()
	other.squares = squares.duplicate()
	other.white = white
	other.castling = castling
	other.passing = passing
	other.quiet = quiet
	return other


func to_data() -> Dictionary:
	return {"squares": Array(squares), "white": white, "castling": castling, "passing": passing, "quiet": quiet}


static func from_data(data: Dictionary) -> ChessRules:
	var made := ChessRules.new()
	for i: int in 64:
		made.squares[i] = int(data.squares[i])
	made.white = data.white
	made.castling = int(data.castling)
	made.passing = int(data.passing)
	made.quiet = int(data.quiet)
	return made


## Every move the side to play may make, as from and to.
func moves() -> Array[Vector2i]:
	var side := 1 if white else -1
	return _candidates().filter(func(move: Vector2i) -> bool:
		var after := copy()
		after.play(move)
		return not after.attacked(after.squares.find(KING * side), not white))


func in_check() -> bool:
	return attacked(squares.find(KING if white else -KING), not white)


## "mate", "stalemate" or "draw" once the game is over, or nothing.
func ending() -> String:
	if moves().is_empty():
		return "mate" if in_check() else "stalemate"
	var strong := 0
	var minor := 0
	for piece: int in squares:
		if absi(piece) in [PAWN, ROOK, QUEEN]:
			strong += 1
		elif absi(piece) in [KNIGHT, BISHOP]:
			minor += 1
	return "draw" if quiet >= 100 or (strong == 0 and minor < 2) else ""


## Makes a move without asking whether it is allowed. Returns the square a piece
## was taken from, or -1.
func play(move: Vector2i) -> int:
	var piece := squares[move.x]
	var kind := absi(piece)
	var taken := move.y if squares[move.y] != 0 else -1
	if kind == PAWN and move.y == passing:
		taken = move.y - 8 if white else move.y + 8
	if taken >= 0:
		squares[taken] = 0
	squares[move.y] = piece
	squares[move.x] = 0
	if kind == PAWN and (move.y < 8 or move.y >= 56):
		squares[move.y] = QUEEN * signi(piece)
	if kind == KING and absi(move.y - move.x) == 2:
		var rook := rook_move(move)
		squares[rook.y] = squares[rook.x]
		squares[rook.x] = 0
	for corner: Vector2i in [Vector2i(7, 1), Vector2i(0, 2), Vector2i(63, 4), Vector2i(56, 8)]:
		if move.x == corner.x or move.y == corner.x:
			castling &= ~corner.y
	if kind == KING:
		castling &= ~(3 if white else 12)
	passing = (move.x + move.y) / 2 if kind == PAWN and absi(move.y - move.x) == 16 else -1
	quiet = 0 if kind == PAWN or taken >= 0 else quiet + 1
	white = not white
	return taken


## How the rook moves when the king castles.
static func rook_move(king: Vector2i) -> Vector2i:
	return Vector2i(king.x + 3, king.x + 1) if king.y > king.x else Vector2i(king.x - 4, king.x - 1)


func attacked(square: int, by_white: bool) -> bool:
	if square < 0:
		return true
	var side := 1 if by_white else -1
	for step: int in [-1, 1]:
		var from := _step(square, Vector2i(step, -side))
		if from >= 0 and squares[from] == PAWN * side:
			return true
	for jump: Vector2i in JUMPS:
		var from := _step(square, jump)
		if from >= 0 and squares[from] == KNIGHT * side:
			return true
	for ways: Array in [[STRAIGHT, ROOK], [SLANTED, BISHOP]]:
		for way: Vector2i in ways[0]:
			var at := _step(square, way)
			var near := true
			while at >= 0:
				var piece := squares[at] * side
				if piece == ways[1] or piece == QUEEN or (near and piece == KING):
					return true
				if piece != 0:
					break
				near = false
				at = _step(at, way)
	return false


## A sound move for the side to play. It looks a few moves ahead, and now and
## then prefers one that is nearly as good.
func think(depth := 2, random := true) -> Vector2i:
	var best := Vector2i(-1, -1)
	var score := -LOST * 2
	for move: Vector2i in moves():
		var after := copy()
		after.play(move)
		var found := -after._search(depth - 1, -LOST * 2, -score) + (randi() % 12 if random else 0)
		if found > score:
			score = found
			best = move
	return best


func _search(depth: int, low: int, high: int) -> int:
	if squares.find(KING if white else -KING) < 0:
		return -LOST - depth
	if depth <= 0:
		var now := _value()
		if depth < -1 or now >= high: # Follow exchanges only a little way.
			return now
		low = maxi(low, now)
		for move: Vector2i in _candidates():
			if squares[move.y] != 0:
				low = maxi(low, _after(move, depth, low, high))
				if low >= high:
					break
		return low
	var any := false
	for move: Vector2i in _candidates():
		var found := _after(move, depth, low, high)
		any = any or found > -LOST
		low = maxi(low, found)
		if low >= high:
			return low
	if not any and not in_check():
		return 0 # Stalemate.
	return low


func _after(move: Vector2i, depth: int, low: int, high: int) -> int:
	var next := copy()
	next.play(move)
	return -next._search(depth - 1, -high, -low)


## How good the position is for the side to play.
func _value() -> int:
	var total := 0
	for square: int in 64:
		var piece := squares[square]
		if piece == 0:
			continue
		var side := signi(piece)
		var kind := absi(piece)
		var rank := square / 8 if side > 0 else 7 - square / 8
		var middle := 6 - absi(square % 8 * 2 - 7) / 2 - absi(square / 8 * 2 - 7) / 2
		var worth := WORTH[kind]
		match kind:
			PAWN:
				worth += rank * 5 + middle * 3
			KNIGHT, BISHOP:
				worth += middle * 6 - (12 if rank == 0 else 0)
			QUEEN:
				worth += middle
			KING:
				worth -= middle * 6
		total += worth * side
	return total if white else -total


## Moves that follow the pieces' ways, even if they would leave a king in check.
func _candidates() -> Array[Vector2i]:
	var side := 1 if white else -1
	var takes: Array[Vector2i] = []
	var others: Array[Vector2i] = []
	for from: int in 64:
		var piece := squares[from] * side
		if piece <= 0:
			continue
		match piece:
			PAWN:
				var ahead := _step(from, Vector2i(0, side))
				if ahead >= 0 and squares[ahead] == 0:
					others.append(Vector2i(from, ahead))
					var twice := ahead + 8 * side
					if from / 8 == (1 if white else 6) and squares[twice] == 0:
						others.append(Vector2i(from, twice))
				for step: int in [-1, 1]:
					var to := _step(from, Vector2i(step, side))
					if to >= 0 and (squares[to] * side < 0 or to == passing):
						takes.append(Vector2i(from, to))
			KNIGHT, KING:
				for way: Vector2i in (JUMPS if piece == KNIGHT else STRAIGHT + SLANTED):
					var to := _step(from, way)
					if to >= 0 and squares[to] * side <= 0:
						(takes if squares[to] != 0 else others).append(Vector2i(from, to))
				if piece == KING:
					_add_castling(from, others)
			_:
				var ways: Array[Vector2i] = []
				if piece != BISHOP:
					ways.append_array(STRAIGHT)
				if piece != ROOK:
					ways.append_array(SLANTED)
				for way: Vector2i in ways:
					var to := _step(from, way)
					while to >= 0 and squares[to] * side <= 0:
						(takes if squares[to] != 0 else others).append(Vector2i(from, to))
						if squares[to] != 0:
							break
						to = _step(to, way)
	takes.append_array(others)
	return takes


func _add_castling(from: int, others: Array[Vector2i]) -> void:
	var rights := castling & 3 if white else castling >> 2
	if rights == 0 or from != (4 if white else 60) or attacked(from, not white):
		return
	if rights & 1 and squares[from + 1] == 0 and squares[from + 2] == 0 and not attacked(from + 1, not white):
		others.append(Vector2i(from, from + 2))
	if rights & 2 and squares[from - 1] == 0 and squares[from - 2] == 0 and squares[from - 3] == 0 \
			and not attacked(from - 1, not white):
		others.append(Vector2i(from, from - 2))


static func _step(from: int, way: Vector2i) -> int:
	var file := from % 8 + way.x
	var rank := from / 8 + way.y
	return rank * 8 + file if file >= 0 and file < 8 and rank >= 0 and rank < 8 else -1
