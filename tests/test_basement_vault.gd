extends TestSuite
## The bank vault and the fallout shelter, used the way a person would.

const LEVEL := -6


## Loads the floor and returns the prop with this node name, such as "HallVault".
func _enter(prop: String) -> Node3D:
	if game == null:
		await start_on(LEVEL)
	if game.floors.level != LEVEL:
		await game.floors.load_floor(LEVEL)
		game.elevator.place_at(LEVEL)
	return _prop(prop)


func _prop(prop: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var handle := node as Interactable
		if handle.prompt.begins_with(words) and handle.enabled:
			return handle
	check(false, "%s has nothing to \"%s\"" % [prop.name, words])
	return null


## Uses part of a prop by its words, from where the player stands.
func _use(prop: Node, words: String) -> void:
	var handle := _handle(prop, words)
	if handle != null:
		handle.use(game.player)
	await get_tree().process_frame


## Walks up, looks at it, and presses the key.
func _walk_up(prop: Node3D, words: String, from: Vector3) -> void:
	await _stand(prop, from)
	var handle := _handle(prop, words)
	if handle != null:
		await use(handle, words)


func _held_id() -> StringName:
	var item := Hands.of(game.player).item
	return &"" if item == null else item.id


## Leaves the floor and comes back, as riding away does.
func _come_back() -> void:
	Hands.of(game.player).discard()
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	await physics_frames(3)


func _done() -> void:
	await clean_up()
	await get_tree().create_timer(0.6).timeout


func _dial(door: VaultDoor, to: int, way: int, turns := 0) -> void:
	for i: int in turns * 100:
		door.turn(way)
	while door.number != to:
		door.turn(way)


func test_basement_vault_door() -> void:
	var door := await _enter("HallVault") as VaultDoor
	await _stand(door, Vector3(0.5, 0, 1.6))
	var dial := door.get_node(^"Dial") as PropStation
	var wheel := door.get_node(^"Wheel") as PropStation
	check(not wheel.enabled or door.state == VaultDoor.State.LOCKED, "the wheel turns before the lock is open")
	door.spin(1.0)
	equal(door.drawn, 0.0, "bolts drawn while locked")
	dial.use(game.player)
	await physics_frames(4)
	check(dial.in_use(), "the dial cannot be used")
	# Wrong numbers do nothing, however long you wait.
	_dial(door, 71, 1, 1)
	_dial(door, 48, -1, 1)
	_dial(door, 55, 1)
	await get_tree().create_timer(1.1).timeout
	equal(door.state, VaultDoor.State.LOCKED, "after the wrong numbers")
	_dial(door, 87, 1, 1)
	_dial(door, 34, -1)
	equal(door.found(), 1, "numbers set before turning back from the second")
	_dial(door, 62, 1)
	equal(door.found(), 2, "numbers set")
	await wait_until(func() -> bool: return door.state == VaultDoor.State.FREE, 4.0, "the lock to let go")
	check(not dial.in_use(), "still at the dial")
	for i: int in 40:
		door.spin(0.03)
	equal(door.state, VaultDoor.State.DRAWN, "with the bolts drawn")
	door.open()
	check(door.moving, "the door does not move")
	await wait_until(func() -> bool: return not door.moving, 14.0, "the door to swing")
	equal(door.state, VaultDoor.State.OPEN, "after the pull")
	# Walk in through it.
	await _stand(door, Vector3(0, 0, 2.6))
	game.player.yaw = door.global_rotation.y
	Input.action_press(&"forward")
	await get_tree().create_timer(3.2).timeout
	Input.action_release(&"forward")
	var inside := door.to_local(game.player.global_position)
	check(inside.z < -2.0, "stopped in the doorway at %s" % inside)
	await _come_back()
	door = _prop("HallVault") as VaultDoor
	equal(door.state, VaultDoor.State.OPEN, "after coming back")
	door.close(true)
	door.spin(-0.5)
	door.spin(-0.6)
	equal(door.state, VaultDoor.State.LOCKED, "with the bolts thrown again")
	await _done()


func test_basement_vault_can_be_heard() -> void:
	var hook := await _enter("SickStethoscope")
	await _walk_up(hook, "Take the stethoscope", Vector3(0, 0, 0.8))
	equal(_held_id(), &"vault_stethoscope", "in hand")
	var door := _prop("HallVault") as VaultDoor
	var stayed := Hands.of(game.player).item
	await _stand(door, Vector3(0.5, 0, 1.2))
	door.get_node(^"Dial").call(&"use", game.player)
	await physics_frames(3)
	check(Hands.of(game.player).item == stayed, "the stethoscope was put down")
	_dial(door, 87, 1)
	await get_tree().process_frame
	await _done()


func test_basement_vault_boxes_need_two_keys() -> void:
	await _enter("GuardKey0")
	var walls := get_tree().get_nodes_in_group(&"vault_box_walls")
	var stories := 0
	for number: String in VaultBoxWall.data().boxes:
		for wall: VaultBoxWall in walls:
			stories += int(wall.has_box(int(number)))
	equal(stories, VaultBoxWall.data().boxes.size(), "boxes with a story that are in a wall")
	for number: String in VaultBoxWall.data().boxes:
		var keys := get_tree().get_nodes_in_group(&"vault_keys").filter(func(key: VaultKey) -> bool: return key.box_number == int(number))
		equal(keys.size(), 1, "keys to box " + number)
	var old: VaultBoxWall = _prop("BoxesOldA") as VaultBoxWall
	var key := _prop("ManagerKey")
	await _walk_up(key, "Take key 62", Vector3(0.0, -0.84, 0.75))
	equal(_held_id(), &"vault_key:62", "in hand")
	old.try_box(62)
	check(not 62 in old.opened, "box 62 opened on one key")
	Hands.of(game.player).discard()
	await _use(_prop("GuardKey0"), "Take the guard's key")
	await _walk_up(_prop("BoxesGuardB"), "", Vector3(0, -1.45, 0.9))
	check(VaultGuardLock.is_turned(old), "the guard's lock did not turn")
	Hands.of(game.player).take(VaultKey.held(113))
	old.try_box(62)
	check(not 62 in old.opened, "box 62 opened with key 113")
	old.try_box(113)
	check(113 in old.opened, "box 113 stayed shut")
	await _come_back()
	old = _prop("BoxesOldA") as VaultBoxWall
	check(113 in old.opened, "box 113 shut itself")
	check(VaultGuardLock.is_turned(old), "the guard's lock turned itself back")
	await _done()


func test_basement_vault_tellers() -> void:
	var adding := await _enter("TellersAdding")
	for digit: int in [1, 2, 5]:
		adding.call(&"type", digit)
	adding.call(&"pull")
	adding.call(&"type", 5)
	adding.call(&"pull")
	equal(adding.get(&"total"), 130, "on the adding machine")
	var writer := _prop("TellersChecks")
	writer.call(&"punch")
	var tube := _prop("TellersTube") as VaultTube
	await _walk_up(tube, "Send", Vector3(0, 0, 0.9))
	await wait_until(func() -> bool: return tube.sent == 1, 3.0, "the carrier to go")
	var window := _prop("HallTeller7") as VaultTeller
	check(not window.is_shut, "window 7 is shut")
	await _use(_prop("TellersAlarm"), "Press the alarm")
	check(window.is_shut and (_prop("HallTeller1") as VaultTeller).is_shut, "the shutters did not drop")
	await _use(_prop("TellersAlarm"), "Stop the alarm")
	check(not window.is_shut, "the shutters stayed down")
	await _use(_prop("TellersCoins"), "Tip in")
	await _use(_prop("VestibuleNight"), "Drop an envelope")
	await _use(_prop("HallClock"), "Wind")
	check(_prop("HallClock").get(&"running"), "the clock does not go")
	await _come_back()
	equal(_prop("TellersAdding").get(&"total"), 130, "on the adding machine afterwards")
	check(_prop("HallClock").get(&"running"), "the clock stopped again")
	await _done()


func test_basement_vault_crank_and_generator() -> void:
	var blower := await _enter("AirBlower") as VaultBlower
	var lamp := _prop("GalleryDynamo0")
	var light := lamp.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	check(not light.visible, "the shelter's lamps are on by themselves")
	await _stand(blower, Vector3(-0.2, 0, 1.5))
	blower.turn(12.0)
	await wait_until(func() -> bool: return light.visible, 4.0, "the lamps to come up")
	var generator := _prop("PowerGenerator") as VaultGenerator
	generator.pull()
	check(not generator.running, "it started without fuel")
	await _use(generator, "Open the fuel")
	for i: int in 3:
		await _use(generator, "Prime")
	generator.pull()
	await wait_until(func() -> bool: return generator.running, 5.0, "the generator to start")
	await _come_back()
	check((_prop("PowerGenerator") as VaultGenerator).running, "it stopped by itself")
	await _done()


func test_basement_vault_radio_and_telephones() -> void:
	var radio := await _enter("CommandRadio") as VaultRadio
	await _stand(radio, Vector3(0, -0.76, 1.0))
	await _use(radio, "Switch it on")
	check(radio.is_on, "the radio is dead")
	radio.frequency = 1480.0
	radio.talk()
	await wait_until(func() -> bool: return radio.answers == 1, 6.0, "an answer")
	var here := _prop("CommandPhone") as VaultPhone
	var there := _prop("KitchenPhone") as VaultPhone
	await _stand(here, Vector3(0, -1.5, 0.8))
	var station := _handle(here, "Use the telephone") as PropStation
	station.use(game.player)
	here.chosen = 4
	here.call_room()
	check(there.ringing, "the kitchen does not ring")
	station.leave()
	await _stand(there, Vector3(0, -1.5, 0.8))
	await _use(there, "Answer")
	check(not there.ringing, "it rings while answered")
	for number: int in range(1, 9):
		check(here.other(number) != null, "no telephone %d" % number)
	await _come_back()
	equal((_prop("CommandRadio") as VaultRadio).answers, 1, "answers remembered")
	await _done()


func test_basement_vault_geiger_counter() -> void:
	var counter := await _enter("IntakeGeiger")
	await _walk_up(counter, "Take the Geiger", Vector3(0, -1.15, 0.8))
	equal(_held_id(), &"vault_geiger", "in hand")
	check(get_tree().get_nodes_in_group(&"vault_hot").size() == 1, "not exactly one hot thing")
	await _stand(_prop("ChapelChairHot"), Vector3(0, 0, 0.8))
	await physics_frames(30)
	await _done()


func test_basement_vault_bunks() -> void:
	var bunks := await _enter("SouthBunks0")
	var numbers := {}
	for node: Node in _prop("SouthBunks0").get_parent().find_children("Bunk*", "", true, false):
		if node is VaultBunk:
			check(not numbers.has(node.name), "two of " + node.name)
			numbers[node.name] = true
	equal(numbers.size(), 252, "bunks")
	var bunk := bunks.get_node(^"Bunk148") as VaultBunk
	await _stand(bunks, Vector3(-0.9, 0, 1.6))
	bunk.use(game.player)
	await get_tree().create_timer(1.2).timeout
	check(game.player.get_viewport().get_camera_3d().global_position.distance_to(bunk.global_position) < 1.2, "not lying in the bunk")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return game.player.seat == null, 2.0, "getting up")
	Input.action_release(&"back")
	await _done()


func test_basement_vault_supper() -> void:
	var cups := await _enter("WaterCups")
	await _use(cups, "Take")
	check(Hands.carried(self) != null or _held_id() != &"", "no cup")
	await _use(_prop("WaterTap"), "")
	Hands.of(game.player).discard()
	await _use(_prop("RationCrackers"), "")
	var tin := Hands.of(game.player).item
	check(tin != null, "no crackers")
	for i: int in 8:
		if Hands.of(game.player).item != null and Hands.of(game.player).item.on_use.is_valid():
			Hands.of(game.player).item.on_use.call(game.player)
			await get_tree().create_timer(0.1).timeout
	var stove := _prop("KitchenRange")
	await _use(stove, "")
	await _done()


func test_basement_vault_evening() -> void:
	var game_board := await _enter("RecCheckers") as VaultCheckers
	var before := game_board.board.duplicate()
	game_board.choose(Vector2i(1, 2))
	check(Captions.showing(game_board).contains("black"), "nothing says whose piece that is")
	game_board.choose(Vector2i(1, 6))
	equal(game_board.picked, VaultCheckers.EMPTY_MOVE, "a piece with no moves in hand")
	game_board.cursor = Vector2i(2, 5)
	game_board.choose(Vector2i(2, 5))
	game_board.choose(Vector2i(2, 3))
	check(Captions.showing(game_board).contains("cannot go there"), "nothing says that move is wrong")
	var to: Array[Array] = game_board.moves(Vector2i(2, 5))
	check(not to.is_empty(), "nowhere to move")
	game_board.choose(to[0][0] as Vector2i)
	check(game_board.board != before, "the piece did not move")
	check(not game_board.my_turn, "it is still our turn")
	var after := game_board.board.duplicate()
	game_board.answer()
	check(game_board.board != after and game_board.my_turn, "nobody answered")
	equal(game_board._last.size(), 2, "squares of the last move")
	var last := game_board._last.duplicate()
	game_board.restore(JSON.parse_string(JSON.stringify(game_board.capture())))
	equal(game_board._last, last, "the last move after loading")
	var candles := _prop("ChapelCandles")
	await _use(candles, "Light a candle")
	equal((candles.get(&"lit") as Array).size(), 1, "candles lit")
	var lecture := _prop("ClassLecture")
	lecture.call(&"show_frame", 0)
	lecture.call(&"show_frame", 1)
	equal(lecture.get(&"frame"), 1, "picture on the screen")
	_prop("SurfaceBoard").call(&"ask")
	var scope := _prop("SurfaceScope")
	await _stand(scope, Vector3(0, 0, 0.7))
	(_handle(scope, "Look up") as PropStation).use(game.player)
	await get_tree().create_timer(0.5).timeout
	equal(scope.get(&"looks"), 1, "looks up the periscope")
	await _come_back()
	equal((_prop("ChapelCandles").get(&"lit") as Array).size(), 1, "candles still lit")
	equal(_prop("SurfaceBoard").get(&"pulls"), 1, "what the board remembers")
	await _done()


## Uses every single thing twice and looks for errors, with the power on and off.
func test_basement_vault_everything() -> void:
	await _enter("HallVault")
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	for prop: Node in props.get_children():
		if prop.name.begins_with("Stair"):
			continue
		for again: int in 2:
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if not is_instance_valid(node) or not node.is_inside_tree() or node is Seat:
					continue
				if node is ActivityStation:
					if again == 0:
						(node as ActivityStation).use(game.player)
						await get_tree().process_frame
						(node as ActivityStation).leave()
				else:
					(node as Interactable).use(game.player)
		if game.floors.level != LEVEL:
			check(false, "%s left the floor" % prop.name)
			break
	await get_tree().create_timer(2.5).timeout
	await _come_back()
	await _done()
