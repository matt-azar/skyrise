extends TestSuite
## The manager's office, the coat check and the upper promenade. Each prop is
## built by itself, without the floor around it.

var player: Player


func _enter() -> void:
	player = (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	await get_tree().process_frame


## A prop as the floor generator builds it, solid parts and all.
func _build(kind: String) -> Prop:
	var props: Dictionary = Building.read_json("res://data/props/theater_office.json").props
	var made := FloorGenerator.new()._build_prop(kind, props[kind]) as Prop
	add_child(made)
	return made


func _dial(safe: ManagerSafe, to: int, way: int) -> void:
	safe.tick(way)
	while safe.number != to:
		safe.tick(way)
	safe.rest()


func test_the_safe_opens_for_the_seat_and_the_last_show() -> void:
	await _enter()
	equal(ManagerSafe.NUMBERS[0], "ABCDEFGHIJKL".find("F") + 1, "the row")
	check(("11:%d" % ManagerSafe.NUMBERS[2]) in JSON.stringify(Document.find("theater/show_times")), "the last show is at another time")
	var safe := _build("wall_safe") as ManagerSafe
	_dial(safe, 6, 1)
	_dial(safe, 9, 1) # The wrong way.
	_dial(safe, 40, 1)
	check(not safe.try_handle(), "the safe opened for the wrong turns")
	_dial(safe, 6, 1)
	_dial(safe, 9, -1)
	_dial(safe, 43, 1) # A little too far, and back.
	_dial(safe, 40, -1)
	check(safe.try_handle(), "the safe stayed shut")
	await wait_until(func() -> bool: return safe.is_open, 3.0, "the safe to open")
	var state: Dictionary = JSON.parse_string(JSON.stringify(safe.capture()))
	var again := _build("wall_safe") as ManagerSafe
	again.restore(state)
	check(again.is_open, "the safe forgot it was open")


func test_the_chart_lights_the_last_seat() -> void:
	await _enter()
	var row := SeatRow.new()
	row.row = "CC"
	row.first = 7
	var seat := Seat.new()
	seat.position.x = SeatRow.seat_x(3)
	row.add_child(seat)
	add_child(row)
	var chart := _build("seating_chart") as ManagerChart
	await get_tree().process_frame
	equal(chart.lit(), ["F 9"] as Array[String], "lamps before anybody sits")
	seat.used.emit(player)
	equal(chart.lit(), ["F 9", "CC 10"] as Array[String], "lamps after sitting down")
	equal(chart._places.size(), 192, "seats on the chart")


func test_paper_keeps_what_is_put_on_it() -> void:
	await _enter()
	for when: Array in [[1927, 10, 8], [2000, 2, 29], [1999, 12, 31]]:
		equal(ManagerLedger.date(ManagerLedger.day_number(when[0], when[1], when[2])), when, "a date there and back")
	equal(ManagerLedger.entry(0)[0], "Sat Oct 8", "opening night")
	equal(ManagerLedger.entry(ManagerLedger.nights() - 1)[4], "Not torn yet.", "tonight's line")
	var machine := _build("typewriter") as ManagerTypewriter
	var before := machine.text
	for letter: String in "x".repeat(ManagerTypewriter.WIDE + 2):
		machine.type(letter)
	equal(machine.text, before + "x".repeat(ManagerTypewriter.WIDE) + "\nxx", "a long line")
	machine.restore(machine.capture())
	machine._station.use(player)
	machine.take_out(player)
	check(Hands.has(self, "typed_page") and machine.text.is_empty(), "the page is still in the machine")
	var adder := _build("adding_machine") as ManagerAddingMachine
	for digit: int in [1, 4, 4]:
		adder.digit(digit)
	adder.pull(1)
	adder.print_total()
	equal(adder.tape, ["144 +", "144 *", "FULL HOUSE"] as Array[String], "the tape")


func test_everything_can_be_pointed_at() -> void:
	await _enter()
	player.position = Vector3(0, -30, 0)
	player.set_physics_process(false)
	for kind: String in ["manager_desk", "wall_safe", "ticket_ledger", "house_telephone", "seating_chart", "poster_line", "brass_fan",
			"typewriter", "adding_machine", "bankers_lamp", "coat_check", "drinking_fountain", "candy_vendor", "usher_stand", "opera_viewer"]:
		var prop := _build(kind)
		if kind == "wall_safe":
			prop.call(&"restore", {"picture": true, "open": true, "unlocked": true})
		elif kind == "manager_desk":
			prop.call(&"restore", [true, true, true, true, true, true, true])
		elif kind == "candy_vendor":
			(prop as PromenadeVendor).pull(1)
			await wait_until(func() -> bool: return (prop as PromenadeVendor)._tray.enabled, 2.0, "candy in the tray")
		await physics_frames(2)
		var desk_high := 0.78 if kind in ["ticket_ledger", "house_telephone", "brass_fan", "typewriter", "adding_machine", "bankers_lamp"] else 0.0
		for node: Node in prop.find_children("*", "Area3D", true, false):
			var thing := node as Interactable
			if thing.enabled and thing.collision_layer != 0:
				check(_can_reach(thing, 1.67 - desk_high), "%s: '%s' is out of reach" % [kind, thing.prompt])
		prop.free()


func _can_reach(thing: Interactable, eye: float) -> bool:
	var space := player.get_world_3d().direct_space_state
	for z: float in [0.8, 1.05, 1.3, 1.6]:
		for x: float in [-1.0, -0.6, -0.25, 0.0, 0.25, 0.6, 1.0]:
			var from := Vector3(x, eye, z)
			var way := thing.global_position - from
			var query := PhysicsRayQueryParameters3D.create(from, from + way.normalized() * Player.REACH, 1 | Interactable.LAYER)
			query.collide_with_areas = true
			if space.intersect_ray(query).get("collider") == thing:
				return true
	return false


func test_the_coat_check_and_the_flashlight() -> void:
	await _enter()
	var coats := _build("coat_check") as CoatCheck
	coats.at = 6
	coats.search(player)
	check(Hands.has(self, "ticket_stub"), "no stub in the pocket of F 9")
	check((coats.capture() as Dictionary).stub, "the stub was not remembered")
	Hands.of(player).discard()
	Hands.of(player).take(CoatHat.held(3))
	check(Hands.has(self, "hat"), "the hat is not on")
	Hands.of(player).discard()
	var torch := PromenadeUsher.flashlight()
	Hands.of(player).take(torch)
	torch.on_use.call(player)
	check((torch.get_node(^"Beam") as SpotLight3D).visible, "the flashlight is dark")
	Hands.of(player).discard()
