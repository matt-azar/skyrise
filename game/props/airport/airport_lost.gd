class_name AirportLost
extends Prop
## The Lost and Found counter. The player fills in a form for what they have lost. Once
## they have looked away it is in the tray, with a slip.

const LOST: Array = [["An umbrella", "umbrella"], ["A glove", "glove"], ["A watch", "watch"], ["A parcel", "parcel"]]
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
	part(AirportKit.mesh("desks/desk_things", "lost"), Vector3.ZERO)
	words("REPORT OF LOSS", 0.018, Vector3(-0.2, 1.0692, -0.062), Color("7a2f2a"), "sign").rotation.x = -PI / 2.0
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
		Captions.say(self, "There is already something in the tray.")
		return
	wanted = which
	_wait = 4.0
	Captions.say(self, "The form says: Items that have been found are put in the tray.")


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
