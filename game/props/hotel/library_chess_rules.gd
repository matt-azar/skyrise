class_name HotelChessRules
extends RefCounted
## The full rules of chess and an opponent that searches for good moves.
##
## Squares count 0 to 127 as rank * 16 + file, so `square & 0x88` tells when a
## step has left the board. White pieces are 1 to 6 and black ones are negative.
## A move is a number: from, to, what a pawn becomes, and what kind it is.

enum { EMPTY, PAWN, KNIGHT, BISHOP, ROOK, QUEEN, KING }
enum { PLAIN, DOUBLE, EN_PASSANT, CASTLE }

const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const LETTERS := " PNBRQK"
const VALUES: Array[int] = [0, 100, 320, 330, 500, 900, 20000]
const MATE := 30000
const KNIGHT_STEPS: Array[int] = [33, 31, 18, 14, -33, -31, -18, -14]
const DIAGONALS: Array[int] = [17, 15, -17, -15]
const STRAIGHTS: Array[int] = [16, -16, 1, -1]
const AROUND: Array[int] = [17, 15, -17, -15, 16, -16, 1, -1]

var board := PackedInt32Array()
var side := 1
## 1 and 2 are White's short and long castling, 4 and 8 are Black's.
var castling := 0
var passant := -1
var quiet := 0 # Half moves since a capture or a pawn move.
var score := 0 # Material and placing, from White's side.
var kings := PackedInt32Array([0, 0]) # White, black.
var past := PackedInt64Array() # Positions so far, to notice repeats.

## Set from another thread to end a search early.
var stop := false

var _undo: Array[PackedInt32Array] = []
var _nodes := 0
var _deadline := 0

static var _placing: Array[PackedInt32Array] = []


func _init(fen := START) -> void:
	_make_placing()
	read(fen)


func read(fen: String) -> void:
	board = PackedInt32Array()
	board.resize(128)
	past.clear()
	_undo.clear()
	score = 0
	var words := fen.split(" ")
	var rank := 7
	var file := 0
	for letter: String in words[0]:
		if letter == "/":
			rank -= 1
			file = 0
		elif letter.is_valid_int():
			file += letter.to_int()
		else:
			var kind := LETTERS.find(letter.to_upper())
			var piece := kind if letter == letter.to_upper() else -kind
			var at := rank * 16 + file
			board[at] = piece
			score += _placing[piece + 6][at]
			if kind == KING:
				kings[0 if piece > 0 else 1] = at
			file += 1
	side = 1 if words[1] == "w" else -1
	castling = 0
	for i: int in 4:
		if words[2].contains("KQkq"[i]):
			castling |= 1 << i
	passant = -1 if words[3] == "-" else square(words[3])
	quiet = words[4].to_int() if words.size() > 4 else 0
	past.append(_print_of())


func copy() -> HotelChessRules:
	var other := HotelChessRules.new()
	other.board = board.duplicate()
	other.side = side
	other.castling = castling
	other.passant = passant
	other.quiet = quiet
	other.score = score
	other.kings = kings.duplicate()
	other.past = past.duplicate()
	return other


static func square(text: String) -> int:
	return (text.unicode_at(1) - 49) * 16 + text.unicode_at(0) - 97


static func name_of(at: int) -> String:
	return char(97 + (at & 7)) + str((at >> 4) + 1)


static func from_of(move: int) -> int:
	return move & 127


static func to_of(move: int) -> int:
	return (move >> 7) & 127


static func becomes(move: int) -> int:
	return (move >> 14) & 7


static func kind_of(move: int) -> int:
	return move >> 17


static func _pack(from: int, to: int, promotion := 0, kind := PLAIN) -> int:
	return from | to << 7 | promotion << 14 | kind << 17


# --- Moves


func legal_moves() -> PackedInt32Array:
	var result := PackedInt32Array()
	for move: int in _moves(false):
		if make(move):
			result.append(move)
		unmake()
	return result


func in_check() -> bool:
	return is_attacked(kings[0 if side > 0 else 1], -side)


## True if `by` (1 or -1) could take something on this square.
func is_attacked(at: int, by: int) -> bool:
	for way: int in [15, 17]:
		var pawn := at - way * by
		if not pawn & 0x88 and board[pawn] == by * PAWN:
			return true
	for step: int in KNIGHT_STEPS:
		var to := at + step
		if not to & 0x88 and board[to] == by * KNIGHT:
			return true
	for i: int in 8:
		var step := AROUND[i]
		var slider := by * (BISHOP if i < 4 else ROOK)
		var to := at + step
		if not to & 0x88 and board[to] == by * KING:
			return true
		while not to & 0x88:
			var piece := board[to]
			if piece != 0:
				if piece == slider or piece == by * QUEEN:
					return true
				break
			to += step
	return false


## Plays a move. Returns false if it leaves the mover's own king in check, and
## then it must be taken back.
func make(move: int) -> bool:
	var from := move & 127
	var to := (move >> 7) & 127
	var promotion := (move >> 14) & 7
	var kind := move >> 17
	var piece := board[from]
	var taken := board[to]
	var taken_at := to
	if kind == EN_PASSANT:
		taken_at = to - 16 * side
		taken = board[taken_at]
	_undo.append(PackedInt32Array([move, piece, taken, taken_at, castling, passant, quiet, score]))
	if taken != 0:
		board[taken_at] = 0
		score -= _placing[taken + 6][taken_at]
	board[from] = 0
	score -= _placing[piece + 6][from]
	var placed := promotion * side if promotion else piece
	board[to] = placed
	score += _placing[placed + 6][to]
	if kind == CASTLE:
		var rook_from := to + 1 if to > from else to - 2
		var rook_to := to - 1 if to > from else to + 1
		var rook := board[rook_from]
		board[rook_from] = 0
		board[rook_to] = rook
		score += _placing[rook + 6][rook_to] - _placing[rook + 6][rook_from]
	if piece == KING * side:
		kings[0 if side > 0 else 1] = to
	if castling:
		castling &= _keeps(from) & _keeps(to)
	passant = (from + to) / 2 if kind == DOUBLE else -1
	quiet = 0 if taken != 0 or absi(piece) == PAWN else quiet + 1
	side = -side
	return not is_attacked(kings[1 if side > 0 else 0], side)


func unmake() -> void:
	var old: PackedInt32Array = _undo.pop_back()
	side = -side
	var from := old[0] & 127
	var to := (old[0] >> 7) & 127
	board[to] = 0
	board[from] = old[1]
	if old[2] != 0:
		board[old[3]] = old[2]
	if old[0] >> 17 == CASTLE:
		var rook_from := to + 1 if to > from else to - 2
		var rook_to := to - 1 if to > from else to + 1
		board[rook_from] = board[rook_to]
		board[rook_to] = 0
	if absi(old[1]) == KING:
		kings[0 if side > 0 else 1] = from
	castling = old[4]
	passant = old[5]
	quiet = old[6]
	score = old[7]


## Plays a move for good and remembers the position.
func play(move: int) -> void:
	make(move)
	past.append(_print_of())


## "", "check", "checkmate", "stalemate" or "draw".
func standing() -> String:
	if legal_moves().is_empty():
		return "checkmate" if in_check() else "stalemate"
	if quiet >= 100 or past.count(past[-1]) >= 3 or _too_few():
		return "draw"
	return "check" if in_check() else ""


## A move in the usual notation, before it is played.
func describe(move: int) -> String:
	var from := from_of(move)
	var to := to_of(move)
	var kind := absi(board[from])
	var text := ""
	if kind_of(move) == CASTLE:
		text = "O-O" if to > from else "O-O-O"
	else:
		var takes := board[to] != 0 or kind_of(move) == EN_PASSANT
		if kind == PAWN:
			text = name_of(from)[0] if takes else ""
		else:
			text = LETTERS[kind]
			var file := false
			var rank := false
			for other: int in legal_moves():
				var start := from_of(other)
				if to_of(other) == to and start != from and board[start] == board[from]:
					if start & 7 != from & 7:
						file = true
					else:
						rank = true
			text += (name_of(from)[0] if file else "") + (name_of(from)[1] if rank else "")
		text += ("x" if takes else "") + name_of(to)
		if becomes(move):
			text += "=" + LETTERS[becomes(move)]
	make(move)
	if in_check():
		text += "#" if legal_moves().is_empty() else "+"
	unmake()
	return text


## Counts every way the next few moves can go, to test the rules.
func perft(depth: int) -> int:
	if depth == 0:
		return 1
	var count := 0
	for move: int in _moves(false):
		if make(move):
			count += perft(depth - 1)
		unmake()
	return count


func _keeps(at: int) -> int:
	match at:
		0: return ~2
		4: return ~3
		7: return ~1
		112: return ~8
		116: return ~12
		119: return ~4
	return ~0


func _moves(captures_only: bool) -> PackedInt32Array:
	var found := PackedInt32Array()
	for rank: int in range(0, 128, 16):
		for at: int in range(rank, rank + 8):
			var piece := board[at] * side
			if piece <= 0:
				continue
			match piece:
				PAWN:
					_pawn_moves(found, at, captures_only)
				KNIGHT:
					for step: int in KNIGHT_STEPS:
						var to := at + step
						if not to & 0x88 and (board[to] * side < 0 or board[to] == 0 and not captures_only):
							found.append(at | to << 7)
				KING:
					for step: int in AROUND:
						var to := at + step
						if not to & 0x88 and (board[to] * side < 0 or board[to] == 0 and not captures_only):
							found.append(at | to << 7)
					if castling and not captures_only:
						_castles(found, at)
				_:
					for step: int in (DIAGONALS if piece == BISHOP else STRAIGHTS if piece == ROOK else AROUND):
						var to := at + step
						while not to & 0x88:
							var there := board[to]
							if there == 0:
								if not captures_only:
									found.append(at | to << 7)
							else:
								if there * side < 0:
									found.append(at | to << 7)
								break
							to += step
	return found


func _pawn_moves(found: PackedInt32Array, at: int, captures_only: bool) -> void:
	var ahead := at + 16 * side
	var last := ahead >> 4 == (7 if side > 0 else 0)
	if board[ahead] == 0 and (last or not captures_only):
		_pawn_to(found, at, ahead, last)
		if at >> 4 == (1 if side > 0 else 6) and board[ahead + 16 * side] == 0:
			found.append(_pack(at, ahead + 16 * side, 0, DOUBLE))
	for way: int in [-1, 1]:
		var to := ahead + way
		if to & 0x88:
			continue
		if board[to] * side < 0:
			_pawn_to(found, at, to, last)
		elif to == passant:
			found.append(_pack(at, to, 0, EN_PASSANT))


func _pawn_to(found: PackedInt32Array, at: int, to: int, last: bool) -> void:
	if last:
		for promotion: int in [QUEEN, KNIGHT, ROOK, BISHOP]:
			found.append(_pack(at, to, promotion))
	else:
		found.append(at | to << 7)


func _castles(found: PackedInt32Array, at: int) -> void:
	var rights := castling if side > 0 else castling >> 2
	if rights & 3 == 0 or is_attacked(at, -side):
		return
	if rights & 1 and board[at + 1] == 0 and board[at + 2] == 0 and not is_attacked(at + 1, -side):
		found.append(_pack(at, at + 2, 0, CASTLE))
	if rights & 2 and board[at - 1] == 0 and board[at - 2] == 0 and board[at - 3] == 0 and not is_attacked(at - 1, -side):
		found.append(_pack(at, at - 2, 0, CASTLE))


## Neither side has enough left to win.
func _too_few() -> bool:
	var minor := 0
	for at: int in 128:
		if at & 0x88 or board[at] == 0:
			continue
		var kind := absi(board[at])
		if kind == PAWN or kind == ROOK or kind == QUEEN:
			return false
		if kind != KING:
			minor += 1
	return minor < 2


func _print_of() -> int:
	return hash([board, side, castling, passant])


# --- The opponent


## Picks a move. `depth` is how far to look, `doubt` how many hundredths of a
## pawn it may misjudge by, and `seconds` when to stop looking. Slow: run it in a
## thread, on a copy.
func choose(depth: int, doubt: int, seconds: float) -> int:
	var moves := Array(legal_moves())
	if moves.is_empty():
		return 0
	moves.shuffle()
	_deadline = Time.get_ticks_msec() + int(seconds * 1000)
	_nodes = 0
	var chosen: int = moves[0]
	for reach: int in range(1, depth + 1):
		var best := -MATE * 2
		var wanted := -MATE * 2.0
		var pick := 0
		for move: int in moves:
			make(move)
			var worth := -_search(reach - 1, -MATE, -maxi(best - doubt - 1, -MATE), 1)
			if past.has(_print_of()): # Do not walk in circles.
				worth -= 40
			unmake()
			if _is_late():
				break
			best = maxi(best, worth)
			var feeling := worth + randf() * doubt
			if feeling > wanted:
				wanted = feeling
				pick = move
		if pick != 0:
			chosen = pick
			moves.erase(pick)
			moves.push_front(pick)
		if _is_late() or absi(best) > MATE - 100:
			break
	return chosen


func _is_late() -> bool:
	return stop or Time.get_ticks_msec() > _deadline


func _search(depth: int, alpha: int, beta: int, ply: int) -> int:
	if depth <= 0:
		return _settle(alpha, beta, 6)
	_nodes += 1
	if _nodes & 127 == 0 and _is_late():
		return alpha
	if quiet >= 100:
		return 0
	var can_move := false
	for move: int in _in_order(_moves(false)):
		if make(move):
			can_move = true
			var worth := -_search(depth - 1, -beta, -alpha, ply + 1)
			unmake()
			if worth >= beta:
				return beta
			alpha = maxi(alpha, worth)
			if stop:
				return alpha
		else:
			unmake()
	if not can_move:
		return -MATE + ply if in_check() else 0
	return alpha


## Follows captures until the position is calm.
func _settle(alpha: int, beta: int, depth: int) -> int:
	var worth := score * side
	if worth >= beta:
		return beta
	alpha = maxi(alpha, worth)
	if depth == 0:
		return alpha
	_nodes += 1
	if _nodes & 127 == 0 and _is_late():
		return alpha
	for move: int in _in_order(_moves(true)):
		if make(move):
			worth = -_settle(-beta, -alpha, depth - 1)
			unmake()
			if worth >= beta:
				return beta
			alpha = maxi(alpha, worth)
		else:
			unmake()
	return alpha


## Big captures by small pieces first, which lets the search skip more.
func _in_order(moves: PackedInt32Array) -> PackedInt32Array:
	var keyed := PackedInt64Array()
	for move: int in moves:
		var taken := absi(board[(move >> 7) & 127])
		var rank := 0
		if taken != 0:
			rank = 1000 + taken * 10 - absi(board[move & 127])
		rank += ((move >> 14) & 7) * 100
		keyed.append((2000 - rank) << 32 | move)
	keyed.sort()
	var result := PackedInt32Array()
	for key: int in keyed:
		result.append(key & 0xffffffff)
	return result


static func _make_placing() -> void:
	if not _placing.is_empty():
		return
	var tables: Array[PackedInt32Array] = []
	for index: int in 13:
		var piece := index - 6
		var kind := absi(piece)
		var table := PackedInt32Array()
		table.resize(128)
		if kind != 0:
			for at: int in 128:
				if at & 0x88 == 0:
					var rank := at >> 4 if piece > 0 else 7 - (at >> 4)
					table[at] = (VALUES[kind] + _liking(kind, rank, at & 7)) * signi(piece)
		tables.append(table)
	_placing = tables


## How good a square is for a piece, in hundredths of a pawn. Rank 0 is home.
static func _liking(kind: int, rank: int, file: int) -> int:
	var middle := 3.5 - maxf(absf(rank - 3.5), absf(file - 3.5)) # 0 at the edge to 3 in the middle.
	match kind:
		PAWN:
			var center := 1 if file == 3 or file == 4 else 0
			if rank == 1:
				return -20 if center else 6
			return [0, 0, 4, 8, 16, 30, 60, 0][rank] + center * [0, 0, 8, 22, 22, 12, 8, 0][rank] - (6 if file == 0 or file == 7 else 0)
		KNIGHT:
			return int(middle * 16.0) - 32 - (8 if rank == 0 else 0)
		BISHOP:
			return int(middle * 7.0) - (14 if rank == 0 else 0)
		ROOK:
			return (14 if rank == 6 else 0) + (6 if rank == 0 and (file == 3 or file == 4) else 0)
		QUEEN:
			return int(middle * 3.0)
		KING:
			if rank == 0:
				return [22, 32, 14, 0, 0, 10, 34, 24][file]
			return -20 * mini(rank, 3)
	return 0
