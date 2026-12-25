extends RomeSuite
## The speeches from the rostra, Artemidorus's paper, the mantle, the money and the gallery.


## A handle by the first words of its prompt.
func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Climbs the steps' top and takes the pulpit.
func ascend() -> RomeForumRostra:
	var rostra := await enter("ForumRostra") as RomeForumRostra
	await stand(rostra, Vector3(0, 1.2, 0.35))
	await get_tree().create_timer(0.7).timeout # The camera may still be on its way back.
	await use(find(rostra, "Speak"), "the pulpit")
	check(game.player.station != null, "not at the pulpit")
	await get_tree().create_timer(0.3).timeout
	return rostra


## Speaks for one side to the end. `choose` picks from what is offered. With `well`, every
## pause and every stress is kept.
func perform(rostra: RomeForumRostra, side: Key, choose: Callable, well: bool) -> void:
	if game.player.station == null:
		return
	var limit := Engine.get_physics_frames() + 300 * Engine.physics_ticks_per_second
	await key(side)
	var stressed := false
	Engine.time_scale = 2.0 if well else 4.0 # A stress may be a quarter of a second off.
	while rostra.doing != RomeForumRostra.Doing.END and Engine.get_physics_frames() < limit:
		match rostra.doing:
			RomeForumRostra.Doing.ASK:
				stressed = false
				if not well or rostra.noise_now() < 0.15:
					var pick: int = choose.call(rostra._offered)
					await key((KEY_1 + pick) as Key)
			RomeForumRostra.Doing.SAY:
				if well and not stressed and rostra._clock >= rostra.stress_time() - 0.05:
					stressed = true
					await press(&"fire")
			RomeForumRostra.Doing.HOLD:
				if rostra._clock > (4.5 if well else 1.2):
					await press(&"fire")
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	equal(rostra.doing, RomeForumRostra.Doing.END, "how the speech stands")


func line_index(offered: Array, id: String) -> int:
	for i: int in offered.size():
		if String((offered[i] as Dictionary).get("say", "")) == id:
			return i
	return -1


func test_rome_forum_antony_sets_rome_on_fire() -> void:
	var rostra := await ascend()
	var heard: Array[Dictionary] = []
	rome().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"speech":
			heard.append(about))
	await perform(rostra, KEY_2, func(offered: Array) -> int:
		for wanted: String in ["crown", "daggers", "patience"]:
			var at := line_index(offered, wanted)
			if at >= 0 and rostra.heart >= float((offered[at] as Dictionary).get("need", 0)):
				return at
		return 0, true)
	equal(rostra.ending, "mutiny", "the ending at %d" % roundi(rostra.heart))
	equal(heard, [{"side": "antony", "ending": "mutiny"}], "news")
	check(rome().has_played("3.2"), "the scene does not count")
	var crowd := RomeForumCrowd.near(rostra)
	var bier := get_tree().get_first_node_in_group(RomeForumBier.GROUP) as RomeForumBier
	check(crowd.is_marching() and bier.is_burning(), "no fire")
	await wait_until(func() -> bool: return game.player.station == null, 16.0, "the speech to end")
	await wait_until(func() -> bool: return not crowd.is_marching(), 20.0, "the torches to go out by the gates")
	game.player.yaw = PI
	await wait_until(func() -> bool: return bier.is_gone, 25.0, "the bier to burn")
	var state: Variant = saved(bier)
	bier.restore(false)
	bier.restore(state)
	check(bier.is_gone, "the bier forgot it burned")
	var record := game.floors.floor_root.get_node(^"Generated/Props/ForumRecord") as RomeForumBoard
	equal(record.times_ended("mutiny"), 1, "written down")


func test_rome_forum_other_endings() -> void:
	var rostra := await ascend()
	await perform(rostra, KEY_2, func(offered: Array) -> int:
		var at := line_index(offered, "drachmas")
		return at if at >= 0 else 0, false)
	equal(rostra.ending, "sold", "reading the will too soon")
	await press(&"leave")
	equal(game.player.station, null, "left in the middle")
	check(not Captions.is_asking(rostra), "still asking")
	rostra = await ascend()
	await perform(rostra, KEY_2, func(offered: Array) -> int:
		for i: int in offered.size():
			if (offered[i] as Dictionary).has("act"):
				return i
		return 0, false)
	equal(rostra.ending, "kept", "never reading the will")
	await press(&"leave")


func test_rome_forum_brutus_is_offered_a_crown() -> void:
	var rostra := await ascend()
	var honor := game.floors.floor_root.get_node(^"Generated/Props/ForumGalleryHonor")
	check(not honor.get("is_filled"), "a statue before any speech")
	await perform(rostra, KEY_1, func(offered: Array) -> int:
		var at := line_index(offered, "slaves")
		return at if at >= 0 and rostra.heart >= float((offered[at] as Dictionary).get("need", 0)) else 0, true)
	equal(rostra.ending, "crowned", "the ending at %d" % roundi(rostra.heart))
	await wait_until(func() -> bool: return game.player.station == null, 16.0, "the speech to end")
	game.player.yaw = PI
	await wait_until(func() -> bool: return bool(honor.get("is_filled")), 8.0, "Brutus's statue")
	var state: Variant = saved(honor)
	honor.call("restore", false)
	honor.call("restore", state)
	check(honor.get("is_filled"), "the statue is forgotten")


func test_rome_forum_brutus_badly() -> void:
	var rostra := await ascend()
	await perform(rostra, KEY_1, func(offered: Array) -> int: return offered.size() - 1, false)
	check(rostra.ending in ["deserted", "content"], "hurried and tactless, and they said " + rostra.ending)
	check(String(RomeForumRostra.LAST_WORDS[rostra.ending]).length() > 0, "no last words")


func test_rome_forum_artemidorus_is_not_read() -> void:
	var stone := await enter("ForumWaitingStone") as RomeForumArtemidorus
	await stand(stone, Vector3(-0.2, 0, -1.0))
	await use(find(stone, "Stand where"), "the stone")
	await press(&"fire")
	equal(stone.offers, 0, "offered to nobody")
	for i: int in 3:
		await wait_until(func() -> bool: return stone.caesar < 1.3 and not stone._busy, 15.0, "Caesar to come near")
		await press(&"fire")
		equal(stone.offers, i + 1, "times offered")
	await wait_until(func() -> bool: return not stone.is_passing, 40.0, "Caesar to go by")
	check(rome().has_played("2.3"), "the scene does not count")
	equal(int(rome().memory["artemidorus_offers"]), 3, "remembered")
	await press(&"leave")
	equal(game.player.station, null, "still on the stone")


func test_rome_forum_mantle_and_money() -> void:
	var mantle := await enter("ForumMantle") as RomeForumMantle
	await stand(mantle, Vector3(0, 0, 1.2))
	await use(find(mantle, "Look at the longest"), "Brutus's rent")
	check(mantle.seen == [2], "seen %s" % [mantle.seen])
	for i: int in [0, 1, 3, 4, 5, 6]:
		mantle.look_at_rent(i)
	check(Captions.showing(self).contains("Three have names"), "said " + Captions.showing(self))
	var state: Variant = saved(mantle)
	mantle.restore([])
	mantle.restore(state)
	equal(mantle.seen.size(), 7, "rents remembered")
	var table := await enter("ForumBequest") as RomeForumBequest
	await stand(table, Vector3(0.3, 0, 0.9))
	await use(find(table, "Count out"), "the money")
	await get_tree().create_timer(0.2).timeout
	await press(&"fire")
	equal(table.count, 1, "one coin")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return table.count == RomeForumBequest.SHARE, 15.0, "seventy-five drachmas")
	Input.action_release(&"fire")
	equal(table.shares, 1, "citizens paid")
	state = saved(table)
	table.restore({})
	table.restore(state)
	equal(table.count, 75, "coins remembered")
	await press(&"extra")
	equal(table.count, 0, "coins put back")
	await press(&"leave")


func test_rome_forum_gallery() -> void:
	var clock := await enter("ForumGalleryClock", 32) as RomeForumClock
	await stand(clock, Vector3(0, 0, 1.3))
	var heard: Array[StringName] = []
	rome().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	await use(find(clock, "Let the water"), "the clock")
	await wait_until(func() -> bool: return &"clock_struck" in heard, 15.0, "three o'clock")
	var state: Variant = saved(clock)
	clock.restore({"hour": 0.0})
	clock.restore(state)
	equal(clock.hour, 3.0, "the hour remembered")
	await use(find(clock, "Pour the hours"), "the clock again")
	equal(clock.hour, 0.0, "the hour poured back")
	var caps := await enter("ForumGalleryCaps", 32)
	await stand(caps, Vector3(0, 0, -0.8))
	for i: int in 3:
		await use(find(caps, "Throw up"), "the caps")
	equal(caps.get("thrown"), 3, "caps thrown")
	var bodies := caps.find_children("*", "RigidBody3D", true, false)
	await wait_until(func() -> bool: return (bodies[0] as Node3D).global_position.y < caps.global_position.y - 1.5, 6.0, "a cap to reach the square")
	var dial := await enter("ForumGallerySundial", 32)
	await stand(dial, Vector3(0, 0, 0.8))
	await use(find(dial, "Read"), "the sundial")
	rome().strike(1.0)
	check(dial.get("has_seen"), "nothing to read by lightning")


func test_rome_forum_playbill_marks_what_was_played() -> void:
	for level: int in range(31, 35):
		var bill := await enter("ForumPlaybill%d" % level, level) as RomeForumBoard
		await stand(bill, Vector3(0, -1.12, 0.9))
		await use(find(bill, "Read the playbill"), "the playbill on %d" % level)
		check(game.player.station != null, "not reading on %d" % level)
		await press(&"leave")
		if level == 31:
			check(not bill.is_played("4.3"), "marked too early")
			Rome.play(bill, "4.3")
		check(bill.is_played("4.3"), "not marked on %d" % level)
	equal(RomeForumBoard.PLACES.size(), Rome.SCENES.size(), "places")
	var lion := await enter("ForumFountain")
	await stand(lion, Vector3(0, 0, 1.1))
	await use(find(lion, "Stop"), "the lion")
	var state: Variant = saved(lion)
	lion.call("restore", true)
	lion.call("restore", state)
	check(not lion.get("running"), "the lion forgot to be quiet")
