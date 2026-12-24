extends "res://game/props/mezzanine/chess_table.gd"
## The warden's game by post against "I.", fifteen moves in. White's moves go
## down the brass flap on the table. The answers arrive while nobody looks.

const SO_FAR: Array[String] = ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5", "a7a6", "b5a4", "g8f6", "e1g1", "f8e7", "f1e1", "b7b5", "a4b3", "d7d6",
	"c2c3", "e8g8", "h2h3", "c6b8", "d2d4", "b8d7", "b1d2", "c8b7", "b3c2", "f8e8", "d2f1", "e7f8", "f1g3", "g7g6", "a2a4", "c7c5"]
const LETTERS := "abcdefgh"
const SIGNS: Array[String] = ["", "", "N", "B", "R", "Q", "K"]
const FLAP := Vector3(0.33, 0.77, -0.2)
const REMARKS: Array[String] = ["No hurry.", "I had to think.", "You hummed while you moved that.", "The Warden never plays there.", "It rained here. Did it, there?", "I like this one."]

## Seconds before an answer can come.
var post_time := 8.0

var _thinking := -1 # The task that finds the reply.
var _card: Document
var _since := 0.0
var _count := 15
var _told := ""


func _ready() -> void:
	super()
	_station.prompt = "Play the postal game"
	_station.hint = "[WASD]  Choose      [Space]  Pick up, put down      [Q]  Begin again      [Esc]  Leave"
	rules = ChessRules.new()
	for move: String in SO_FAR:
		var gone := rules.play(Vector2i(_square(move.left(2)), _square(move.right(2))))
		if gone >= 0:
			push_error("The postal game should not have captures yet")
	_set_out()
	var swing := box(Vector3(0.014, 0.08, 0.08), FLAP, "hotel_brass")
	swing.name = "Flap"
	var cards := Document.new()
	cards.name = "Cards"
	cards.text = "security_warden/postcards"
	cards.lying = false
	cards.position = Vector3(-0.29, 0.79, -0.322)
	add_child(cards)
	_card = Document.new()
	_card.name = "Newest"
	_card.text = "security_warden/last_card"
	_card.position = Vector3(-0.29, 0.703, 0.12)
	_card.rotation.y = 0.2
	_card.scale = Vector3.ONE * 0.8
	add_child(_card)
	set_process(false)


static func _square(square_name: String) -> int:
	return LETTERS.find(square_name[0]) + 8 * (int(square_name[1]) - 1)


func is_waiting() -> bool:
	return _busy and not rules.white and not _over


## White has moved: the card goes down the flap, and the wait begins.
func _answer() -> void:
	_busy = true
	_since = 0.0
	sound("security_warden_flap", FLAP, -8.0)
	create_tween().set_trans(Tween.TRANS_BACK).tween_property(get_node(^"Flap"), "rotation:z", 0.0, 0.5).from(0.9)
	Captions.say(self, "The move goes down the flap. An answer will come when you aren't looking.")
	set_process(true)


func _process(delta: float) -> void:
	if not is_waiting():
		set_process(false)
		return
	_since += delta
	if _since > post_time and not _is_watched():
		set_process(false)
		_reply()


func _is_watched() -> bool:
	if _station.in_use():
		return true
	var camera := get_viewport().get_camera_3d()
	var board := global_transform * Vector3(0, TOP, 0)
	return camera != null and camera.global_position.distance_to(board) < 14.0 and camera.is_position_in_frustum(board)


## A task that nobody waits for crashes the game when it closes.
func _finish_thinking() -> void:
	if _thinking >= 0:
		WorkerThreadPool.wait_for_task_completion(_thinking)
		_thinking = -1


func _exit_tree() -> void:
	_finish_thinking()


func _reply() -> void:
	var game := _game
	var thinker := rules.copy()
	var found: Array[Vector2i] = [Vector2i(-1, -1)]
	_finish_thinking()
	var task := WorkerThreadPool.add_task(func() -> void: found[0] = thinker.think(3))
	_thinking = task
	while _thinking == task and not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	if _thinking == task:
		_finish_thinking()
	if game != _game or not is_inside_tree():
		return
	var kind := absi(rules.squares[found[0].x])
	var was_taken := rules.squares[found[0].y] != 0
	await _carry_out(found[0])
	if game != _game:
		return
	_told = "%d.  ...  %s%s%s%d" % [_count, SIGNS[kind], "x" if was_taken else "", LETTERS[found[0].y % 8], found[0].y / 8 + 1]
	_count += 1
	_write_card()
	if not _finish_if_over():
		_busy = false


func _write_card() -> void:
	var move := _told if not _told.is_empty() else "Your move."
	_card.data = {"name": "the newest postcard", "style": "letter", "size": [0.15, 0.1], "pages": [[
			{"hand": move, "points": 78, "color": "1f4a34"}, {"hand": REMARKS[_count % REMARKS.size()], "points": 60, "color": "1f4a34"}, {"hand": "I.", "points": 60, "color": "1f4a34"}]]}
	_card._draw_page()


func new_game() -> void:
	super()
	_count = 1
	_told = ""
	_write_card()


func capture() -> Variant:
	var state := super() as Dictionary
	state["count"] = _count
	state["told"] = _told
	return state


func restore(state: Variant) -> void:
	super(state)
	_count = int(state.get("count", 15))
	_told = String(state.get("told", ""))
	_write_card()
	if not rules.white and not _over:
		_busy = true
		_since = 0.0
		set_process(true)
