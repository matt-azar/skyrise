class_name AirportGateDesk
extends Prop
## A gate agent's podium, with a microphone that reaches the whole building. At D4 it
## also has the reader that takes a boarding pass and opens the bridge.

const CALLS: Array = [
	["Page the owner of the grey suitcase", "page_grey"],
	["Announce a short delay", "page_delay"],
	["Call for a passenger named Ordinary", "page_ordinary"],
	["Say nothing", "page_nothing"],
]

@export var gate := "D1"
@export var reader := false

var _station: PropStation
var _light: MeshInstance3D
var _busy := false


func _ready() -> void:
	_station = station("Use the microphone", "[1]-[4]  Make an announcement      [Esc]  Step away", Vector3(0.3, 0.42, 0.3), Vector3(-0.22, 1.28, -0.05),
			Vector3(0.0, 1.62, 0.75), Vector3(-0.04, 1.18, -0.1))
	_station.began.connect(func() -> void:
		Captions.offer(self, CALLS.map(func(call: Array) -> String: return call[0])))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < CALLS.size():
			speak(picked))
	tube([Vector3(-0.22, 1.08, -0.1), Vector3(-0.22, 1.22, -0.1), Vector3(-0.21, 1.32, -0.07), Vector3(-0.2, 1.37, 0.0)], 0.006, AirportKit.STEEL)
	ball(0.02, Vector3(-0.2, 1.375, 0.01), "#141414 r0.9")
	cylinder(0.05, 0.02, Vector3(-0.22, 1.085, -0.1), AirportKit.DARK)
	if reader:
		rounded(Vector3(0.19, 0.11, 0.17), 0.012, Vector3(0.27, 1.13, 0.0), "#2a2c2e r0.5")
		box(Vector3(0.15, 0.006, 0.012), Vector3(0.27, 1.186, 0.02), "#050505")
		_light = rounded(Vector3(0.05, 0.014, 0.02), 0.004, Vector3(0.27, 1.187, -0.05), "#a3302b g0.9")
		handle("Scan a boarding pass", Vector3(0.24, 0.2, 0.22), Vector3(0.27, 1.16, 0.0), _scan)


func speak(which: int) -> void:
	var airport := Airport.of(self)
	if _busy or airport == null or airport.is_announcing():
		return
	_busy = true
	if _station.in_use():
		_station.leave()
	sound("airport_button", Vector3(-0.22, 1.1, 0), -10.0)
	airport.announce(CALLS[which][1])
	await get_tree().create_timer(4.0, false).timeout
	if not is_inside_tree():
		return
	_busy = false
	match which:
		0:
			await get_tree().create_timer(9.0, false).timeout
			if is_inside_tree():
				airport.news.emit(&"page", {"line": "phone_paged"})
		1:
			airport.news.emit(&"delay", {})
		2:
			await get_tree().create_timer(7.0, false).timeout
			if is_inside_tree():
				airport.news.emit(&"board", {"text": "MR. ORDINARY: YOU ARE WANTED AT EVERY GATE"})


func _scan(player: Player) -> void:
	if not Hands.has(self, "airport_pass"):
		sound("airport_locked", Vector3(0.27, 1.15, 0), -8.0)
		Captions.say(self, "No pass. They are printed at check-in, by the stairs.")
		return
	sound("airport_scan", Vector3(0.27, 1.15, 0), -5.0)
	_light.set_surface_override_material(0, Blocks.material("#2f8a4c g2"))
	get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
		if is_instance_valid(_light):
			_light.set_surface_override_material(0, null))
	var pass_card := Hands.of(player).item as AirportPass
	var airport := Airport.of(self)
	if airport != null and pass_card != null:
		airport.memory["boarding"] = pass_card.ticket
	Captions.say(self, "Thank you. Straight ahead, please.")
	for node: Node in get_tree().get_nodes_in_group(&"airport_bridge"):
		(node as AirportBridge).unlock()
