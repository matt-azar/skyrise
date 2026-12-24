class_name AirportLost
extends Prop
## The Lost and Found counter. The player rings, says what they have lost, and turns
## round. When they look again it is in the tray, with a tag.

const LOST: Array = [["An umbrella", "umbrella"], ["A glove", "glove"], ["The time", "watch"], ["Nothing", "nothing"]]
const TRAY := Vector3(0.62, 1.06, 0.05)

var wanted := -1

var _station: PropStation
var _tray: Interactable
var _found: Held
var _wait := 0.0
var _slip: Node3D


func _ready() -> void:
	_station = station("Report something lost", "[1]-[4]  Fill in the form      [Esc]  Step away", Vector3(0.36, 0.2, 0.32), Vector3(-0.2, 1.13, 0.05),
			Vector3(-0.1, 1.62, 0.78), Vector3(-0.15, 1.05, 0.0))
	_station.began.connect(func() -> void:
		Captions.offer(self, LOST.map(func(thing: Array) -> String: return thing[0])))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < LOST.size():
			report(picked))
	# A pad of forms, a pen on a chain, a tray.
	box(Vector3(0.22, 0.02, 0.29), Vector3(-0.2, 1.06, 0.05), "#ece6d2 r0.85")
	for i: int in 6:
		box(Vector3(0.17, 0.0006, 0.003), Vector3(-0.2, 1.0705, -0.03 + i * 0.03), "#5a6a78")
	words("REPORT OF LOSS", 0.018, Vector3(-0.2, 1.0712, -0.065), Color("7a2f2a"), "sign").rotation.x = -PI / 2.0
	var pen := cylinder(0.004, 0.13, Vector3(-0.05, 1.056, 0.08), "#16181b r0.3")
	pen.rotation = Vector3(PI / 2.0, 0.4, 0)
	tube([Vector3(-0.03, 1.056, 0.02), Vector3(0.02, 1.053, -0.05), Vector3(0.0, 1.053, -0.12)], 0.002, AirportKit.STEEL)
	var weld := Office80Weld.new()
	weld.box(Vector3(0.46, 0.012, 0.34), TRAY + Vector3(0, -0.004, 0), AirportKit.STEEL)
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(0.46, 0.04, 0.012), TRAY + Vector3(0, 0.014, side * 0.165), AirportKit.STEEL)
		weld.box(Vector3(0.012, 0.04, 0.34), TRAY + Vector3(side * 0.225, 0.014, 0), AirportKit.STEEL)
	part(weld.done(), Vector3.ZERO)
	_slip = pivot(TRAY + Vector3(0.12, 0.006, 0.1))
	box(Vector3(0.1, 0.001, 0.06), Vector3.ZERO, "#f4b80c r0.8", _slip)
	words("FOUND", 0.02, Vector3(0, 0.0012, 0), Color("121212"), "sign", _slip).rotation.x = -PI / 2.0
	_slip.hide()
	_tray = handle("Take what was found", Vector3(0.46, 0.2, 0.34), TRAY + Vector3(0, 0.08, 0), _take)
	_tray.enabled = false


func report(which: int) -> void:
	if _station.in_use():
		_station.leave()
	sound("airport_pen", Vector3(-0.2, 1.1, 0.05), -10.0)
	if _found != null:
		Captions.say(self, "One loss at a time, please. The last one is in the tray.")
		return
	wanted = which
	_wait = 4.0
	Captions.say(self, "You fill in the form. There is nobody to give it to.")


func _process(delta: float) -> void:
	if wanted < 0:
		return
	_wait -= delta
	if _wait > 0.0 or AirportKit.watched(self, to_global(TRAY)):
		return
	_found = AirportGoods.make(LOST[wanted][1])
	wanted = -1
	add_child(_found)
	_found.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), TRAY + Vector3(-0.02, 0.004, -0.02))
	Blocks.light_from_probes(_found)
	_slip.show()
	_tray.enabled = true
	_tray.prompt = "Take the " + _found.title.to_lower()
	sound("airport_bell", Vector3(0.2, 1.1, 0), -9.0)


func _take(player: Player) -> void:
	if _found == null:
		return
	var item := _found
	_found = null
	_tray.enabled = false
	_slip.hide()
	remove_child(item)
	Hands.of(player).take(item)
	fact("airport_lost_and_found")
