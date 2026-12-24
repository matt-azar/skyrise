extends Prop
## The departures board: painted slats on a roll, moved by a crank. The first line
## is the only train. All the others are stops of the elevator.

const ROWS := 7

var first := 0

var _rows: Array[Array] = []
var _crank: Node3D
var _lines: Array[Array] = []
var _busy := false


func _ready() -> void:
	remember()
	_lines.append(["12:07", "Harbor End", "Track 1"])
	for stop: Dictionary in Building.stops():
		var level := int(stop.level)
		_lines.append(["when called", Visited.name_of(stop), "Level %s" % stop.label])
		if level == 80:
			break
	_lines.append(["", "The roof", "By the stairs"])
	words("DEPARTURES", 0.13, Vector3(0, 0.98, 0.075), Color("e2cf9c"), "serif_bold")
	for i: int in ROWS:
		var y := 0.7 - i * 0.2
		var slat := pivot(Vector3(0, y, 0.062))
		box(Vector3(2.7, 0.17, 0.012), Vector3.ZERO, "#171d22 r0.45", slat)
		var row: Array[Label3D] = []
		for column: Array in [[-1.28, HORIZONTAL_ALIGNMENT_LEFT], [-0.62, HORIZONTAL_ALIGNMENT_LEFT], [1.28, HORIZONTAL_ALIGNMENT_RIGHT]]:
			var label := words("", 0.085, Vector3(column[0], 0, 0.008), Color("efe2bc"), "serif", slat)
			label.horizontal_alignment = column[1]
			row.append(label)
		_rows.append([slat, row])
	_crank = pivot(Vector3(1.52, -0.5, 0.06))
	cylinder(0.02, 0.06, Vector3.ZERO, "brass", _crank).rotation.x = PI / 2.0
	box(Vector3(0.02, 0.16, 0.012), Vector3(0, 0.07, 0.03), "brass", _crank)
	cylinder(0.018, 0.07, Vector3(0, 0.14, 0.06), "#14110f r0.4", _crank).rotation.x = PI / 2.0
	handle("Turn the board", Vector3(0.3, 0.5, 0.26), Vector3(1.52, -0.45, 0.1), func(_player: Player) -> void: turn())
	_write()


func capture() -> Variant:
	return first


func restore(state: Variant) -> void:
	first = int(state)
	_write()


func turn() -> void:
	if _busy:
		return
	_busy = true
	first = (first + ROWS) % _lines.size()
	create_tween().tween_property(_crank, ^"rotation:z", _crank.rotation.z - TAU, 0.7)
	for i: int in ROWS:
		var slat := _rows[i][0] as Node3D
		var flip := create_tween()
		flip.tween_property(slat, ^"rotation:x", PI / 2.0, 0.06)
		await flip.finished
		sound("subway_flap", slat.position, -9.0, randf_range(0.9, 1.1))
		_write_row(i)
		create_tween().tween_property(slat, ^"rotation:x", 0.0, 0.08)
	_busy = false
	fact("subway_departures")


func _write() -> void:
	for i: int in ROWS:
		_write_row(i)


func _write_row(i: int) -> void:
	var line: Array = _lines[(first + i) % _lines.size()]
	for k: int in 3:
		var label := (_rows[i][1] as Array)[k] as Label3D
		label.text = line[k]
		label.pixel_size = 0.085 / 64.0 * (0.78 if String(line[k]).length() > 24 else 1.0)
