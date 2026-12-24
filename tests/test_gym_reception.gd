extends TestSuite
## The athletic club's lobby on level 18, used the way a member would.


func _enter() -> void:
	await start_game()
	await ride_to(18)


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + ("reception_" + id).to_pascal_case()) as Prop


## Stands in front of something and uses what says `prompt`.
func _use(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var found := node as Interactable
		if found.prompt.begins_with(prompt) and found.enabled:
			found.use(game.player)
			await get_tree().process_frame
			return found
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _held() -> String:
	var item := Hands.of(game.player).item
	return String(item.id) if item != null else ""


func _stand(at: Vector3, yaw := 0.0) -> void:
	game.player.place(game.floors.floor_root.global_position + at + Vector3(0, 0.02, 0), yaw, 0.0)
	await settle()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _leave() -> void:
	if game.player.station != null:
		game.player.station.leave()
	await _wait(0.6)


func test_gym_reception_reach() -> void:
	await _enter()
	# Every prompt a visitor should see from the front of the desk, and from behind it.
	for spot: Array in [
		[Vector3(-0.1, 0, 6.1), "book", "Sign in"], [Vector3(0.6, 0, 6.2), "bell", "Ring the bell"], [Vector3(1.1, 0, 6.4), "stamp", "Stamp a guest pass"],
		[Vector3(-1.0, 0, 8.4), "phone", "Pick up"], [Vector3(-0.6, 0, 8.2), "microphone", "Use the microphone"], [Vector3(1.0, 0, 8.4), "card_index", "Look through"],
		[Vector3(-1.7, 0, 8.6), "keys", "Take the key"], [Vector3(-0.9, 0, 8.7), "cupboard", "Open lost"], [Vector3(-1.6, 0, 8.7), "music", "Turn it up"], [Vector3(-0.6, 0, 8.4), "desk", "Open the drawer"],
		[Vector3(3.6, 0, 6.0), "card_machine", "Get a membership"], [Vector3(6.3, 0, 6.6), "board", "Read the board"], [Vector3(-4.0, 0, 7.6), "turnstile", "Use your card"],
		[Vector3(-4.8, 0, 2.6), "coats", "Take the raincoat"], [Vector3(-3.6, 0, 2.5), "umbrellas", "Take an umbrella"], [Vector3(-2.9, 0, 2.7), "shoe_brush", "Brush"], [Vector3(3.3, 0, 2.5), "fountain", "Drink"],
		[Vector3(-6.6, 0, 5.6), "towels", "Take a towel"], [Vector3(-6.4, 0, 7.35), "grip", "Test your grip"], [Vector3(0, 0, 11.0), "trophies", "Open the case"], [Vector3(-1.8, 0, 10.7), "notices", "Tear off"],
		[Vector3(5.1, 0, 11.7), "juice", "Add"], [Vector3(6.6, 0, 13.0), "juice", "Start the blender"], [Vector3(6.6, 0, 10.8), "juice_tap", "Turn on the tap"],
	]:
		await _stand(spot[0])
		var seen := false
		for node: Node in _thing(spot[1]).find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if not thing.enabled or not thing.prompt.begins_with(spot[2]):
				continue
			await look_at_point(thing.global_position)
			if game.player.target == thing:
				seen = true
				break
		check(seen, "cannot point at '%s' on %s" % [spot[2], spot[1]])


func test_gym_reception_desk() -> void:
	await _enter()
	var book := _thing("book") as GymSignInBook
	for visit: int in 2:
		await _use(book, "Sign in")
		await book.sign_in()
		var last: Array = book.entries.back()
		var above: Array = book.entries[-2]
		equal(last[1], "You", "the last name in the book")
		equal(above[1], "Ivy", "the name above it")
		equal(above[3], "", "when Ivy left")
		await _leave()
	await _use(_thing("bell"), "Ring")
	await _use(_thing("stamp"), "Stamp")
	await wait_until(func() -> bool: return _held() == "gym_guest_pass", 3.0, "the guest pass")
	var phone := _thing("phone")
	await _use(phone, "Pick up")
	phone.call(&"call_line", 0)
	await _wait(3.6)
	check(Captions.showing(phone).begins_with("Pool"), "the pool does not answer")
	await _leave()
	await _use(_thing("microphone"), "Use the microphone")
	_thing("microphone").call(&"play_tape", 1)
	await _wait(2.4)
	check(Captions.showing(phone).contains("No running"), "the announcement is not heard: " + Captions.showing(phone))
	await _leave()
	await _use(_thing("pager"), "Page Coach")
	check(_thing("pager_wall").get(&"on")[1], "the lounge panel does not follow the desk")
	await _use(_thing("card_index"), "Look through")
	for i: int in 11:
		await press(&"right")
	await _leave()


func test_gym_reception_drawers() -> void:
	await _enter()
	var desk := _thing("desk")
	await _use(desk, "Lower the flap")
	await _use(desk, "Raise the flap")
	await _use(desk, "Open the drawer")
	await _use(desk, "Take the whistle")
	Hands.of(game.player).item.on_use.call(game.player)
	await _use(desk, "Take the stopwatch")
	Hands.of(game.player).item.on_use.call(game.player)
	await _wait(0.2)
	Hands.of(game.player).item.on_use.call(game.player)
	check(Captions.showing(desk).begins_with("0:00"), "the stopwatch reads " + Captions.showing(desk))
	await _use(desk, "Tear off a ticket")
	var cupboard := _thing("cupboard")
	await _use(cupboard, "Open lost")
	check(not cupboard.get(&"is_open"), "lost property opened without its key")
	await _use(_thing("keys"), "Take the key: lost")
	equal(_held(), "gym_key:1", "the key in hand")
	await _use(cupboard, "Open lost")
	check(cupboard.get(&"is_open"), "the key does not open lost property")
	await _use(_thing("keys"), "Hang up")
	equal(_held(), "", "after hanging the key up")
	await _use(cupboard, "Take the watch")
	equal(_held(), "gym_watch", "the watch")
	await ride_to(12)
	await ride_to(18)
	check(_thing("cupboard").get(&"is_open") and _thing("cupboard").get(&"watch_gone"), "the cupboard forgot")


func test_gym_reception_card() -> void:
	await _enter()
	var machine := _thing("card_machine") as GymCardMachine
	await _use(machine, "Get a membership")
	await press(&"right")
	equal(machine.pose, 1, "pose after pressing right")
	await machine.take_picture()
	await _leave()
	await _use(machine, "Take your card")
	equal(_held(), "gym_card", "the card in hand")
	var gate := _thing("turnstile")
	await _use(gate, "Use your card")
	var before: int = gate.get(&"count")
	await _stand(Vector3(-3.45, 0, 7.6), PI)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.z > 9.9, 6.0, "walking through the turnstile")
	Input.action_release(&"forward")
	await physics_frames(3)
	equal(gate.get(&"count"), before + 1, "people through the turnstile")
	await _use(_thing("book"), "Sign in")
	await (_thing("book") as GymSignInBook).sign_in()
	equal((_thing("book") as GymSignInBook).entries.back()[2], "0065", "member number in the book")


func test_gym_reception_board() -> void:
	await _enter()
	var board := _thing("board") as GymRecordBoard
	equal(board.shown.size(), GymClub.records().size(), "rows on the board")
	for line: String in board.shown:
		equal(line.length(), GymRecordBoard.COLUMNS, "length of '%s'" % line)
	await _stand(Vector3(0, 0, 13.0))
	GymClub.post(game.player, "free_throws", 5.0)
	await _stand(Vector3(5, 0, 6.6), -PI / 2.0)
	await wait_until(board.is_turning, 3.0, "the flaps")
	await wait_until(func() -> bool: return not board.is_turning(), 6.0, "the flaps to stop")
	check(board.shown[3].contains("MARROW") and board.shown[3].ends_with("5"), "a result short of the record: " + board.shown[3])
	GymClub.post(game.player, "free_throws", 12.0)
	await get_tree().process_frame
	check(board.shown[3].contains("YOU"), "beating the record: " + board.shown[3])
	await wait_until(func() -> bool: return not board.is_turning(), 6.0, "the flaps to stop again")
	check(board.take_back(), "Ivy takes nothing back")
	check(board.shown[3].contains("IVY") and board.shown[3].contains("13"), "Ivy's row: " + board.shown[3])
	GymClub.post(game.player, "swim_length", 14.0)
	check(board.shown[0].contains("0:14.0") or board.is_turning(), "a time on the board: " + board.shown[0])
	await ride_to(12)
	await ride_to(18)
	check((_thing("board") as GymRecordBoard).shown[3].contains("IVY"), "the board forgot Ivy")


func test_gym_reception_juice() -> void:
	await _enter()
	var bar := _thing("juice") as GymJuiceBar
	await _use(bar, "Start the blender")
	await _wait(1.2)
	await _use(bar, "Add an orange")
	await _use(bar, "Add a banana")
	await _use(bar, "Add ice")
	await _wait(0.6)
	await _use(bar, "Start the blender")
	await wait_until(func() -> bool: return not bar.running, 6.0, "the blender")
	equal(bar.mix_name, "The Warm-Up", "name of the mix")
	await _use(bar, "Take a glass")
	await _use(bar, "Pour")
	var glass := GymJuiceBar.glass_of(Hands.of(game.player).item)
	check(glass != null and glass.total() > 3.0, "nothing in the glass")
	for i: int in 6:
		if Hands.of(game.player).item.verb == "Drink":
			Hands.of(game.player).item.on_use.call(game.player)
	check(glass.total() <= 0.0, "the glass is never empty")
	await _use(bar, "Press an orange")
	await _wait(0.5)
	check(glass.total() > 1.0, "the press gives no juice")
	await _wait(0.8)
	await _use(bar, "Take a glass")
	equal(_held(), "", "after putting the glass back")


func test_gym_reception_comforts() -> void:
	await _enter()
	await _use(_thing("coats"), "Take the raincoat")
	Hands.of(game.player).item.on_use.call(game.player)
	await _use(_thing("coats"), "Hang up the raincoat")
	equal(_held(), "", "after hanging the coat up")
	await _use(_thing("umbrellas"), "Take an umbrella")
	Hands.of(game.player).item.on_use.call(game.player)
	await _use(_thing("umbrellas"), "Take an umbrella")
	equal(_held(), "", "after putting the umbrella back")
	await _use(_thing("towels"), "Take a towel")
	Hands.of(game.player).item.on_use.call(game.player)
	await _use(_thing("towels"), "Push the flap")
	equal(_held(), "", "after the chute")
	await _use(_thing("fountain"), "Drink")
	await _use(_thing("shoe_brush"), "Brush")
	await _use(_thing("trophies"), "Open the case")
	await _use(_thing("trophies"), "Read and ring")
	check(Captions.showing(game.player).contains("Relay"), "the first trophy says " + Captions.showing(game.player))
	await _use(_thing("notices"), "Tear off")
	equal(_held(), "gym_slip", "the slip")
	var music := _thing("music")
	await _use(music, "Turn it up")
	equal(music.get(&"volume"), 3, "volume")
	await _use(music, "Change the tune")
	var grip := _thing("grip") as GymGripMachine
	await _use(grip, "Test your grip")
	for i: int in 60:
		grip.squeeze()
		await _wait(0.1)
	await _wait(0.6)
	check(grip.best > 60.0, "the grip reads %s" % grip.best)
	await _leave()
