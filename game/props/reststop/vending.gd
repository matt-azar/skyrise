extends Prop
## Four big buttons, one quarter. The fourth can is PLAIN.

const SORTS: Array[String] = ["dusk", "aqua", "marker", "plain"]

var credit := false
var tray := ""

var _lamps: Array[MeshInstance3D] = []
var _can: Node3D
var _reach: Interactable
var _slot: Interactable
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 4:
		var at := Vector3(-0.17, 1.42 - i * 0.16, 0.40)
		var about: Dictionary = RestStopThings.KINDS[SORTS[i]]
		rounded(Vector3(0.44, 0.13, 0.03), 0.01, at, about.paint + " r0.3 g0.7")
		words(String(about.title).trim_prefix("Can of ").to_upper(), 0.032, at + Vector3(0, 0, 0.017), Color(String(about.band)), "round")
		_lamps.append(ball(0.009, at + Vector3(0.19, 0, 0.018), "#ff6a28 g3"))
		handle(String(about.title), Vector3(0.46, 0.14, 0.08), at, func(_player: Player) -> void: choose(i))
	_slot = handle("Put in a quarter", Vector3(0.18, 0.3, 0.09), Vector3(0.28, 1.2, 0.4), func(_player: Player) -> void:
		if credit:
			Captions.say(self, "The quarter is in. Choose a drink.")
		elif RestStop.of(self).pay(self):
			credit = true
			_show())
	_reach = handle("Reach in", Vector3(0.5, 0.2, 0.1), Vector3(-0.1, 0.42, 0.4), _take)
	loop("loop_freezer", Vector3(0, 0.8, 0), -20.0, 8.0).play()
	lamp(Vector3(0, 1.3, 0.9), Color("dff4f4"), 0.8, 3.0)
	_show()


func capture() -> Variant:
	return {"credit": credit, "tray": tray}


func restore(state: Variant) -> void:
	credit = bool(state.credit)
	tray = String(state.tray)
	_show()


func choose(which: int) -> void:
	sound("reststop_toggle", Vector3(-0.17, 1.3, 0.4), -8.0, 0.8)
	if _busy or not tray.is_empty():
		return
	if not credit:
		Captions.say(self, "Put in a quarter first.")
		return
	credit = false
	_busy = true
	_show()
	await get_tree().create_timer(0.7, false).timeout
	sound("reststop_can_drop", Vector3(0, 0.5, 0.2), -4.0)
	await get_tree().create_timer(0.6, false).timeout
	tray = SORTS[which]
	_busy = false
	_show()


func _take(player: Player) -> void:
	if tray.is_empty():
		Captions.say(self, "The tray is empty.")
		return
	Hands.of(player).take(RestStopThings.make(tray))
	tray = ""
	_show()


func _show() -> void:
	for lamp_: MeshInstance3D in _lamps:
		lamp_.visible = credit
	_reach.prompt = "Reach in" if tray.is_empty() else "Take the can"
	if _can != null:
		_can.queue_free()
		_can = null
	if not tray.is_empty():
		_can = pivot(Vector3(-0.1, 0.372, 0.392))
		_can.rotation.z = PI / 2.0
		part(RestStopThings.whole(tray), Vector3(0, -0.06, 0), _can)
