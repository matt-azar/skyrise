class_name PenthouseChess
extends RefCounted
## The rules of chess, and a modest opponent. It knows nothing about the scene.
##
## Squares count from a1 = 0 along the ranks to h8 = 63. White pieces are
## positive. A move is one number: from, to << 6, promotion << 12, kind << 16.

const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6

const PLAIN := 0
const EN_PASSANT := 1
const CASTLE := 2
const DOUBLE := 3

const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const LETTERS := " PNBRQK"
const WORTH: Array[int] = [0, 100, 320, 330, 500, 900, 0]
const MATE := 100000
## Straight ways first, then diagonals.
const WAYS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(-1, 1)]

static var _rays: Array[PackedInt32Array] = [] # square * 8 + way
static var _hops: Array[PackedInt32Array] = []
static var _steps: Array[PackedInt32Array] = []

var board := PackedInt32Array()
var white := true
## 1 and 2 are white's king and queen side, 4 and 8 black's.
var castling := 0
## The square a pawn just jumped over, or -1.
var passed := -1
## Half moves since a capture or a pawn move.
var quiet := 0
var kings: Array[int] = [0, 0] # Black's, then white's.
## Set from another thread to end a search early.
var cancelled := false

var _undo: Array[PackedInt32Array] = []
var _seen: Array[String] = []
var _until := 0
var _late := false


func _init(fen := START) -> void:
	if _rays.is_empty():
		_prepare()
	_undo = []
	board.resize(64)
	board.fill(0)
	var fields := fen.split(" ")
	var ranks := fields[0].split("/")
	for i: int in 8:
		var file := 0
		for letter: String in ranks[i]:
			if letter.is_valid_int():
				file += letter.to_int()
				continue
			var piece := LETTERS.find(letter.to_upper())
			var at := (7 - i) * 8 + file
			board[at] = piece if letter == letter.to_upper() else -piece
			if piece == KING:
				kings[1 if board[at] > 0 else 0] = at
			file += 1
	white = fields[1] == "w"
	for i: int in 4:
		if fields[2].contains("KQkq"[i]):
			castling |= 1 << i
	passed = square(fields[3])
	quiet = fields[4].to_int()
	_seen = [_position()]


func copy() -> PenthouseChess:
	var other := PenthouseChess.new()
	other.board = board.duplicate()
	other.white = white
	other.castling = castling
	other.passed = passed
	other.quiet = quiet
	other.kings = kings.duplicate()
	return other


static func square(text: String) -> int:
	return "abcdefgh".find(text[0]) + (text[1].to_int() - 1) * 8 if text.length() == 2 else -1


static func square_name(at: int) -> String:
	return "abcdefgh"[at % 8] + str(at / 8 + 1)


static func from_of(move: int) -> int:
	return move & 63


static func to_of(move: int) -> int:
	return (move >> 6) & 63


static func promotion_of(move: int) -> int:
	return (move >> 12) & 15


static func kind_of(move: int) -> int:
	return move >> 16


## A move as text, such as "e2e4" or "a7a8q".
static func write(move: int) -> String:
	var into := promotion_of(move)
	return square_name(from_of(move)) + square_name(to_of(move)) + (LETTERS[into].to_lower() if into > 0 else "")


## Finds the legal move written as "e2e4", or -1.
func read(text: String) -> int:
	for move: int in legal():
		if write(move) == text:
			return move
	return -1


func in_check() -> bool:
	return attacked(kings[1 if white else 0], not white)


## Plays a move for good, remembering the position for draws by repetition.
func play(move: int) -> void:
	make(move)
	_undo.clear()
	_seen.append(_position())


## "" while the game goes on, or how it ended.
func ending() -> String:
	if legal().is_empty():
		return "checkmate" if in_check() else "stalemate"
	if quiet >= 100:
		return "fifty moves"
	if _seen.count(_seen[-1]) >= 3:
		return "repetition"
	var minor := 0
	for piece: int in board:
		var kind := absi(piece)
		if kind == PAWN or kind == ROOK or kind == QUEEN:
			return ""
		minor += int(kind == KNIGHT or kind == BISHOP)
	return "too few pieces" if minor < 2 else ""


func legal(only_from := -1) -> PackedInt32Array:
	var result := PackedInt32Array()
	var mine := 1 if white else 0
	for move: int in _moves(false):
		if only_from >= 0 and from_of(move) != only_from:
			continue
		make(move)
		if not attacked(kings[mine], white):
			result.append(move)
		unmake()
	return result


## The usual written form: "Nf3", "exd5", "O-O", "Qh7#". Ask before playing it.
func notation(move: int) -> String:
	var from := from_of(move)
	var to := to_of(move)
	var piece := absi(board[from])
	var text := ""
	if kind_of(move) == CASTLE:
		text = "O-O" if to > from else "O-O-O"
	elif piece == PAWN:
		if board[to] != 0 or kind_of(move) == EN_PASSANT:
			text = square_name(from)[0] + "x"
		text += square_name(to)
		if promotion_of(move) > 0:
			text += "=" + LETTERS[promotion_of(move)]
	else:
		var twins := 0
		var same_file := false
		var same_rank := false
		for other: int in legal():
			var start := from_of(other)
			if start != from and to_of(other) == to and absi(board[start]) == piece:
				twins += 1
				same_file = same_file or start % 8 == from % 8
				same_rank = same_rank or start / 8 == from / 8
		text = LETTERS[piece]
		if twins > 0:
			if not same_file:
				text += square_name(from)[0]
			elif not same_rank:
				text += square_name(from)[1]
			else:
				text += square_name(from)
		text += ("x" if board[to] != 0 else "") + square_name(to)
	make(move)
	if in_check():
		text += "+" if not legal().is_empty() else "#"
	unmake()
	return text


## How many positions lie `depth` moves ahead, to test the rules.
func count(depth: int) -> int:
	var moves := legal()
	if depth == 1:
		return moves.size()
	var total := 0
	for move: int in moves:
		make(move)
		total += count(depth - 1)
		unmake()
	return total


func make(move: int) -> void:
	var from := move & 63
	var to := (move >> 6) & 63
	var into := (move >> 12) & 15
	var kind := move >> 16
	var piece := board[from]
	_undo.append(PackedInt32Array([move, piece, board[to], castling, passed, quiet]))
	quiet = 0 if board[to] != 0 or absi(piece) == PAWN else quiet + 1
	passed = -1
	board[from] = 0
	board[to] = piece if into == 0 else (into if white else -into)
	if kind == EN_PASSANT:
		board[to + (-8 if white else 8)] = 0
	elif kind == DOUBLE:
		passed = (from + to) / 2
	elif kind == CASTLE:
		if to > from:
			board[to - 1] = board[to + 1]
			board[to + 1] = 0
		else:
			board[to + 1] = board[to - 2]
			board[to - 2] = 0
	if absi(piece) == KING:
		kings[1 if white else 0] = to
	if castling != 0:
		for at: int in [from, to]:
			match at:
				0: castling &= ~2
				4: castling &= ~3
				7: castling &= ~1
				56: castling &= ~8
				60: castling &= ~12
				63: castling &= ~4
	white = not white


func unmake() -> void:
	var was := _undo[-1]
	_undo.resize(_undo.size() - 1)
	white = not white
	var move := was[0]
	var from := move & 63
	var to := (move >> 6) & 63
	board[from] = was[1]
	board[to] = was[2]
	castling = was[3]
	passed = was[4]
	quiet = was[5]
	match move >> 16:
		EN_PASSANT:
			board[to + (-8 if white else 8)] = -PAWN if white else PAWN
		CASTLE:
			if to > from:
				board[to + 1] = board[to - 1]
				board[to - 1] = 0
			else:
				board[to - 2] = board[to + 1]
				board[to + 1] = 0
	if absi(was[1]) == KING:
		kings[1 if white else 0] = from


func attacked(at: int, by_white: bool) -> bool:
	var side := 1 if by_white else -1
	for from: int in _hops[at]:
		if board[from] == KNIGHT * side:
			return true
	for from: int in _steps[at]:
		if board[from] == KING * side:
			return true
	var file := at & 7
	var behind := at - 8 * side
	if behind >= 0 and behind < 64:
		if (file > 0 and board[behind - 1] == side) or (file < 7 and board[behind + 1] == side):
			return true
	for way: int in 8:
		for from: int in _rays[at * 8 + way]:
			var piece := board[from] * side
			if piece == 0:
				continue
			if piece == QUEEN or piece == (ROOK if way < 4 else BISHOP):
				return true
			break
	return false


## Every move the pieces could make, even those that leave the king in check.
func _moves(captures_only: bool) -> PackedInt32Array:
	var result := PackedInt32Array()
	var side := 1 if white else -1
	for from: int in 64:
		var piece := board[from] * side
		if piece <= 0:
			continue
		match piece:
			PAWN:
				_pawn_moves(from, side, captures_only, result)
			KNIGHT, KING:
				for to: int in (_hops[from] if piece == KNIGHT else _steps[from]):
					var there := board[to] * side
					if there < 0 or (there == 0 and not captures_only):
						result.append(from | to << 6)
				if piece == KING and not captures_only and castling != 0:
					_castling_moves(from, result)
			_:
				for way: int in range(4 if piece == BISHOP else 0, 4 if piece == ROOK else 8):
					for to: int in _rays[from * 8 + way]:
						var there := board[to] * side
						if there > 0:
							break
						if there < 0 or not captures_only:
							result.append(from | to << 6)
						if there < 0:
							break
	return result


func _pawn_moves(from: int, side: int, captures_only: bool, result: PackedInt32Array) -> void:
	var file := from & 7
	var rank := from >> 3
	var ahead := from + 8 * side
	var last := rank == (6 if side > 0 else 1)
	if board[ahead] == 0 and (last or not captures_only):
		_add_pawn(from, ahead, last, result)
		if rank == (1 if side > 0 else 6) and board[ahead + 8 * side] == 0:
			result.append(from | (ahead + 8 * side) << 6 | DOUBLE << 16)
	for across: int in [-1, 1]:
		if file + across < 0 or file + across > 7:
			continue
		var to := ahead + across
		if board[to] * side < 0:
			_add_pawn(from, to, last, result)
		elif to == passed:
			result.append(from | to << 6 | EN_PASSANT << 16)


# Packed arrays are passed by reference, so this fills the caller's list.
func _add_pawn(from: int, to: int, last: bool, result: PackedInt32Array) -> void:
	if not last:
		result.append(from | to << 6)
		return
	for into: int in [QUEEN, ROOK, BISHOP, KNIGHT]:
		result.append(from | to << 6 | into << 12)


func _castling_moves(from: int, result: PackedInt32Array) -> void:
	var rights := castling if white else castling >> 2
	if rights & 3 == 0 or attacked(from, not white):
		return
	if rights & 1 and board[from + 1] == 0 and board[from + 2] == 0 and not attacked(from + 1, not white):
		result.append(from | (from + 2) << 6 | CASTLE << 16)
	if rights & 2 and board[from - 1] == 0 and board[from - 2] == 0 and board[from - 3] == 0 \
			and not attacked(from - 1, not white):
		result.append(from | (from - 2) << 6 | CASTLE << 16)


## Thinks for up to `milliseconds` and returns a move, or -1 if there is none.
func think(milliseconds: int, deepest := 4) -> int:
	_until = Time.get_ticks_msec() + milliseconds
	_late = false
	var moves := _ordered(legal())
	if moves.is_empty():
		return -1
	var best := moves[0]
	for depth: int in range(1, deepest + 1):
		var found := moves[0]
		var low := -MATE * 2
		for move: int in moves:
			make(move)
			var score := -_search(depth - 1, -MATE * 2, -low, 1)
			unmake()
			if _late:
				return best
			if score > low:
				low = score
				found = move
		best = found
		if low > MATE / 2:
			break
		moves.remove_at(moves.find(best)) # The best so far goes first next time.
		moves.insert(0, best)
	return best


func _search(depth: int, low: int, high: int, ply: int) -> int:
	if _late or cancelled or Time.get_ticks_msec() > _until:
		_late = true
		return 0
	var checked := in_check()
	if depth <= 0 and not checked:
		var still := _score()
		if still >= high or depth < -4:
			return still
		low = maxi(low, still)
	elif depth < -4:
		return _score()
	var mine := 1 if white else 0
	var any := false
	for move: int in _ordered(_moves(depth <= 0 and not checked)):
		make(move)
		if attacked(kings[mine], white):
			unmake()
			continue
		any = true
		var score := -_search(depth - 1, -high, -low, ply + 1)
		unmake()
		if score >= high:
			return score
		low = maxi(low, score)
	if not any and (depth > 0 or checked):
		return ply - MATE if checked else 0
	return low


## Captures of big pieces by small ones come first.
func _ordered(moves: PackedInt32Array) -> PackedInt32Array:
	var keys := PackedInt64Array()
	for move: int in moves:
		var taken := absi(board[(move >> 6) & 63])
		var worth := 0
		if taken > 0:
			worth = WORTH[taken] * 10 - WORTH[absi(board[move & 63])] + 10000
		worth += WORTH[(move >> 12) & 15] * 5
		keys.append((20000 - worth) << 24 | move)
	keys.sort()
	var result := PackedInt32Array()
	for key: int in keys:
		result.append(key & 0xffffff)
	return result


## How good the position is for the side to move.
func _score() -> int:
	var total := 0
	var big := 0
	for at: int in 64:
		var piece := board[at]
		if piece == 0:
			continue
		var kind := absi(piece)
		if kind > PAWN and kind < KING:
			big += 1
		var rank := at >> 3 if piece > 0 else 7 - (at >> 3)
		var file := at & 7
		var center := 6 - absi(2 * file - 7) / 2 - absi(2 * rank - 7) / 2 # 0 to 6
		var worth := WORTH[kind]
		match kind:
			PAWN:
				worth += rank * 5 + (center * 5 if rank < 5 else rank * 8)
			KNIGHT:
				worth += center * 9 - 20
			BISHOP:
				worth += center * 5 - (12 if rank == 0 else 0)
			ROOK:
				worth += 20 if rank == 6 else center / 2
			QUEEN:
				worth += center * 2
		total += worth if piece > 0 else -worth
	for side: int in [1, -1]: # Kings hide until the board empties.
		var home := kings[1 if side > 0 else 0]
		var rank := home >> 3 if side > 0 else 7 - (home >> 3)
		var file := home & 7
		var center := 6 - absi(2 * file - 7) / 2 - absi(2 * rank - 7) / 2
		if big > 4:
			total += side * (-rank * 18 - (0 if file > 5 or file < 3 else 25))
		else:
			total += side * center * 8
	return total if white else -total


func _position() -> String:
	return "%s %s %d %d" % [board, white, castling, passed]


static func _prepare() -> void:
	for at: int in 64:
		var home := Vector2i(at % 8, at / 8)
		var hops := PackedInt32Array()
		for x: int in [-2, -1, 1, 2]:
			for y: int in [-(3 - absi(x)), 3 - absi(x)]:
				_add_if_on(home + Vector2i(x, y), hops)
		_hops.append(hops)
		var steps := PackedInt32Array()
		for way: Vector2i in WAYS:
			var ray := PackedInt32Array()
			for far: int in range(1, 8):
				_add_if_on(home + way * far, ray)
			_rays.append(ray)
			if not ray.is_empty() and Vector2i(ray[0] % 8, ray[0] / 8) == home + way:
				steps.append(ray[0])
		_steps.append(steps)


static func _add_if_on(at: Vector2i, list: PackedInt32Array) -> void:
	if at.x >= 0 and at.x < 8 and at.y >= 0 and at.y < 8:
		list.append(at.x + at.y * 8)
