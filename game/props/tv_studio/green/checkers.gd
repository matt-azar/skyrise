extends Prop
## Checkers. The player has the orange pieces. The blue ones move while the player
## looks away.

const SIDE := 0.055
const TOP := 0.045
const MAN := 1
const KING := 2
const SEARCH := 3
const DRAWN := 80 # Moves in a row, both sides counted, with only kings moving and nothing taken.

## 64 squares from the far left: 1 and 2 are the player's, -1 and -2 are not.
var board: Array = []
var my_turn := true
var over := false
## Where the last blue piece went from and to.
var last_move: Array[int] = []
var quiet := 0

var _pieces: Dictionary[int, Node3D] = {}
var _station: PropStation
var _cursor: MeshInstance3D
var _marks: Array[MeshInstance3D] = []
var _trail: Array[MeshInstance3D] = []
var _at := Vector2i(2, 5)
var _picked := -1
var _must_go_on := false
var _unseen := 0.0
var _away := 0.0


func _ready() -> void:
	remember()
	_cursor = _mark("#ffd28a g1.6", 0.026)
	for i: int in 4:
		_marks.append(_mark("#7ad0c8 g1.2", 0.009))
	for i: int in 2:
		_trail.append(_mark("#6f9cff g1.4", 0.016 if i == 0 else 0.0245))
	_station = station("Play checkers", "", Vector3(0.48, 0.16, 0.48), Vector3(0, 0.08, 0), Vector3(0, 0.56, 0.36), Vector3(0, 0.02, 0.02))
	_station.field_of_view = 55.0
	_station.wants_mouse = true
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		_picked = -1
		_away = 0.0
		_show())
	_station.finished.connect(_show)
	set_up()


func capture() -> Variant:
	return {"board": board.duplicate(), "mine": my_turn, "over": over, "last": last_move.duplicate(), "quiet": quiet}


func restore(state: Variant) -> void:
	board = (state.board as Array).map(func(piece: Variant) -> int: return int(piece))
	my_turn = bool(state.mine)
	over = bool(state.over)
	last_move.assign((state.get("last", []) as Array).map(func(square: Variant) -> int: return int(square)))
	quiet = int(state.get("quiet", 0))
	_lay_out()


func set_up() -> void:
	board.clear()
	for i: int in 64:
		var row := i / 8
		var dark := (row + i % 8) % 2 == 1
		board.append(-MAN if dark and row < 3 else (MAN if dark and row > 4 else 0))
	my_turn = true
	over = false
	last_move.clear()
	quiet = 0
	_picked = -1
	_must_go_on = false
	_lay_out()


## Every move a side may make. Each is the squares it lands on, from its start.
## A jump must be taken when there is one.
static func moves(on: Array, side: int) -> Array[Array]:
	var jumps: Array[Array] = []
	var steps: Array[Array] = []
	for i: int in 64:
		if on[i] * side <= 0:
			continue
		_jumps_from(on, i, [i], jumps)
		if jumps.is_empty():
			for way: Vector2i in _ways(on[i]):
				var to := Vector2i(i % 8, i / 8) + way
				if _inside(to) and on[to.y * 8 + to.x] == 0:
					steps.append([i, to.y * 8 + to.x])
	return jumps if not jumps.is_empty() else steps


static func _jumps_from(on: Array, i: int, path: Array, found: Array[Array]) -> void:
	var piece: int = on[i]
	var stopped := true
	for way: Vector2i in _ways(piece):
		var over_at := Vector2i(i % 8, i / 8) + way
		var to := over_at + way
		if not _inside(to) or on[to.y * 8 + to.x] != 0 or on[over_at.y * 8 + over_at.x] * piece >= 0:
			continue
		stopped = false
		var next := to.y * 8 + to.x
		_jumps_from(after(on, [i, next], false), next, path + [next], found)
	if stopped and path.size() > 1:
		found.append(path)


static func _ways(piece: int) -> Array[Vector2i]:
	var forward := -1 if piece > 0 else 1
	var ways: Array[Vector2i] = [Vector2i(-1, forward), Vector2i(1, forward)]
	if absi(piece) == KING:
		ways.append_array([Vector2i(-1, -forward), Vector2i(1, -forward)])
	return ways


static func _inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.x < 8 and at.y >= 0 and at.y < 8


## The board after a move, without changing the one given.
static func after(on: Array, path: Array, crown := true) -> Array:
	var next := on.duplicate()
	for i: int in path.size() - 1:
		var from: int = path[i]
		var to: int = path[i + 1]
		next[to] = next[from]
		next[from] = 0
		if absi(to / 8 - from / 8) == 2:
			next[(from / 8 + to / 8) / 2 * 8 + (from % 8 + to % 8) / 2] = 0
	var last: int = path[-1]
	if crown and (last / 8 == 0 and next[last] == MAN or last / 8 == 7 and next[last] == -MAN):
		next[last] *= KING
	return next


## How good the board is for a side, looking a few moves ahead.
static func _worth(on: Array, side: int, depth: int) -> float:
	var choices := moves(on, side)
	if choices.is_empty():
		return -100.0
	if depth == 0:
		var sum := 0.0
		for i: int in 64:
			var piece: int = on[i]
			if piece != 0:
				sum += signf(piece) * (1.7 if absi(piece) == KING else 1.0 + 0.03 * ((7 - i / 8) if piece > 0 else i / 8))
		return sum * side
	var best := -1000.0
	for path: Array in choices:
		best = maxf(best, -_worth(after(on, path), -side, depth - 1))
	return best


## The blue side makes a move.
func their_move() -> void:
	var best: Array = []
	var most := -INF
	for path: Array in moves(board, -1):
		var worth := -_worth(after(board, path), 1, SEARCH - 1) + randf() * 0.2
		if worth > most:
			most = worth
			best = path
	if best.is_empty():
		_end("You win.")
		return
	_count(best)
	board = after(board, best)
	last_move = [best[0], best[-1]]
	my_turn = true
	sound("tv_attic_piece", Vector3(0, TOP, 0), -4.0, randf_range(0.9, 1.05))
	_lay_out()
	if moves(board, 1).is_empty():
		_end("You lose.")
	elif quiet >= DRAWN:
		_end("The game is a draw.")


## Counts moves that bring the end no nearer. A step by a man or a jump starts again.
func _count(path: Array) -> void:
	quiet = quiet + 1 if absi(board[path[0]]) == KING and absi(path[1] / 8 - path[0] / 8) == 1 else 0


func _end(words_said: String) -> void:
	over = true
	Captions.say(self, words_said, 4.0)
	fact("tv_checkers")
	_show()


## Tries to move the picked piece. Returns false if the rules say no.
func move_to(to: int) -> bool:
	for path: Array in moves(board, 1):
		if path[0] != _picked or path[1] != to:
			continue
		_count([_picked, to])
		board = after(board, [_picked, to], path.size() == 2)
		last_move.clear()
		sound("tv_attic_piece", _place(to), -4.0, randf_range(1.0, 1.15))
		_must_go_on = path.size() > 2
		_picked = to if _must_go_on else -1
		if not _must_go_on:
			my_turn = false
		_lay_out()
		return true
	return false


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var square := _square_under((event as InputEventMouse).position)
		if square.x < 0:
			return
		_at = square
		_show()
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_choose()
		return
	var step := Vector2i.ZERO
	for way: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"forward", Vector2i.UP], [&"back", Vector2i.DOWN]]:
		if event.is_action_pressed(way[0]):
			step = way[1]
	if step != Vector2i.ZERO:
		_at = (_at + step).clampi(0, 7)
		_show()
	elif event.is_action_pressed(&"extra"):
		_away = 2.4
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_choose()


func _choose() -> void:
	var square := _at.y * 8 + _at.x
	if over:
		set_up()
		return
	if not my_turn:
		Captions.say(self, "It's the other side's turn. Press [Q] to look away.", 2.5)
		return
	if board[square] > 0 and not _must_go_on:
		_picked = square if _picked != square else -1
		if _picked >= 0 and not moves(board, 1).any(func(path: Array) -> bool: return path[0] == _picked):
			_picked = -1
			var jumping := moves(board, 1).any(func(path: Array) -> bool: return absi(path[1] - path[0]) > 9)
			Captions.say(self, "You have to take that jump." if jumping else "That piece can't move.", 2.0)
	elif _picked >= 0:
		move_to(square)
	_show()


func _process(delta: float) -> void:
	if _station.player != null:
		_glance(delta)
	if my_turn and not over:
		_unseen = 0.0
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 12.0:
		return
	_unseen = 0.0 if AtticKit.is_seen(self, global_position) else _unseen + delta
	if _unseen > 0.9:
		_unseen = 0.0
		if over:
			set_up()
		else:
			their_move()


## Looks out of the window for a moment.
func _glance(delta: float) -> void:
	var was := _away
	_away = maxf(_away - delta, 0.0)
	if _away > 0.0 or was > 0.0:
		var eye := Vector3(0, 0.56, 0.36)
		var home := Basis.looking_at(Vector3(0, 0.02, 0.02) - eye)
		var out := Basis.looking_at(global_basis.inverse() * Vector3(-0.75, -0.02, -0.6))
		var part_away := smoothstep(0.0, 0.45, _away) * (1.0 - smoothstep(2.0, 2.4, _away))
		_station.aim(global_transform * Transform3D(Basis(home.get_rotation_quaternion().slerp(out.get_rotation_quaternion(), part_away)), eye))


func _square_under(point: Vector2) -> Vector2i:
	var eye := get_viewport().get_camera_3d()
	var from := to_local(eye.project_ray_origin(point))
	var way := global_basis.inverse() * eye.project_ray_normal(point)
	if way.y > -0.01:
		return Vector2i(-1, -1)
	var hit := from + way * ((TOP - from.y) / way.y)
	var square := Vector2i(floori(hit.x / SIDE + 4.0), floori(hit.z / SIDE + 4.0))
	return square if _inside(square) else Vector2i(-1, -1)


func _place(square: int) -> Vector3:
	return Vector3((square % 8 - 3.5) * SIDE, TOP, (square / 8 - 3.5) * SIDE)


func _mark(paint: String, wide: float) -> MeshInstance3D:
	var made := AtticKit.ring(self, wide, 0.0016, Vector3.ZERO, paint, Vector3(PI / 2.0, 0, 0))
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.hide()
	return made


func _lay_out() -> void:
	for piece: Node3D in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	for i: int in 64:
		var piece: int = board[i]
		if piece == 0:
			continue
		var paint := "#d06a28 r0.3" if piece > 0 else "#1c3058 r0.3"
		var node := pivot(_place(i))
		for level: int in absi(piece):
			AtticKit.lathe(node, [Vector2(0.021, 0), Vector2(0.022, 0.002), Vector2(0.022, 0.007), Vector2(0.02, 0.009), Vector2(0.016, 0.009), Vector2(0.015, 0.0075), Vector2(0, 0.0075)], Vector3(0, level * 0.009, 0), paint, Vector3.ZERO, 18)
		if absi(piece) == KING:
			AtticKit.cut(node, AtticKit.star(0.011), 0.002, Vector3(0, 0.0175, 0), "#e0b85a r0.3 m1", Vector3(-PI / 2.0, 0, 0))
		AtticKit.fuse(node)
		_pieces[i] = node
	_show()


func _show() -> void:
	var using := _station != null and _station.in_use()
	_cursor.visible = using and _away <= 0.0
	_cursor.position = _place(_at.y * 8 + _at.x) + Vector3.UP * 0.012
	for i: int in _pieces:
		_pieces[i].position.y = TOP + (0.014 if i == _picked else 0.0)
	var targets: Array[int] = []
	if _picked >= 0:
		for path: Array in moves(board, 1):
			if path[0] == _picked and not int(path[1]) in targets:
				targets.append(path[1])
	for i: int in _marks.size():
		_marks[i].visible = using and i < targets.size()
		if i < targets.size():
			_marks[i].position = _place(targets[i]) + Vector3.UP * 0.003
	for i: int in _trail.size():
		_trail[i].visible = using and last_move.size() == 2
		if last_move.size() == 2:
			_trail[i].position = _place(last_move[i]) + Vector3.UP * 0.002
	if using:
		var turn := "[Space]  Play again" if over else ("[Space]  Pick and place" if my_turn else "[Q]  Look away")
		_station.say_hint(turn + "     [Esc]  Get up")
