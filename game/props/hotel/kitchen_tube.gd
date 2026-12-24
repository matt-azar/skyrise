extends Prop
## A speaking tube from the floors above. Listen and somebody orders something.

const LINES := 6

var heard := 0

var _voice: Voice
var _plug: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, Vector3(0, 0, 0.12), -2.0)
	_plug = pivot(Vector3(0, 0, 0.145))
	var stopper := lathe([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.03, 0.02), Vector2(0.012, 0.03), Vector2(0.012, 0.05), Vector2(0, 0.052)], Vector3.ZERO, "hotel_walnut", _plug)
	stopper.rotation.x = PI / 2.0
	handle("Listen at the speaking tube", Vector3(0.22, 0.24, 0.24), Vector3(0, 0, 0.1), func(_player: Player) -> void: _listen())


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = int(state)


func _listen() -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_hatch", Vector3(0, 0, 0.1), -14.0, 1.5)
	var pull := create_tween()
	pull.tween_property(_plug, "position", Vector3(0.0, -0.13, 0.12), 0.25)
	_voice.speak("hotel_kitchen/tube_%d" % (heard % LINES + 1))
	var services := get_tree().get_nodes_in_group(HotelService.GROUP)
	var orders: Array = [["2404", "eggs", "coffee"], ["2505", "", ""], ["2401", "cake", "tea"], ["2406", "", ""], ["2506", "soup", "tea"], ["2504", "", ""]]
	var wanted: Array = orders[heard % LINES]
	if not services.is_empty() and not String(wanted[1]).is_empty():
		(services[0] as HotelService).order(wanted[0], wanted[1], wanted[2], "By the tube.")
	heard += 1
	await get_tree().create_timer(5.5, false).timeout
	create_tween().tween_property(_plug, "position", Vector3(0, 0, 0.145), 0.25)
	_busy = false
