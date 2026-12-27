extends RestaurantSuite
## The restaurant's kitchen and passage, worked the way a player would.


func _hands() -> Hands:
	return Hands.of(game.player)


func _held() -> String:
	return String(_hands().item.id) if _hands().item != null else ""


## Steps up to a job and starts it.
func _start(job: RestKitchenWork, from: Vector3) -> void:
	_hands().discard()
	await reach(job, from, job.work, job.work.prompt)
	await wait_until(func() -> bool: return job.work.in_use(), 2.0, "the job to start")
	await settle()


## Points at something and presses the button on it once.
func _press_on(job: RestKitchenWork, id: String) -> void:
	job.point_at(id)
	await get_tree().process_frame
	equal(job.pointed(), id, "what the hand points at")
	job._click(id)
	await get_tree().process_frame


## Moves the hand to and fro with the button down until something is so.
func _rub(job: RestKitchenWork, middle: Vector3, wide: Vector2, done: Callable, what: String) -> void:
	var beat := [0.0]
	job.down = true
	await wait_until(func() -> bool:
		beat[0] += 0.35
		job.hand = middle + Vector3(sin(beat[0]) * wide.x, 0, sin(beat[0] * 0.73) * wide.y)
		return done.call(), 40.0, what)
	job.down = false


func test_restaurant_kitchen_consomme_clears() -> void:
	var job := await enter("KitchenConsomme") as RestKitchenConsomme
	job.reset()
	await _start(job, Vector3(-1.7, 0, 1.45))
	await _press_on(job, "whites")
	equal(job.stage, "whisk", "after the whites")
	await _rub(job, RestKitchenConsomme.POT, Vector2(0.08, 0.08), func() -> bool: return job.stage == "heat", "the whites to be whisked in")
	job.hand = Vector3(-1.6, 1.08, 0.5)
	job.gas = 0.5
	job.heat = 0.55
	await physics_frames(4)
	check(job.work.hint.contains("not hot enough"), "no word that the gas is too low: " + job.work.hint)
	job.gas = 1.0
	await physics_frames(4)
	job.heat = 0.35
	await physics_frames(4)
	check(job.work.hint.contains("too fast"), "no word that it heats too fast: " + job.work.hint)
	job.rushed = 0.0
	job.heat = 0.0
	job.gas = 0.76
	await wait_until(func() -> bool: return job.clear >= 1.0, 70.0, "the broth to clear")
	check(job.heat < RestKitchenConsomme.BOILS, "a patient pot must not boil")
	check(job.raft > 0.95, "the raft should have set")
	# It is all there after a save.
	var kept := saved(job)
	job.restore(kept)
	equal(job.stage, "heat", "stage after loading")
	check(job.clear > 0.99, "clearness after loading")
	await _press_on(job, "pot")
	equal(job.stage, "ladle", "after the hole")
	for i: int in 6:
		if job.stage != "ladle":
			break
		job.down = false
		job.hand = RestKitchenConsomme.POT
		await _press_on(job, "pot")
		equal(job.ladled, 1.0, "the ladle")
		job.hand = RestKitchenConsomme.TUREEN
		await wait_until(func() -> bool: # Pour in sips.
			job.down = job.cloth < 0.4
			return job.ladled <= 0.0 or job.stage != "ladle", 20.0, "the ladle to empty")
		job.down = false
		await wait_until(func() -> bool: return job.cloth <= 0.01 or job.stage != "ladle", 10.0, "the cloth to drain")
	await wait_until(func() -> bool: return job.stage == "done" and job._offers("tureen") != "", 10.0, "a look at the coin")
	check(job.quality() > 0.9, "patience should pay: %.2f" % job.quality())
	job._click("tureen")
	await settle()
	equal(_held(), "dish:consomme", "in hand")
	check(float(_hands().item.data.quality) > 0.9, "quality on the plate")
	equal(job.stage, "cold", "a new pot")
	_hands().discard()


func test_restaurant_kitchen_consomme_forgives_a_boil() -> void:
	var job := await enter("KitchenConsomme") as RestKitchenConsomme
	job.restore({"stage": "heat", "whisked": 1.0, "gas": 1.0, "heat": 0.9, "raft": 1.0, "clear": 0.8})
	await _start(job, Vector3(-1.7, 0, 1.45))
	job.hand = Vector3(-1.6, 1.08, 0.5)
	await wait_until(func() -> bool: return job.boiled > 0.25, 30.0, "the pot to boil")
	check(job.work.hint.contains("boiling"), "no word that it boils")
	check(job.clear < 0.8, "boiling should cloud it")
	check(job.quality() >= 0.2, "nothing can fail")
	job.work.leave()
	job.reset()


func test_restaurant_kitchen_sole_is_turned_once() -> void:
	var job := await enter("KitchenSole") as RestKitchenSole
	job.reset()
	await _start(job, Vector3(1.75, 0, 1.45))
	await _rub(job, RestKitchenSole.TRAY, Vector2(0.09, 0.05), func() -> bool: return job.stage == "butter", "the fish to be floured")
	await wait_until(func() -> bool: return job._offers("butter") != "", 3.0, "the fish to land")
	await _press_on(job, "butter")
	await wait_until(func() -> bool: return job.brown > 0.9, 30.0, "the butter to brown")
	await _press_on(job, "fish")
	equal(job.stage, "first", "in the pan")
	for i: int in 3:
		await wait_until(func() -> bool: return not job._flying and not job._busy_spoon, 4.0, "the spoon")
		await _press_on(job, "pan")
	await wait_until(func() -> bool: return job.cooked[0] > 0.95, 20.0, "the first side")
	var kept := saved(job)
	job.restore(kept)
	equal(job.basted[0], 3, "basting after loading")
	await key(KEY_W)
	equal(job.stage, "second", "after the flick")
	for i: int in 3:
		await wait_until(func() -> bool: return not job._flying and not job._busy_spoon, 4.0, "the spoon")
		await _press_on(job, "pan")
	await wait_until(func() -> bool: return job.cooked[1] > 0.95, 20.0, "the second side")
	await _press_on(job, "plate")
	await wait_until(func() -> bool: return not job._flying, 3.0, "the plate")
	await _press_on(job, "lemon")
	await _press_on(job, "parsley")
	check(job.quality() > 0.95, "that was a perfect sole: %.2f" % job.quality())
	job._click("plate")
	await settle()
	equal(_held(), "dish:sole", "in hand")
	_hands().discard()


func test_restaurant_kitchen_sauces_have_names() -> void:
	var job := await enter("KitchenSauces") as RestKitchenSauces
	job.restore({})
	await _start(job, Vector3(0, 0, 0.95))
	for id: String in ["butter", "flour", "milk"]:
		await _press_on(job, id)
		await wait_until(func() -> bool: return not job._busy, 4.0, "the jar to go back")
	job.taste()
	check(Captions.showing(job).contains("Lumps"), "it has not been whisked")
	await _rub(job, RestKitchenSauces.PAN, Vector2(0.05, 0.05), func() -> bool: return job.smooth >= 1.0, "a smooth sauce")
	job.taste()
	check(Captions.showing(job).begins_with("Béchamel"), "a béchamel: " + Captions.showing(job))
	await _press_on(job, "cheese")
	await wait_until(func() -> bool: return not job._busy, 4.0, "the jar to go back")
	equal(String(job.recipe().get("id", "")), "mornay", "with cheese")
	job.smooth = 1.0
	job.taste()
	equal(job.found.size(), 2, "sauces found")
	job.restore(saved(job))
	equal(job.found.size(), 2, "sauces found after loading")
	equal(job.parts.size(), 4, "parts after loading")
	job.work.leave()
	# No two sauces may be made of the same things.
	var seen: Array[String] = []
	for sauce: Dictionary in job._data.sauces:
		var parts: Array = (sauce.parts as Array).duplicate()
		parts.sort()
		check(not seen.has("+".join(parts)), "two sauces like " + String(sauce.name))
		seen.append("+".join(parts))


func test_restaurant_kitchen_chops_for_the_pot() -> void:
	var job := await enter("KitchenBoard") as RestKitchenBoard
	job.restore({})
	await _start(job, Vector3(0, 0, 0.95))
	for i: int in 8:
		job.cut(RestKitchenBoard.BOARD.x - 0.08 + i * 0.02)
	equal(job.cuts.size(), 8, "cuts")
	equal(job._pieces.size(), 9, "pieces on the board")
	job.restore(saved(job))
	equal(job._pieces.size(), 9, "pieces after loading")
	await job.scrape()
	equal(job.bowl, 9, "slices in the bowl")
	job.work.leave()
	await get_tree().create_timer(0.8).timeout # The eyes take a moment to come back up.
	await reach(job, Vector3(0.86, 0, 0.9), find(job, "Take the bowl"), "the bowl")
	equal(_held(), "chopped", "in hand")
	var stove := await enter("KitchenRange")
	await reach(stove, Vector3(-1.35, 0, -1.2), find(stove, "Lift the lid"), "the stock pot")
	equal(int(stove.get(&"fed")), 1, "in the pot")
	equal(_held(), "", "in hand after")


func test_restaurant_kitchen_pass_sends_dishes_out() -> void:
	var prop := await enter("KitchenPass") as RestKitchenPass
	var floor_node := restaurant()
	_hands().discard()
	floor_node.tell(&"ticket", {"course": "duck"})
	check(prop.tickets.has("duck"), "a ticket for the duck")
	_hands().take(RestDish.held("sole", 0.8))
	await reach(prop, Vector3(0, 0, 1.0), find(prop, "The pass"), "a place on the pass")
	equal(_held(), "", "in hand after setting it down")
	var rings := [0]
	var count := func(what: StringName, about: Dictionary) -> void:
		if what == &"bell" and about.get("at", "") == "pass":
			rings[0] += 1
	floor_node.news.connect(count)
	await use(find(prop, "Ring for service"), "the bell")
	floor_node.news.disconnect(count)
	equal(rings[0], 1, "news of the bell")
	check(true in prop.rung, "something is rung for")
	prop.restore(saved(prop))
	check(true in prop.rung, "still rung for after loading")
	await stand(prop, Vector3(0, 0, 1.0))
	await look_at_point(prop.to_global(Vector3(0, 1.0, 9.0)))
	await wait_until(func() -> bool: return prop.sent == 1, 12.0, "it to be fetched")
	check(floor_node.has_served("sole"), "the sole was served")
	check(not prop.tickets.has("sole"), "its ticket is gone")


func test_restaurant_kitchen_washing_up() -> void:
	var job := await enter("KitchenSink") as RestKitchenSink
	job.restore({"waiting": 0, "returned": 0, "racked": 0})
	_hands().discard()
	_hands().take(RestDish.held_from({"course": "sole", "quality": 1.0, "left": 0.0}))
	await reach(job, Vector3(-1.15, 0, 0.95), find(job, "Look at the dirty"), "the pile")
	equal(job.waiting, 1, "plates waiting")
	await use(find(job, "Turn on the hot"), "the hot tap")
	check(job.running[0], "the tap should run")
	job._run(0, false, true)
	await _start(job, Vector3(0, 0, 0.95))
	equal(job.dirt.size(), RestKitchenSink.SPOTS, "spots on the plate")
	await _rub(job, RestKitchenSink.WASH, Vector2(0.12, 0.12), func() -> bool: return job.racked == 1, "a clean plate")
	job.restore(saved(job))
	equal(job.racked, 1, "plates racked after loading")
	job.work.leave()


func test_restaurant_kitchen_silver_shines() -> void:
	var job := await enter("KitchenSilver") as RestKitchenSilver
	job.restore({})
	await _start(job, Vector3(0, 0, 0.85))
	check(job.tarnish() > 0.95, "it begins black")
	job.rub(Vector3.ZERO, 1.0)
	var kept := job.tarnish()
	check(kept < 0.98, "one rub should show")
	job.restore(saved(job))
	check(absf(job.tarnish() - kept) < 0.01, "tarnish after loading")
	await _rub(job, RestKitchenSilver.LIES, Vector2(0.3, 0.2), func() -> bool: return job.polished == 1, "a bright tray")
	await wait_until(func() -> bool: return job.piece == 1 and not job._busy, 12.0, "the cloche")
	job.work.leave()


func test_restaurant_kitchen_small_things_work() -> void:
	var stove := await enter("KitchenRange") as RestKitchenRange
	_hands().discard()
	await reach(stove, Vector3(0, 0, 1.6), find(stove, "Open the oven"), "an oven")
	check(true in stove.open, "an oven is open")
	stove.restore(saved(stove))
	check(true in stove.open, "and still is after loading")
	var mortar := await enter("KitchenMortar")
	await reach(mortar, Vector3(0, 0, 0.9), find(mortar, "Pound"), "the mortar")
	await wait_until(func() -> bool: return int(mortar.get(&"pounded")) == 1, 4.0, "the pestle")
	for each: Array in [["KitchenGrinder", "Turn the crank", 1.05, 0.0], ["KitchenScale", "Put on a lemon", 1.0, 0.19], ["KitchenSpices", "Smell the bay", 1.2, 0.63], ["KitchenKnives", "Try the slicer", 1.2, 0.0], ["KitchenTube", "Speak", 1.0, 0.0], ["KitchenSlate", "Read", 1.2, 0.0],
			["KitchenAprons", "Tie on", 1.0, 0.0], ["KitchenMirror", "Check", 1.0, 0.0], ["KitchenWarmer", "Open the plate", 1.0, 0.0], ["KitchenBells", "Ring the salon", 1.2, 0.0], ["KitchenSignOut", "Turn down", 1.3, 0.0],
			["KitchenBrooms", "Sweep", 1.1, -0.1], ["KitchenMilkCans", "Knock", 1.0, 0.0], ["KitchenTrays", "Balance", 1.0, -0.16], ["KitchenBuckets", "Look", 1.0, 0.0], ["KitchenHamper", "Lift", 1.0, 0.0], ["KitchenHungHam", "Push", 0.9, 0.0]]:
		var prop := await enter(each[0])
		await stand(prop, Vector3(each[3], -prop.position.y, each[2]))
		await use(find(prop, each[1]), each[0])
	check(bool((restaurant().memory.kitchen as Dictionary).apron), "the apron is on")
