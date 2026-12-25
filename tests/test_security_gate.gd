extends TestSuite
## The gatehouse, in the foot of the security floor's tower.


func test_security_gate_book_keys_and_bell() -> void:
	await _go(Vector3(2.55, 0.02, 0.1))
	var book := _prop("GateBook")
	await use(book.get_node(^"Pen") as Interactable, "the pen")
	var signed_at: Array = book.get(&"signed_at")
	equal(signed_at.size(), 1, "names in the book")
	var state: Variant = JSON.parse_string(JSON.stringify(book.call(&"capture")))
	book.call(&"restore", [])
	check((book.get(&"signed_at") as Array).is_empty(), "the book was not cleared")
	book.call(&"restore", state)
	equal((book.get(&"signed_at") as Array).size(), 1, "names after loading")
	check(str((book.get_node(^"Book") as Document).data).contains("You"), "the player's name is missing")

	await _walk_to(Vector3(3.4, 0.02, 1.95))
	var keys := _prop("GateKeys")
	var station := keys.get_node(^"Station") as PropStation
	await use(station, "the key rack")
	await press(&"right")
	equal(keys.get(&"at"), 2, "the chosen key")
	await wait_until(func() -> bool: return bool(station.get(&"_armed")), 2.0, "the button")
	keys.call(&"take", 51)
	check(Hands.carried(keys) == null, "51 has no key")
	await press(&"fire")
	check(Hands.has(keys, "security_key:2"), "no key in hand")
	equal(game.player.station, null, "still at the rack")
	station.use(game.player)
	check(Hands.carried(keys) == null, "the key was not hung up")
	equal(keys.get(&"taken"), 0, "a key is still out")
	station.leave()

	await _walk_to(Vector3(-2.6, 0.02, -0.2))
	var bell := _prop("GateBell")
	await use(bell.get_node(^"Rope") as Interactable, "the bell rope")
	equal(bell.get(&"rings"), 1, "rings")


func test_security_gate_telephone_and_intercom() -> void:
	await _go(Vector3(3.6, 0.02, -1.95))
	var phone := _prop("GatePhone")
	var station := phone.get_node(^"Station") as PropStation
	await use(station, "the telephone")
	check(station.in_use(), "nobody picked it up")
	phone.call(&"dial", 0)
	var voice := phone.get(&"_voice") as Voice
	await wait_until(func() -> bool: return voice.line == "security_gate/time", 6.0, "the time")
	await press(&"leave")
	check(not voice.is_speaking(), "still talking after hanging up")
	await _walk_to(Vector3(2.6, 0.02, -0.6))
	var intercom := _prop("GateIntercom")
	await use(intercom.get_node(^"Button3") as Interactable, "the Warden's button")
	voice = intercom.get(&"_voice") as Voice
	await wait_until(func() -> bool: return voice.line == "security_gate/warden_1", 5.0, "the Warden")
	equal(intercom.call(&"capture"), [0, 0, 1], "calls")


func test_security_gate_diagram_works_the_tiers() -> void:
	await _go(Vector3(-2.75, 0.02, 1.0))
	var net := SecurityNet.of(game)
	var diagram := _prop("GateDiagram")
	await use(diagram.get_node(^"Tier2") as Interactable, "the switch of tier 2")
	check(not net.tiers_on[1], "tier 2 is still on")
	net.switch_tier(1, true)
	equal((diagram.get_node(^"Tier2") as Interactable).prompt, "Switch tier 2 off", "the prompt")
	for cell: Dictionary in net.cells:
		var drawn: int = diagram.call(&"_drawn", cell)
		check(drawn / 12 == int(cell.tier), "cell %d is drawn on another tier" % int(cell.number))
	net.watch(0)
	net.watch(-1)
	var heater := _prop("GateHeater")
	(heater.get(&"_handle") as Interactable).use(game.player)
	heater.call(&"restore", JSON.parse_string(JSON.stringify(heater.call(&"capture"))))
	check(heater.get(&"is_on"), "the heater went out")


## Once the eyes are back from whatever was used last.
func _walk_to(at: Vector3) -> void:
	await get_tree().create_timer(0.9).timeout
	game.player.place(_floor(at))
	await settle()


func _go(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(47)
	game.elevator.place_at(47)
	game.player.place(_floor(at))
	await settle()


func _floor(at: Vector3) -> Vector3:
	return game.floors.floor_root.global_transform * at


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop
