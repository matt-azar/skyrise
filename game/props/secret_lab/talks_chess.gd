class_name LabTalksChess
extends Prop
## Sgt. Dell's chess game by mail, on a wall board, with the visitor asked to take over
## White. Every move goes out on a card. The answer is already in the other slot, and was
## mailed days ago. The opponent is a real one, and looks a few moves ahead.

const PIECES := preload("res://game/props/mezzanine/chess_table.gd")
const OPENING := "r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3" # Before Black's third move.
const SQUARE := 0.0673 # The board is 0.625 m and its print has a border.
const SCALE := 0.62
const LINES: Array[String] = ["Snow here. K.", "You always do that. K.", "My cat would have seen it. K.", "This is fun again. K.", "Your handwriting has changed. K.", "Are you well? K.",
	"I set out a second chair. K.", "The lake is frozen. I can hear it. K.", "You play like someone new. K.", "No hurry. I have stamps. K.", "I mailed this first. K.", "Is it cold where you are? K."]
const DATES: Array[String] = ["OCT 30", "OCT 31", "NOV 1", "NOV 2"]

var rules := HotelChessRules.new(OPENING)
var count := 0
var wins := 0
var last_card := "Nf6"

var _board: Node3D
var _pieces: Dictionary[int, MeshInstance3D] = {}
var _station: PropStation
var _cursor := 20
var _ring: Node3D
var _picked := -1
var _dots: Array[MeshInstance3D] = []
var _meshes: Dictionary[int, Mesh] = {}
var _busy := false
var _game := 0
var _card: Node3D
var _move_label: Label3D
var _line_label: Label3D
var _date_label: Label3D
var _card_handle: Interactable


func _ready() -> void:
	remember()
	_board = pivot(Vector3(0, 0, 0.012))
	part(LabTalksKit.join([[LabTalksKit.printed("chess", 0.625), Vector3(0, 0, 0.012)], [LabTalksKit.soft(Vector3(0.66, 0.66, 0.02), 0.006, "walnut"), Vector3.ZERO]]), Vector3.ZERO, _board).visibility_range_end = 0.0
	# Two slots, and a small shelf for the cards.
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.5, 0.14, 0.05), 0.006, "walnut"), Vector3(0, -0.45, 0.02)], [LabTalksKit.printed("post", 0.036), Vector3(0, -0.49, 0.0465)],
		[LabTalksKit.box(Vector3(0.17, 0.012, 0.004), "#0c0b0a r0.9"), Vector3(-0.115, -0.425, 0.0445)], [LabTalksKit.box(Vector3(0.17, 0.012, 0.004), "#0c0b0a r0.9"), Vector3(0.115, -0.425, 0.0445)],
		[LabTalksKit.printed("lake", 0.1), LabTalksKit.at(-0.4, -0.45, 0.012, Vector3(0, 0, 0.05))]]), Vector3.ZERO)
	_card = pivot(Vector3(0.115, -0.4, 0.06))
	part(LabTalksKit.join([[LabTalksKit.printed("postcard", 0.1), Vector3(0, 0, 0.001)], [LabTalksKit.box(Vector3(0.158, 0.1, 0.0014), "#eee6cf r0.9"), Vector3.ZERO]]), Vector3.ZERO, _card)
	_card.rotation.x = -0.12
	_move_label = words("", 0.03, Vector3(-0.036, 0.026, 0.0016), Color("28365e"), "hand", _card)
	_line_label = words("", 0.0125, Vector3(-0.036, -0.018, 0.0016), Color("28365e"), "hand", _card)
	_line_label.width = 0.078 / _line_label.pixel_size
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_date_label = words("", 0.007, Vector3(0.012, 0.043, 0.0016), Color("44464a"), "sign", _card)
	_card_handle = handle("Read the card", Vector3(0.18, 0.13, 0.05), Vector3(0.115, -0.4, 0.09), func(_player: Player) -> void:
		sound("lab_talks_card", _card.position, -8.0)
		Captions.say(self, "Duluth, %s.  \"%s.  %s\"" % [_date_label.text, last_card, _line_label.text], 4.5))
	_ring = pivot(Vector3.ZERO, _board)
	var bars: Array = []
	for turn: int in 4:
		bars.append([LabTalksKit.box(Vector3(SQUARE, 0.004, 0.003), "#ffb347 g1.2"), Transform3D(Basis(Vector3.BACK, turn * PI / 2.0), Basis(Vector3.BACK, turn * PI / 2.0) * Vector3(0, SQUARE / 2.0 - 0.002, 0))])
	part(LabTalksKit.join(bars), Vector3(0, 0, 0.015), _ring)
	_ring.hide()
	_station = station("Move for the Sergeant", "[WASD]  Choose      [Space]  Pick up, put down      [Q]  New game      [Esc]  Leave", Vector3(0.66, 0.66, 0.05), Vector3(0, 0, 0.03), Vector3(0, -0.05, 0.86), Vector3(0, -0.05, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_ring.show()
		_point_at(_cursor)
		if rules.side < 0 and not _busy:
			_answer())
	_station.finished.connect(func() -> void:
		_drop()
		_ring.hide())
	rules.play(_find("Nf6"))
	_set_out()


func capture() -> Variant:
	return {"board": Array(rules.board), "side": rules.side, "castling": rules.castling, "passant": rules.passant, "quiet": rules.quiet, "count": count, "wins": wins, "card": last_card}


func restore(state: Variant) -> void:
	count = int(state.get("count", 0))
	wins = int(state.get("wins", 0))
	last_card = String(state.get("card", "Nf6"))
	if state.has("board"):
		rules = HotelChessRules.new(_as_fen(state))
	_game += 1
	_busy = false
	_set_out()


func _as_fen(state: Dictionary) -> String:
	var rows := PackedStringArray()
	for rank: int in range(7, -1, -1):
		var row := ""
		var empty := 0
		for file: int in 8:
			var piece := int(state.board[rank * 16 + file])
			if piece == 0:
				empty += 1
				continue
			row += (str(empty) if empty > 0 else "")
			empty = 0
			var letter: String = HotelChessRules.LETTERS[absi(piece)]
			row += letter if piece > 0 else letter.to_lower()
		rows.append(row + (str(empty) if empty > 0 else ""))
	var rights := ""
	for i: int in 4:
		if int(state.castling) >> i & 1:
			rights += "KQkq"[i]
	var passing := int(state.passant)
	return "%s %s %s %s %d 1" % ["/".join(rows), "w" if int(state.side) > 0 else "b", rights if not rights.is_empty() else "-", HotelChessRules.name_of(passing) if passing >= 0 else "-", int(state.quiet)]


func _find(written: String) -> int:
	for move: int in rules.legal_moves():
		if rules.describe(move) == written:
			return move
	return 0


func place_of(square: int) -> Vector3:
	return Vector3(((square & 7) - 3.5) * SQUARE, ((square >> 4) - 3.5) * SQUARE, 0.013)


## A flat piece cut from its own turned outline, hung on a peg.
func _mesh_of(piece: int) -> Mesh:
	if not _meshes.has(piece):
		var kind := absi(piece)
		var half: Array[Vector2] = [] # The right side, from the foot up.
		for point: Array in PIECES.OUTLINES[kind]:
			if point[0] > 0:
				half.append(Vector2(point[0], point[1]))
		var outline := half.duplicate()
		match kind:
			HotelChessRules.KNIGHT:
				outline.append_array([Vector2(9, 32), Vector2(18, 38), Vector2(16, 47), Vector2(4, 58), Vector2(1, 64), Vector2(-6, 55), Vector2(-14, 36)] as Array[Vector2])
			HotelChessRules.KING:
				outline.append_array([Vector2(3, 82), Vector2(3, 89), Vector2(9, 89), Vector2(9, 94), Vector2(3, 94), Vector2(3, 101),
					Vector2(-3, 101), Vector2(-3, 94), Vector2(-9, 94), Vector2(-9, 89), Vector2(-3, 89), Vector2(-3, 82)] as Array[Vector2])
			_:
				if PIECES.OUTLINES[kind][-1][0] == 0:
					outline.append(Vector2(0, PIECES.OUTLINES[kind][-1][1]))
		for i: int in range(half.size() - 1, -1, -1):
			outline.append(Vector2(-half[i].x, half[i].y))
		var flat := PackedVector2Array()
		var tall := 0.0
		for point: Vector2 in outline:
			flat.append(point * SCALE / 1000.0)
			tall = maxf(tall, flat[-1].y)
		_meshes[piece] = LabTalksKit.join([[Shapes.prism(flat, 0.006, Blocks.material("#fff8e4 r0.45" if piece > 0 else "#2a1614 r0.45")), Vector3(0, -tall / 2.0, 0.004)]])
	return _meshes[piece]


func _set_out() -> void:
	for old: MeshInstance3D in _pieces.values():
		old.queue_free()
	_pieces.clear()
	_picked = -1
	for square: int in 128:
		if square & 0x88 == 0 and rules.board[square] != 0:
			var made := part(_mesh_of(rules.board[square]), place_of(square), _board)
			made.visibility_range_end = 12.0
			_pieces[square] = made
	_show_card()


func _show_card() -> void:
	_move_label.text = last_card
	_line_label.text = LINES[count % LINES.size()]
	_date_label.text = DATES[count % DATES.size()]


func new_game() -> void:
	_game += 1
	_busy = false
	rules = HotelChessRules.new(OPENING)
	rules.play(_find("Nf6"))
	last_card = "Nf6"
	count = 0
	sound("lab_talks_tile", Vector3.ZERO, -6.0, 0.8)
	_drop()
	_set_out()


## Plays a move for White, mails it, and takes the answer. False if it isn't allowed.
func play_white(from: int, to: int) -> bool:
	if _busy or rules.side < 0:
		return false
	for move: int in rules.legal_moves():
		if HotelChessRules.from_of(move) == from and HotelChessRules.to_of(move) == to and HotelChessRules.becomes(move) in [0, HotelChessRules.QUEEN]:
			_busy = true
			var written := rules.describe(move)
			_carry_out(move)
			_mail(written)
			return true
	return false


func _mail(written: String) -> void:
	var out := pivot(Vector3(-0.115, -0.34, 0.075))
	part(LabTalksKit.box(Vector3(0.15, 0.095, 0.0014), "#eee6cf r0.9"), Vector3.ZERO, out)
	words(written, 0.034, Vector3(0, 0, 0.0014), Color("28365e"), "hand", out)
	var game := _game
	var drop := create_tween()
	drop.tween_interval(0.7)
	drop.tween_property(out, "position", Vector3(-0.115, -0.47, 0.03), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	drop.tween_callback(func() -> void: sound("lab_talks_slot", Vector3(-0.115, -0.42, 0.04), -6.0))
	drop.tween_callback(out.queue_free)
	await drop.finished
	if game == _game and not _is_over():
		_answer()


func _answer() -> void:
	_busy = true
	var game := _game
	var thinker := rules.copy()
	var found: Array[int] = [0]
	var task := WorkerThreadPool.add_task(func() -> void: found[0] = thinker.choose(3, 35, 1.5))
	await get_tree().create_timer(1.3, false).timeout
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if game != _game or found[0] == 0:
		_busy = false
		return
	last_card = rules.describe(found[0])
	count += 1
	sound("lab_talks_slot", Vector3(0.115, -0.42, 0.04), -4.0, 1.1)
	_show_card()
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_card, "position:y", -0.4, 0.35).from(-0.47)
	if count == 1:
		Captions.say(self, "The answer was already here. It was mailed last week.", 4.0)
	else:
		Captions.say(self, "%s.  \"%s\"" % [last_card, _line_label.text], 3.0)
	await get_tree().create_timer(0.8, false).timeout
	if game != _game:
		return
	_carry_out(found[0])
	_busy = false
	if not _is_over() and rules.in_check():
		Captions.say(self, "Check, from Duluth.", 2.0)


func _carry_out(move: int) -> void:
	var from := HotelChessRules.from_of(move)
	var to := HotelChessRules.to_of(move)
	rules.play(move)
	if _pieces.has(from):
		var moving := _pieces[from]
		var slide := create_tween().set_trans(Tween.TRANS_SINE)
		slide.tween_property(moving, "position", place_of(to) + Vector3(0, 0, 0.03), 0.25)
		slide.tween_callback(func() -> void:
			sound("lab_talks_tile", place_of(to), -5.0, randf_range(0.95, 1.05))
			if not _is_lifted():
				_set_out())
	else:
		_set_out()


func _is_lifted() -> bool:
	return _picked >= 0


func _is_over() -> bool:
	var standing := rules.standing()
	if standing in ["", "check"]:
		return false
	_busy = false
	if standing == "checkmate" and rules.side < 0:
		wins += 1
		fact("lab_talks.chess")
		Captions.say(self, "Checkmate. A card comes by the next mail: \"Well! Who IS this? K.\"", 5.0)
	elif standing == "checkmate":
		Captions.say(self, "Checkmate. \"Never mind,\" says the card. \"Same again? K.\"", 5.0)
	else:
		Captions.say(self, "A draw. The card says, \"Honorable. K.\"", 4.0)
	_station.say_hint("[Q]  New game      [Esc]  Leave")
	return true


func _on_pressed(event: InputEvent) -> void:
	for way: Array in [[&"left", -1], [&"right", 1], [&"forward", 16], [&"back", -16]]:
		if event.is_action_pressed(way[0], true) and (_cursor + int(way[1])) & 0x88 == 0:
			_point_at(_cursor + int(way[1]))
	if event.is_action_pressed(&"extra"):
		new_game()
	elif event.is_action_pressed(&"fire") and _station.is_held() and not _busy:
		_choose()


func _choose() -> void:
	if _picked < 0:
		if rules.side < 0 or rules.board[_cursor] <= 0:
			return
		_picked = _cursor
		sound("lab_talks_tile", place_of(_cursor), -14.0, 1.3)
		create_tween().tween_property(_pieces[_picked], "position:z", 0.05, 0.1)
		for move: int in rules.legal_moves():
			if HotelChessRules.from_of(move) == _picked:
				_dots.append(part(LabTalksKit.ball(Vector3(0.014, 0.014, 0.004), "#4a8a5a r0.5 g0.6", 10), place_of(HotelChessRules.to_of(move)), _board))
		return
	var from := _picked
	_drop()
	play_white(from, _cursor)


func _drop() -> void:
	for dot: MeshInstance3D in _dots:
		dot.queue_free()
	_dots.clear()
	if _picked >= 0 and _pieces.has(_picked):
		create_tween().tween_property(_pieces[_picked], "position:z", place_of(_picked).z, 0.1)
	_picked = -1


func _point_at(square: int) -> void:
	_cursor = square
	_ring.position = place_of(square) - Vector3(0, 0, 0.013)
