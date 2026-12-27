class_name FreightSorting
extends Prop
## The tower case: a pigeonhole for every stop of the elevator. Using it deals
## twelve letters, one at a time, to put where they belong.

const COLUMNS := 7
const CELL := Vector2(0.31, 0.215)
const BOTTOM := 0.98
const HAND := 12
const NOWHERE := 0
const HINT := "[W][A][S][D] Choose     [E] Post it     [Esc] Step back"

var best := 0
var best_time := 0.0
var right := 0
var dealt := 0

var _holes: Array[int] = [] # The level of each.
var _station: PropStation
var _frame: Node3D
var _hand: Node3D
var _front: Label3D
var _chosen := 0
var _pile: Array = []
var _posted: Array[Node3D] = []
var _wrong: Array[Node3D] = []
var _started := 0.0
var _score: Label3D
var _flying: Tween


func _ready() -> void:
	remember()
	for stop: Dictionary in Building.stops():
		_holes.append(int(stop.level))
	_holes.append(NOWHERE)
	var rows := ceili(_holes.size() / float(COLUMNS))
	var m := FreightMesh.new()
	m.look(0.0, 0.7)
	for column: int in COLUMNS + 1:
		m.box(Vector3(0.016, rows * CELL.y, 0.3), Vector3((column - COLUMNS / 2.0) * CELL.x, BOTTOM, -0.05), "#8a6238")
	for row: int in rows + 1:
		m.box(Vector3(COLUMNS * CELL.x + 0.016, 0.016, 0.3), Vector3(0, BOTTOM + row * CELL.y - 0.008, -0.05), "#8a6238")
	m.box(Vector3(COLUMNS * CELL.x, rows * CELL.y, 0.02), Vector3(0, BOTTOM, -0.2), "#5a3e24")
	part(m.mesh(), Vector3.ZERO)
	for i: int in _holes.size():
		var at := _place(i)
		var stop := Building.stop_at(_holes[i])
		var plate := box(Vector3(CELL.x - 0.03, 0.036, 0.004), at + Vector3(0, -CELL.y / 2.0 + 0.026, 0.103), "#e6dcc0 r0.8")
		plate.visibility_range_end = 12.0
		var text := "NO SUCH FLOOR" if _holes[i] == NOWHERE else "%s  %s" % [stop.label, Visited.name_of(stop).get_slice(",", 0)]
		var label := words(text, minf(0.02, 0.44 / text.length()), at + Vector3(0, -CELL.y / 2.0 + 0.026, 0.106), Color("2a2320"), "typed")
		label.visibility_range_end = 7.0
	_frame = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, CELL.y, 0.012), Vector3(side * CELL.x / 2.0, 0, 0.108), "#e2a83a r0.4 g0.7", _frame)
		box(Vector3(CELL.x, 0.012, 0.012), Vector3(0, side * CELL.y / 2.0, 0.108), "#e2a83a r0.4 g0.7", _frame)
	_frame.visible = false
	_station = station("Sort the mail", HINT, Vector3(2.1, 1.15, 0.12), Vector3(0, BOTTOM + 0.5, 0.2), Vector3(0, 1.6, 1.5), Vector3(0, 1.5, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_deal)
	_station.finished.connect(_stop)
	_hand = pivot(Vector3(0, 1.16, 1.04))
	_hand.rotation.x = -0.35
	var letter := FreightMesh.new()
	letter.look(0.0, 0.9).box(Vector3(0.3, 0.17, 0.002), Vector3(0, -0.085, 0), "#e9e1c8").box(Vector3(0.03, 0.036, 0.0025), Vector3(0.12, 0.034, 0.0002), "#8f3a30")
	part(letter.mesh(), Vector3.ZERO, _hand)
	_front = words("", 0.022, Vector3(-0.01, -0.012, 0.003), Color("25356b"), "hand", _hand)
	_hand.visible = false
	_score = words("", 0.05, Vector3(0, BOTTOM + rows * CELL.y + 0.09, 0.02), Color("e6dcc0"), "typed")
	_show_best()


func capture() -> Variant:
	return [best, best_time]


func restore(state: Variant) -> void:
	best = int(state[0])
	best_time = float(state[1])
	_show_best()


## The letter in the player's hand: `to` and `level`.
func letter() -> Dictionary:
	return _pile[dealt] if dealt < _pile.size() else {}


func choose(level: int) -> void:
	_chosen = _holes.find(level)
	_move()


func post() -> void:
	if letter().is_empty():
		_deal()
		return
	var good := int(letter().level) == _holes[_chosen]
	if good:
		right += 1
	var flat := pivot(_hand.position)
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(Vector3(0.2, 0.004, 0.11), Vector3.ZERO, "#e9e1c8" if dealt % 2 else "#d9cfb4")
	part(m.mesh(), Vector3.ZERO, flat)
	var stack := _posted.filter(func(other: Node3D) -> bool: return other.get_meta(&"hole") == _chosen).size()
	flat.set_meta(&"hole", _chosen)
	flat.rotation.x = 1.2
	_posted.append(flat)
	if not good:
		flat.set_meta(&"level", int(letter().level))
		_wrong.append(flat)
	var fly := flat.create_tween().set_parallel()
	flat.set_meta(&"fly", fly)
	fly.tween_property(flat, "position", _place(_chosen) + Vector3(randf_range(-0.03, 0.03), -CELL.y / 2.0 + 0.012 + stack * 0.006, 0.03), 0.22)
	fly.tween_property(flat, "rotation:x", 0.0, 0.22)
	sound("freight_letter", _hand.position, -8.0, randf_range(0.9, 1.1))
	dealt += 1
	if dealt >= _pile.size():
		_tally()
	else:
		_show_letter()


func _deal() -> void:
	for old: Node3D in _posted:
		old.queue_free()
	_posted.clear()
	_wrong.clear()
	_pile = (Building.read_json("res://data/basement_freight/mail.json").tower as Array).filter(
			func(one: Dictionary) -> bool: return int(one.level) in _holes)
	_pile.shuffle()
	_pile = _pile.slice(0, HAND)
	dealt = 0
	right = 0
	_started = Time.get_ticks_msec() / 1000.0
	_score.text = ""
	_frame.visible = true
	_hand.visible = true
	_station.say_hint(HINT)
	_show_letter()
	_move()


func _stop() -> void:
	_frame.visible = false
	_hand.visible = false
	_show_best()


func _tally() -> void:
	var time := Time.get_ticks_msec() / 1000.0 - _started
	_hand.visible = false
	for i: int in _wrong.size(): # Sent back, upright in the hole, and stamped with where it belongs.
		var flat := _wrong[i]
		if flat.has_meta(&"fly"):
			(flat.get_meta(&"fly") as Tween).kill()
		flat.position = _place(int(flat.get_meta(&"hole"))) + Vector3(0, 0.01, 0.12 + i * 0.004)
		flat.rotation.x = 1.3
		var level := int(flat.get_meta(&"level"))
		words("RETURNED", 0.02, Vector3(0, 0.006, -0.022), Color("a03028"), "bold", flat).rotation.x = -PI / 2.0
		words("NO SUCH FLOOR" if level == NOWHERE else "LEVEL " + Building.label_of(level), 0.022, Vector3(0, 0.006, 0.014), Color("a03028"), "bold", flat).rotation.x = -PI / 2.0
	if right > best or (right == best and (time < best_time or best_time == 0.0)):
		best = right
		best_time = time
	_score.text = "%d OF %d IN %d:%02d" % [right, _pile.size(), int(time) / 60, int(time) % 60]
	sound("freight_stamp" if right < _pile.size() else "freight_ping", _score.position, -4.0)
	_station.say_hint("[E] Deal again     [Esc] Step back")


func _show_best() -> void:
	_score.text = "BEST SHIFT: %d OF %d, %d:%02d" % [best, HAND, int(best_time) / 60, int(best_time) % 60] if best > 0 else "TOWER MAIL"


func _show_letter() -> void:
	var level := int(letter().level)
	# A name that is on no pigeonhole yet would be no help, and would give it away.
	_front.text = String(letter().to) if level == NOWHERE or Visited.has(level) else "The occupant\nLevel " + Building.label_of(level)


func _on_pressed(event: InputEvent) -> void:
	var step := Vector2i.ZERO
	if event.is_action_pressed(&"left"):
		step.x = -1
	elif event.is_action_pressed(&"right"):
		step.x = 1
	elif event.is_action_pressed(&"forward"):
		step.y = 1
	elif event.is_action_pressed(&"back"):
		step.y = -1
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		post()
		return
	if step != Vector2i.ZERO:
		var row := _chosen / COLUMNS + step.y
		var column := posmod(_chosen % COLUMNS + step.x, COLUMNS)
		row = posmod(row, ceili(_holes.size() / float(COLUMNS)))
		_chosen = mini(row * COLUMNS + column, _holes.size() - 1)
		sound("freight_key", _place(_chosen), -22.0, 1.4)
		_move()


func _move() -> void:
	_frame.position = _place(_chosen)


## The middle of a hole. Low levels are at the bottom, as in the tower.
func _place(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, BOTTOM + (i / COLUMNS + 0.5) * CELL.y, 0)
