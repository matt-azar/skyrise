extends MobySuite
## What there is to do on the Pequod's deck.


func _run(thing: Node, seconds: float) -> void:
	for i: int in ceili(seconds * 30.0):
		thing._process(1.0 / 30.0)


func _hands() -> Hands:
	return Hands.of(game.player)


func _held() -> StringName:
	return _hands().item.id if _hands().item != null else &""


func test_moby_works_trying_out() -> void:
	var works := await enter("WorksTryWorks", 2) as MobyWorksTryWorks
	var horse := await enter("WorksHorse", 2) as MobyWorksHorse
	var news: Array[bool] = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"fires":
			news.append(about.lit))
	check(works.covered, "the hatch should be on")
	await stand(works, Vector3(1.9, 0, 0.0))
	await use(works._hatch_handle, "the hatch")
	await wait_until(func() -> bool: return not works.busy, 3.0, "the hatch to come off")
	check(not works.covered, "the hatch is still on")
	# Shavings from the bin, and into the mouth.
	await stand(works, Vector3(1.75, 0, 0.75))
	await use(works._bin_handle, "the bin")
	equal(_held(), &"try_fuel", "in hand")
	await stand(works, Vector3(2.1, 0, 0.45))
	await use(works._door_handles[1], "a furnace door")
	check(works.lit, "the fire did not catch")
	equal(news, [true] as Array[bool], "news of the fire")
	equal(_held(), &"", "the fuel should be in the fire")
	# Two armfuls of bible leaves, one in each pot.
	for i: int in 2:
		await stand(horse, Vector3(0.95, 0, 0.1))
		await use(horse._take, "the mincer's tub")
		equal(_held(), &"bible_leaves", "in hand")
		await stand(works, Vector3(1.4, 0, works.POTS[i].z))
		await use(works._pot_handles[i], "a try-pot")
		equal(works.loads[i], 1, "leaves in the pot")
	for i: int in 200:
		works.step(0.5)
		if works.done[0] >= 1.0 and works.done[1] >= 1.0:
			break
	check(works.done[0] >= 1.0 and works.done[1] >= 1.0, "they never tried out: %s at heat %.2f" % [works.done, works.heat])
	var state := works.capture()
	for i: int in 2:
		for step: int in 2:
			await stand(works, Vector3(1.4, 0, works.POTS[i].z))
			await settle()
			works._refresh()
			await use(works._pot_handles[i], "a try-pot")
			check(works.busy, "no tool moved")
			await wait_until(func() -> bool: return not works.busy, 4.0, "the tool")
			await wait_until(func() -> bool: return works._ladle.position.z > 1.1 and works._skimmer.position.z > 1.1, 2.0, "the tool to be hung up")
	check(works.fritters >= 4, "no fritters to burn")
	equal(works.cooler, 0.5, "oil in the cooler")
	await stand(works, Vector3(0.42, 0, 2.6))
	await use(works._cask_handle, "the cask")
	await wait_until(func() -> bool: return not works.busy, 5.0, "the cask to fill")
	await use(works._cask_handle, "the bung")
	check(works.bunged, "the bung is not in")
	# The whale supplies his own fuel.
	await stand(works, Vector3(1.75, 0, 0.75))
	works._refresh()
	await use(works._bin_handle, "the bin")
	equal(_hands().item.title, "Fritters", "fuel")
	_hands().discard()
	works._on_hatch(game.player)
	await wait_until(func() -> bool: return not works.busy, 3.0, "the hatch to go on")
	check(works.covered and not works.lit, "not cleared up")
	check(ship().has_logged("try_works"), "nothing in the log")
	works.restore(JSON.parse_string(JSON.stringify(state)))
	equal([works.covered, works.lit, works.loads, works.done[0]], [false, true, [1, 1] as Array[int], 1.0], "after coming back")


func test_moby_works_fire_turns_you_about() -> void:
	var works := await enter("WorksTryWorks", 2) as MobyWorksTryWorks
	works.covered = false
	works.stoke(1.0)
	works.heat = 0.9
	await stand(works, Vector3(2.9, 0, 0))
	await look_at_point(works.to_global(Vector3(1.0, 0.45, 0)))
	var before := game.player.yaw
	check(works.is_gazed_at(game.player), "that is not looking into the fire")
	for i: int in 9:
		works._watch(game.player, 1.0)
	equal(game.player.yaw, before, "turned too soon")
	works._watch(game.player, 7.0)
	await wait_until(func() -> bool: return absf(angle_difference(game.player.yaw, before)) > 3.0, 5.0, "the player to go about")
	await settle()
	check(not works.is_gazed_at(game.player), "still facing the fire")
	await wait_until(func() -> bool: return works.get_node_or_null(^"Eyelids") == null, 5.0, "eyes to open")


func test_moby_works_mincing() -> void:
	var horse := await enter("WorksHorse", 2) as MobyWorksHorse
	horse.tub = 0
	await stand(horse, Vector3(0.9, 0, 0.2))
	await use(horse._mince, "the horse-piece")
	await wait_until(func() -> bool: return horse.tub == 2, 3.0, "a page to fall")
	equal(horse.left, MobyWorksHorse.ROW - 1, "slices left")
	horse._on_take(game.player)
	equal(_held(), &"", "an armful out of nothing")
	horse.left = 0
	horse.mince()
	equal(horse.left, MobyWorksHorse.ROW, "a new horse-piece")


func test_moby_works_the_anchor() -> void:
	var windlass := await enter("WorksWindlass", 2) as MobyWorksWindlass
	await stand(windlass, Vector3(-1.75, 0, 0.85))
	await use(windlass.desk, "the windlass")
	check(windlass.desk.in_use(), "not at the windlass")
	windlass.heave()
	equal(windlass.hove, 0, "heaved before the word")
	windlass._clock = windlass.INTRO + 0.5
	windlass.heave()
	equal(windlass.hove, 0, "heaved between beats")
	windlass._clock = windlass.INTRO + 1.1
	await press(&"fire")
	equal(windlass.hove, 1, "heaved on the beat")
	await press(&"fire")
	equal(windlass.hove, 1, "heaved twice on one beat")
	for i: int in range(2, 40):
		windlass._clock = windlass.INTRO + i
		windlass.heave()
		if windlass.up:
			break
	check(windlass.up, "the anchor is still down")
	check(ship().has_logged("capstan"), "nothing in the log")
	await wait_until(func() -> bool: return not windlass.desk.in_use(), 6.0, "the end")
	await physics_frames(60) # The eyes ease back from the station.
	var state: Variant = JSON.parse_string(JSON.stringify(windlass.capture()))
	await use(windlass._down, "the anchor's stopper")
	check(not windlass.up, "it did not go down")
	windlass.restore(state)
	check(windlass.up and windlass._down.enabled, "forgot that the anchor was up")


func test_moby_works_reading_the_doubloon() -> void:
	var coin := await enter("WorksDoubloon", 2) as MobyWorksDoubloon
	await stand(coin, Vector3(-1.12, 0, 0))
	await use(coin.desk, "the doubloon")
	check(Captions.showing(coin).begins_with("There’s something ever egotistical"), "Ahab says: " + Captions.showing(coin))
	await press(&"fire")
	check(Captions.showing(coin).begins_with("The firm tower"), "his second line")
	for i: int in MobyWorksDoubloon.READERS.size() - 1:
		await press(&"right")
	equal(coin.reader, MobyWorksDoubloon.READERS.size() - 1, "the reader")
	_run(coin, 4.0)
	check(ship().has_logged("doubloon"), "nothing in the log")
	coin.desk.leave()


## Every line is in the book, word for word.
func test_moby_works_quotes_are_exact() -> void:
	var book := ""
	for chapter: Dictionary in Building.read_json("res://data/moby_dick/book.json").chapters:
		book += "\n".join(chapter.paragraphs as Array) + "\n"
	var lines: Dictionary = Building.read_json("res://data/voices/moby_works.json").lines
	for id: String in lines:
		if id not in ["chorus_done", "heave", "slip"]:
			check(book.contains(String(lines[id].text)), id + " is not in the book")
	for reader: Dictionary in MobyWorksDoubloon.READERS:
		for i: int in int(reader.lines):
			check(lines.has("%s_%d" % [reader.id, i]), "%s has no line %d" % [reader.who, i])


func test_moby_works_pivot_hole() -> void:
	var hole := await enter("WorksPivotNorth", 2)
	await stand(hole, Vector3(0.7, 0, 0.2))
	var desk: PropStation = hole.get(&"desk")
	await use(desk, "the pivot-hole")
	check(desk.in_use(), "not standing in it")
	hole.call(&"_turn", TAU * 1.1)
	check(Captions.showing(hole).contains("chimneys"), "nothing to say at the end of a turn")
	desk.leave()


func test_moby_works_weapons_and_grindstone() -> void:
	var rack := await enter("WorksHarpoons", 2) as MobyWorksRack
	var stone := await enter("WorksGrindstone", 2) as MobyWorksGrindstone
	await stand(rack, Vector3(0, 0, 1.0))
	await use(rack._handles[1], "a harpoon")
	equal(_held(), &"harpoon", "in hand")
	_hands().item.on_use.call(game.player)
	await stand(stone, Vector3(0, 0, 1.0))
	await use(stone.desk, "the grindstone")
	Input.action_press(&"fire")
	await settle()
	Input.action_release(&"fire")
	await settle()
	Input.action_press(&"fire")
	await settle()
	_run(stone, 7.0)
	Input.action_release(&"fire")
	check(_hands().item.data.get("sharp", false), "it is no sharper")
	stone.desk.leave()
	_run(stone, 6.0)
	check(stone._spin <= 0.01, "the stone runs on")
	await physics_frames(60)
	await stand(rack, Vector3(0, 0, 1.0))
	await use(rack._handles[1], "the empty peg")
	equal(_held(), &"", "it is back")
	var muskets := await enter("WorksMuskets", 2) as MobyWorksRack
	await stand(muskets, Vector3(0, 0, 1.0))
	await use(muskets._handles[0], "a musket")
	equal(_held(), &"musket", "in hand")
	_hands().item.on_use.call(game.player)
	_hands().discard()


func test_moby_works_scuttlebutt() -> void:
	var butt := await enter("WorksScuttlebutt", 2) as MobyWorksScuttlebutt
	await stand(butt, Vector3(0, 0, 0.85))
	await use(butt.desk, "the scuttle-butt")
	await press(&"fire")
	check(butt._busy, "nothing was dipped")
	await wait_until(func() -> bool: return not butt._busy, 6.0, "the drink")
	butt._due = 0.01
	_run(butt, 1.0)
	check(butt._passing > 0.0, "nothing white went by")
	_run(butt, 7.0)
	check(butt._passing < 0.0, "it stayed")
	equal(butt.seen, 1, "times seen")
	butt.desk.leave()


func test_moby_works_hatch() -> void:
	var hatch := await enter("WorksHatch", 2) as MobyWorksHatch
	await stand(hatch, Vector3(0.05, 0, 1.4))
	await use(hatch._handles[1], "a loose wedge")
	check(hatch.tight[1], "still loose")
	hatch.knock()
	equal(hatch.knocks, 1, "knocks")
	await wait_until(func() -> bool: return not hatch._waiting, 9.0, "the knocking to end")


func test_moby_works_belaying_pin() -> void:
	var bench := await enter("WorksBench", 2) as MobyWorksBench
	await stand(bench, Vector3(1.35, 0, 0.55))
	for i: int in MobyWorksBench.STROKES:
		await use(bench._work, "the pin in the vice")
		await wait_until(func() -> bool: return not bench._busy, 3.0, "the file")
	await use(bench._work, "the finished pin")
	equal(_held(), &"belaying_pin", "in hand")
	bench._on_hole(game.player)
	check(bench.fitted, "it does not fit")
	bench.restore({"strokes": 2.0, "fitted": false})
	equal(bench.strokes, 2, "strokes")


func test_moby_works_hens() -> void:
	var coop := await enter("WorksCoop", 2) as MobyWorksCoop
	await stand(coop, Vector3(0, 0, 1.0))
	coop.feed()
	_run(coop, 10.0)
	check(not coop._corn.visible, "they left some")
	coop.eggs = 1
	coop._show()
	await stand(coop, Vector3(0.4, 0, 0.95))
	await use(coop._egg_handle, "the egg")
	equal(_held(), &"egg", "in hand")


func test_moby_works_whale_line() -> void:
	var tub := await enter("WorksLineTub", 2) as MobyWorksLineTub
	await stand(tub, Vector3(0, 0, 0.95))
	await use(tub.desk, "the line-tub")
	for way: StringName in MobyWorksLineTub.WAYS:
		await press(way)
	equal(tub.laid, 4, "quarters laid")
	await press(&"back")
	equal([tub.laid, tub.kinks], [2, 1], "after a kink")
	while tub.laid < MobyWorksLineTub.QUARTERS:
		tub.lay(tub.laid % 4)
	equal(tub.best, 1, "best")
	await wait_until(func() -> bool: return not tub.desk.in_use(), 5.0, "the cover")
	check(tub._cover.visible, "no wedding-cake")


func test_moby_works_small_things() -> void:
	var nail := await enter("WorksTambourine", 2)
	await stand(nail, Vector3(0.0, 0, 1.0))
	await use(nail.get(&"_handle") as Interactable, "the tambourine")
	equal(_held(), &"tambourine", "in hand")
	for i: int in 4:
		_hands().item.on_use.call(game.player)
	_hands().discard()
	var bucket := await enter("WorksSwab", 2) as MobyWorksSwab
	await stand(bucket, Vector3(0, 0, 1.0))
	await use(bucket._handle, "the swab")
	equal(_held(), &"swab", "in hand")
	_hands().item.on_use.call(game.player)
	equal(bucket.strokes, 1, "strokes of the swab")
	_hands().discard()
	var capstan := await enter("WorksCapstan", 2) as MobyWorksCapstan
	capstan.walk()
	await wait_until(func() -> bool: return not capstan._busy, 3.0, "the capstan")
	capstan.drink()
	await wait_until(func() -> bool: return not capstan._busy, 5.0, "a draught")
	equal([capstan.walked, capstan.drunk], [1, 1], "remembered")
