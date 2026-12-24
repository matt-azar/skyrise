extends Prop
## A game of chess with Ivy, left in the middle. You are White, and Black only
## moves while nobody is looking at the board.
##
## The game is kept as its list of moves, and played again when the floor loads.

const TOP := 0.725 # The table.
const SQUARE := 0.0579
const BOARD_TOP := TOP + 0.0172
const MIDDLE := Vector3(0, TOP, 0)
## Where the game stood when A.V. last got up.
const SO_FAR: Array[String] = ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5", "c2c3", "g8f6", "d2d3", "d7d6", "e1g1", "a7a6",
		"a2a4", "c5a7", "h2h3", "e8g8", "f1e1", "h7h6", "b1d2", "f8e8", "b2b4", "c8e6"]
const NAMES: Array[String] = ["", "pawn", "knight", "bishop", "rook", "queen", "king"]
const ENDS := {"stalemate": "Stalemate.", "fifty moves": "A draw. Fifty moves without a capture.",
		"repetition": "A draw. You have both been here before.", "too few pieces": "A draw. There is not enough left to win with."}
const THINK_SECONDS := 2.2 # Ivy never answers sooner.
const UNSEEN_SECONDS := 0.9

var rules := PenthouseChess.new()
var moves: Array[String] = []
var written: Array[String] = [] # The same moves as people write them.

var _station: PropStation
var _nodes: Array[MeshInstance3D] = []
var _beside: Array[MeshInstance3D] = []
var _meshes: Dictionary[int, Mesh] = {}
var _set: Node3D
var _dots: Array[MeshInstance3D] = []
var _marks: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _at := 12
var _picked := -1
var _choices := PackedInt32Array()
var _promoting := PackedInt32Array()
var _away := false
var _paper: Document
var _lamp: OmniLight3D
var _shade: MeshInstance3D
var _reset: Interactable
var _sure_until := 0
var _news := "" # Told when the player next looks.

var _thinker: PenthouseChess
var _task := -1
var _answer: Array[int] = []
var _since := 0.0
var _unseen := 0.0


func _ready() -> void:
	remember()
	_take_pieces()
	await FloorManager.breathe(self)
	_make_marks()
	await FloorManager.breathe(self)
	_station = station("Play chess", "", Vector3(0.62, 0.14, 0.62), MIDDLE + Vector3(0, 0.07, 0), Vector3(0, TOP + 0.52, 0.42), MIDDLE + Vector3(0, 0, 0.02))
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_paper = PenthousePaper.add(self, "penthouse_games/score", Vector3(0.5, TOP + 0.012, 0.08), -0.16)
	await FloorManager.breathe(self)
	_reset = handle("Set up a new game", Vector3(0.2, 0.1, 0.13), Vector3(0.5, TOP + 0.045, -0.22), _ask_new_game)
	_make_lamp()
	await FloorManager.breathe(self)
	_play_again(SO_FAR)


func capture() -> Variant:
	return {"moves": moves, "lit": _lamp.visible}


func restore(state: Variant) -> void:
	var saved: Array[String] = []
	saved.assign((state as Dictionary).moves)
	_play_again(saved)
	_light(bool(state.lit))


func _play_again(list: Array[String]) -> void:
	_stop_thinking()
	rules = PenthouseChess.new()
	moves.clear()
	written.clear()
	_picked = -1
	for text: String in list:
		var move := rules.read(text)
		if move < 0: # A damaged save: keep what makes sense.
			break
		_record(move)
	_show()
	_write_score()
	_next_turn()


func _record(move: int) -> void:
	written.append(rules.notation(move))
	moves.append(PenthouseChess.write(move))
	rules.play(move)


# The things on the table

## Borrows the meshes from the downloaded set, whose White sits at -Z.
func _take_pieces() -> void:
	_set = pivot(Vector3(0, TOP, 0))
	_set.rotation.y = PI
	var scene := (load("res://art/models/chess_set/chess_set.gltf") as PackedScene).instantiate()
	for kind: int in range(1, 7):
		for side: String in ["white", "black"]:
			var id := "piece_%s_%s" % [NAMES[kind], side]
			var found := scene.find_child(id + ("" if kind > 4 else "_01"), true, false) as MeshInstance3D
			_meshes[kind if side == "white" else -kind] = found.mesh
	part((scene.find_child("board", true, false) as MeshInstance3D).mesh, Vector3.ZERO, _set)
	scene.free()
	for i: int in 64:
		_nodes.append(_piece(_place(i)))
	for i: int in 32:
		_beside.append(_piece(Vector3.ZERO))


func _piece(at: Vector3) -> MeshInstance3D:
	var node := part(null, at, _set)
	node.visibility_range_end = 24.0
	node.hide()
	return node


## The middle of a square, in the turned space of the set.
func _place(at: int) -> Vector3:
	return Vector3((3.5 - at % 8) * SQUARE, 0.0172, (at / 8 - 3.5) * SQUARE)


func _make_marks() -> void:
	for i: int in 28:
		var dot := cylinder(0.007, 0.0012, Vector3.ZERO, "pent_brass", _set)
		dot.hide()
		_dots.append(dot)
	for i: int in 2:
		_marks.append(tube(_square_path(0.025), 0.0009, "pent_brass", _set))
	_ring = tube(_square_path(0.0275), 0.0014, "#ffd9a0 g0.8", _set)
	_ring.hide()


static func _square_path(half: float) -> Array[Vector3]:
	return [Vector3(0, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half), Vector3(-half, 0, -half), Vector3(0, 0, -half)]


func _make_lamp() -> void:
	var at := Vector3(-0.5, TOP, -0.2)
	_shade = lathe([Vector2(0.03, 0.4), Vector2(0.085, 0.33), Vector2(0.105, 0.27), Vector2(0.1, 0.268), Vector2(0.08, 0.32), Vector2(0.028, 0.39)], at, "lamp_glow")
	_lamp = lamp(at + Vector3(0.1, 0.36, 0.08), Color("ffc07a"), 0.7, 3.2)
	handle("Switch the lamp", Vector3(0.2, 0.42, 0.2), at + Vector3(0, 0.21, 0), func(_player: Player) -> void:
		sound("click", at, -12.0)
		_light(not _lamp.visible))


func _light(now: bool) -> void:
	_lamp.visible = now
	_shade.material_override = null if now else Blocks.material("pent_cream")


func _show() -> void:
	for i: int in 64:
		var node := _nodes[i]
		node.visible = rules.board[i] != 0
		node.position = _place(i)
		node.rotation = Vector3(0, sin(i * 7.7) * 0.09, 0) # Set down by hand.
		if node.visible:
			node.mesh = _meshes[rules.board[i]]
	if not moves.is_empty() and rules.ending() == "checkmate":
		var king := _nodes[rules.kings[1 if rules.white else 0]]
		king.rotation = Vector3(0, 0, PI / 2.0)
		king.position += Vector3(0.045, 0.018, 0)
	_show_taken()
	for i: int in 2:
		_marks[i].visible = not moves.is_empty() and rules.white
		if _marks[i].visible:
			_marks[i].position = _place(PenthouseChess.square(moves[-1].substr(i * 2, 2))) + Vector3(0, 0.0006, 0)


## Pieces off the board stand beside it.
func _show_taken() -> void:
	var used := 0
	for side: int in [1, -1]:
		var row := 0
		for kind: int in [5, 4, 3, 2, 1]:
			var missing: int = [0, 8, 2, 2, 2, 1][kind] - rules.board.count(kind * side)
			for i: int in missing:
				var node := _beside[used]
				node.mesh = _meshes[kind * side]
				# White's losses stand on Ivy's right and Black's on yours.
				node.position = Vector3(side * (0.305 + 0.04 * (row / 8)), 0, side * (-0.2 + 0.045 * (row % 8)))
				node.rotation.y = row * 1.3
				node.show()
				used += 1
				row += 1
	for i: int in range(used, _beside.size()):
		_beside[i].hide()


func _write_score() -> void:
	const ROWS := 15
	var pages := []
	var rounds := (written.size() + 1) / 2
	for start: int in range(0, maxi(rounds, 1), ROWS):
		var rows := [["", "A.V.", "Ivy"]]
		for i: int in range(start, mini(start + ROWS, rounds)):
			rows.append(["%d." % (i + 1), written[i * 2], written[i * 2 + 1] if i * 2 + 1 < written.size() else ""])
		pages.append([{"title": "Thursdays", "center": true}, {"line": true}, {"columns": rows}])
	var end := rules.ending()
	if end == "checkmate":
		(pages[-1] as Array).append({"hand": "I. wins." if rules.white else "A.V. wins. I. asks for another."})
	elif not end.is_empty():
		(pages[-1] as Array).append({"hand": "Drawn."})
	PenthousePaper.write(_paper, pages, pages.size() - 1)


# Playing

func _begin() -> void:
	_away = false
	_look()
	set_process(true)
	_tell_news()


func _end() -> void:
	var asking := not _promoting.is_empty()
	_let_go()
	_ring.hide()
	if asking:
		Captions.offer(self, [])


func _hint() -> void:
	if _away:
		_station.say_hint("[Q]  Look back at the board   [Esc]  Leave")
	elif not rules.ending().is_empty():
		_station.say_hint("The game is over. The box beside the board sets up a new one.   [Esc]  Leave")
	elif rules.white:
		_station.say_hint("%s   Mouse or [W] [A] [S] [D]  Choose   [Space]  %s   [Esc]  Leave" % [
				"Check. White to move." if rules.in_check() else "White to move.", "Pick up" if _picked < 0 else "Put down"])
	else:
		_station.say_hint("Black to move. Ivy will not move while you watch.   [Q]  Look away   [Esc]  Leave")


## The eyes go to the board, or out of the window.
func _look() -> void:
	var eye := Vector3(0, TOP + 0.52, 0.42)
	var focus := MIDDLE + Vector3(0, 0, 0.02)
	if _away:
		eye = Vector3(-0.1, TOP + 0.55, 0.44)
		focus = eye + Vector3(-1.0, 0.03, -0.45)
	var goal := Transform3D(Basis.looking_at(focus - eye), eye)
	var from := _station.view.transform
	from.origin += _station.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part_way: float) -> void:
		_station.aim(global_transform * from.interpolate_with(goal, part_way)), 0.0, 1.0, 0.7)
	_hint()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and (_away or not rules.white):
		_away = not _away
		_look()
		if not _away:
			_tell_news()
		return
	if _away or not rules.white or not rules.ending().is_empty():
		return
	if not _promoting.is_empty():
		var into := Captions.picked(event)
		if event.is_action_pressed(&"fire"):
			into = 0
		if into >= 0 and into < _promoting.size():
			var move := _promoting[into]
			_promoting = []
			Captions.offer(self, [])
			_move(move)
		return
	if event is InputEventMouse:
		var under := _square_under((event as InputEventMouse).position)
		if under < 0:
			return
		_point_at(under)
		var click := event as InputEventMouseButton
		if click != null and click.is_pressed() and click.button_index == MOUSE_BUTTON_LEFT:
			_choose()
	elif event.is_action_pressed(&"fire"):
		_choose()
	else:
		var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		var ahead := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
		if across != 0 or ahead != 0:
			_point_at(clampi(_at % 8 + across, 0, 7) + clampi(_at / 8 + ahead, 0, 7) * 8)


func _square_under(point: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.y.normalized(), to_global(Vector3(0, BOARD_TOP, 0)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))
	if hit == null:
		return -1
	var local := to_local(hit)
	var file := floori(local.x / SQUARE + 4.0)
	var rank := floori(4.0 - local.z / SQUARE)
	return file + rank * 8 if file >= 0 and file < 8 and rank >= 0 and rank < 8 else -1


func _point_at(at: int) -> void:
	_at = at
	_ring.show()
	_ring.position = _place(at) + Vector3(0, 0.001, 0)


func _choose() -> void:
	if _picked >= 0:
		var found := PackedInt32Array()
		for move: int in _choices:
			if PenthouseChess.to_of(move) == _at:
				found.append(move)
		_let_go()
		if found.size() > 1:
			_promoting = found
			Captions.offer(self, ["Queen", "Rook", "Bishop", "Knight"])
			return
		if found.size() == 1:
			_move(found[0])
			return
	if rules.board[_at] <= 0:
		return
	_choices = rules.legal(_at)
	if _choices.is_empty():
		sound("penthouse_chess", MIDDLE, -22.0, 1.3)
		return
	_picked = _at
	_nodes[_at].position.y += 0.014
	for i: int in mini(_choices.size(), _dots.size()):
		var to := PenthouseChess.to_of(_choices[i])
		_dots[i].position = _place(to) + Vector3(0, 0.0006, 0)
		if rules.board[to] != 0: # Under a piece it can take: at the corner, to be seen.
			_dots[i].position += Vector3(-0.021, 0, -0.021)
		_dots[i].show()
	_hint()


func _let_go() -> void:
	if _picked >= 0:
		_nodes[_picked].position = _place(_picked)
	_picked = -1
	_promoting = []
	for dot: MeshInstance3D in _dots:
		dot.hide()


func _move(move: int) -> void:
	_record(move)
	_show()
	_write_score()
	sound("penthouse_chess", MIDDLE, -9.0, randf_range(0.95, 1.05))
	fact("penthouse.chess")
	var end := rules.ending()
	if end == "checkmate":
		_news = "Checkmate. Ivy's king is lying down. You did not see that."
	elif not end.is_empty():
		_news = ENDS[end]
	_tell_news()
	_next_turn()
	_hint()


func _tell_news() -> void:
	if not _news.is_empty():
		Captions.say(self, _news)
		_news = ""


# Ivy

func _next_turn() -> void:
	if rules.white or not rules.ending().is_empty():
		return
	_since = 0.0
	_unseen = 0.0
	_answer = [-1]
	_thinker = rules.copy()
	# On another thread, so that a hard position never holds up a frame.
	var thinker := _thinker
	var answer := _answer
	_task = WorkerThreadPool.add_task(func() -> void: answer[0] = thinker.think(1600))
	set_process(true)


func _stop_thinking() -> void:
	if _task >= 0:
		_thinker.cancelled = true
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	_stop_thinking()


func _process(delta: float) -> void:
	if _task < 0:
		if not _station.in_use():
			set_process(false)
		return
	_since += delta
	_unseen = 0.0 if _is_watched() else _unseen + delta
	if _since < THINK_SECONDS or _unseen < UNSEEN_SECONDS or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _answer[0] < 0:
		return
	_record(_answer[0])
	_show()
	_write_score()
	sound("penthouse_chess", MIDDLE, -5.0, 0.9)
	var end := rules.ending()
	if end == "checkmate":
		_news = "Checkmate. It is only a game, says the scorebook."
	elif not end.is_empty():
		_news = ENDS[end]
	if _station.in_use():
		_hint()


## True while the board is somewhere in the player's sight.
func _is_watched() -> bool:
	if _station.in_use():
		return not _away
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var way := to_global(MIDDLE) - player.camera.global_position
	return way.length() < 11.0 and (-player.camera.global_basis.z).angle_to(way) < 0.95


func _ask_new_game(_player: Player) -> void:
	var now := Time.get_ticks_msec()
	if now > _sure_until and rules.ending().is_empty() and not moves.is_empty():
		_sure_until = now + 5000
		Captions.say(self, "This game is not finished. Use the box again to start over.")
		return
	_sure_until = 0
	_news = ""
	var none: Array[String] = []
	_play_again(none)
	sound("penthouse_rack", MIDDLE, -14.0, 1.4)
