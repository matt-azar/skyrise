extends LabSuite
## The interview, the observers' room and the canteen.

## Seated or standing, from where the eyes are.
func look_at_point(point: Vector3) -> void:
	if game.player.seat == null:
		await super(point)
		return
	var way := (point - game.player.seat.eye()).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()


## Something to use on a prop, by the first words of its prompt.
func find(prop: Node, starts: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt.begins_with(starts):
			return thing
	check(false, "%s has nothing to use called \"%s\"" % [prop.name, starts])
	return null


func use_on(prop: Node, starts: String) -> void:
	var thing := find(prop, starts)
	if thing != null:
		await use(thing, starts)


func hands() -> Hands:
	return Hands.of(game.player)


func holding(kind: String) -> bool:
	var food := hands().item as LabTalksFood
	return food != null and food.kind == kind


func empty_hands() -> void:
	if hands().item != null:
		hands().discard()


func waiting(interview: LabTalksInterview) -> bool:
	return interview.phase == LabTalksInterview.WAITING


## Waits for the next question, and tells which one it is.
func asked(interview: LabTalksInterview, id: String) -> bool:
	var there := await wait_until(func() -> bool: return waiting(interview) and interview.question().id == id, 60.0, "the question " + id)
	return there


func sit(interview: LabTalksInterview) -> void:
	await stand(interview, Vector3(0.75, 0, 1.35))
	await use(interview.get_node(^"Seat1") as Seat, "the visitor's chair")
	await wait_until(func() -> bool: return (interview.get_node(^"Seat1") as Seat).sitter == game.player, 3.0, "sitting down")


## Gets up, and waits until the eyes are where the feet are.
func get_up() -> void:
	game.player.stand()
	await physics_frames(60)


func number(which: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_1 + which) as Key
	event.keycode = event.physical_keycode
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Turns the head there and back a few times, up and down or from side to side.
func move_head(nodding: bool) -> void:
	for i: int in 5:
		var way := 0.12 if i % 2 == 0 else -0.12
		for part: int in 6:
			if nodding:
				game.player.pitch += way / 6.0
			else:
				game.player.yaw += way / 6.0
			await physics_frames(1)


func test_whole_interview() -> void:
	var interview := await enter("TalksTable") as LabTalksInterview
	interview.restore({})
	var deck := game.floors.floor_root.get_node(^"Generated/Props/TalksDeck") as LabTalksDeck
	var pens := game.floors.floor_root.get_node(^"Generated/Props/TalksPolygraph") as LabTalksPolygraph
	await sit(interview)
	check(deck.running, "the tape starts when the visitor sits")
	check(pens.attached, "the pens follow the visitor")
	if not await asked(interview, "comfortable"):
		return
	await physics_frames(10)
	await move_head(true)
	equal(interview.answers.get("comfortable"), 0, "a nod is a yes")
	await asked(interview, "name")
	await number(1)
	equal(interview.answers.get("name"), 1, "a number key answers")
	await asked(interview, "alone")
	await physics_frames(10)
	await move_head(false)
	equal(interview.answers.get("alone"), 1, "shaking the head is a no")
	await asked(interview, "arrive")
	await wait_until(func() -> bool: return interview.answers.has("arrive"), 20.0, "silence to count as an answer")
	equal(interview.answers.get("arrive"), "silent", "saying nothing")
	# Leaving in the middle, and coming back to the same question.
	await asked(interview, "notes")
	await get_up()
	await wait_until(func() -> bool: return interview.phase == LabTalksInterview.AWAY, 3.0, "the voice to stop")
	check(not deck.running, "the tape stops when the visitor gets up")
	var saved: Variant = JSON.parse_string(JSON.stringify(interview.capture()))
	interview.restore({})
	equal(interview.step, -1, "nothing on the tape")
	interview.restore(saved)
	equal(interview.question().id, "notes", "the place after loading")
	await sit(interview)
	if not await asked(interview, "notes"):
		return
	await number(0)
	await asked(interview, "chairs")
	await number(2)
	await asked(interview, "tray")
	await use_on(interview, "Touch the warm stone")
	equal(interview.answers.get("tray"), "stone", "touching an object")
	await asked(interview, "word")
	await number(0)
	await asked(interview, "button")
	await use_on(interview, "Press the button")
	equal(interview.answers.get("button"), "pressed", "pressing the button")
	await asked(interview, "glass")
	await look_at_point(interview.to_global(LabTalksInterview.GLASS))
	await wait_until(func() -> bool: return interview.answers.has("glass"), 6.0, "looking at the glass")
	equal(interview.answers.get("glass"), "looked", "looking at the glass")
	await asked(interview, "hush")
	await wait_until(func() -> bool: return interview.answers.has("hush"), 14.0, "ten seconds of silence")
	equal(interview.answers.get("hush"), "kept", "saying nothing when asked to")
	for id: String in ["sum", "lie", "pie", "afraid", "ask", "stay"]:
		await asked(interview, id)
		await number(1)
	await wait_until(func() -> bool: return interview.done, 60.0, "the end")
	check(Facts.has("device_used:lab_talks.interview"), "the interview is remembered")
	check(lab().has_stamp("interview"), "the card is stamped")
	equal(interview.answers.size(), interview.questions().size(), "every question has an answer")
	await get_up()


func test_things_on_the_table() -> void:
	var interview := await enter("TalksTable") as LabTalksInterview
	await stand(interview, Vector3(0.62, 0, 0.8))
	await use_on(interview, "Touch the duck")
	await use_on(interview, "Touch the microphone")
	await stand(interview, Vector3(-0.6, 0, 0.8))
	await use_on(interview, "Pour some water")
	await use_on(interview, "Drink the water")
	await use_on(interview, "Take a tissue")
	equal(hands().item.title, "Tissue", "a tissue")
	empty_hands()
	var pens := await enter("TalksPolygraph") as LabTalksPolygraph
	await stand(pens, Vector3(0.3, -0.745, 0.85))
	await use_on(pens, "Stop the pens")
	check(not pens.on, "the pens stop")
	await use_on(pens, "Start the pens")
	await use_on(pens, "Turn the gain")
	await use_on(pens, "Mark the chart")
	var clock := await enter("TalksClock")
	await stand(clock, Vector3(0, -1.95, 0.8))
	await use_on(clock, "Check the time")
	var glass := await enter("TalksGlass")
	await stand(glass, Vector3(-1.0, 0, 0.7))
	await use_on(glass, "Knock on the glass")


func test_other_chairs_are_noticed() -> void:
	var interview := await enter("TalksTable") as LabTalksInterview
	interview.restore({})
	var chair := await enter("TalksChairC")
	await stand(chair, Vector3(0, 0, 0.75))
	await use(chair.get_node(^"Seat1") as Seat, "the stool")
	await wait_until(func() -> bool: return interview.sat.has("C"), 3.0, "the stool to be noticed")
	await get_up()


func test_observers_hear_it_again() -> void:
	var recorder := await enter("TalksRecorder") as LabTalksRecorder
	var typist := await enter("TalksTypist") as LabTalksTypist
	var interview := await enter("TalksTable") as LabTalksInterview
	interview.restore({"record": [["t_comfortable"], ["", "(Nods.)"], ["t_end_off"]], "answers": {"comfortable": 0, "button": "pressed"}, "step": 17, "done": true})
	recorder.restore({"tape": "visitor"})
	await stand(recorder, Vector3(0, -0.745, 0.85))
	await use_on(recorder, "Play")
	check(recorder.playing, "the tape runs")
	await wait_until(func() -> bool: return "\n".join(typist.rows).contains("(Nods.)"), 20.0, "the answer to be typed")
	await wait_until(func() -> bool: return not recorder.playing, 30.0, "the end of the tape")
	equal(int(recorder.heard.get("visitor", 0)), 1, "it has been heard")
	await use_on(recorder, "Rewind")
	var typed: Variant = JSON.parse_string(JSON.stringify(typist.capture()))
	typist.restore([])
	typist.restore(typed)
	check("\n".join(typist.rows).contains("(Nods.)"), "the transcript is kept")
	await stand(typist, Vector3(0, -0.745, 0.85))
	await use_on(typist, "Read the transcript")
	check(game.player.station != null, "reading the transcript")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "stepping away")
	await physics_frames(60)
	await use_on(typist, "Feed the paper")
	# The envelope gets it right.
	var sealed := await enter("TalksSealed")
	await stand(sealed, Vector3(-0.55, -0.745, 0.6))
	await use_on(sealed, "Open the envelope")
	check(hands().item != null, "the page from the envelope")
	empty_hands()


func test_practice_tapes() -> void:
	var tapes := await enter("TalksTapes")
	var recorder := await enter("TalksRecorder") as LabTalksRecorder
	recorder.restore({"tape": "visitor"})
	await stand(tapes, Vector3(-0.2, -0.935, 0.95))
	await use_on(tapes, "Take ")
	check(hands().item != null and String(hands().item.id).begins_with("lab_talks_tape:"), "a practice tape in the hand")
	await stand(recorder, Vector3(0, -0.745, 0.85))
	await physics_frames(12)
	await use_on(recorder, "Thread")
	check(recorder.tape != "visitor", "the practice tape is on")
	await use_on(recorder, "Play")
	await physics_frames(60)
	check(recorder.playing, "the practice tape plays")
	await use_on(recorder, "Stop")
	await physics_frames(12)
	await use_on(recorder, "Thread") # The first tape goes back on.
	equal(recorder.tape, "visitor", "the first tape")
	empty_hands()


func test_booth() -> void:
	var booth := await enter("TalksBooth") as LabTalksBooth
	var pendant := await enter("TalksPendant") as LabTalksPendant
	await stand(booth, Vector3(0, 0, 0.75))
	var lit := pendant.lit
	await use_on(booth, "Put out the lamp in there" if lit else "Light the lamp in there")
	equal(pendant.lit, not lit, "the lamp in the interview room")
	await use_on(booth, "Light the lamp in there" if lit else "Put out the lamp in there")
	await use_on(booth, "Listen to the other room")
	check(booth.hears, "the speaker is on")
	await use_on(booth, "Stop listening")
	await stand(booth, Vector3(-0.42, 0, 0.75))
	await use_on(booth, "Put on the headphones")
	check(booth.wearing, "the headphones are on")
	booth.wear(false)
	var glass := await enter("TalksGlass") as LabTalksGlass
	await stand(glass, Vector3(0.0, 0, -1.0))
	await use_on(glass, "Pull down the blind")
	check(glass.is_down, "the blind is down")
	await wait_until(func() -> bool: return true, 1.0, "the blind")
	glass.draw_blind(false)


func test_kitchen() -> void:
	var urn := await enter("TalksUrn")
	empty_hands()
	await stand(urn, Vector3(0, -0.9, 1.0))
	await use_on(urn, "Fill a mug")
	await wait_until(func() -> bool: return holding("coffee"), 4.0, "coffee")
	for i: int in 4:
		hands().item.on_use.call(game.player)
	check((hands().item as LabTalksFood).is_empty(), "the coffee is drunk")
	var sink := await enter("TalksSink")
	await stand(sink, Vector3(0, -0.9, 1.0))
	await physics_frames(14)
	await use_on(sink, "Wash the mug")
	await wait_until(func() -> bool: return int(sink.get("washed")) == 1, 4.0, "the washing-up")
	check(hands().item == null, "the mug is on the rack")
	var trays := await enter("TalksTrays")
	await stand(trays, Vector3(0, -0.9, 1.0))
	await use_on(trays, "Take a tray")
	var tray := hands().item as LabTalksTray
	check(tray != null, "a tray")
	var soup := await enter("TalksSoup")
	await stand(soup, Vector3(0, -0.9, 1.0))
	if not soup.get("is_open"):
		await use_on(soup, "Lift the lid")
		await physics_frames(40)
	await use_on(soup, "Ladle some soup")
	await wait_until(func() -> bool: return tray.foods().size() == 1, 4.0, "soup on the tray")
	var pies := await enter("TalksPies")
	await stand(pies, Vector3(0, -0.9, 1.0))
	if not pies.get("is_open"):
		await use_on(pies, "Open the case")
		await wait_until(func() -> bool: return true, 1.0, "the door")
		await physics_frames(40)
	await use_on(pies, "Take some cherry pie")
	equal(tray.foods().size(), 2, "pie on the tray")
	for i: int in 8:
		tray.on_use.call(game.player)
	check(Facts.has("device_used:lab_talks.pie"), "the pie is eaten")
	empty_hands()


func test_grill_and_toast() -> void:
	var griddle := await enter("TalksGriddle")
	empty_hands()
	await stand(griddle, Vector3(0, -0.9, 1.0))
	await use_on(griddle, "Grill a cheese sandwich")
	await wait_until(func() -> bool: return float((griddle.get("browned") as Array)[0]) > 0.9, 30.0, "one golden side")
	await use_on(griddle, "Turn it over")
	await wait_until(func() -> bool: return float((griddle.get("browned") as Array)[1]) > 0.9, 30.0, "the other")
	await use_on(griddle, "Take it off")
	check(holding("sandwich"), "a grilled cheese sandwich")
	empty_hands()
	var toaster := await enter("TalksToaster")
	await stand(toaster, Vector3(0, -0.9, 1.0))
	await use_on(toaster, "Put in some bread")
	await use_on(toaster, "Turn the dial")
	await use_on(toaster, "Push down the lever")
	check(bool(toaster.get("down")), "the bread is down")
	await wait_until(func() -> bool: return not toaster.get("down"), 40.0, "the toast")
	await use_on(toaster, "Take the toast")
	check(holding("toast"), "toast")
	empty_hands()
	var bell := await enter("TalksBell")
	await use_on(bell, "Ring for the Sergeant")


func test_cold_things() -> void:
	var fridge := await enter("TalksFridge")
	empty_hands()
	await stand(fridge, Vector3(0.25, 0, 1.1))
	await use_on(fridge, "Open the refrigerator")
	await physics_frames(60)
	await use_on(fridge, "Look at the lunch box")
	await use_on(fridge, "Take the milk")
	check(holding("milk"), "a bottle of milk")
	empty_hands()
	var machine := await enter("TalksVending")
	machine.call("restore", {})
	await stand(machine, Vector3(0.22, 0, 0.85))
	await use_on(machine, "Feel in the coin return")
	await use_on(machine, "Put in a nickel")
	await use_on(machine, "Pull for moon mallow")
	await wait_until(func() -> bool: return machine.get("fallen") == "moon", 4.0, "something to fall")
	await use_on(machine, "Take the moon mallow")
	check(holding("moon"), "a Moon Mallow")
	empty_hands()


func test_radio_and_samples() -> void:
	var radio := await enter("TalksRadio")
	radio.call("restore", {})
	await stand(radio, Vector3(0, -1.55, 1.15))
	await use_on(radio, "Turn on the radio")
	check(bool(radio.get("on")), "the radio is on")
	await use_on(radio, "Turn the dial")
	await use_on(radio, "Turn off the radio")
	var samples := await enter("TalksSamples")
	samples.call("restore", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	await stand(samples, Vector3(0, -0.86, 0.8))
	await use_on(samples, "Try ")
	equal((samples.get("tried") as Array).max(), 1, "a sample tried")
	var kept: Variant = JSON.parse_string(JSON.stringify(samples.call("capture")))
	samples.call("restore", kept)
	equal((samples.get("tried") as Array).max(), 1, "it is remembered")
	await use_on(samples, "Read Dell's sheet")
	check(hands().item != null, "the sheet")
	empty_hands()


func test_chess_by_mail() -> void:
	var board := await enter("TalksChess") as LabTalksChess
	board.new_game()
	await stand(board, Vector3(0, -1.6, 1.0))
	await use_on(board, "Move for the Sergeant")
	check(game.player.station != null, "at the board")
	check(board.play_white(0x11 + 2, 0x21 + 2), "a pawn moves") # d2 to d3
	check(not board.play_white(0x10, 0x20), "not twice in a row")
	await wait_until(func() -> bool: return board.count == 1 and board.rules.side > 0, 20.0, "the answer from Duluth")
	var place := Array(board.rules.board)
	board.restore(JSON.parse_string(JSON.stringify(board.capture())))
	equal(Array(board.rules.board), place, "the game after loading")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "stepping away")
	await physics_frames(60)
	await use_on(board, "Read the card")


func test_poker() -> void:
	var table := await enter("TalksCards") as LabTalksCards
	equal(LabTalksCards.worth([0, 13, 26, 39, 5])[0], 7, "four aces")
	equal(LabTalksCards.worth([0, 1, 2, 3, 4])[0], 8, "a straight flush from the ace")
	equal(LabTalksCards.worth([0, 14, 28, 42, 9])[0], 0, "nothing")
	await stand(table, Vector3(0.75, 0, 0.3))
	await use_on(table, "Pick up your hand")
	if table.stage != LabTalksCards.DRAW:
		table.next_hand()
	var first: int = table.hands[0][0]
	await number(0)
	check(table.held[0], "a card kept")
	table.draw_cards()
	equal(table.hands[0][0], first, "the kept card stays")
	equal(table.stage, LabTalksCards.SHOWN, "the cards are shown")
	var after: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.next_hand()
	table.restore(after)
	equal(int(table.hands[0][0]), first, "the hand after loading")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "leaving the game")
	await physics_frames(60)
