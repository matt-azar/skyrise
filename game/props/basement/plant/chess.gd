class_name PlantChess
extends Prop
## A chess problem left on a table: white mates in two. The position is Paul
## Morphy's, from the 1850s. A wrong move is quietly put back.

const SQUARE := 0.052
const WHITE := "#e6d6ae r0.35"
const DARK := "#2a1a12 r0.35"
## Piece, white or not, square.
const START: Array[Array] = [["K", true, "c8"], ["R", true, "a1"], ["P", true, "b6"], ["K", false, "a8"], ["B", false, "b8"], ["P", false, "a7"], ["P", false, "b7"]]
const KEY := "a1a6"
## What black can do about it, and the move that ends it.
const REPLIES: Dictionary[String, String] = {"b7a6": "b6b7", "b8c7": "a6a7", "b8d6": "a6a7", "b8e5": "a6a7", "b8f4": "a6a7", "b8g3": "a6a7", "b8h2": "a6a7"}

var solved := false

var _station: PropStation
var _pieces: Dictionary[String, Node3D] = {}
var _cursor := Vector2i(3, 3)
var _held := ""
var _reply := ""
var _mark: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.48, 0.02, 0.48), Vector3(0, 0.01, 0), "#4a2e1a r0.4")
	for i: int in 64:
		made.box(Vector3(SQUARE, 0.004, SQUARE), _at(Vector2i(i % 8, i / 8)), "#c9a46a r0.45" if (i % 8 + i / 8) % 2 == 1 else "#3d2416 r0.45")
	made.box(Vector3(0.17, 0.002, 0.11), Vector3(0.33, 0.001, 0.1), "#ddd3b4 r0.9", Vector3(0, 14, 0))
	made.text("WHITE. TWO MOVES.", 0.013, Vector3(0.33, 0.003, 0.09), "#25356b r0.8", "serif", Vector3(-90, 14, 0))
	made.text("NO HURRY.  - 6", 0.013, Vector3(0.336, 0.003, 0.115), "#25356b r0.8", "serif", Vector3(-90, 14, 0))
	part(made.build(), Vector3.ZERO)
	_mark = part(Blocks.box_mesh(Vector3(SQUARE, 0.002, SQUARE), "#ffc64a r0.5 g1 a0.6"), Vector3.ZERO)
	_mark.hide()
	_set_up()
	_station = station("Look at the chess problem", "", Vector3(0.5, 0.14, 0.5), Vector3(0, 0.07, 0), Vector3(0, 0.62, 0.36), Vector3(0, 0, 0.03))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)


func capture() -> Variant:
	return solved


func restore(state: Variant) -> void:
	solved = bool(state)
	if solved:
		_topple(true)


## White sits at +Z.
static func _at(square: Vector2i) -> Vector3:
	return Vector3((square.x - 3.5) * SQUARE, 0.021, (3.5 - square.y) * SQUARE)


static func _square(id: String) -> Vector2i:
	return Vector2i(id.unicode_at(0) - 97, id.unicode_at(1) - 49)


static func _id(square: Vector2i) -> String:
	return String.chr(97 + square.x) + str(square.y + 1)


func _set_up() -> void:
	for piece: Node3D in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	_reply = ""
	for one: Array in START:
		var piece := pivot(_at(_square(one[2])) + Vector3(0, 0.002, 0))
		part(_shape(one[0], WHITE if one[1] else DARK), Vector3.ZERO, piece)
		_pieces[one[2]] = piece


static func _shape(kind: String, paint: String) -> Mesh:
	var made := BowlingAssembly.new()
	var tall: float = {"K": 0.085, "R": 0.052, "B": 0.066, "P": 0.044}[kind]
	made.lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.006), Vector2(0.01, 0.012), Vector2(0.007, tall * 0.62), Vector2(0.012, tall * 0.68), Vector2(0.007, tall * 0.72), Vector2(0.011, tall * 0.86), Vector2(0, tall * 0.9)], Vector3.ZERO, paint)
	match kind:
		"K":
			made.box(Vector3(0.003, 0.014, 0.003), Vector3(0, tall * 0.96, 0), paint)
			made.box(Vector3(0.01, 0.003, 0.003), Vector3(0, tall * 0.97, 0), paint)
		"R":
			made.lathe([Vector2(0, tall * 0.7), Vector2(0.014, tall * 0.7), Vector2(0.014, tall), Vector2(0.009, tall), Vector2(0.009, tall * 0.9), Vector2(0, tall * 0.9)], Vector3.ZERO, paint)
		"B":
			made.ball(Vector3(0.018, 0.026, 0.018), Vector3(0, tall * 0.86, 0), paint)
		"P":
			made.ball(Vector3.ONE * 0.019, Vector3(0, tall * 0.86, 0), paint)
	return made.build()


func _begin() -> void:
	_mark.show()
	_cursor = Vector2i(0, 0)
	_describe()


func _end() -> void:
	_mark.hide()
	_drop()


func _describe() -> void:
	_mark.position = _at(_cursor) + Vector3(0, 0.0025, 0)
	if solved:
		_station.say_hint("Mate.      [Space]  Set it up again      [Esc]  Leave it")
	elif _held.is_empty():
		_station.say_hint("White mates in two.      [W] [A] [S] [D]  Look      [Space]  Pick up      [Esc]  Leave it")
	else:
		_station.say_hint("[W] [A] [S] [D]  Carry      [Space]  Put it down")


func _drop() -> void:
	if not _held.is_empty() and _pieces.has(_held):
		_pieces[_held].position = _at(_square(_held)) + Vector3(0, 0.002, 0)
	_held = ""


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	var step := Vector2i(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")), int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back")))
	if step != Vector2i.ZERO:
		_cursor = (_cursor + step).clamp(Vector2i.ZERO, Vector2i(7, 7))
		if not _held.is_empty():
			_pieces[_held].position = _at(_cursor) + Vector3(0, 0.03, 0)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_press()
	_describe()


func _press() -> void:
	if solved:
		solved = false
		_set_up()
		return
	var here := _id(_cursor)
	if _held.is_empty():
		if _pieces.has(here) and _is_white(here):
			_held = here
			_pieces[here].position.y += 0.03
			sound("plant_chess", _at(_cursor), -18.0, 1.3)
		return
	var from := _held
	if here == from:
		_drop()
		return
	play(from + here)


func _is_white(square: String) -> bool:
	var paint := (_pieces[square].get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
	return paint[0].get_luminance() > 0.5


## Tries a move for white, such as "a1a6".
func play(move: String) -> void:
	var wanted := KEY if _reply.is_empty() else REPLIES[_reply]
	if move != wanted:
		_drop()
		sound("plant_chess", Vector3.ZERO, -12.0, 0.8)
		Captions.say(self, "No. That lets him out." if _reply.is_empty() else "Close. He slips away.")
		return
	_held = ""
	_move(move)
	if not _reply.is_empty():
		solved = true
		fact("plant_chess")
		_topple()
		return
	_busy = true
	await get_tree().create_timer(1.3, false).timeout
	_reply = REPLIES.keys().pick_random()
	_move(_reply) # Nobody touches the piece.
	Captions.say(self, "Black answers. You didn't see it move.")
	_busy = false


func _move(move: String) -> void:
	var to := move.substr(2)
	if _pieces.has(to):
		_pieces[to].queue_free()
	_pieces[to] = _pieces[move.left(2)]
	_pieces.erase(move.left(2))
	_pieces[to].position = _at(_square(to)) + Vector3(0, 0.002, 0)
	sound("plant_chess", _at(_square(to)), -8.0)


func _topple(quietly := false) -> void:
	var king := _pieces["a8"]
	king.position.y += 0.008
	if quietly:
		king.rotation.z = -1.4
	else:
		create_tween().tween_property(king, "rotation:z", -1.4, 0.5).set_ease(Tween.EASE_IN)
		Captions.say(self, "Mate. The king lies down by himself.")
