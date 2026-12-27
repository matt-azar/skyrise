class_name HotelChess
extends Prop
## A chess table with somebody on the other side of it.
##
## The opponent thinks in a thread and moves when nobody is watching the board.
## If the player keeps looking, the chess clock ticks for a while and then the
## move is made anyway. The player sits at +Z.

const MODEL := "res://art/models/chess_set/chess_set.gltf"
const TOP := 0.745
const CELL := 0.058
const NAMES: Array[String] = ["", "pawn", "knight", "bishop", "rook", "queen", "king"]
## How far each opponent looks, how much it misjudges, and seconds to think.
const OPPONENTS: Array[Array] = [["beginner", 1, 110, 1.0], ["club player", 3, 30, 2.0], ["expert", 6, 0, 4.0]]
## Seconds of being stared at before the clock starts, and before the move.
const PATIENCE := 8.0
const NERVE := 16.0
const EYE := Vector3(0, 1.3, 0.47)
const FOCUS := Vector3(0, 0.745, 0.0)

var rules := HotelChessRules.new()
var played := PackedInt32Array()
var strength := 1
## 1 if the player has White, -1 for Black.
var player_side := 1
var is_over := false

var _station: PropStation
var _holder: Node3D
var _pieces: Dictionary[int, MeshInstance3D] = {} # By square.
var _taken: Array[MeshInstance3D] = []
var _meshes: Dictionary[int, Mesh] = {}
var _cursor := 20
var _ring: MeshInstance3D
var _dots: MultiMeshInstance3D
var _trail: Array[MeshInstance3D] = []
var _picked := -1
var _choices := PackedInt32Array() # Promotions to pick from.
var _task := -1
var _thinker: HotelChessRules
var _answer := 0
var _stared := 0.0
var _ticks := 0
var _looks_up := false
var _looked_down := 0 # When the view went back to the board by itself, in milliseconds.
var _turn := 0.0
var _sure := false
var _notes := PackedStringArray()
var _sheet: Label3D
var _card: Label3D
var _hands: Array[Node3D] = []


func _ready() -> void:
	remember()
	_holder = pivot(Vector3(0, TOP, 0))
	var model := (load(MODEL) as PackedScene).instantiate()
	for kind: int in range(1, 7):
		for side: int in [1, -1]:
			var id := "piece_%s_%s" % [NAMES[kind], "white" if side > 0 else "black"]
			var node := model.get_node_or_null(id) as MeshInstance3D
			_meshes[kind * side] = (node if node != null else model.get_node(id + "_01") as MeshInstance3D).mesh
	var board := part((model.get_node("board") as MeshInstance3D).mesh, Vector3.ZERO, _holder)
	board.name = "Board" # As it comes, the corner on White's right is light.
	model.free()
	for i: int in 2:
		var mark := box(Vector3(CELL * 0.94, 0.0006, CELL * 0.94), Vector3(0, 0.0174, 0), "#d8a840 r0.6 a0.35", _holder)
		mark.hide()
		_trail.append(mark)
	_ring = part(Shapes.tube(_circle(0.0245), 0.0016, Blocks.material("#ffd070 g0.8")), Vector3.ZERO, _holder)
	_ring.hide()
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dots.multimesh.mesh = Blocks.cylinder_mesh(Vector3(0.014, 0.0012, 0.014), "#ffd070 g0.6")
	_dots.multimesh.instance_count = 32
	_dots.multimesh.visible_instance_count = 0
	_holder.add_child(_dots)
	box(Vector3(0.13, 0.001, 0.25), Vector3(0.367, TOP + 0.001, 0.1), "#efe8d6 r0.9")
	_sheet = words("", 0.0115, Vector3(0.367, TOP + 0.002, -0.015), Color("25356b"), "hand")
	_sheet.rotation.x = -PI / 2.0
	_sheet.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_sheet.visibility_range_end = 3.0
	_make_clock()
	_card = words("", 0.024, Vector3(-0.36, TOP + 0.03, -0.31), Color("e9d9a8"), "deco")
	_card.visibility_range_end = 4.0
	box(Vector3(0.15, 0.05, 0.004), Vector3(-0.36, TOP + 0.024, -0.313), "#16241e r0.6")
	_station = station("Play chess", "", Vector3(0.62, 0.16, 0.62), Vector3(0, TOP + 0.07, 0), EYE, FOCUS)
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	set_process(false)
	_set_up()


func _exit_tree() -> void:
	_stop_thinking()


func capture() -> Variant:
	return {"moves": Array(played), "strength": strength, "side": player_side}


func restore(state: Variant) -> void:
	_stop_thinking()
	strength = int(state.strength)
	player_side = int(state.side)
	rules = HotelChessRules.new()
	played.clear()
	_notes.clear()
	for move: Variant in state.moves:
		_note(int(move))
		rules.play(int(move))
		played.append(int(move))
	_set_up()


## Starts again. The colors change places each time.
func new_game(side := 0) -> void:
	_stop_thinking()
	player_side = side if side != 0 else -player_side
	rules = HotelChessRules.new()
	played.clear()
	_notes.clear()
	sound("hotel_lib_piece", Vector3(0, TOP, 0), -4.0, 0.8)
	_set_up()


## Plays the player's move. Returns false if it is against the rules.
func move_player(from: String, to: String, promotion := HotelChessRules.QUEEN) -> bool:
	for move: int in rules.legal_moves():
		if HotelChessRules.from_of(move) == HotelChessRules.square(from) and HotelChessRules.to_of(move) == HotelChessRules.square(to) \
				and HotelChessRules.becomes(move) in [0, promotion]:
			return _play(move, true)
	return false


func is_waiting() -> bool:
	return not is_over and rules.side != player_side


# --- The table


func _set_up() -> void:
	for piece: MeshInstance3D in _pieces.values() + _taken:
		piece.queue_free()
	_pieces.clear()
	_taken.clear()
	_holder.rotation.y = 0.0 if player_side > 0 else PI
	_picked = -1
	_choices.clear()
	is_over = false
	var left: Dictionary[int, int] = {1: 8, 2: 2, 3: 2, 4: 2, 5: 1, 6: 1, -1: 8, -2: 2, -3: 2, -4: 2, -5: 1, -6: 1}
	for at: int in 128:
		if at & 0x88 == 0 and rules.board[at] != 0:
			_pieces[at] = _make_piece(rules.board[at], _place(at))
			left[rules.board[at]] -= 1
	for piece: int in left:
		for i: int in maxi(left[piece], 0):
			_set_aside(_make_piece(piece, Vector3.ZERO), true)
	if not played.is_empty():
		_mark_trail(played[-1])
	else:
		for mark: MeshInstance3D in _trail:
			mark.hide()
	_card.text = String(OPPONENTS[strength][0]).to_upper()
	_write_sheet()
	_show_choices()
	_look_at_standing(false)
	if is_waiting():
		_think()


func _make_piece(piece: int, at: Vector3) -> MeshInstance3D:
	var node := part(_meshes[piece], at, _holder)
	node.rotation.y = PI
	node.visibility_range_end = 16.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta(&"piece", piece)
	return node


func _place(at: int) -> Vector3:
	return Vector3(((at & 7) - 3.5) * CELL, 0.0172, (3.5 - (at >> 4)) * CELL)


## Lines a captured piece up beside the board, on its taker's right.
func _set_aside(piece: MeshInstance3D, instant: bool) -> void:
	var side := signi(int(piece.get_meta(&"piece")))
	var count := 0
	for other: MeshInstance3D in _taken:
		if signi(int(other.get_meta(&"piece"))) == side:
			count += 1
	_taken.append(piece)
	var to := Vector3(-(0.315 + 0.036 * (count / 6)), 0.0, 0.03 + 0.036 * (count % 6))
	if side * player_side > 0: # The opponent's catch, on the far side.
		to.z = -to.z + 0.02
	to = to.rotated(Vector3.UP, -_holder.rotation.y)
	if instant:
		piece.position = to
	else:
		_carry(piece, to)


func _carry(piece: Node3D, to: Vector3) -> void:
	var from := piece.position
	var tween := piece.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part_way: float) -> void:
		piece.position = from.lerp(to, part_way) + Vector3.UP * sin(part_way * PI) * 0.07, 0.0, 1.0, 0.42)
	tween.tween_callback(sound.bind("hotel_lib_piece", Vector3(0, TOP, 0), -5.0, randf_range(0.93, 1.07)))


func _play(move: int, seen: bool) -> bool:
	_note(move)
	var from := HotelChessRules.from_of(move)
	var to := HotelChessRules.to_of(move)
	var kind := HotelChessRules.kind_of(move)
	var caught := to if kind != HotelChessRules.EN_PASSANT else to - 16 * rules.side
	if _pieces.has(caught):
		_set_aside(_pieces[caught], not seen)
		_pieces.erase(caught)
	_shift(from, to, seen)
	if kind == HotelChessRules.CASTLE:
		_shift(to + 1 if to > from else to - 2, to - 1 if to > from else to + 1, seen)
	if HotelChessRules.becomes(move):
		var made := HotelChessRules.becomes(move) * rules.side
		_pieces[to].mesh = _meshes[made]
		_pieces[to].set_meta(&"piece", made)
	rules.play(move)
	played.append(move)
	_picked = -1
	_choices.clear()
	_mark_trail(move)
	_write_sheet()
	_show_choices()
	if not seen:
		sound("hotel_lib_piece", Vector3(0, TOP, 0), -2.0, randf_range(0.93, 1.07))
	_look_at_standing(true)
	if is_waiting():
		_think()
	_say_keys()
	return true


func _shift(from: int, to: int, seen: bool) -> void:
	var piece := _pieces[from]
	_pieces.erase(from)
	_pieces[to] = piece
	if seen:
		_carry(piece, _place(to))
	else:
		piece.position = _place(to)


func _look_at_standing(aloud: bool) -> void:
	var standing := rules.standing()
	is_over = standing in ["checkmate", "stalemate", "draw"]
	if standing == "checkmate":
		var loser := _pieces[rules.kings[0 if rules.side > 0 else 1]]
		if aloud:
			await get_tree().create_timer(0.7).timeout
			if not is_instance_valid(loser):
				return
			sound("hotel_lib_piece", Vector3(0, TOP, 0), 0.0, 0.7)
			loser.create_tween().tween_property(loser, "rotation:z", PI / 2.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			loser.create_tween().tween_property(loser, "position:y", 0.036, 0.4)
		else:
			loser.rotation.z = PI / 2.0
			loser.position.y = 0.036
	if not aloud or standing.is_empty():
		return
	match standing:
		"check":
			Captions.say(self, "Check.")
		"checkmate":
			if rules.side == player_side:
				Captions.say(self, "Checkmate. You lose.")
			else:
				Captions.say(self, "Checkmate. You win.")
				Facts.put("hotel.chess_won")
		"stalemate":
			Captions.say(self, "Stalemate. The game is a draw.")
		"draw":
			Captions.say(self, "The game is a draw.")


func _note(move: int) -> void:
	_notes.append(rules.describe(move))


func _write_sheet() -> void:
	var lines := PackedStringArray()
	for i: int in range(0, _notes.size(), 2):
		lines.append("%d.  %s   %s" % [i / 2 + 1, _notes[i], _notes[i + 1] if i + 1 < _notes.size() else ""])
	_sheet.text = "\n".join(lines.slice(-13))


func _mark_trail(move: int) -> void:
	for i: int in 2:
		var at := _place(HotelChessRules.from_of(move) if i == 0 else HotelChessRules.to_of(move))
		_trail[i].position = Vector3(at.x, 0.0175, at.z)
		_trail[i].show()


func _circle(radius: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * radius)
	return path


func _make_clock() -> void:
	var body := pivot(Vector3(0.36, TOP, -0.2))
	body.rotation.y = -0.35
	rounded(Vector3(0.17, 0.09, 0.05), 0.008, Vector3(0, 0.046, 0), "hotel_walnut", body)
	for side: float in [-1.0, 1.0]:
		var dial := cylinder(0.034, 0.006, Vector3(side * 0.04, 0.047, 0.024), "hotel_gold", body)
		dial.rotation.x = PI / 2.0
		var face := cylinder(0.03, 0.007, Vector3(side * 0.04, 0.047, 0.0245), "#efe8d6 r0.6", body)
		face.rotation.x = PI / 2.0
		var hand := pivot(Vector3(side * 0.04, 0.047, 0.0285), body)
		box(Vector3(0.002, 0.026, 0.001), Vector3(0, 0.012, 0), "#101010", hand)
		hand.rotation.z = -side * 0.4
		_hands.append(hand)
		cylinder(0.007, 0.014, Vector3(side * 0.05, 0.097, 0), "hotel_gold", body)


# --- The opponent


func _think() -> void:
	_stop_thinking()
	_answer = 0
	_stared = 0.0
	_ticks = 0
	_thinker = rules.copy()
	var how := OPPONENTS[strength]
	var thinker := _thinker
	_task = WorkerThreadPool.add_task(func() -> void:
		_answer = thinker.choose(how[1], how[2], how[3]), false, "chess")
	set_process(true)


func _stop_thinking() -> void:
	if _task >= 0:
		_thinker.stop = true
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	set_process(false)


func _process(delta: float) -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	_turn += delta
	if _is_seen():
		_stared += delta
		var ticks := floori(_stared - PATIENCE)
		if ticks > _ticks and ticks > 0:
			if _ticks == 0:
				_say_keys()
			_ticks = ticks
			sound("hotel_lib_tick", Vector3(0.36, TOP, -0.2), -2.0)
			_hands[0].rotate_z(-TAU / 60.0)
		if _stared < NERVE:
			_turn = 0.0
			return
	elif _turn < 0.7:
		return
	var seen := _is_seen()
	var move := _answer
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	set_process(false)
	_turn = 0.0
	_play(move, seen)
	if _looks_up and _station.in_use(): # The move is made, so back to the board.
		_look_up(false)
		_looked_down = Time.get_ticks_msec()


func _is_seen() -> bool:
	var hotel := Hotel.of(self)
	if hotel == null:
		return _station.in_use() and not _looks_up
	for corner: Vector3 in [Vector3.ZERO, Vector3(-0.27, 0, -0.27), Vector3(0.27, 0, -0.27), Vector3(-0.27, 0, 0.27), Vector3(0.27, 0, 0.27)]:
		if hotel.is_watched(to_global(corner + Vector3(0, TOP + 0.08, 0))):
			return true
	return false


# --- The player


func _on_began() -> void:
	_looks_up = false
	_sure = false
	_ring.show()
	_say_keys()
	_show_choices()


func _on_finished() -> void:
	_ring.hide()
	_picked = -1
	_choices.clear()
	if is_inside_tree():
		_show_choices()
		Captions.offer(self, [])
	_station.view.transform = _gaze(FOCUS)


func _gaze(focus: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(focus - EYE), EYE - _station.position)


func _say_keys() -> void:
	if not _choices.is_empty():
		_station.say_hint("What should the pawn become?")
	elif is_over:
		_station.say_hint("[N]  New game      [1] [2] [3]  Beginner, club player or expert")
	elif _looks_up:
		_station.say_hint("[Q]  Look back at the board")
	elif is_waiting():
		_station.say_hint("Their move. It is made when you look away.      [Q]  Look up")
	else:
		_station.say_hint("Your move, as %s      [Space]  Pick up, put down      [1] [2] [3]  Opponent: %s      [N]  %s" % [
				"White" if player_side > 0 else "Black", OPPONENTS[strength][0], "Press again to start over" if _sure else "New game"])


func _on_pressed(event: InputEvent) -> void:
	if not _choices.is_empty():
		var pick := Captions.picked(event)
		if pick >= 0 and pick < _choices.size():
			var move := _choices[pick]
			Captions.offer(self, [])
			_play(move, true)
		return
	if event.is_action_pressed(&"extra") or event is InputEventMouseButton and event.is_pressed() \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		if Time.get_ticks_msec() - _looked_down > 700: # The view may have just come down by itself.
			_look_up(not _looks_up)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).physical_keycode
		var level := Captions.picked(event)
		if level >= 0 and level < OPPONENTS.size():
			strength = level
			_card.text = String(OPPONENTS[strength][0]).to_upper()
			sound("click", Vector3(0, TOP, 0), -14.0)
			_say_keys()
			return
		if key == KEY_N:
			if is_over or played.is_empty() or _sure:
				_sure = false
				new_game()
			else:
				_sure = true
			_say_keys()
			return
	if _looks_up:
		return
	if event is InputEventMouse:
		var at := _under(event as InputEventMouse)
		if at >= 0:
			_point_at(at)
			if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_choose(at)
		return
	for step: Array in [[&"left", 0, -1], [&"right", 0, 1], [&"forward", 1, 0], [&"back", -1, 0]]:
		if event.is_action_pressed(step[0], true):
			_point_at(clampi((_cursor >> 4) + int(step[1]) * player_side, 0, 7) * 16 + clampi((_cursor & 7) + int(step[2]) * player_side, 0, 7))
	if event.is_action_pressed(&"fire") and _station.is_held():
		_choose(_cursor)


func _look_up(up: bool) -> void:
	_looks_up = up
	var from := _station.view.transform
	var to := _gaze(Vector3(0.1, 1.42, -1.2) if up else FOCUS)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part_way: float) -> void:
		_station.view.transform = from.interpolate_with(to, part_way), 0.0, 1.0, 0.45)
	_say_keys()


## The square under the mouse, or -1.
func _under(event: InputEventMouse) -> int:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(Vector3.UP, _holder.to_global(Vector3(0, 0.03, 0)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
	if hit == null:
		return -1
	var local := _holder.to_local(hit as Vector3)
	var file := floori(local.x / CELL + 4.0)
	var rank := floori(4.0 - local.z / CELL)
	return rank * 16 + file if file >= 0 and file < 8 and rank >= 0 and rank < 8 else -1


func _point_at(at: int) -> void:
	_cursor = at
	_ring.position = _place(at) + Vector3.UP * 0.002


func _choose(at: int) -> void:
	_sure = false
	if is_over or is_waiting():
		return
	if rules.board[at] * player_side > 0:
		_picked = -1 if _picked == at else at
		sound("click", Vector3(0, TOP, 0), -20.0, 0.8)
		_show_choices()
		if _picked >= 0 and _dots.multimesh.visible_instance_count == 0:
			_refuse("This piece cannot move.")
		return
	if _picked < 0:
		return
	var found := PackedInt32Array()
	for move: int in rules.legal_moves():
		if HotelChessRules.from_of(move) == _picked and HotelChessRules.to_of(move) == at:
			found.append(move)
	if found.size() == 1:
		_play(found[0], true)
	elif found.size() > 1:
		_choices = found
		Captions.offer(self, ["Queen", "Knight", "Rook", "Bishop"])
		_say_keys()
	else:
		_refuse("That move is not allowed.")


func _refuse(why: String) -> void:
	sound("click", Vector3(0, TOP, 0), -16.0, 0.6)
	Captions.say(self, "Your king is in check." if rules.standing() == "check" else why, 2.0)


## Lifts the chosen piece and marks where it may go.
func _show_choices() -> void:
	_point_at(_cursor)
	for at: int in _pieces:
		if _pieces[at].rotation.z == 0.0 and (at == _picked or _pieces[at].position.is_equal_approx(_place(at) + Vector3.UP * 0.02)):
			_pieces[at].position = _place(at) + Vector3.UP * (0.02 if at == _picked else 0.0)
	var count := 0
	if _picked >= 0:
		for move: int in rules.legal_moves():
			if HotelChessRules.from_of(move) == _picked and HotelChessRules.becomes(move) in [0, HotelChessRules.QUEEN]:
				var to := HotelChessRules.to_of(move)
				_dots.multimesh.set_instance_transform(count, Transform3D(Basis.from_scale(Vector3.ONE * (3.2 if rules.board[to] else 1.0)), _place(to) + Vector3.UP * 0.001))
				count += 1
	_dots.multimesh.visible_instance_count = count
