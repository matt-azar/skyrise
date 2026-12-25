extends Prop
## The public stamp table: five stamps, three pads and one sheet. Whatever is
## stamped here with a folder open goes on Form 12. Otherwise it goes on the blotter.

const TOP := 0.96
const SHEET := Vector2(0.4, 0.27)
const PLACE := Vector3(0.0, 0.962, 0.13)
const MOST := 16

var _station: PropStation
var _panel: WaitingPanel
var _paper: Paper
var _stamps: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _pads: Array[Vector3] = []
var _ring: MeshInstance3D
var _picked := 0
var _ink := 0
var _busy := false
var _blotter: Array = []


class Paper extends Control:
	var marks: Array = []
	var is_form := false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("ebe3cd") if is_form else Color("9db0a0"))
		if is_form:
			draw_rect(Rect2(20, 20, size.x - 40, size.y - 40), Color(WaitingKit.INK, 0.6), false, 2.0)
			draw_string(Lettering.font("sign"), Vector2(36, 52), "FORM 12   APPROVED, DENIED, PENDING", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(WaitingKit.INK, 0.7))
		for mark: Array in marks:
			WaitingSheet.print_mark(self, int(mark[0]), WaitingSheet.INKS[int(mark[1])], Vector2(float(mark[2]) * size.x, float(mark[3]) * size.y), float(mark[4]))


func _ready() -> void:
	remember()
	_paper = Paper.new()
	_panel = WaitingPanel.make(_paper, Vector2i(900, 607), SHEET, 0.1)
	_panel.position = PLACE
	_panel.rotation.x = -PI / 2.0
	add_child(_panel)
	var tray: Array = []
	for i: int in 3:
		var x := 0.42 + (i % 2) * 0.12 if i < 2 else 0.48
		var at := Vector3(x, TOP, 0.06 if i < 2 else 0.2)
		_pads.append(at)
		tray.append([Blocks.rounded_mesh(Vector3(0.1, 0.018, 0.075), 0.004, "#2a2520 r0.4"), WaitingKit.at(at.x, at.y + 0.009, at.z)])
		tray.append([Blocks.box_mesh(Vector3(0.085, 0.004, 0.06), ["#7a2a22 r0.9", "#22386a r0.9", "#2f5230 r0.9"][i]), WaitingKit.at(at.x, at.y + 0.019, at.z)])
	tray.append([Blocks.box_mesh(Vector3(0.62, 0.05, 0.06), "waiting_laminate"), WaitingKit.at(-0.02, TOP + 0.025, -0.16)])
	part(WaitingKit.join(tray), Vector3.ZERO)
	for i: int in 5:
		var home := Vector3(-0.28 + i * 0.13, TOP + 0.05, -0.16)
		var stamp := pivot(home)
		part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.07, 0.02, 0.035), "#5a3a22 r0.5"), WaitingKit.at(0, 0.01, 0)],
			[Shapes.lathe(PackedVector2Array([Vector2(0.009, 0.02), Vector2(0.008, 0.05), Vector2(0.016, 0.075), Vector2(0.014, 0.095), Vector2(0, 0.102)]), Blocks.material("#8a3a22 r0.35"), 14), Transform3D.IDENTITY]]), Vector3.ZERO, stamp)
		_stamps.append(stamp)
		_homes.append(home)
		words(["APPROVED", "DENIED", "PENDING", "RECEIVED", "BIRD"][i], 0.014, home + Vector3(0, -0.026, 0.0315), Color("efe7d0"), "sign")
	_ring = box(Vector3(0.108, 0.003, 0.083), _pads[0] + Vector3(0, 0.002, 0), "#ffb23e r0.5 g0.8")
	_station = station("Use the stamps", "", Vector3(1.3, 0.3, 0.6), Vector3(0.05, TOP + 0.1, 0.05), Vector3(0.08, 1.72, 0.52), Vector3(0.08, TOP, 0.02))
	_station.field_of_view = 52.0
	_station.hint = "[1]-[5]  Take a stamp      [A] [D]  Ink      [Space]  Stamp      [Esc]  Step away"
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	FloorManager.when_complete(_show)


func capture() -> Variant:
	return _blotter


func restore(state: Variant) -> void:
	_blotter = state


func _has_form() -> bool:
	var bureau := WaitingBureau.of(self)
	return bureau != null and bureau.has_reached("stamps") and Hands.has(self, "waiting_folder")


func marks() -> Array:
	return WaitingBureau.of(self).memory.get_or_add("stamps", []) if _has_form() else _blotter


func _show() -> void:
	_paper.is_form = _has_form()
	_paper.marks = marks()
	_panel.redraw()
	_ring.position = _pads[_ink] + Vector3(0, 0.0015, 0)
	for i: int in _stamps.size():
		if not _busy:
			_stamps[i].position = _homes[i] + (Vector3(0, 0.03, 0.02) if i == _picked and _station.in_use() else Vector3.ZERO)


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 5:
		_picked = picked
		sound("click", _homes[picked], -16.0, 0.8)
		_show()
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		_ink = wrapi(_ink + (1 if event.is_action_pressed(&"right") else -1), 0, 3)
		sound("click", _pads[_ink], -18.0, 0.7)
		_show()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		press(_picked, _ink)


func press(which: int, ink: int) -> void:
	_busy = true
	var list := marks()
	if list.size() >= MOST:
		list.pop_front()
	var n := list.size()
	var spot := Vector2(0.24 + 0.27 * (n % 3) + randf_range(-0.03, 0.03), 0.26 + 0.24 * ((n / 3) % 3) + randf_range(-0.03, 0.03))
	var turn := randf_range(-0.16, 0.16)
	var stamp := _stamps[which]
	var pad := _pads[ink] + Vector3(0, 0.02, 0)
	var on_page := PLACE + Vector3((spot.x - 0.5) * SHEET.x, 0.0, (spot.y - 0.5) * SHEET.y)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(stamp, "position", pad + Vector3(0, 0.06, 0), 0.2)
	move.tween_property(stamp, "position", pad, 0.08)
	move.tween_callback(func() -> void: sound("rubber_stamp", pad, -14.0, 1.3))
	move.tween_property(stamp, "position", on_page + Vector3(0, 0.08, 0), 0.22)
	move.tween_property(stamp, "position", on_page, 0.06)
	move.tween_callback(func() -> void:
		sound("rubber_stamp", on_page, -4.0, randf_range(0.95, 1.05))
		list.append([which, ink, spot.x, spot.y, turn])
		_paper.marks = list
		_panel.redraw()
		var bureau := WaitingBureau.of(self)
		if bureau != null:
			bureau.changed.emit())
	move.tween_property(stamp, "position", on_page + Vector3(0, 0.08, 0), 0.15)
	move.tween_property(stamp, "position", _homes[which], 0.25)
	move.tween_callback(func() -> void:
		_busy = false
		_show())
