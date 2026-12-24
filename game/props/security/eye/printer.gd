extends Prop
## A picture printer wired to every camera at once. It chooses for itself.

const SLOT := Vector3(0, 0.3, 0.27)
const TAKES := 2.2 # Seconds for one picture.

var net: SecurityNet

var _busy := false
var _waiting: Dictionary = {}
var _sheet: Node3D
var _taking: Interactable


func _ready() -> void:
	net = SecurityNet.of(self)
	var button := cylinder(0.022, 0.016, Vector3(0.2, 0.46, 0.2), "#8c2a20 r0.4")
	button.name = "Button"
	handle("Print a picture", Vector3(0.5, 0.16, 0.3), Vector3(0, 0.5, 0.05), _print).name = "Print"
	_taking = handle("Take the picture", Vector3(0.26, 0.1, 0.24), SLOT + Vector3(0, 0.02, 0.06), _take)
	_taking.name = "Take"
	_taking.enabled = false


func _print(_player: Player) -> void:
	if _busy or _sheet != null:
		return
	var data := {}
	for attempt: int in 8:
		data = SecurityPrintout.of_camera(net, randi() % net.cameras.size())
		if not data.is_empty():
			break
	if data.is_empty():
		return
	_busy = true
	_waiting = data
	sound("printer", SLOT, -4.0)
	_sheet = SecurityPrintout.sheet(data)
	add_child(_sheet)
	_sheet.rotation.x = deg_to_rad(-78)
	_sheet.position = SLOT + Vector3(0, 0, -0.1)
	var feed := create_tween()
	feed.tween_property(_sheet, "position", SLOT + Vector3(0, -0.012, 0.075), TAKES)
	await feed.finished
	_taking.enabled = true
	_busy = false


func _take(player: Player) -> void:
	_sheet.queue_free()
	_sheet = null
	_taking.enabled = false
	sound("security_watch_paper", SLOT, -4.0)
	Hands.of(player).take(SecurityPrintout.from_data(_waiting))
