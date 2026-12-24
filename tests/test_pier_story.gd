extends PierSuite
## The booth, the back rooms, the penny machines and what is written on the walls.


## Stands on the floor in front of a prop and uses one of its parts.
func reach(prop: Node3D, from: Vector3, thing: Interactable, what: String) -> void:
	await stand(prop, from)
	await use(thing, what)


func seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


## What a prop saves, after a trip through a save file.
func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


## A handle by the first words of its prompt.
func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


func held() -> Held:
	return Hands.of(game.player).item


func test_rider_card_and_reward() -> void:
	var booth := await enter("StoryBooth")
	await reach(booth, Vector3(0.2, 0, 1.75), find(booth, "Take a rider's card"), "the ticket machine")
	await wait_until(func() -> bool: return held() != null, 3.0, "a card")
	equal(held().id, &"rider_card", "in hand")
	await press(Hands.USE)
	equal(held().verb, "Lower it", "the card is held up")
	await use(find(booth, "Knock"), "the window")
	equal(pier().tickets(), 0, "tickets for knocking")
	Hands.of(game.player).discard()
	for id: String in Pier.CARD:
		check(not booth.call("is_full"), "full too early")
		Pier.punch(booth, id)
	check(booth.call("is_full"), "ten rides do not fill the card")
	await use(find(booth, "Show your full card"), "the window")
	equal(pier().tickets(), 25, "tickets for a full card")
	equal(held().id, &"pier_globe", "the keepsake")
	await use(find(booth, "Knock"), "the window again")
	equal(pier().tickets(), 25, "paid only once")
	var state: Variant = saved(booth)
	booth.call("restore", false)
	booth.call("restore", state)
	check(booth.get("is_paid"), "the booth forgot it paid")
	check(find(booth, "Take the snow globe") != null, "no more globes")
	await reach(booth, Vector3(-1.35, 0, 1.35), find(booth, "Read the big card"), "the big card")
	check(Captions.showing(self).contains("Every box"), "said: " + Captions.showing(self))


func test_turnstiles_count_walkers() -> void:
	var gate := await enter("StoryTurnstileIn")
	equal(gate.get("count"), 2214, "the count at first")
	await stand(gate, Vector3(0, 0, 1.0))
	game.player.yaw = gate.global_rotation.y
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return gate.to_local(game.player.global_position).z < -0.9, 6.0, "walking through")
	Input.action_release(&"forward")
	await settle()
	equal(gate.get("count"), 2215, "the count after walking through")
	# Halfway and back again is nobody.
	await stand(gate, Vector3(0, 0, -0.9))
	await stand(gate, Vector3(0, 0, -0.3))
	await stand(gate, Vector3(0, 0, -1.1))
	await seconds(0.5)
	equal(gate.get("count"), 2215, "the count after turning back")
	await use(find(gate, "Push"), "the arm")
	await wait_until(func() -> bool: return gate.get("count") == 2216, 2.0, "a push to count")
	await game.floors.load_floor(1)
	await game.floors.load_floor(35)
	gate = await enter("StoryTurnstileIn")
	equal(gate.get("count"), 2216, "the count after coming back")


func test_everything_written_can_be_read() -> void:
	await enter("StoryBooth")
	var count := 0
	for node: Node in game.floors.floor_root.get_node("Generated/Props").get_children():
		if not String(node.name).begins_with("Story"):
			continue
		for paper: Node in node.find_children("*", "Area3D", true, false):
			if paper is Document:
				count += 1
				check(not (paper as Document).data.is_empty(), "no words on " + String(node.name))
	check(count >= 15, "only %d papers" % count)
	var notice := (await enter("StoryNotice")).find_children("*", "Area3D", true, false)[0] as Document
	var booth := await enter("StoryBooth")
	await reach(booth, Vector3(-0.2, 0, 1.9), notice, "the notice")
	check(notice.player != null, "not reading the notice")
	notice.leave()
	var report := (await enter("StoryTurnstileReport")).find_children("*", "Area3D", true, false)[0] as Document
	await reach(report, Vector3(-0.1, -0.79, 0.85), report, "the turnstile report")
	check(report.player != null, "not reading the report")
	report.leave()


func test_places_to_sit() -> void:
	var places: Dictionary[String, Vector3] = {"StoryBench2": Vector3(0, 0, 0.75), "StorySmallChair1": Vector3(-0.3, 0, -0.75), "StoryLostChair": Vector3(0.7, 0, 0.1), "StoryStool": Vector3(0.3, 0, 0.8), "StoryBenchView": Vector3(0, 0, 0.9), "StoryBench7": Vector3(0, 0, 0.75)}
	for id: String in places:
		var chair := await enter(id)
		var seats := chair.find_children("*", "Area3D", true, false).filter(func(node: Node) -> bool: return node is Seat)
		check(not seats.is_empty(), id + " has no seat")
		var seat := seats[0] as Seat
		await stand(chair, places[id])
		await use(seat, id)
		check(seat.sitter != null, "not sitting on " + id)
		game.player.stand()
		await seconds(0.7)
		check(seat.sitter == null, "stuck on " + id)


func test_toys() -> void:
	var jack := await enter("StoryJack")
	var table := await enter("StoryToyTable")
	await stand(table, Vector3(-0.85, 0, 0.55))
	var crank := find(jack, "Turn the crank")
	for i: int in 6:
		if jack.get("is_out"):
			break
		await use(crank, "the crank")
		await wait_until(func() -> bool: return not jack.get("_busy"), 6.0, "a turn of the crank")
	check(jack.get("is_out"), "he never came out")
	await use(crank, "the jack")
	await wait_until(func() -> bool: return not jack.get("is_out"), 3.0, "him to go back in")
	var top := await enter("StoryTop")
	await stand(table, Vector3(0.75, 0, 0.3))
	await use(find(top, "Spin"), "the top")
	await wait_until(func() -> bool: return float(top.get("left")) > 10.0, 4.0, "the top to spin")
	var blocks := await enter("StoryBlocks")
	blocks.call("restore", [1.0, 1.0, 1.0, 0.0, 0.0])
	await stand(table, Vector3(0.05, 0, -0.85))
	var before := String(blocks.call("spelled"))
	await use(find(blocks, "Turn the block"), "a block")
	await seconds(0.6)
	check(String(blocks.call("spelled")) != before, "the block did not turn")
	blocks.call("restore", saved(blocks))
	blocks.call("tidy")
	check(blocks.call("spelled") != "IVY", "they moved while somebody stood there")
	await stand(table, Vector3(-1.4, 0, 4.6))
	game.player.yaw = PI
	await settle()
	blocks.call("tidy")
	equal(blocks.call("spelled"), "IVY", "the blocks behind their back")


func test_unclaimed_things() -> void:
	var shelf := await enter("StoryShelf")
	await stand(shelf, Vector3(0.45, 0, 1.0))
	await use(find(shelf, "Take the bear"), "the bear")
	equal(held().id, &"pier_bear", "in hand")
	await use(find(shelf, "Put the bear back"), "the empty place")
	check(held() == null, "still holding the bear")
	await reach(shelf, Vector3(-0.4, 0, 1.0), find(shelf, "Tap the drum"), "the drum")
	await use(find(shelf, "Listen"), "the shell")
	check(Captions.showing(self).contains("pier"), "the shell is silent")
	var chart := await enter("StoryHeightChart")
	await reach(chart, Vector3(0, 0, 0.7), find(chart, "Be measured"), "the chart")
	check(Captions.showing(self).contains("inches"), "not measured")
	var desk := await enter("StoryLostDesk")
	await reach(desk, Vector3(-0.2, 0, 0.75), find(desk, "Ring"), "the bell")


func test_painting_the_horse() -> void:
	var horse := await enter("StoryHorse")
	var pots := await enter("StoryPaint")
	await reach(horse, Vector3(0.2, 0, 1.1), find(horse, "Paint the saddle"), "the saddle")
	check(Captions.showing(self).contains("brush"), "painted without a brush")
	await reach(pots, Vector3(0, -0.9, 0.85), find(pots, "Dip the brush: coral"), "the coral pot")
	equal(held().id, &"pier_brush", "in hand")
	for part: String in ["saddle", "blanket", "coat", "tail", "hooves", "straps", "mane"]:
		await stand(horse, Vector3({"tail": -0.75, "coat": -0.45, "mane": 0.45, "straps": 0.7}.get(part, 0.0), 0, 1.0))
		await use(horse.get_node_or_null("%s" % part.capitalize()) as Interactable if horse.has_node(part.capitalize()) else horse.find_child(part.capitalize(), true, false) as Interactable, "the " + part)
		await wait_until(func() -> bool: return not horse.get("_busy"), 3.0, "the brush")
	check(horse.call("is_done"), "bare wood is left")
	check(pier().memory.get("painted", false), "the pier did not hear of it")
	var state: Variant = saved(horse)
	horse.call("restore", state)
	equal((state as Dictionary)["saddle"], "b5524a", "the saddle's color")


func test_bulbs() -> void:
	var bulbs := await enter("StoryBulbs")
	equal(bulbs.call("lit"), 2, "bulbs lit at first")
	await stand(bulbs, Vector3(0, -0.9, 0.95))
	await use(find(bulbs, "Take a bulb"), "the crate")
	equal(held().id, &"pier_bulb", "in hand")
	await press(Hands.USE)
	held().data["kind"] = 1
	await use(find(bulbs, "Screw in"), "an empty socket")
	equal(bulbs.call("lit"), 3, "bulbs lit after one more")
	check(held() == null, "the bulb is still in hand")
	await use(find(bulbs, "Take the bulb out"), "a full socket")
	equal(held().id, &"pier_bulb", "taken out")
	await use(find(bulbs, "Try a bulb"), "the tester")
	var state: Variant = saved(bulbs)
	bulbs.call("restore", state)
	equal((bulbs.get("sockets") as Array)[5], 1, "the bulb in the tester")
	var oil := await enter("StoryOil")
	await reach(oil, Vector3(0, -0.9, 0.9), find(oil, "Take an oil can"), "the oil can")
	equal(held().id, &"pier_oil", "in hand")


func test_control_board() -> void:
	var board := await enter("StoryBoard")
	var news: Array[Dictionary] = []
	pier().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"switched":
			news.append(about))
	await reach(board, Vector3(-0.3, -0.95, 1.0), board.get_node("Switch bumpers") as Interactable, "a switch")
	equal(news.size(), 1, "switches thrown")
	check(news.size() == 1 and news[0].id == "bumpers" and not news[0].on, "the wrong switch")
	check(not board.call("is_lit", "wheel"), "a lamp for a ride that is still")
	Pier.punch(board, "wheel")
	check(board.call("is_lit", "wheel"), "no lamp for the wheel")
	pier().tell(&"started", {"id": "coaster"})
	pier().tell(&"stopped", {"id": "coaster"})
	check(board.call("is_lit", "coaster"), "the coaster's lamp went out at once")
	await game.floors.load_floor(1)
	await game.floors.load_floor(36)
	equal((pier().memory["circuits"] as Dictionary)["bumpers"], false, "the switch after coming back")


func test_office() -> void:
	var desk := await enter("StoryOfficeDesk")
	await stand(desk, Vector3(0.45, 0, -1.2))
	await use(find(desk, "Open the drawer"), "the top drawer")
	await seconds(0.6)
	var diary := desk.find_child("Diary", true, false) as Document
	await use(diary, "the diary")
	check(diary.player != null, "not reading the diary")
	diary.leave()
	var state: Variant = saved(desk)
	equal(state, [true, false, false], "the drawers")
	desk.call("restore", [false, false, true])
	await settle()
	await use(find(desk, "Try the stamp"), "the stamp")
	desk.call("restore", [false, true, false])
	await settle()
	await use(find(desk, "Take a taffy"), "the taffy")
	equal(held().id, &"pier_taffy", "in hand")
	await press(Hands.USE)
	check(held() == null, "the taffy is not eaten")


func test_telephone() -> void:
	var phone := await enter("StoryPhone")
	var line := phone.get_node("Station") as PropStation
	await reach(phone, Vector3(0, -0.787, 0.85), line, "the telephone")
	check(line.in_use(), "the telephone was not picked up")
	phone.call("dial", 1)
	await wait_until(func() -> bool: return Captions.showing(self).begins_with("Lost children"), 6.0, "Mrs. Abernathy")
	phone.call("dial", 3)
	await wait_until(func() -> bool: return Captions.showing(self).contains("organ"), 6.0, "the bandstand")
	phone.call("dial", 0)
	line.leave()
	await seconds(3.0)
	check(not Captions.showing(self).begins_with("Cloud Pier"), "it answered after hanging up")


func test_model() -> void:
	var model := await enter("StoryModel")
	await reach(model, Vector3(0, 0, 1.1), find(model, "Switch the model on"), "the model")
	check(model.get("is_on"), "the model is off")
	var was := (model.get("_carousel") as Node3D).rotation.y
	await seconds(0.8)
	check((model.get("_carousel") as Node3D).rotation.y != was, "it does not turn")
	model.call("restore", false)
	model.call("restore", true)
	check(model.get("is_on"), "the switch was forgotten")


func test_safe() -> void:
	var safe := await enter("StorySafe")
	var wheels := safe.get_node("Wheels") as PropStation
	await reach(safe, Vector3(0, 0, 1.15), wheels, "the wheels")
	check(wheels.in_use(), "not at the wheels")
	safe.call("pull")
	check(not safe.get("is_open"), "it opened at the wrong date")
	Input.action_press(&"forward")
	await seconds(0.7)
	Input.action_release(&"forward")
	check(int((safe.get("shown") as Array)[0]) != 9, "the wheel did not turn")
	await press(&"right")
	equal(safe.get("_picked"), 1, "the picked wheel")
	for i: int in 3:
		while int((safe.get("shown") as Array)[i]) != [5, 30, 24][i]:
			safe.call("turn", i, 1)
	safe.call("pull")
	check(safe.get("is_open"), "it stayed shut at the right date")
	check(game.player.station == null, "still at the wheels")
	await seconds(1.1)
	await stand(safe, Vector3(0.15, 0, 1.0))
	var letter := safe.get_node("Letter") as Document
	await use(letter, "the letter")
	check(letter.player != null, "not reading the letter")
	letter.leave()
	var ticket := safe.get_node("Ticket") as Document
	await use(ticket, "the ticket")
	ticket.leave()
	var state: Variant = saved(safe)
	safe.call("restore", {"shown": [1, 1, 1], "known": false, "open": false})
	safe.call("restore", state)
	check(safe.get("is_known"), "the safe forgot")


func test_telescopes() -> void:
	var scope := await enter("StoryTelescopeNorth")
	var station := scope.get_node("Station") as PropStation
	await reach(scope, Vector3(0, 0, 0.9), station, "the telescope")
	await seconds(0.6)
	check(station.in_use(), "not looking")
	var wide := station.field_of_view
	for i: int in 2:
		await press(&"fire")
		await settle()
	await seconds(0.8)
	check(station.field_of_view < wide * 0.4, "it does not bring anything closer")
	var way: Vector2 = scope.call("balloon_way")
	check(absf(way.x) < 40.0 and way.y > 0.0, "the balloon is out of reach at %s" % way)
	scope.set("_aim", way)
	await wait_until(func() -> bool: return scope.get("has_seen"), 2.0, "the balloon")
	station.leave()
	await settle()
	check(game.player.station == null and game.player.camera.global_position.distance_to(scope.global_position) < 3.0, "the eyes stayed outside")
	await seconds(0.7)
	var other := await enter("StoryTelescopeEast")
	await reach(other, Vector3(0, 0, 0.9), other.get_node("Station") as PropStation, "the other telescope")
	(other.get_node("Station") as PropStation).leave()


func test_fortune_teller() -> void:
	var zora := await enter("StoryTeller")
	await reach(zora, Vector3(0, 0, 1.2), zora.get_node("Ask") as Interactable, "Madame Zora")
	await wait_until(func() -> bool: return int(zora.get("asked")) == 1, 8.0, "a fortune")
	zora.call("restore", saved(zora))
	await use(find(zora, "Take the card"), "the card")
	equal(held().id, &"pier_fortune", "in hand")
	check(String(held().data["text"]).length() > 5, "nothing on the card")
	zora.call("restore", {"asked": 0, "given": [], "waiting": ""})
	var told: Dictionary[String, bool] = {}
	Pier.punch(zora, "coaster")
	for i: int in 24:
		zora.set("asked", i)
		told[String(zora.call("choose"))] = true
	equal(told.size(), 24, "different fortunes in 24")
	check(told.keys().any(func(text: String) -> bool: return text.contains("second hill")), "nothing about the coaster")
	check(told.has("You asked before. It is still true."), "she forgot being asked")
	# Leaving while she thinks breaks nothing.
	zora.set("asked", 30)
	await use(zora.get_node("Ask") as Interactable, "Madame Zora")
	await game.floors.load_floor(1)
	await seconds(5.0)


func test_grip() -> void:
	var tester := await enter("StoryGrip")
	var station := tester.get_node("Station") as PropStation
	await reach(tester, Vector3(0, 0, 1.0), station, "the handles")
	await settle()
	Input.action_press(&"fire")
	await seconds(1.2)
	check(float(tester.get("_level")) > 0.3, "the needle does not move")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return int(tester.get("best")) >= 0, 3.0, "a verdict")
	var best := int(tester.get("best"))
	tester.call("restore", saved(tester))
	equal(tester.get("best"), best, "the best squeeze")
	await seconds(2.0)
	Input.action_press(&"fire")
	await seconds(0.3)
	station.leave()
	Input.action_release(&"fire")
	await seconds(1.0)
	check(not tester.get("_is_squeezing"), "it is still being squeezed")


func test_mutoscope() -> void:
	var viewer := await enter("StoryMutoscope")
	await reach(viewer, Vector3(0, 0, 0.95), viewer.get_node("Viewer") as Interactable, "the viewer")
	var station := viewer.get_node("Viewer") as MutoscopeStation
	check(station.player != null, "not looking in")
	var from := station.place()
	Input.action_press(&"forward")
	await seconds(1.0)
	Input.action_release(&"forward")
	check(station.place() != from, "the cards do not turn")
	station.leave()


func test_penny_press() -> void:
	var press_ := await enter("StoryPress")
	var station := press_.get_node("Station") as PropStation
	await reach(press_, Vector3(0, 0, 1.0), station, "the press")
	await press(&"right")
	equal(press_.get("picked"), 1, "the picture")
	Input.action_press(&"forward")
	await seconds(0.8)
	Input.action_release(&"forward")
	station.leave() # Halfway, and back again
	await settle()
	await use(station, "the press again")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return int(press_.get("waiting")) >= 0, 9.0, "a penny")
	Input.action_release(&"forward")
	station.leave()
	press_.call("restore", saved(press_))
	await seconds(0.7)
	await use(find(press_, "Take the penny"), "the tray")
	equal(held().data["design"], 1, "the picture on the penny")
	await press(Hands.USE)
	check(int(press_.get("waiting")) < 0, "the tray is still full")


func test_scale() -> void:
	var scale_ := await enter("StoryScale")
	var station := scale_.get_node("Station") as PropStation
	await reach(scale_, Vector3(0, 0, 1.0), station, "the scale")
	await wait_until(func() -> bool: return not (scale_.get("_slip") as Label3D).text.is_empty(), 5.0, "an opinion")
	station.leave()
	await wait_until(func() -> bool: return absf(float(scale_.get("_shown"))) < 0.3, 8.0, "the needle to come home")
	equal(int(saved(scale_)), 1, "visits")


func test_strings_follow_their_switch() -> void:
	var lamps := await enter("StoryLampsSouth1A")
	check(not PierStoryModels.is_near(lamps, 1.0), "standing on a string of lamps")
	(pier().memory.get_or_add("circuits", {}) as Dictionary)["coaster"] = false
	pier().tell(&"switched", {"id": "coaster", "on": false})
	await seconds(0.6)
	var paint: ShaderMaterial = (lamps.get("_bulbs") as PierBulbs).get("_paint")
	equal(float(paint.get_shader_parameter(&"power")), 0.0, "the lamps' light")
	pier().tell(&"switched", {"id": "coaster", "on": true})
	await seconds(0.8)
	equal(float(paint.get_shader_parameter(&"power")), 1.0, "the lamps' light after")
