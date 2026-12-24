extends TestSuite
## Studio B: a whole game of Top Floor, the prize wheel, the curtains and the
## spotlight.

const LEVEL := 45


func _enter() -> bool:
	await start_game()
	if Building.stop_at(LEVEL).get("floor", "") != "tv_studio":
		return false
	await game.floors.load_floor(LEVEL)
	await physics_frames(3)
	return QuizSet.find(self, &"quiz_podium_1") != null


func test_questions_are_whole() -> void:
	var data := QuizSet.data()
	var ids: Array[String] = []
	var total := 0
	for category: Dictionary in data.categories:
		check(not Voice.text_of("tv_quiz/cat_" + String(category.id)).is_empty(), "nobody says " + category.name)
		for question: Dictionary in category.questions:
			total += 1
			check(not question.id in ids, "two questions called " + question.id)
			ids.append(question.id)
			equal(Voice.text_of("tv_quiz/q_" + String(question.id)), question.q, "what the host reads")
			equal((question.a as Array).size(), 4, "answers to " + question.id)
			for i: int in 4:
				equal((question.a as Array).count(question.a[i]), 1, "the same answer twice in " + question.id)
	check(total >= 60, "only %d questions" % total)
	for question: Dictionary in data.odd:
		equal(Voice.text_of("tv_quiz/q_odd_" + String(question.id)), question.q, "what the host reads")
	for statement: Dictionary in data.express:
		equal(Voice.text_of("tv_quiz/x_" + String(statement.id)), statement.q, "what the host reads")
	equal((data.wheel as Array).size(), 16, "prizes on the wheel")
	for prize: Dictionary in data.wheel:
		check(not Voice.text_of("tv_quiz/wheel_" + String(prize.id)).is_empty(), "nobody announces " + prize.id)


## Plays every step of the show, answering as the board says.
func test_a_whole_show_can_be_played() -> void:
	if not await _enter():
		return
	var podium := QuizSet.find(self, &"quiz_podium_1")
	var show: QuizShow = podium.get(&"show")
	var station: PropStation = podium.get(&"stand")
	Engine.time_scale = 12.0
	station.use(game.player)
	check(show.is_running(), "the show did not start")
	var steps: Dictionary[String, bool] = {}
	var end := Time.get_ticks_msec() + 100000
	while station.in_use() and Time.get_ticks_msec() < end:
		steps[show.phase] = true
		match show.phase:
			"talk":
				show.skip()
			"category", "curtain":
				show.pick(1)
			"answer", "express":
				show.pick(show.right)
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(not station.in_use(), "the show never ended: " + show.phase)
	for step: String in ["talk", "category", "answer", "express", "curtain"]:
		check(steps.has(step), "the show had no " + step)
	equal(show.asked, QuizShow.QUESTIONS, "questions asked")
	check(show.levels[QuizShow.YOU] > 40, "only climbed to %d" % show.levels[QuizShow.YOU])
	check(show.levels[QuizShow.IVY] >= show.levels[QuizShow.YOU], "Ivy should never be below")
	var mine := QuizSet.climbs().filter(func(row: Array) -> bool: return row[0] == "YOU")
	equal(mine.size(), 1, "climbs on the board")
	equal(int(mine[0][1]), show.levels[QuizShow.YOU], "the climb on the board")
	await _go_home()


func test_the_show_can_be_left_and_started_again() -> void:
	if not await _enter():
		return
	var podium := QuizSet.find(self, &"quiz_podium_1")
	var show: QuizShow = podium.get(&"show")
	var station: PropStation = podium.get(&"stand")
	for i: int in 2:
		station.use(game.player)
		show.skip()
		await wait_until(func() -> bool:
			show.skip()
			return show.phase == "category", 12.0, "the first category")
		station.leave()
		check(not show.is_running(), "the show went on alone")
		equal(game.player.station, null, "station after leaving")
	equal((Facts.value(QuizSet.CLIMBS, []) as Array).size(), 0, "climbs after leaving early")
	await _go_home()


func test_wheel_stops_on_a_prize() -> void:
	if not await _enter():
		return
	var wheel := QuizSet.find(self, &"quiz_wheel")
	var began: float = wheel.get(&"angle")
	wheel.call(&"spin", 8.0)
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return wheel.get(&"speed") == 0.0, 12.0, "the wheel to stop")
	Engine.time_scale = 1.0
	check(wheel.get(&"angle") != began, "the wheel did not turn")
	equal(Facts.value("tv_quiz.wheel"), QuizSet.data().wheel[wheel.call(&"landed")].id, "the prize")
	var saved: Variant = wheel.call(&"capture")
	wheel.call(&"restore", 0.0)
	wheel.call(&"restore", saved)
	equal(wheel.call(&"capture"), saved, "where the wheel stood")
	await _go_home()


func test_curtains_never_close_on_the_player() -> void:
	if not await _enter():
		return
	var doors := QuizSet.find(self, &"quiz_doors")
	var before: String = doors.call(&"prize", 1)
	equal(doors.call(&"open", 1), before, "the prize")
	await physics_frames(3)
	game.player.place(doors.to_global(Vector3(0, 0.05, 0.3)))
	check(not doors.call(&"close", 1), "the curtain closed on somebody")
	game.player.place(doors.to_global(Vector3(0, 0.05, 2.5)))
	check(doors.call(&"close", 1), "the curtain is stuck")
	check(doors.call(&"prize", 1) != before, "the prize did not change")
	await _go_home()


func test_spotlight_and_camera_remember() -> void:
	if not await _enter():
		return
	check(TvNet.of(_doors()).has(&"cam5"), "camera 5 is not plugged in")
	for role: StringName in [&"quiz_spotlight", &"quiz_camera", &"quiz_desk"]:
		var thing := QuizSet.find(self, role)
		var saved: Variant = thing.call(&"capture")
		thing.call(&"restore", JSON.parse_string(JSON.stringify(saved))) # As a save file has it.
		equal(thing.call(&"capture"), saved, role)
	await _go_home()


## Presses, lifts and pokes everything in the room, and shows every prize.
func test_everything_in_the_room_can_be_used() -> void:
	if not await _enter():
		return
	var doors := QuizSet.find(self, &"quiz_doors")
	for prize: String in doors.get(&"PRIZES"):
		doors.call(&"restore", {"open": [true, true, true], "behind": [prize, prize, prize]})
		await get_tree().process_frame
		await get_tree().process_frame
	doors.call(&"restore", {"open": [true, true, true], "behind": ["fondue", "luggage", "telephone"]})
	var used := 0
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Quiz"):
			continue
		for node: Node in prop.find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if thing is ActivityStation or thing is Seat or thing.is_queued_for_deletion():
				continue
			check(not thing.prompt.is_empty(), "%s has nothing to say" % thing.get_path())
			thing.use(game.player)
			used += 1
			var item := Hands.of(game.player).item
			if item != null and item.on_use.is_valid():
				item.on_use.call(game.player)
	check(used > 30, "only %d things to use" % used)
	QuizSet.tell(self, &"quiz_confetti")
	await physics_frames(30)
	var fog := QuizSet.find(self, &"quiz_fog_machine")
	check(fog.call(&"is_running"), "no fog")
	Hands.of(game.player).discard()
	await _go_home()


## Lets the sounds end, so that none is still playing when the tests quit.
func _go_home() -> void:
	await clean_up()
	await get_tree().create_timer(0.4).timeout


func _doors() -> Node:
	return QuizSet.find(self, &"quiz_doors")
