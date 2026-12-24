class_name AirportCheckin
extends Prop
## The check-in desk: a printer that sells the only four tickets there are, and a
## scale in the floor beside it. The scale weighs luggage. It has never weighed a passenger.

const SCALE := Vector3(0.95, 0.0, 0.55)

var _station: PropStation
var _readout: Label3D
var _pass: AirportPass
var _printed: Interactable
var _paper: Node3D
var _tray: Interactable
var _send: Interactable
var _case: AirportCase
var _said_nobody := false
var _shown := 0.0
var _busy := false


func _ready() -> void:
	_station = station("Check in", "[1]-[4]  Choose a flight      [Esc]  Step away", Vector3(0.5, 0.45, 0.35), Vector3(-0.5, 1.22, 0.08),
			Vector3(-0.5, 1.6, 0.92), Vector3(-0.5, 1.2, 0.0))
	_station.began.connect(_ask)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < (Airport.flights().tickets as Array).size():
			print_pass(picked))
	# A terminal with a slot under it.
	var weld := Office80Weld.new()
	weld.box(Vector3(0.44, 0.34, 0.26), Vector3(-0.5, 1.27, 0.0), "#b9b4a4 r0.6", Vector3.ZERO, 0.03)
	weld.box(Vector3(0.34, 0.24, 0.01), Vector3(-0.5, 1.29, 0.129), "#10201a r0.2")
	weld.box(Vector3(0.4, 0.09, 0.3), Vector3(-0.5, 1.09, 0.03), "#a9a494 r0.6", Vector3.ZERO, 0.01)
	weld.box(Vector3(0.26, 0.012, 0.01), Vector3(-0.5, 1.09, 0.181), "#0c0c0c")
	part(weld.done(), Vector3.ZERO)
	var screen := words("ORDINARY AIR LINES\n\nWHERE TO?\n", 0.036, Vector3(-0.5, 1.29, 0.136), Color("7fe0a0"), "terminal")
	screen.name = "Screen"
	_paper = pivot(Vector3(-0.5, 1.093, 0.19))
	box(Vector3(0.2, 0.001, 0.09), Vector3(0, 0, 0.04), "#efeadb r0.8", _paper)
	box(Vector3(0.2, 0.0012, 0.012), Vector3(0, 0, 0.075), "#7a2f2a r0.8", _paper)
	_paper.hide()
	_printed = handle("Take the boarding pass", Vector3(0.3, 0.1, 0.16), Vector3(-0.5, 1.09, 0.25), _take)
	_printed.enabled = false
	# The scale, with its dial on the counter.
	cylinder(0.02, 0.3, Vector3(0.6, 1.2, 0.05), AirportKit.STEEL)
	rounded(Vector3(0.3, 0.13, 0.05), 0.012, Vector3(0.6, 1.38, 0.05), "#1a1b1d r0.5")
	_readout = words("0.0", 0.085, Vector3(0.6, 1.38, 0.0775), Color("ff5a35"), "terminal")
	_tray = handle("Read the scale", Vector3(0.75, 0.5, 0.6), SCALE + Vector3(0, 0.34, 0.0), _weigh)
	_send = handle("Send it down", Vector3(0.16, 0.16, 0.1), Vector3(0.95, 1.09, 0.2), _send_down)
	cylinder(0.03, 0.03, Vector3(0.95, 1.075, 0.17), "#2f8a4c r0.35 g0.5")
	_send.enabled = false


func _ask() -> void:
	var places: Array = []
	for ticket: Dictionary in Airport.flights().tickets:
		places.append(ticket.name)
	Captions.offer(self, places)


func print_pass(which: int) -> void:
	if _busy:
		return
	_busy = true
	if _station.in_use():
		_station.leave()
	var airport := Airport.of(self)
	if airport != null:
		airport.book(which)
	_pass = AirportPass.new((Airport.flights().tickets as Array)[which])
	sound("airport_printer", _paper.position, -5.0)
	_paper.position.z = 0.09
	_paper.show()
	var feed := create_tween()
	feed.tween_property(_paper, "position:z", 0.19, 1.3)
	feed.tween_callback(func() -> void:
		_busy = false
		_printed.enabled = true
		(get_node(^"Screen") as Label3D).text = "ORDINARY AIR LINES\n\nGATE D4\nNOW BOARDING"
		Captions.say(self, "Gate D4. Boarding now, and for the foreseeable future."))


func _take(player: Player) -> void:
	_paper.hide()
	_printed.enabled = false
	(get_node(^"Screen") as Label3D).text = "ORDINARY AIR LINES\n\nWHERE TO?\n"
	sound("airport_paper", _paper.position, -8.0)
	Hands.of(player).take(_pass)
	_pass = null


func _exit_tree() -> void:
	if _pass != null and _pass.get_parent() == null:
		_pass.queue_free()


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null or player.global_position.distance_to(global_position) > 7.0:
		return
	var kilos := 0.0
	var at := to_local(player.global_position)
	var on_it := absf(at.x - SCALE.x) < 0.42 and absf(at.z - SCALE.z - 0.35) < 0.5 and absf(at.y) < 0.5
	if _case != null:
		kilos = _case.data.kg
	elif on_it and Hands.has(self, "airport_case"):
		kilos = Hands.of(player).item.data.kg
	_shown = lerpf(_shown, kilos, 1.0 - exp(-5.0 * delta))
	var text := "%.1f" % (_shown if absf(_shown - kilos) > 0.05 else kilos)
	if _readout.text != text:
		_readout.text = text
	if on_it and _case == null and Hands.of(player).item == null and not _said_nobody:
		_said_nobody = true
		Captions.say(self, "You are standing on the scale. It reads 0.0.")
	_send.enabled = _case != null
	_tray.enabled = not on_it or _case != null or Hands.has(self, "airport_case")
	_tray.prompt = "Lift it off" if _case != null else "Put it on the scale" if Hands.has(self, "airport_case") else "Read the scale"


func _weigh(player: Player) -> void:
	var hands := Hands.of(player)
	if _case != null:
		var case := _case
		_case = null
		remove_child(case)
		hands.take(case)
		sound("airport_case_lift", SCALE, -6.0)
	elif hands.item is AirportCase:
		_case = hands.give() as AirportCase
		add_child(_case)
		_case.transform = Transform3D(Basis.IDENTITY, SCALE + Vector3(0, 0.09, 0))
		Blocks.light_from_probes(_case)
		sound("airport_case_down", SCALE, -5.0)
	else:
		Captions.say(self, "0.0. Passengers are not itemized.")


## The scale's own belt takes it through the wall, and carousel 1 brings it out.
func _send_down(_player: Player) -> void:
	if _case == null:
		return
	var case := _case
	_case = null
	sound("airport_button", _send.position, -6.0)
	sound("airport_carousel_start", SCALE, -12.0, 1.4)
	var go := create_tween()
	go.tween_property(case, "position:z", SCALE.z - 1.35, 2.4)
	go.tween_callback(func() -> void:
		remove_child(case)
		for node: Node in get_tree().get_nodes_in_group(&"airport_carousel"):
			var carousel := node as AirportCarousel
			if carousel.number == 1:
				carousel.send(case)
				Captions.say(self, "It goes down. Carousel 1.")
				return
		case.queue_free())
