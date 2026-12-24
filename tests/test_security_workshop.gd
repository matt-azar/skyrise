extends TestSuite
## The security floor's camera workshop.

const PROPS := "Generated/Props/Workshop"


func test_security_workshop_mends_a_camera() -> void:
	var bench := await _find("Bench") as SecurityRepairBench
	var shelf := _prop("Shelf") as SecurityRepairShelf
	_stand_before(bench, 1.1)
	await settle()
	var station := bench.get_node(^"Station") as PropStation
	await use(station, "the repair bench")
	check(station.in_use(), "nobody is at the bench")
	check(not bench.sign_off(), "a broken camera should not be signed off")
	check(not bench.fit(int(bench.job.needs)), "the case is shut, so no tube should fit")
	await wait_until(func() -> bool: return bool(station.get(&"_armed")), 2.0, "the button")
	await press(&"fire")
	check(bench.is_open, "the case did not open")
	await press(&"right")
	equal(bench.chosen, SecurityRepairBench.Part.TUBE, "the next part")
	while bench.pick != int(bench.job.needs):
		await press(&"forward")
	await press(&"fire")
	equal(bench.fitted, int(bench.job.needs), "the tube in the camera")
	await press(&"right")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.dirt == 0.0, 5.0, "a clean lens")
	Input.action_release(&"fire")
	for part: Array in [[&"focus", 0.02], [&"iris", 0.04]]:
		await press(&"right")
		var goal := float(bench.job[String(part[0])])
		var way := &"forward" if float(bench.get(part[0])) < goal else &"back"
		Input.action_press(way)
		await wait_until(func() -> bool: return absf(float(bench.get(part[0])) - goal) < float(part[1]), 6.0, "the %s" % part[0])
		Input.action_release(way)
	check(not bench.complaint().is_empty(), "an open case should be shut first")
	bench.is_open = false
	equal(bench.complaint(), "", "complaint about a mended camera")
	var title: String = bench.job.title
	await press(&"right")
	await press(&"fire")
	equal(shelf.count, 1, "cameras mended")
	equal(shelf.finished[0].title, title, "the camera on the shelf")
	equal(bench.number, 1, "the next camera")
	check(not bench.complaint().is_empty(), "the next camera should be broken")
	station.leave()
	check(not bench.is_processing(), "the bench works on without anybody")
	var kept := _round(shelf.capture()) as Dictionary
	var state := _round(bench.capture()) as Dictionary
	for i: int in 14:
		shelf.add("SPARE", SecurityRepairBench.COLORS[0], "Mended.")
	equal(shelf.finished.size(), SecurityRepairShelf.PLACES, "places on the shelf")
	shelf.restore(kept)
	equal(shelf.count, 1, "mended after restoring")
	bench.restore(state)
	equal(bench.number, 1, "camera after restoring")
	for i: int in 30: # Every job can be done, and never comes in finished.
		var job := SecurityRepairBench.make_job(i)
		check(not String(job.title).is_empty() and int(job.needs) in [0, 1, 2], "job %d is not a job" % i)


func test_security_workshop_rig_sees_the_room() -> void:
	var rig := await _find("Rig") as SecurityTestRig
	_stand_before(rig, 1.2, 0.3)
	await settle()
	var station := rig.get_node(^"Station") as PropStation
	await use(station, "the test rig")
	check(rig.get(&"_eye") != null, "the monitor shows nothing")
	var was := rig.turn
	Input.action_press(&"right")
	await wait_until(func() -> bool: return rig.turn < was - 5.0, 3.0, "the camera to turn")
	Input.action_release(&"right")
	rig.moves_arm = true
	was = rig.swing
	rig.move(Vector2(-10, 0))
	equal(rig.swing, was + 10.0, "the arm's swing")
	station.leave()
	await settle()
	check(rig.get(&"_eye") == null and not rig.is_processing(), "it still draws with nobody there")
	var state := _round(rig.capture()) as Dictionary
	rig.move(Vector2(30, 20))
	rig.restore(state)
	check(is_equal_approx(rig.swing, was + 10.0), "the arm's place was forgotten")


func test_security_workshop_tools_work() -> void:
	var drawers := await _find("Drawers")
	(drawers.get(&"_handles") as Array)[23].use(game.player)
	equal(drawers.call(&"capture"), [23], "open drawers")
	drawers.call(&"restore", [1.0, 2.0])
	equal(drawers.call(&"capture"), [1, 2], "restored drawers")
	var electronics := _prop("Electronics")
	for i: int in 3:
		electronics.call(&"_on_knob", game.player, 0)
	equal(electronics.get(&"input"), 3, "input of the scope")
	check(not await electronics.call(&"solder"), "a cold iron should not solder")
	(electronics.get(&"_iron_handle") as Interactable).use(game.player)
	await wait_until(func() -> bool: return float(electronics.get(&"_heat")) >= 1.0, 8.0, "a hot iron")
	await electronics.call(&"solder")
	equal(electronics.get(&"joints"), 1, "joints")
	var state: Variant = _round(electronics.call(&"capture"))
	electronics.set(&"joints", 9)
	electronics.call(&"restore", state)
	equal(electronics.get(&"joints"), 1, "joints after restoring")
	var drill := _prop("Drill")
	drill.call(&"drill")
	await wait_until(func() -> bool: return int(drill.get(&"holes")) == 1 and not bool(drill.get(&"is_running")), 5.0, "a hole")
	(drill.get(&"_vise") as Interactable).use(game.player)
	check(not drill.get(&"is_tight"), "the vise did not open")
	drill.call(&"restore", {"holes": 18.0, "tight": true})
	await drill.call(&"drill")
	equal(drill.get(&"holes"), 1, "holes in a fresh plate")
	var dummies := _prop("Dummies")
	(dummies.get(&"_handles") as Array)[0].use(game.player)
	check(Hands.has(dummies, "dummy_camera"), "no dummy in hand")
	await settle() # The empty hooks notice what is carried.
	(dummies.get(&"_handles") as Array)[3].use(game.player)
	check(Hands.carried(dummies) == null, "the dummy is still in hand")
	equal(dummies.call(&"capture"), [false, true, true, true, true, true], "hooks")
	var models := _prop("Models")
	for thing: Node in models.find_children("*", "Interactable", true, false):
		(thing as Interactable).use(game.player)
	check(Captions.showing(game).begins_with("1979"), "the last old camera has nothing to say")


func test_security_workshop_matches_domes() -> void:
	var paint := await _find("Paint") as SecurityPaintCorner
	paint.mix = [0.0, 0.0, 0.0]
	check(not paint.finish(), "black is not a ceiling here")
	var goal := paint.wanted()
	paint.mix = [goal.r + 0.02, goal.g - 0.02, goal.b]
	check(paint.match_percent() > 90, "a near match reads %d" % paint.match_percent())
	check(paint.finish(), "a near match was refused")
	equal(paint.matched.size(), 1, "ceilings matched")
	equal(paint.ceiling, 1, "the next ceiling")
	var state := _round(paint.capture()) as Dictionary
	paint.next()
	paint.restore(state)
	equal(paint.ceiling, 1, "ceiling after restoring")


func _round(state: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(state))


func _stand_before(prop: Prop, away: float, along := 0.0) -> void:
	game.player.place(prop.to_global(Vector3(along, 0.05, away)), prop.global_rotation.y, 0.0)


func _find(id: String) -> Prop:
	await start_game()
	await game.floors.load_floor(49)
	game.elevator.place_at(49)
	await physics_frames(2)
	return _prop(id)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop
