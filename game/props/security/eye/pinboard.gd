extends Prop
## A cork board for the prints made at the watch desk. It keeps the last twelve.

const COLUMNS := 6
const ROWS := 2
const APART := Vector2(0.4, 0.42)
const MIDDLE := Vector3(0, 1.55, 0.045)

var _pins: Array[Dictionary] = []
var _sheets: Node3D
var _board: Interactable


func _ready() -> void:
	remember()
	_board = handle("Pin the print", Vector3(2.5, 1.1, 0.08), MIDDLE, _use)
	_show()


func _process(_delta: float) -> void:
	var holding := Hands.has(self, "security_printout")
	_board.enabled = holding or not _pins.is_empty()
	_board.prompt = "Pin the print" if holding else "Take the last print"


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"security_printout":
		var held := hands.give()
		_pins.append(held.data)
		held.queue_free()
		if _pins.size() > COLUMNS * ROWS:
			_pins.pop_front()
		sound("security_watch_hook", MIDDLE, -6.0)
	elif not _pins.is_empty():
		hands.take(SecurityPrintout.from_data(_pins.pop_back()))
		sound("security_watch_paper", MIDDLE, -4.0)
	_show()


func _show() -> void:
	if _sheets != null:
		_sheets.queue_free()
	_sheets = pivot(MIDDLE)
	for i: int in _pins.size():
		var sheet := SecurityPrintout.sheet(_pins[i])
		var at := Vector2(i % COLUMNS - (COLUMNS - 1) / 2.0, (ROWS - 1) / 2.0 - i / COLUMNS) * APART
		sheet.scale = Vector3.ONE * 1.75
		sheet.position = Vector3(at.x, at.y, 0.004)
		sheet.rotation.z = (fmod(i * 0.618, 1.0) - 0.5) * 0.12
		_sheets.add_child(sheet)
		ball(0.009, sheet.position + Vector3(0, 0.115, 0.008), "#b8402c r0.35", _sheets)


func capture() -> Dictionary:
	return {"pins": _pins.duplicate()}


func restore(state: Dictionary) -> void:
	_pins.assign(state.get("pins", []))
	_show()
