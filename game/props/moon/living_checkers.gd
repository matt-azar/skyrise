extends Prop
## Magnetic checkers against the machine Mr. Pokorny built under the table. Its men slide by
## themselves, and it prints whose move it is on a strip of tape. The table and stools are in the data.

const SQUARE := 0.05
const BOARD := Vector3(0, 0.725, 0)
const PRINTER := Vector3(0.0, 0.725, -0.27)
const REMARKS: Dictionary[String, String] = {
	"start": "YOU PLAY ORANGE. YOUR MOVE.",
	"plain": "YOUR MOVE.",
	"wrong": "THAT PIECE CANNOT MOVE THERE.",
	"must": "YOU MUST TAKE A PIECE.",
	"won": "YOU WIN.",
	"beat": "THE MACHINE WINS.",
}

var won := 0
var lost := 0

var _game := MoonCheckers.new()
var _station: PropStation
var _men: Dictionary[int, Node3D] = {}
var _taken: Array[Node3D] = []
var _cursor := Vector2i(3, 5)
var _picked := -1
var _mark: MeshInstance3D
var _hold: MeshInstance3D
var _ways: MultiMeshInstance3D ## The squares that can be chosen now.
var _tape: Label3D
var _paper: MeshInstance3D
var _score: Label3D
var _busy := false
var _repeat := 0.0


func _ready() -> void:
	remember()
	_make_board()
	_mark = _frame("#ffd070 g1.6")
	_hold = _frame("#9fe0a0 g1.6")
	_mark.hide()
	_hold.hide()
	_ways = MultiMeshInstance3D.new()
	_ways.name = "Ways"
	_ways.multimesh = MultiMesh.new()
	_ways.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var pattern := _frame("#9fe0a0 g0.7")
	_ways.multimesh.mesh = pattern.mesh
	pattern.queue_free()
	_ways.multimesh.instance_count = 16
	_ways.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ways.hide()
	add_child(_ways)
	rounded(Vector3(0.3, 0.05, 0.09), 0.012, PRINTER + Vector3(0, 0.025, 0), "#8fa392 r0.5")
	words("CHECKERS", 0.0125, PRINTER + Vector3(0, 0.017, 0.0465), Color("22302a"), "sign")
	_paper = box(Vector3(0.3, 0.0015, 0.045), PRINTER + Vector3(0, 0.063, 0.02), "#f2ead2 r0.9")
	_paper.rotation.x = 0.55
	_tape = words("", 0.0115, PRINTER + Vector3(0, 0.0645, 0.0205), Color("3a2a5a"), "typed")
	_tape.rotation.x = -PI / 2.0 + 0.55
	_score = words("", 0.016, BOARD + Vector3(0.29, 0.002, 0.06), Color("f2ead2"), "hand")
	_score.rotation.x = -PI / 2.0
	_station = station("Play checkers", "", Vector3(0.5, 0.12, 0.5), BOARD + Vector3(0, 0.05, 0.02), BOARD + Vector3(0, 0.56, 0.42), BOARD + Vector3(0, 0.0, -0.03))
	_station.began.connect(_begin)
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void:
		_mark.hide()
		_hold.hide()
		_ways.hide()
		_picked = -1
		set_process(false))
	set_process(false)
	_lay_out()
	_say("start")


func capture() -> Variant:
	return {"board": Array(_game.board), "turn": _game.turn, "must": _game.must, "won": won, "lost": lost}


func restore(state: Variant) -> void:
	var men: Array = state.get("board", [])
	if men.size() == 64:
		for i: int in 64:
			_game.board[i] = int(men[i])
		_game.turn = int(state.get("turn", 1))
		_game.must = int(state.get("must", -1))
	won = int(state.get("won", 0))
	lost = int(state.get("lost", 0))
	_lay_out()


## The game itself, for tests.
func game() -> MoonCheckers:
	return _game


func _make_board() -> void:
	rounded(Vector3(SQUARE * 8 + 0.04, 0.012, SQUARE * 8 + 0.04), 0.005, BOARD - Vector3(0, 0.004, 0), "#5c3d28 r0.5")
	for square: int in 64:
		var dark := (square / 8 + square % 8) % 2 == 1
		box(Vector3(SQUARE, 0.002, SQUARE), _at(square) + Vector3(0, 0.002, 0), "#4f6256 r0.5" if dark else "#e2dcc4 r0.5")
	MoonLivingKit.Squash.parts(self)


func _at(square: int) -> Vector3:
	return BOARD + Vector3((square % 8 - 3.5) * SQUARE, 0.002, (square / 8 - 3.5) * SQUARE)


func _frame(material: String) -> MeshInstance3D:
	var half := SQUARE / 2.0 - 0.002
	return tube([Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half), Vector3(-half, 0, -half)], 0.0016, material)


func _lay_out() -> void:
	for man: Node3D in _men.values() + _taken:
		man.queue_free()
	_men.clear()
	_taken.clear()
	for square: int in 64:
		if _game.board[square] != 0:
			_men[square] = _make_man(_game.board[square])
			_men[square].position = _at(square)
	for side: int in [1, -1]:
		for i: int in 12 - _game.count(side):
			_put_aside(_make_man(side), true)
	_score.text = "You %d\nMachine %d" % [won, lost]


func _make_man(kind: int) -> Node3D:
	var man := pivot(Vector3.ZERO)
	var color := "#d2571e r0.4" if kind > 0 else "#e9ebe5 r0.4"
	for i: int in absi(kind):
		lathe([Vector2(0, 0), Vector2(0.019, 0), Vector2(0.02, 0.002), Vector2(0.02, 0.008), Vector2(0.018, 0.01), Vector2(0.013, 0.008), Vector2(0, 0.008)], Vector3(0, 0.001 + i * 0.0105, 0), color, man)
	return man


func _put_aside(man: Node3D, at_once: bool) -> void:
	var i := _taken.size()
	_taken.append(man)
	var goal := BOARD + Vector3(-0.29 - (i % 2) * 0.045, 0.0, -0.17 + (i / 2) * 0.034)
	if at_once:
		man.position = goal
		return
	var hop := create_tween() # Knocked off, it sails.
	hop.tween_property(man, "position", man.position.lerp(goal, 0.5) + Vector3(0, 0.12, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(man, "position", goal, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.tween_callback(func() -> void: sound("click", goal, -14.0, 0.8))


func _begin() -> void:
	if _game.moves().is_empty() or _game.count(1) == 0 or _game.count(-1) == 0:
		_new_game()
	set_process(true)
	_mark.show()
	_describe()
	_show_marks()
	if _game.turn == -1 and not _busy:
		_reply()


func _new_game() -> void:
	_game.start()
	_lay_out()
	_say("start")


func _describe() -> void:
	_station.say_hint("[W] [A] [S] [D]  Move the marker   [Space]  %s   [Q]  New game   [Esc]  Leave" % ("Put it down" if _picked >= 0 else "Pick up"))


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick.length() < 0.5:
		_repeat = 0.0
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = 0.19
		var step := Vector2i(signi(roundi(stick.x)), signi(roundi(stick.y)))
		_cursor = (_cursor + step).clamp(Vector2i.ZERO, Vector2i(7, 7))
		sound("click", BOARD, -26.0, 1.6)
		_show_marks()


func _show_marks() -> void:
	_mark.position = _at(_cursor.y * 8 + _cursor.x) + Vector3(0, 0.006, 0)
	_hold.visible = _picked >= 0
	if _picked >= 0:
		_hold.position = _at(_picked) + Vector3(0, 0.005, 0)
	var squares: Array[int] = []
	if _station.in_use() and not _busy:
		squares = choices()
	_ways.visible = not squares.is_empty()
	_ways.multimesh.visible_instance_count = mini(squares.size(), _ways.multimesh.instance_count)
	for i: int in _ways.multimesh.visible_instance_count:
		_ways.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.86, 1, 0.86)), _at(squares[i]) + Vector3(0, 0.003, 0)))


## The pieces the player may pick up, or where the one in hand may go.
func choices() -> Array[int]:
	var squares: Array[int] = []
	if _game.turn != 1:
		return squares
	for way: Vector3i in _game.moves():
		if _picked < 0 or way.x == _picked:
			var square := way.x if _picked < 0 else way.y
			if not square in squares:
				squares.append(square)
	return squares


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and not _busy:
		_new_game()
	elif event.is_action_pressed(&"fire") and not _busy and _game.turn == 1:
		choose(_cursor.y * 8 + _cursor.x)


## Picks up the man on a square, or puts the one in hand down there.
func choose(square: int) -> void:
	var ways := _game.moves()
	if _game.board[square] > 0:
		if ways.any(func(way: Vector3i) -> bool: return way.x == square):
			_picked = square
			sound("click", BOARD, -14.0, 1.2)
		else:
			_say("must" if not ways.is_empty() and ways[0].z >= 0 else "wrong")
	elif _picked >= 0:
		for way: Vector3i in ways:
			if way.x == _picked and way.y == square:
				_play(way)
				return
		_say("must" if not ways.is_empty() and ways[0].z >= 0 else "wrong")
	_describe()
	_show_marks()


func _play(way: Vector3i) -> void:
	_busy = true
	var mine := _game.turn == 1
	var again := _game.play(way)
	var man := _men[way.x]
	_men.erase(way.x)
	_men[way.y] = man
	sound("moon_living_slide", _at(way.y), -10.0, 1.1 if mine else 0.8)
	var slide := create_tween()
	slide.tween_property(man, "position", _at(way.y), 0.3 if mine else 0.65).set_trans(Tween.TRANS_SINE)
	await slide.finished
	if way.z >= 0:
		var gone := _men[way.z]
		_men.erase(way.z)
		_put_aside(gone, false)
	if absi(_game.board[way.y]) == MoonCheckers.KING and man.get_child_count() == 1:
		man.queue_free()
		_men[way.y] = _make_man(_game.board[way.y])
		_men[way.y].position = _at(way.y)
		sound("clink", BOARD, -14.0, 1.5)
	_busy = false
	_picked = way.y if again and mine else -1
	_describe()
	_show_marks()
	if _game.moves().is_empty():
		_end()
	elif _game.turn == -1:
		_reply()


func _reply() -> void:
	_busy = true
	sound("moon_living_think", PRINTER, -16.0)
	await get_tree().create_timer(0.9).timeout
	var way := _game.think()
	if way.x < 0:
		_busy = false
		_end()
		return
	await _play(way)
	if _game.turn == 1 and not _game.moves().is_empty():
		_say("plain")


func _end() -> void:
	if _game.turn == -1:
		won += 1
		_say("won")
	else:
		lost += 1
		_say("beat")
	sound("moon_living_ding", BOARD, -10.0, 1.2)
	fact("moon_checkers")
	_score.text = "You %d\nMachine %d" % [won, lost]


func _say(what: String) -> void:
	_tape.text = REMARKS[what]
	if is_inside_tree() and _station.in_use():
		sound("moon_living_tape", PRINTER, -14.0)
