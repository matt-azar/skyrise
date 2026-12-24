class_name AirportBoard
extends Prop
## The departures board: 405 split flaps in nine rows of flights, and a line of
## words under them. Each letter turns through its whole drum to get where it is going.
##
## Now and then a remark changes, or the top flight leaves and every row moves up.
## Words typed at the information desk go on the last line, and the board answers.

signal settled

const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.:-'/&?!,+*"
const FLIGHTS := 9
const FIELDS: Array[int] = [5, 20, 6, 3, 12] # Time, place, flight, gate, remarks.
const CELL := Vector2(0.104, 0.166)
const PITCH := Vector2(0.112, 0.205)
const BETWEEN := 0.17 # Space between two fields.
const LINE := 42 # Letters in the last line.
const FALL := 0.055
const STEP := 0.066 # Seconds from one letter to the next.
const TOP := 3.12
const NEAR := 15.0
const REMARK := 4 # The field that is yellow.
const EVENTS := Vector2(16.0, 34.0)

var rows: Array[Dictionary] = []

var _cells: MultiMesh
var _look: ShaderMaterial
var _spots: Array[Vector2] = []
var _starts: Array[int] = [] # The first cell of each row.
var _showing := PackedInt32Array()
var _before := PackedInt32Array()
var _goal := PackedInt32Array()
var _next := PackedFloat32Array()
var _tint := PackedFloat32Array()
var _moving: Array[int] = []
var _now := 0.0
var _until := 3.0
var _woken := false
var _queue: Array = []
var _noise: AudioStreamPlayer3D
var _asked := ""
var _answer_in := -1.0
var _fallback := 0
var _clock_cells: Array[int] = []
var _clock_in := 41.0
var _elevator: Elevator


func _ready() -> void:
	add_to_group(&"airport_board")
	_lay_out()
	_queue = (Airport.flights().departures as Array).duplicate(true)
	_noise = loop("loop_airport_flaps", Vector3(0, 1.7, 0.2), -80.0, 34.0)
	var airport := Airport.of(self)
	if airport != null:
		airport.news.connect(_on_news)
	visibility_changed.connect(set_process.bind(true))


func _lay_out() -> void:
	var wide := PITCH.x * 46 + BETWEEN * 4
	var left := -wide / 2.0
	for row: int in FLIGHTS + 1:
		_starts.append(_spots.size())
		var y := TOP - 0.42 - row * PITCH.y - (0.09 if row == FLIGHTS else 0.0)
		if row == FLIGHTS:
			for i: int in LINE:
				_spots.append(Vector2(left + (i + 0.5) * PITCH.x + 0.34, y))
			continue
		var x := left
		for field: int in FIELDS.size():
			for i: int in FIELDS[field]:
				_spots.append(Vector2(x + (i + 0.5) * PITCH.x, y))
				_tint.resize(_spots.size())
				_tint[-1] = 1.0 if field == REMARK else 0.0
			x += FIELDS[field] * PITCH.x + BETWEEN
	for i: int in 4: # The clock, whose minute never lasts.
		_clock_cells.append(_spots.size())
		_spots.append(Vector2(-left - (3.5 - i) * PITCH.x - (0.06 if i < 2 else 0.0), TOP - 0.115))
	var count := _spots.size()
	_tint.resize(count)
	_showing.resize(count)
	_before.resize(count)
	_goal.resize(count)
	_next.resize(count)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/airport/flaps.gdshader") as Shader
	_look.set_shader_parameter(&"letters", load("res://art/textures/airport/flaps.png"))
	_look.set_shader_parameter(&"fall", FALL)
	_cells = MultiMesh.new()
	_cells.transform_format = MultiMesh.TRANSFORM_3D
	_cells.use_custom_data = true
	_cells.mesh = _cell_mesh()
	_cells.instance_count = count
	for i: int in count:
		_cells.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_spots[i].x, _spots[i].y, 0)))
		_show_cell(i)
	var shown := MultiMeshInstance3D.new()
	shown.name = "Letters"
	shown.multimesh = _cells
	shown.position.z = 0.112
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	var heads: Array[String] = ["TIME", "DESTINATION", "FLIGHT", "GATE", "REMARKS"]
	var x := left
	for field: int in FIELDS.size():
		var head := words(heads[field], 0.082, Vector3(x + 0.01, TOP - 0.262, 0.114), Color("cfc8b4"), "sign")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		x += FIELDS[field] * PITCH.x + BETWEEN
	words(":", 0.15, Vector3(-left - 2.0 * PITCH.x - 0.03, TOP - 0.105, 0.114), Color("ece8dc"), "sign")
	words("Departures", 0.2, Vector3(left + 0.01, TOP - 0.115, 0.114), Color("f4b80c"), "sign").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## Two still plates and the flap between them, as the shader expects.
func _cell_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_look)
	var half := CELL / 2.0
	for part: Array in [[0.0, 1.0], [1.0, -1.0], [2.0, 1.0]]:
		for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)] as Array[Vector2]:
			var turned: Vector2 = corner if part[1] > 0.0 else Vector2(1.0 - corner.x, corner.y)
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(turned.x, 0))
			tool.set_uv2(Vector2(part[0], turned.y))
			tool.add_vertex(Vector3((turned.x - 0.5) * CELL.x, turned.y * (half.y - 0.0015) * part[1] + 0.0015 * part[1], 0))
	tool.index()
	var mesh := tool.commit()
	mesh.custom_aabb = AABB(Vector3(-half.x, -half.y, -0.1), Vector3(CELL.x, CELL.y, 0.2))
	return mesh


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	_now += delta
	var apart := to_local(player.global_position)
	var near := absf(apart.y) < 2.5 and Vector2(apart.x, apart.z).length() < 26.0
	if not _moving.is_empty():
		_turn_flaps(near)
	elif _noise.playing:
		_noise.stop()
	if not near:
		return
	if not _woken:
		# It starts when somebody comes, so the first thing they see is it filling up.
		if Vector2(apart.x, apart.z).length() < NEAR and _can_be_seen():
			_until -= delta
			if _until < 1.6:
				wake()
		return
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(EVENTS.x, EVENTS.y)
		_happen()
	_clock_in -= delta
	if _clock_in <= 0.0:
		_tick()
	if _answer_in > 0.0:
		_answer_in -= delta
		if _answer_in <= 0.0:
			say(answer_to(_asked))


## False behind the elevator's shut doors.
func _can_be_seen() -> bool:
	if _elevator == null:
		for node: Node in get_tree().root.find_children("*", "Elevator", true, false):
			_elevator = node as Elevator
	return _elevator == null or not _elevator.passenger_in_cab() or _elevator.openness() > 0.35


## Fills every row from blank.
func wake(at_once := false) -> void:
	if _woken:
		return
	_woken = true
	_until = EVENTS.x
	for i: int in FLIGHTS:
		rows.append(_queue.pop_front())
	var airport := Airport.of(self)
	if airport != null and not airport.booking().is_empty():
		_put_first(airport.booking())
	for i: int in FLIGHTS:
		_write_flight(i, 0.05 * i, at_once)
	_write_cells(_clock_cells, "0340", 0.4, at_once)
	say(Airport.flights().greeting, at_once)


## What a row shows now, for tests and for anyone who asks.
func text_of(row: int) -> String:
	var text := ""
	var last: int = _starts[row + 1] if row < FLIGHTS else _clock_cells[0]
	for i: int in range(_starts[row], last):
		text += LETTERS[_showing[i]]
	return text


func is_moving() -> bool:
	return not _moving.is_empty()


## Puts words on the last line.
func say(text: String, at_once := false) -> void:
	var cells: Array[int] = []
	for i: int in LINE:
		cells.append(_starts[FLIGHTS] + i)
	_write_cells(cells, text, 0.0, at_once)


## Words from the information desk. `sent` once they have pressed Enter.
func typed(text: String, sent: bool) -> void:
	if not _woken:
		wake()
	say(text)
	if sent:
		_asked = text
		_answer_in = 2.4 + text.length() * 0.05


## The first rule with a word that was asked, or the next of the usual replies.
func answer_to(question: String) -> String:
	var asked := question.to_upper()
	for mark: String in "?!.,":
		asked = asked.replace(mark, " ")
	var list := " " + " ".join(asked.split(" ", false)) + " "
	for rule: Array in Airport.flights().answers:
		for word: String in rule[0]:
			if list.contains(" " + word + " "):
				return rule[1]
	var usual: Array = Airport.flights().usual_answers
	_fallback += 1
	return usual[(_fallback - 1) % usual.size()]


func _on_news(what: StringName, about: Dictionary) -> void:
	if not _woken:
		return
	match what:
		&"ticket":
			_put_first(Airport.of(self).booking())
			for i: int in FLIGHTS:
				_write_flight(i, 0.05 * i)
			_until = EVENTS.y
		&"arrived":
			rows[0]["remark"] = "ARRIVED"
			rows[0]["then"] = []
			_write_flight(0)
			say("BAGS FROM %s ARE AT CAROUSEL 1" % String(about.to))
		&"delay":
			for i: int in FLIGHTS:
				rows[i]["remark"] = "DELAYED"
				_write_flight(i, 0.12 * i)
		&"board":
			say(about.text)


func _put_first(ticket: Dictionary) -> void:
	for i: int in range(rows.size() - 1, -1, -1):
		if rows[i].get("yours", false):
			rows.remove_at(i)
	rows.push_front({"time": "03:40", "to": ticket.to, "flight": ticket.flight, "gate": "D4", "remark": "BOARDING", "then": [], "yours": true})
	if rows.size() > FLIGHTS:
		_queue.push_front(rows.pop_back())
	while rows.size() < FLIGHTS:
		rows.append(_queue.pop_front())


func _happen() -> void:
	var first := 1 if rows[0].get("yours", false) else 0
	if randf() < 0.36:
		var gone: Dictionary = rows.pop_at(first)
		if not gone.get("yours", false):
			_queue.append(gone)
		rows.append(_queue.pop_front())
		for i: int in range(first, FLIGHTS):
			_write_flight(i, 0.06 * (i - first))
		return
	for tried: int in 12:
		var i := randi_range(first, FLIGHTS - 1)
		var then: Array = rows[i].get("then", [])
		if not then.is_empty():
			var was: String = rows[i].remark
			rows[i]["remark"] = then.pop_front()
			then.append(was)
			_write_flight(i)
			return


## The minute turns to 3:41, thinks better of it, and goes all the way round.
func _tick() -> void:
	var last := _clock_cells[3]
	var early := LETTERS[_goal[last]] == "0"
	_write_cells([last], "1" if early else "0")
	_clock_in = 1.6 if early else 58.4


func _write_flight(row: int, wait := 0.0, at_once := false) -> void:
	var flight := rows[row]
	var values: Array[String] = [flight.time, flight.to, flight.flight, flight.gate, flight.remark]
	var cell := _starts[row]
	for field: int in FIELDS.size():
		var cells: Array[int] = []
		for i: int in FIELDS[field]:
			cells.append(cell + i)
		cell += FIELDS[field]
		_write_cells(cells, values[field], wait + field * 0.03, at_once)


func _write_cells(cells: Array[int], text: String, wait := 0.0, at_once := false) -> void:
	text = text.to_upper()
	for i: int in cells.size():
		var cell := cells[i]
		var letter := maxi(LETTERS.find(text[i]), 0) if i < text.length() else 0
		_goal[cell] = letter
		if at_once:
			_before[cell] = letter
			_showing[cell] = letter
			_show_cell(cell)
		elif letter != _showing[cell] and not cell in _moving:
			_moving.append(cell)
			_next[cell] = _now + wait + randf() * 0.09
	set_process(true)


func _turn_flaps(near: bool) -> void:
	_look.set_shader_parameter(&"now", _now)
	var done: Array[int] = []
	var fell := 0
	for cell: int in _moving:
		if _now < _next[cell]:
			continue
		if _showing[cell] == _goal[cell]:
			done.append(cell)
			continue
		_before[cell] = _showing[cell]
		_showing[cell] = (_showing[cell] + 1) % LETTERS.length()
		if not near: # Nobody sees or hears it.
			_showing[cell] = _goal[cell]
			_before[cell] = _goal[cell]
		_next[cell] += STEP
		if _next[cell] < _now:
			_next[cell] = _now + STEP * randf_range(0.9, 1.0)
		_show_cell(cell)
		fell += 1
	for cell: int in done:
		_moving.erase(cell)
	var share := clampf(_moving.size() / 160.0, 0.0, 1.0)
	if _moving.size() < 4 and fell > 0:
		sound("airport_flap", Vector3(0, 1.8, 0.2), -13.0, randf_range(0.92, 1.1))
	_noise.volume_db = lerpf(-24.0, -4.0, sqrt(share)) if _moving.size() >= 4 else -80.0
	if not _noise.playing and near:
		_noise.play(randf() * 2.0)
	if _moving.is_empty():
		_noise.stop()
		settled.emit()


func _show_cell(cell: int) -> void:
	_cells.set_instance_custom_data(cell, Color(_before[cell], _showing[cell], _now, _tint[cell]))
