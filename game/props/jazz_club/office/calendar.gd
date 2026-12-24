class_name LullOfficeCalendar
extends Prop
## A calendar for 1947, with its Tuesdays ringed. It turns over, a month at a time.

const MONTHS: Array[String] = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
const LONG: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const STARTS := 3 # January 1, 1947 was a Wednesday. Sunday is 0.
const SAYINGS: Array[String] = ["Count what you have.", "Short month. Same rent.", "In like a lion. Check its hat.", "Rain, indoors and out.", "Leave the door on the latch.", "Order ice. Order more ice.", "Too hot for brass.", "Everybody is away. House full.", "New reeds.", "The clocks go back. Ours won't.", "Give thanks. Get receipts.", "One more for the road, on the house."]

var month := 5

var _page: Node3D
var _title: Label3D
var _saying: Label3D
var _days: Array[Label3D] = []
var _rings: MultiMeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_page = pivot(Vector3(0, 0.205, 0.0115))
	box(Vector3(0.31, 0.43, 0.0015), Vector3(0, -0.215, 0), "#efe6cc r0.85", _page)
	words("1947", 0.03, Vector3(0.115, -0.035, 0.0015), Color("7a2a22"), "deco", _page)
	_title = words("", 0.036, Vector3(-0.14, -0.035, 0.0015), Color("18203f"), "deco", _page)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box(Vector3(0.28, 0.0012, 0.0004), Vector3(0, -0.062, 0.001), "#18203f r0.8", _page)
	for i: int in 7:
		words("SMTWTFS"[i], 0.015, Vector3(-0.123 + i * 0.041, -0.08, 0.0015), Color("7a2a22"), "sign", _page)
	for i: int in 42:
		_days.append(words("", 0.021, _cell(i) + Vector3(0, 0, 0.0015), Color("26241f"), "serif", _page))
	_saying = words("", 0.017, Vector3(0, -0.395, 0.0015), Color("25356b"), "hand", _page)
	var ring := PackedVector3Array()
	for i: int in 15:
		ring.append(Vector3(cos(TAU * i / 13.0) * (0.0165 + 0.0004 * i), sin(TAU * i / 13.0) * 0.0145, 0))
	_rings = MultiMeshInstance3D.new()
	_rings.multimesh = MultiMesh.new()
	_rings.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_rings.multimesh.mesh = Shapes.tube(ring, 0.0008, Blocks.material("#b02a20 r0.9"), 4)
	_rings.multimesh.instance_count = 6
	_page.add_child(_rings)
	handle("Turn the month", Vector3(0.34, 0.5, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void: turn())
	_show()


func _cell(i: int) -> Vector3:
	return Vector3(-0.123 + (i % 7) * 0.041, -0.114 - (i / 7) * 0.0455, 0)


func _show() -> void:
	var first := STARTS
	for i: int in month:
		first += LONG[i]
	first %= 7
	_title.text = MONTHS[month]
	_saying.text = SAYINGS[month]
	var ringed := 0
	for i: int in 42:
		var day := i - first + 1
		_days[i].text = str(day) if day >= 1 and day <= LONG[month] else ""
		if i % 7 == 2 and not _days[i].text.is_empty():
			_rings.multimesh.set_instance_transform(ringed, Transform3D(Basis(Vector3.BACK, i * 0.7), _cell(i) + Vector3(0, 0, 0.0014)))
			ringed += 1
	_rings.multimesh.visible_instance_count = ringed


func turn() -> void:
	if _busy:
		return
	_busy = true
	sound("page", Vector3.ZERO, -6.0, 0.9)
	var flip := create_tween().set_trans(Tween.TRANS_SINE)
	flip.tween_property(_page, ^"rotation:x", -1.5, 0.22)
	flip.tween_callback(func() -> void:
		month = (month + 1) % 12
		_show())
	flip.tween_property(_page, ^"rotation:x", 0.0, 0.25)
	flip.tween_callback(func() -> void: _busy = false)


func capture() -> Variant:
	return month


func restore(state: Variant) -> void:
	month = clampi(int(state), 0, 11)
	_show()
