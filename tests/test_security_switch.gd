extends TestSuite
## The switch room on the security floor.

const PROPS := "Generated/Props/"


func test_security_switch_patch_bay_can_be_cleared() -> void:
	await _arrive()
	var bay := _prop("SwitchPatch")
	check(not bay.call(&"is_clear"), "nothing is crossed")
	game.player.place(bay.to_global(Vector3(-0.3, 0.05, 1.1)), 0.0, 0.0)
	await settle()
	var station := bay.get_node(^"Station") as PropStation
	await use(station, "the patch bay")
	check(station.in_use(), "nobody is at the patch bay")
	await press(&"right")
	await press(&"forward")
	check("CROSSED" in String(bay.call(&"reading")), "the tester said " + String(bay.call(&"reading")))
	# Leaving with a cord in hand puts it back.
	bay.call(&"work")
	equal(int(bay.get(&"in_hand")), 3, "cord in hand")
	station.leave()
	check(-1 not in bay.get(&"order"), "a jack was left empty")
	station.use(game.player)
	# As a person would: follow each cord to its own jack.
	for round: int in 8:
		var order: Array = bay.get(&"order")
		var wrong := -1
		for jack: int in 8:
			if order[jack] != jack:
				wrong = jack
				break
		if wrong < 0:
			break
		bay.call(&"choose", wrong)
		bay.call(&"work")
		while int(bay.get(&"in_hand")) >= 0:
			bay.call(&"choose", int(bay.get(&"in_hand")))
			bay.call(&"work")
	check(bay.call(&"is_clear"), "the lines are still crossed")
	bay.call(&"test")
	check("CLEAR" in String(bay.call(&"reading")), "the tester does not agree")
	station.leave()
	var state: Variant = JSON.parse_string(JSON.stringify(bay.call(&"capture")))
	(bay.get_node(^"Drill") as Interactable).use(game.player)
	check(not bay.call(&"is_clear"), "the drill crossed nothing")
	bay.call(&"restore", state)
	check(bay.call(&"is_clear"), "the cords were forgotten")


func test_security_switch_fuses_feed_the_room() -> void:
	await _arrive()
	var board := _prop("SwitchFuses")
	var rack := _prop("SwitchRack3")
	var fan := _prop("SwitchFan")
	await wait_until(func() -> bool: return not rack.get(&"is_on"), 2.0, "the dead fuse to count")
	game.player.place(board.to_global(Vector3(0, 0.05, 1.0)), 0.0, 0.0)
	await settle()
	await use(board.get_node(^"Fuse2") as Interactable, "the dead fuse")
	equal(Hands.carried(game).data.fuse, "dead", "fuse in hand")
	(board.find_child("Pull", true, false) as Interactable).use(game.player)
	await get_tree().create_timer(0.5).timeout
	await use(board.find_child("Take", true, false) as Interactable, "the spare fuses")
	equal(Hands.carried(game).data.fuse, "good", "spare in hand")
	(board.get_node(^"Fuse2") as Interactable).use(game.player)
	check(rack.get(&"is_on"), "rack 3 is still dark")
	equal(Hands.carried(game), null, "in hand after fitting")
	await wait_until(func() -> bool: return float(fan.call(&"turning")) > 1.0, 6.0, "the fan")
	(board.get_node(^"Fuse4") as Interactable).use(game.player)
	await wait_until(func() -> bool: return float(fan.call(&"turning")) == 0.0, 10.0, "the fan to stop")
	var state: Variant = JSON.parse_string(JSON.stringify(board.call(&"capture")))
	(board.get_node(^"Fuse4") as Interactable).use(game.player)
	check(fan.get(&"has_power"), "the fan's fuse does not work")
	board.call(&"restore", state)
	check(not fan.get(&"has_power"), "the fuses were forgotten")


func test_security_switch_fan_phone_and_racks() -> void:
	await _arrive()
	var fan := _prop("SwitchFan")
	game.player.place(fan.to_global(Vector3(1.06, 0.05, 1.0)), 0.0, 0.0)
	await settle()
	await use(fan.get_node(^"Switch") as Interactable, "the fan's switch")
	equal(int(fan.get(&"speed")), 2, "fan after one press")
	fan.call(&"restore", {"speed": 0.0})
	equal(int(fan.get(&"speed")), 0, "fan after a save")
	var phone := _prop("SwitchPhone")
	var station := phone.get_node(^"Station") as PropStation
	station.use(game.player)
	var voice := phone.get_node(^"Voice") as Voice
	for number: int in [1, 8]:
		phone.call(&"dial", number)
		await wait_until(func() -> bool: return voice.is_speaking(), 4.0, "number %d to answer" % number)
		voice.quiet()
	station.leave()
	for id: String in ["time", "line_test", "ringback", "called_back", "the_watch", "supplies", "tier_five", "ivy", "nobody"]:
		check(not Voice.text_of("security_switch/" + id).is_empty(), "no line " + id)
	var rack := _prop("SwitchRack1")
	(rack.get_node(^"Relays") as Interactable).use(game.player)
	(rack.get_node(^"Relays") as Interactable).use(game.player)
	await wait_until(func() -> bool: return int(rack.get(&"answered")) == 2, 5.0, "the rack to answer")
	var scope := _prop("SwitchScope")
	(scope.get_node(^"Knob") as Interactable).use(game.player)
	equal(int(scope.get(&"line")), 1, "line on the scope")


func _arrive() -> void:
	await start_game()
	await game.floors.load_floor(48)
	game.elevator.place_at(48)
	await physics_frames(3)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop
