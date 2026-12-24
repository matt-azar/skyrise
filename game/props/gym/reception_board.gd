class_name GymRecordBoard
extends Prop
## Every record of the club on split flaps, with the player's own best beside it.
##
## It changes when the player comes near after a new result. Whoever beats the
## name on the board takes its place. Once, while nobody looks, Ivy takes a row back.

const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:-'/&"
const PARTS: Array[int] = [22, 9, 7, 7] ## Letters for the title, holder, mark and own best.
const COLUMNS := 45
const CELL := Vector2(0.079, 0.122)
const LEFT := -1.83
const GAP := 0.045 # Between the parts.
const FIRST_ROW := 1.72
const STEP := 0.055 # Seconds for one flap to fall.
const MOST_FLIPS := 16
const NEAR := 9.0
const HER_PATIENCE := 40.0 # Seconds the player's name has to have stood there.
const STRIPES: Dictionary[String, String] = {"swim": GymClub.COBALT, "free": GymClub.ORANGE, "bask": GymClub.ORANGE, "trac": GymClub.YELLOW, "row_": GymClub.YELLOW,
	"benc": GymClub.YELLOW, "clim": GymClub.SKY, "tram": GymClub.SKY, "spee": GymClub.WHITE, "bag_": GymClub.WHITE, "saun": GymClub.GREEN}

## What the flaps show, a line for each record.
var shown: Array = []
## The marks Ivy has taken back, by record.
var hers: Dictionary = {}

var _flaps: MultiMesh
var _now := PackedInt32Array()
var _turns: Array[PackedInt32Array] = [] # Letters still to fall for each flap.
var _wait := PackedFloat32Array()
var _tints := PackedInt32Array()
var _stood := 0.0


func _ready() -> void:
	remember()
	var heads := BowlingAssembly.new()
	heads.text("CLUB RECORDS", 0.17, Vector3(-0.95, 2.215, 0.0815), GymClub.WHITE, "round")
	heads.text("Beat one and it is yours", 0.085, Vector3(1.2, 2.2, 0.0815), GymClub.YELLOW, "bold")
	var start := 0
	for i: int in 4:
		var middle := (_place(0, start).x + _place(0, start + PARTS[i] - 1).x) / 2.0
		heads.text(["EVENT", "HELD BY", "MARK", "YOUR BEST"][i], 0.066, Vector3(middle, FIRST_ROW + 0.098, 0.0875), GymClub.YELLOW if i == 3 else GymClub.WHITE, "bold")
		start += PARTS[i]
	var ids := GymClub.records().keys()
	for row: int in ids.size():
		heads.box(Vector3(0.03, CELL.y - 0.02, 0.006), Vector3(LEFT - 0.045, _place(row, 0).y, 0.088), STRIPES.get(String(ids[row]).left(4), GymClub.WHITE))
	part(heads.build(), Vector3.ZERO)
	_build_flaps(ids.size())
	for row: int in ids.size():
		shown.append(line_for(ids[row]))
	_set_all()
	var look := station("Read the board", "[Esc]  Step back", Vector3(3.9, 1.75, 0.05), Vector3(0, 1.0, 0.09), Vector3(0, 1.0, 1.9), Vector3(0, 0.98, 0))
	look.field_of_view = 62.0
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_check)
	add_child(timer)
	add_to_group(GymClub.LISTENERS)
	set_process(false)


func capture() -> Variant:
	return {"shown": shown, "hers": hers}


func restore(state: Variant) -> void:
	hers = (state.hers as Dictionary).duplicate()
	var rows: Array = state.shown
	if rows.size() == shown.size(): # Old saves may have fewer records.
		shown = rows.duplicate()
		_set_all()


func heard(what: StringName, _details: Dictionary) -> void:
	if what == &"record":
		_stood = 0.0
		_check()


## The mark to beat for a record: the one it came with, or the one Ivy set since.
func mark(id: String) -> float:
	return float(hers.get(id, GymClub.records()[id].mark))


func is_yours(id: String) -> bool:
	var best := GymClub.best(id)
	return not is_nan(best) and GymClub.beats(id, best, mark(id))


func line_for(id: String) -> String:
	var facts: Dictionary = GymClub.records()[id]
	var yours := is_yours(id)
	var best := GymClub.best(id)
	var holder := "YOU" if yours else ("IVY" if hers.has(id) else String(facts.holder))
	return String(facts.title).to_upper().left(PARTS[0]).rpad(PARTS[0]) + holder.left(PARTS[1]).rpad(PARTS[1]) \
			+ _short(id, best if yours else mark(id)).lpad(PARTS[2]) + ("" if is_nan(best) else _short(id, best)).lpad(PARTS[3])


func is_turning() -> bool:
	return is_processing()


## Ivy beats one of the player's records by the least there is.
func take_back() -> bool:
	for row: int in shown.size():
		var id: String = GymClub.records().keys()[row]
		if is_yours(id) and id != "swim_lengths": # She always stops one short of the mile.
			var step := 0.1 if GymClub.records()[id].unit == "time" else 1.0
			hers[id] = GymClub.best(id) + (-step if GymClub.records()[id].get("least", false) else step)
			_change(row)
			return true
	return false


func _short(id: String, value: float) -> String:
	return GymClub.written(id, value).to_upper().left(PARTS[2])


func _check() -> void:
	var away := GymReception.distance(self)
	if away > NEAR * 2.0:
		return
	if away < NEAR and not is_turning():
		var ids := GymClub.records().keys()
		for row: int in ids.size():
			if line_for(ids[row]) != shown[row]:
				_change(row)
	if hers.is_empty() and not is_turning():
		_stood += 0.5
		if _stood > HER_PATIENCE and not GymReception.is_watched(self, Vector3(0, 1.0, 0.1)):
			take_back()


# --- The flaps


func _place(row: int, column: int) -> Vector3:
	var x := LEFT + (column + 0.5) * CELL.x
	var sum := 0
	for size: int in PARTS:
		sum += size
		if column >= sum:
			x += GAP
	return Vector3(x, FIRST_ROW - row * (CELL.y + 0.007), 0.088)


func _build_flaps(rows: int) -> void:
	var quad := QuadMesh.new()
	quad.size = CELL
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/gym/reception_board.gdshader")
	paint.set_shader_parameter(&"letters", load("res://art/textures/gym_reception/flaps.png"))
	paint.set_shader_parameter(&"tints", PackedColorArray([Color("f1ece0"), Color("f2b632"), Color("8cc4ea"), Color("ff7a4a")]))
	quad.material = paint
	_flaps = MultiMesh.new()
	_flaps.transform_format = MultiMesh.TRANSFORM_3D
	_flaps.use_custom_data = true
	_flaps.mesh = quad
	_flaps.instance_count = rows * COLUMNS
	for i: int in _flaps.instance_count:
		_flaps.set_instance_transform(i, Transform3D(Basis.IDENTITY, _place(i / COLUMNS, i % COLUMNS)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _flaps
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_now.resize(_flaps.instance_count)
	_wait.resize(_flaps.instance_count)
	_tints.resize(_flaps.instance_count)
	_turns.resize(_flaps.instance_count)


static func _letter(line: String, column: int) -> int:
	return maxi(LETTERS.find(line[column]), 0)


func _tint(line: String, column: int) -> int:
	if column >= PARTS[0] + PARTS[1] + PARTS[2]:
		return 1
	if column >= PARTS[0] and line.substr(PARTS[0], PARTS[1]).strip_edges() == "YOU":
		return 1
	return 2 if column >= PARTS[0] and column < PARTS[0] + PARTS[1] else 0


func _set_all() -> void:
	for i: int in _now.size():
		var line: String = shown[i / COLUMNS]
		_now[i] = _letter(line, i % COLUMNS)
		_tints[i] = _tint(line, i % COLUMNS)
		_turns[i] = PackedInt32Array()
		_flaps.set_instance_custom_data(i, Color(_now[i], _now[i], 0.0, _tints[i]))


func _change(row: int) -> void:
	shown[row] = line_for(GymClub.records().keys()[row])
	for column: int in COLUMNS:
		var i := row * COLUMNS + column
		var wanted := _letter(shown[row], column)
		_tints[i] = _tint(shown[row], column)
		if wanted == _now[i]:
			_flaps.set_instance_custom_data(i, Color(wanted, wanted, 0.0, _tints[i]))
			continue
		# Real flaps only fall forward, through every letter between.
		var way := posmod(wanted - _now[i], LETTERS.length())
		var turns := PackedInt32Array()
		for step: int in mini(way, MOST_FLIPS):
			turns.append(posmod(wanted - mini(way, MOST_FLIPS) + step + 1, LETTERS.length()))
		_turns[i] = turns
		_wait[i] = -(column % 9) * 0.02
	sound("gym_reception_flaps", Vector3(0, 1.0, 0.1), -4.0, randf_range(0.97, 1.03))
	set_process(true)


func _process(delta: float) -> void:
	var busy := false
	for i: int in _now.size():
		if _turns[i].is_empty():
			continue
		busy = true
		_wait[i] += minf(delta, 0.1) / STEP
		while _wait[i] >= 1.0 and not _turns[i].is_empty():
			_wait[i] -= 1.0
			_now[i] = _turns[i][0]
			_turns[i].remove_at(0)
		var next := _turns[i][0] if not _turns[i].is_empty() else _now[i]
		_flaps.set_instance_custom_data(i, Color(_now[i], next, clampf(_wait[i], 0.0, 1.0) if next != _now[i] else 0.0, _tints[i]))
	if not busy:
		set_process(false)
