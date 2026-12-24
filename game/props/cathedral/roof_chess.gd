class_name CathedralRoofChess
extends Prop
## Tolliver's game by post with Osric Lund. White is to mate in one. The answer goes in the mail, and
## the next board is set out when nobody is looking.

const SQUARE := 0.0579
const BOARDS: Array[String] = ["6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 0 1", "6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1", "7k/R7/5N2/8/8/8/8/6K1 w - - 0 1"]
const WORDS: Array[String] = ["Mate. You put it in an envelope for the mason.", "Mate. He wrote: I saw it as soon as I had licked the stamp.", "Mate, by one horse. He will not like that.", "Mate. That is the last of the season. He says thank you for the tea."]
const NAMES: Array[String] = ["", "pawn", "knight", "bishop", "rook", "queen", "king"]

@export var high := 0.0

var board := 0
var done := false

var _rules: PenthouseChess
var _station: PropStation
var _set: Node3D
var _meshes: Dictionary[int, Mesh] = {}
var _pieces: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _held_ring: MeshInstance3D
var _at := Vector2(3.5, 1.5)
var _picked := -1


func _ready() -> void:
	remember()
	_set = pivot(Vector3(0, high, 0))
	_set.rotation.y = PI
	var scene := (load("res://art/models/chess_set/chess_set.gltf") as PackedScene).instantiate()
	for kind: int in range(1, 7):
		for side: String in ["white", "black"]:
			var id := "piece_%s_%s" % [NAMES[kind], side]
			_meshes[kind if side == "white" else -kind] = (scene.find_child(id + ("" if kind > 4 else "_01"), true, false) as MeshInstance3D).mesh
	part((scene.find_child("board", true, false) as MeshInstance3D).mesh, Vector3.ZERO, _set)
	scene.free()
	for i: int in 64:
		var piece := part(null, _place(i), _set)
		piece.visibility_range_end = 12.0
		_pieces.append(piece)
	_ring = _make_ring("#c79a45 r0.35 g0.6")
	_held_ring = _make_ring("#1f3f94 r0.5 g0.8")
	_station = station("Look at the chess problem", "[Mouse] or [W] [A] [S] [D]  Move      [Space] or click  Pick up, set down      [Esc]  Get up", Vector3(0.5, 0.16, 0.5), Vector3(0, high + 0.08, 0), Vector3(0, high + 0.55, 0.42), Vector3(0, high, 0.02))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void:
		_picked = -1
		set_process(true)
		Captions.say(self, "White to move, and mate in one." if not done else "That one is answered. The next comes by post.", 3.0))
	_station.finished.connect(func() -> void:
		_ring.hide()
		_held_ring.hide()
		set_process(false))
	_station.pressed.connect(_pressed)
	set_process(false)
	_lay_out()


func capture() -> Dictionary:
	return {"board": board, "done": done}


func restore(state: Dictionary) -> void:
	board = int(state.get("board", 0)) % BOARDS.size()
	if bool(state.get("done", false)):
		board = (board + 1) % BOARDS.size() # The post has come.
	done = false
	_lay_out()


func _make_ring(paint: String) -> MeshInstance3D:
	var made := part(Shapes.lathe(PackedVector2Array([Vector2(0.021, 0), Vector2(0.026, 0), Vector2(0.026, 0.003), Vector2(0.021, 0.003), Vector2(0.021, 0)]), Blocks.material(paint), 20), Vector3.ZERO, _set)
	made.hide()
	return made


func _place(at: int) -> Vector3:
	return Vector3((3.5 - at % 8) * SQUARE, 0.0172, (at / 8 - 3.5) * SQUARE)


func _lay_out() -> void:
	_rules = PenthouseChess.new(BOARDS[board])
	_show()


func _show() -> void:
	for i: int in 64:
		var kind := int(_rules.board[i])
		_pieces[i].visible = kind != 0
		if kind != 0:
			_pieces[i].mesh = _meshes[kind]
			_pieces[i].rotation.y = 0.0 if kind > 0 else PI


func cell() -> int:
	return clampi(roundi(_at.y), 0, 7) * 8 + clampi(roundi(_at.x), 0, 7)


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.012 * Settings.mouse_sensitivity
		_at = (_at + Vector2(by.x, -by.y)).clamp(Vector2.ONE * -0.4, Vector2.ONE * 7.4)
	elif (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or (event.is_action_pressed(&"fire") and _station.is_held()):
		touch(cell())
	else:
		for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.DOWN], [&"back", Vector2.UP]]:
			if event.is_action_pressed(way[0] as StringName):
				_at = (Vector2(roundf(_at.x), roundf(_at.y)) + (way[1] as Vector2)).clamp(Vector2.ZERO, Vector2.ONE * 7.0)


## Picks up what stands on a square, or sets down there what was picked up.
func touch(at: int) -> void:
	if done:
		return
	if _rules.board[at] > 0:
		_picked = at
		sound("cathedral_roof_piece", Vector3(0, high, 0), -14.0, 1.2)
		return
	if _picked < 0:
		return
	for move: int in _rules.legal(_picked):
		if PenthouseChess.to_of(move) == at:
			_rules.play(move)
			_picked = -1
			sound("cathedral_roof_piece", Vector3(0, high, 0), -8.0)
			_show()
			_judge()
			return
	Captions.say(self, "It does not go there.", 1.5)


func _judge() -> void:
	if _rules.in_check() and _rules.legal().is_empty():
		done = true
		fact("cathedral_chess_%d" % board)
		Captions.say(self, WORDS[board], 5.0)
		return
	Captions.say(self, "Not mate. You can hear him being kind about it.", 3.0)
	await get_tree().create_timer(1.4, false).timeout
	if is_inside_tree() and not done:
		_lay_out()


func _process(_delta: float) -> void:
	_ring.visible = not done
	_ring.position = _place(cell()) + Vector3.UP * 0.002
	_held_ring.visible = _picked >= 0 and not done
	if _picked >= 0:
		_held_ring.position = _place(_picked) + Vector3.UP * 0.002
