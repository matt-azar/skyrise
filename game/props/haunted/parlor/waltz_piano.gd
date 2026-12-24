class_name HauntedWaltzPiano
extends Piano
## Mademoiselle Odile's piano. While nobody looks it plays her waltz, which stops
## at the same bar every time, because the last page is torn in six and hidden in
## the room. With the strips in order on the music desk she plays it to the end,
## and rests.
##
## The score is data/haunted_parlor_waltz.json, from tools/audio/haunted_parlor.py.

signal changed

enum Mode { QUIET, ALONE, STRIPS, FINALE }

const WALTZ := &"haunted_waltz"
const SCORE := "res://data/haunted_parlor_waltz.json"
const STRIPS := 6
const DESK := Vector3(0, 1.055, 0.51)
const LEAN := -0.32
const ROW := 0.041
const PAGE := Vector2(0.183, 0.238)
const BENCH := Vector3(0, 0, 1.3)

## Which strips are on the desk, from the top line down.
var found: Array[int] = []
var mode := Mode.QUIET
var is_done := false

var _score: Dictionary = {}
var _parts: Array[Vector2] = [] # Stretches of the score left to play, in seconds.
var _at := 0.0
var _hole := 0 # The next note.
var _down: Array[Vector2] = [] # When each key comes up again, and its number.
var _stop_at := 0
var _resume := 0 # The bar she goes on from.
var _alone := 0.0
var _rest := 4.0
var _seen := 0.0
var _look := 0.0
var _watched := true
var _desk: PropStation
var _page_node: Node3D
var _sheets: Dictionary[int, Node3D] = {}
var _row := 0
var _lifted := false
var _voice_of_hers: Voice
var _ghost: HauntedGhost
var _sour := false


static func nearest(node: Node) -> HauntedWaltzPiano:
	return node.get_tree().get_first_node_in_group(WALTZ) as HauntedWaltzPiano if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(WALTZ)
	voice = "grand"
	player_piano = false
	finish = "#1c0e0a r0.14"
	super()
	_score = Building.read_json(SCORE)
	_stop_at = int(_score.stops_after)
	_build_desk()
	_voice_of_hers = Voice.add_to(self, BENCH + Vector3.UP * 1.1)
	_ghost = HauntedGhost.add_to(self, "odile", BENCH + Vector3(0, -0.34, 0.02), PI)
	seat.began.connect(hush)
	set_process(true)


# --- Finding the page


## A strip turned up. It goes on the desk under the others.
func find(index: int) -> void:
	if found.has(index):
		return
	found.append(index)
	_lay_out()
	changed.emit()
	sound("page", DESK, -6.0)
	fact("haunted_waltz_strip")
	var left := STRIPS - found.size()
	var words := "A strip of the last page. %d to find." % left
	if left == 0:
		words = "That is all six. They are on the piano, in the wrong order."
	elif left <= 2:
		words = "A strip of the last page. The other%s only show%s by spirit light." % ["s" if left == 2 else "", "" if left == 2 else "s"] if _only_veiled_left() else words
	Captions.say(self, words, 5.0)
	if mode != Mode.FINALE:
		_play_strips([index])


func _only_veiled_left() -> bool:
	return range(4).all(func(i: int) -> bool: return found.has(i))


func is_in_order() -> bool:
	return found == ([0, 1, 2, 3, 4, 5] as Array[int])


# --- Playing


## Plays bars of the waltz, from one up to another.
func play_bars(from: int, to: int) -> void:
	_perform([Vector2(_bar(from), _bar(to))])


func hush() -> void:
	if mode == Mode.FINALE:
		return
	_parts.clear()
	_let_go()
	mode = Mode.QUIET
	_rest = 9.0


func _bar(number: int) -> float:
	var bars: Array = _score.bars
	return float(bars[number]) if number < bars.size() else float(_score.seconds)


func _play_strips(order: Array[int]) -> void:
	mode = Mode.STRIPS
	_sour = false
	var stretches: Array[Vector2] = []
	for i: int in order.size():
		stretches.append(Vector2(_bar(_stop_at + 2 * order[i]), _bar(_stop_at + 2 * order[i] + 2)))
		if order.size() == STRIPS and order[i] != i: # She stops at the first line that is wrong.
			_sour = true
			break
	_perform(stretches)


func _perform(stretches: Array[Vector2]) -> void:
	_let_go()
	_parts = stretches
	strings.warm_up()
	_enter_part()


func _enter_part() -> void:
	if _parts.is_empty():
		_ended()
		return
	_at = _parts[0].x
	_hole = 0
	var notes: Array = _score.notes
	while _hole < notes.size() and float(notes[_hole][0]) < _at - 0.001:
		_hole += 1


func _let_go() -> void:
	for key: Vector2 in _down:
		keys.release(int(key.y))
	_down.clear()
	if strings != null:
		strings.pedal = false


func _ended() -> void:
	_let_go()
	match mode:
		Mode.ALONE:
			mode = Mode.QUIET
			_resume = 0
			_rest = 80.0 if is_done else 17.0
		Mode.STRIPS:
			mode = Mode.QUIET
			_rest = 12.0
			if _sour:
				_refuse()
		Mode.FINALE:
			_farewell()


func _process(delta: float) -> void:
	if not _parts.is_empty():
		_play_on(delta)
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		var house := HauntedHouse.of(self)
		if house != null:
			_haunt(house)


func _play_on(delta: float) -> void:
	_at += delta
	var notes: Array = _score.notes
	var end := _parts[0].y
	for key: Vector2 in _down.duplicate():
		if key.x <= _at:
			keys.release(int(key.y))
			_down.erase(key)
	while _hole < notes.size() and float(notes[_hole][0]) <= _at and float(notes[_hole][0]) < end - 0.001:
		var note: Array = notes[_hole]
		_hole += 1
		keys.press(int(note[2]), float(note[3]))
		_down.append(Vector2(float(note[0]) + float(note[1]), float(note[2])))
	if _at >= end:
		_let_go()
		_parts.pop_front()
		_enter_part()


## Five times a second: should she be playing?
func _haunt(house: HauntedHouse) -> void:
	const STEP := 0.2
	_watched = house.is_watched(keys.global_position + Vector3.UP * 0.1)
	if mode == Mode.ALONE and not is_done:
		_seen = _seen + STEP if _watched else 0.0
		if _seen > 0.8: # Caught. She will go on from the start of this line.
			_resume = _bar_now() / 4 * 4
			hush()
			_rest = 5.0
			house.gutter(global_position, 6.0, 1.6)
		return
	if mode != Mode.QUIET or seat.player != null or _desk.in_use() or _ghost.is_here():
		return
	_rest -= STEP
	if house.distance(global_position) > 15.0 or absf(house.player().global_position.y - global_position.y) > 2.0:
		return
	var players := HauntedQuartet.nearest(self)
	if players != null and players.playing:
		_alone = 0.0
		return
	_alone = 0.0 if _watched and not is_done else _alone + STEP
	if _alone > 4.0 and _rest <= 0.0:
		_alone = 0.0
		_seen = 0.0
		mode = Mode.ALONE
		if is_done:
			play_bars(0, (_score.bars as Array).size())
		else:
			play_bars(_resume, _stop_at)


func _bar_now() -> int:
	var bars: Array = _score.bars
	var now := 0
	while now + 1 < bars.size() and float(bars[now + 1]) <= _at:
		now += 1
	return now


# --- The last page


## Plays what is on the desk, line by line. In the right order, she takes over.
func play_page() -> void:
	if found.is_empty():
		Captions.say(self, "There is nothing after bar forty.")
	elif is_in_order():
		finale()
	else:
		_play_strips(found)


func _refuse() -> void:
	var wrong := 0
	while found[wrong] == wrong:
		wrong += 1
	for note: int in [52, 53, 58]:
		strings.strike(note, 0.3)
	_voice_of_hers.speak("haunted_parlor/odile_no")
	Captions.say(self, "“%s” Line %d is wrong." % [Voice.text_of("haunted_parlor/odile_no"), wrong + 1], 5.0)
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 5.0, 1.2)


func finale() -> void:
	if mode == Mode.FINALE:
		return
	hush()
	mode = Mode.FINALE
	_desk.leave()
	seat.leave()
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 9.0, 3.0)
		house.tell(&"waltz", {"complete": true})
	_ghost.watches = false
	_ghost.rotation.y = PI
	_ghost.appear(5.0)
	await get_tree().create_timer(2.4, false).timeout
	_perform([Vector2(_bar(_stop_at - 8), float(_score.seconds) + 0.6)])


func _farewell() -> void:
	mode = Mode.QUIET
	_rest = 60.0
	is_done = true
	changed.emit()
	sound("haunted_parlor_applause", Vector3(4.0, 0.8, 0.0), -9.0)
	_ghost.watches = true
	await get_tree().create_timer(3.0, false).timeout
	_voice_of_hers.speak("haunted_parlor/odile_goodbye")
	await get_tree().create_timer(3.2, false).timeout
	_ghost.fade(4.0)
	var house := HauntedHouse.of(self)
	if house != null:
		house.rest("odile")


func capture() -> Variant:
	return {"found": found.duplicate(), "done": is_done}


func restore(state: Variant) -> void:
	found.clear()
	for index: float in state.found:
		found.append(int(index))
	is_done = bool(state.done)
	_lay_out()
	changed.emit()


# --- The desk


func _build_desk() -> void:
	_desk = station("Look at the music", "", Vector3(0.74, 0.24, 0.05), DESK + Vector3(0, 0.0, 0.03), DESK + Vector3(0.0, 0.17, 0.47), DESK)
	_desk.field_of_view = 50.0
	_desk.began.connect(_on_began)
	_desk.finished.connect(_on_finished)
	_desk.pressed.connect(_on_pressed)
	_page_node = pivot(DESK)
	_page_node.rotation.x = LEAN
	for i: int in 2: # The open pages: the middle and the last that is whole.
		var sheet := part(HauntedParlorArt.picture(PAGE, "waltz.jpg", Rect2((i + 1) / 3.0, 0, 1 / 3.0, 1)), Vector3(-0.285 + i * (PAGE.x + 0.001), 0.0, 0.011), _page_node)
		sheet.rotation.y = 0.05 if i == 0 else -0.05
	box(Vector3(0.225, 0.246, 0.002), Vector3(0.24, 0, 0.0085), "#3a2430 r0.95", _page_node)
	_lay_out()


## Puts the strips on the desk in their order.
func _lay_out() -> void:
	for i: int in found.size():
		var which := found[i]
		if not _sheets.has(which):
			_sheets[which] = part(HauntedParlorArt.picture(Vector2(0.215, 0.043), "strips.webp", Rect2(0, which / 6.0, 1, 1 / 6.0), true), Vector3.ZERO, _page_node)
			(_sheets[which] as MeshInstance3D).visibility_range_end = 9.0
		var chosen := _desk.in_use() and i == _row
		var out := 0.012 + (0.022 if chosen and _lifted else (0.006 if chosen else 0.0))
		var to := Vector3(0.24 - (0.012 if chosen else 0.0), (2.5 - i) * ROW, out)
		if _desk.in_use():
			create_tween().tween_property(_sheets[which], ^"position", to, 0.12)
		else:
			_sheets[which].position = to
	for which: int in _sheets.keys():
		if not found.has(which):
			_sheets[which].queue_free()
			_sheets.erase(which)


func _on_began() -> void:
	hush()
	_lifted = false
	_row = 0
	if found.is_empty():
		_desk.say_hint("Bar forty is the last. The desk beside it is empty.      [Esc]  Leave")
	else:
		_desk.say_hint("[W] [S]  Choose a line      [E]  Lift it, or put it down      [F]  Hear it      [Space]  Play the page")
	_look_closer()
	FloorManager.when_complete(_lay_out)


func _look_closer() -> void:
	var middle := DESK + (Vector3(0.12, -0.01, 0) if not found.is_empty() else Vector3(-0.1, 0, 0))
	_desk.view.position = middle + Vector3(0, 0.125, 0.375) - _desk.position


func _on_finished() -> void:
	_lifted = false
	_lay_out()
	if is_in_order() and not is_done and mode != Mode.FINALE:
		finale()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.echo:
		return
	if event.is_action_pressed(&"forward"):
		move(-1)
	elif event.is_action_pressed(&"back"):
		move(1)
	elif key != null and key.pressed and key.physical_keycode == KEY_F:
		if not found.is_empty():
			_play_strips([found[_row]])
	elif key != null and key.pressed and key.physical_keycode == KEY_SPACE:
		play_page()
	elif event.is_action_pressed(&"interact"):
		lift()


func lift() -> void:
	if found.is_empty():
		return
	_lifted = not _lifted
	sound("page", DESK, -14.0, 1.2 if _lifted else 0.9)
	_lay_out()


## Chooses another line, or moves the one that is lifted.
func move(step: int) -> void:
	var to := _row + step
	if to < 0 or to >= found.size():
		return
	if _lifted:
		var strip := found[_row]
		found[_row] = found[to]
		found[to] = strip
	_row = to
	_lay_out()
