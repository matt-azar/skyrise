class_name LabSignalsPrinter
extends Prop
## The line printer. It prints whatever the computer sends, line by line, on striped
## paper that can be torn off, read and carried away.

const PER_SECOND := 9.0
const PAPER := Vector2(0.36, 0.42)
const ROWS := 46
const COLUMNS := 66

var _net: LabSignals
var _queue: Array = [] # Lines still to print
var _lines: Array = []
var _title := ""
var _sheet: NewsSheet
var _tear: Interactable
var _run: AudioStreamPlayer3D
var _wait := 0.0
var _lens: MeshInstance3D


func _ready() -> void:
	remember()
	part(LabSignalsKit.panel("printer"), Vector3(0, 1.0, 0.3465))
	_lens = ball(0.011, Vector3(0.46, 1.0, 0.347), LabSignalsKit.DARK)
	_sheet = NewsSheet.make({"lines": _lines, "columns": COLUMNS, "rows": ROWS, "size": [PAPER.x, PAPER.y], "paper": "#ece6d2", "style": "wire"})
	_sheet.position = Vector3(0, 1.13, 0.12)
	_sheet.rotation.x = -0.5
	add_child(_sheet)
	_run = loop("loop_lab_signals_printer", Vector3(0, 1.0, 0), -6.0, 12.0)
	_tear = handle("Tear off the page", Vector3(0.6, 0.45, 0.36), Vector3(0, 1.3, 0.05), tear)
	_tear.name = "Tear"
	set_process(false)
	_show()
	FloorManager.when_complete(func() -> void:
		_net = LabSignals.of(self)
		if _net != null:
			_net.printed.connect(print_page))


func print_page(lines: Array, title: String) -> void:
	if not _lines.is_empty() and not _title.is_empty(): # The last page folds away behind.
		_lines.clear()
	finish_now()
	_lines.clear()
	_title = title
	for line: Variant in lines:
		_queue.append(String(line).left(COLUMNS))
	if _queue.size() > ROWS - 2:
		_queue = _queue.slice(0, ROWS - 2)
	_run.play()
	LabSignalsKit.paint(_lens, "#ffb347 g2")
	_show()
	set_process(true)


func is_printing() -> bool:
	return not _queue.is_empty()


func finish_now() -> void:
	_lines.append_array(_queue)
	_queue.clear()


func _process(delta: float) -> void:
	_wait += delta * PER_SECOND
	var fresh := false
	while _wait >= 1.0 and not _queue.is_empty():
		_wait -= 1.0
		_lines.append(_queue.pop_front())
		fresh = true
	if fresh:
		_show()
	if _queue.is_empty():
		_run.stop()
		LabSignalsKit.paint(_lens, LabSignalsKit.DARK)
		set_process(false)


## The paper climbs as it is printed on.
func _show() -> void:
	_sheet.page["lines"] = _lines
	_sheet.reveal(clampf((_lines.size() + 5.0) / ROWS, 0.12, 1.0))
	_sheet.redraw()
	var some := not _lines.is_empty()
	_tear.enabled = some
	_tear.collision_layer = Interactable.LAYER if some else 0


func tear(player: Player) -> void:
	finish_now()
	if _lines.is_empty():
		return
	sound("lab_signals_tear", Vector3(0, 1.15, 0.1), -4.0)
	var page := {"lines": _lines.duplicate(), "columns": COLUMNS, "rows": ROWS, "size": [0.34, 0.4], "paper": "#ece6d2", "style": "wire"}
	Hands.of(player).take(NewsSheet.held(page, _title if not _title.is_empty() else "Printout"))
	_lines.clear()
	_show()


func capture() -> Variant:
	return {"lines": _lines + _queue, "title": _title}


func restore(state: Variant) -> void:
	_queue.clear()
	_lines.clear()
	_lines.append_array(state.get("lines", []))
	_title = String(state.get("title", ""))
	_show()
