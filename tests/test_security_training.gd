extends TestSuite
## The security floor's classroom.

const PROPS := "Generated/Props/Training"


# At real speed: the stills are unpacked in the background.
func test_security_training_examination() -> void:
	var console := await _find("Console") as SecurityExamConsole
	var net := SecurityNet.of(console)
	await wait_until(func() -> bool: return net.is_loaded, 90.0, "the stills")
	var station := console.get_node(^"Station") as PropStation
	game.player.place(console.to_global(Vector3(-0.1, 0.05, 0.9)), 0.0, 0.0)
	await settle()
	await use(station, "the examination")
	var screen := SecurityTrainingScreen.of(console)
	equal(screen.user, console, "who has the screen")
	check(console.start(7), "there is nothing to ask about")
	var kinds := {}
	var cameras := {}
	for i: int in SecurityExam.COUNT:
		var asked := console.exam.current()
		equal(console.exam.questions.size(), i + 1, "questions asked")
		kinds[asked.kind] = int(kinds.get(asked.kind, 0)) + 1
		check(not cameras.has(asked.camera), "camera %d was asked about twice" % int(asked.camera))
		cameras[asked.camera] = true
		equal((asked.answers as Array).size(), 4, "answers")
		var camera := net.cameras[asked.camera]
		match int(asked.kind):
			SecurityExam.Kind.FLOOR:
				equal(asked.answers[asked.right], SecurityExam.floor_name(camera), "the right floor")
			SecurityExam.Kind.ROOM:
				equal(asked.answers[asked.right], camera.name, "the right room")
			SecurityExam.Kind.CHANGE:
				check(float(asked.amount) > 0.01, "nobody could see that change in %s" % camera.key)
				var area: Vector4 = asked.patch
				check(int(asked.way) != SecurityExam.Way.NONE and area.z > 0.2, "nothing changes in %s" % camera.key)
				equal((1 if area.x > 0.5 else 0) + (2 if area.y > 0.5 else 0), int(asked.right), "the quarter that changes")
		for one: String in asked.answers:
			equal((asked.answers as Array).count(one), 1, "times %s is offered" % one)
		if i == 0: # Once with the key, once after leaving and coming back.
			var key := InputEventKey.new()
			key.physical_keycode = (KEY_1 + int(asked.right)) as Key
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			await get_tree().process_frame
		else:
			if i == 1:
				station.leave()
				equal(screen.user, null, "the screen without anybody")
				station.use(game.player)
				equal(console.exam.questions.size(), 2, "question after coming back")
			console.answer(int(asked.right) if i != 9 else (int(asked.right) + 1) % 4)
		check(asked.has("given"), "the answer to question %d was not taken" % (i + 1))
		if i < SecurityExam.COUNT - 1:
			await wait_until(func() -> bool: return console.exam.questions.size() == i + 2, 6.0, "the next question")
	equal(kinds.size(), 3, "kinds of question")
	equal(console.exam.score, 90, "score")
	await wait_until(func() -> bool: return console.waiting == 90, 6.0, "the certificate")
	equal(console.best, 90, "best")
	station.leave()
	(console.get(&"_paper_handle") as Interactable).use(game.player)
	var held := Hands.carried(console)
	check(held != null and int(held.data.score) == 90, "no certificate in hand")
	held.on_use.call(game.player)
	check(Captions.showing(game).contains("MERIT"), "the certificate does not say its grade")
	var rows := _prop("Honors").call(&"rows") as Array
	equal(rows[1][0], "YOU", "second on the roll")
	var state := JSON.parse_string(JSON.stringify(console.capture())) as Dictionary
	console.best = -1
	console.restore(state)
	equal(console.best, 90, "best after restoring")
	equal(console.waiting, -1, "certificate after restoring")


func test_security_training_grades_and_changes() -> void:
	for points: int in range(0, 101):
		check(not String(SecurityExam.grade(points).name).is_empty(), "no grade for %d" % points)
	var image := Image.create(48, 30, false, Image.FORMAT_RGB8)
	image.fill(Color(0.8, 0.8, 0.8))
	var area := Vector4(0.1, 0.1, 0.3, 0.36)
	check(SecurityExam.difference(image, area, SecurityExam.Way.MIRRORED) < 0.001, "a mirrored blank wall is still a blank wall")
	check(SecurityExam.difference(image, area, SecurityExam.Way.DARK) > 0.3, "a dark patch should show")


func test_security_training_slides() -> void:
	var projector := await _find("Projector")
	var screen := SecurityTrainingScreen.of(projector)
	var station := projector.get_node(^"Station") as PropStation
	game.player.place(projector.to_global(Vector3(0, 0.05, 0.95)), 0.0, 0.0)
	await settle()
	await use(station, "the slide projector")
	check(projector.get(&"on"), "the lamp is off")
	equal(screen.user, projector, "who has the screen")
	await press(&"left")
	await wait_until(func() -> bool: return int(projector.get(&"slide")) == SecurityTrainingSlides.COUNT - 1 and not bool(projector.get(&"_busy")), 3.0, "the last slide")
	station.leave()
	check(projector.get(&"on"), "the slide should stay up")
	var state: Variant = JSON.parse_string(JSON.stringify(projector.call(&"capture")))
	(_prop("Console").get_node(^"Station") as PropStation).use(game.player)
	check(not projector.get(&"on"), "two pictures on one screen")
	(_prop("Console").get_node(^"Station") as PropStation).leave()
	projector.call(&"restore", state)
	await settle()
	check(projector.get(&"on") and screen.user == projector, "the slide was forgotten")


func test_security_training_blackboard_and_register() -> void:
	var board := await _find("Blackboard") as SecurityBlackboard
	game.player.place(board.to_global(Vector3(0.5, 0.05, 1.3)), 0.0, 0.0)
	await settle()
	var station := board.get_node(^"Station") as PropStation
	await use(station, "the blackboard")
	await wait_until(func() -> bool: return bool(station.get(&"_armed")), 2.0, "the button")
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return board.lines.size() == 1 and (board.lines[0] as Array).size() > 8, 4.0, "a line of chalk")
	Input.action_release(&"right")
	Input.action_release(&"fire")
	station.leave()
	board.draw_to(Vector2(0, 0))
	equal(board.lines[1][1], int(SecurityBlackboard.OWN.position.x), "chalk on the rules")
	var state := JSON.parse_string(JSON.stringify(board.capture())) as Dictionary
	board.wipe()
	equal(board.lines.size(), 0, "lines after wiping")
	board.restore(state)
	equal(board.lines.size(), 2, "lines after restoring")
	var teacher := _prop("Teacher") as SecurityTeacherDesk
	teacher.sign_in()
	teacher.restore(JSON.parse_string(JSON.stringify(teacher.capture())) as Dictionary)
	equal(teacher.signed, 1, "signatures")


func test_security_training_small_things() -> void:
	var tester := await _find("Vigilance") as SecurityVigilanceTester
	tester.push()
	equal(tester.step, SecurityVigilanceTester.Step.WAITING, "after the first press")
	tester.push()
	equal(tester.best, 0, "best after pressing too early")
	tester.push()
	await wait_until(func() -> bool: return tester.step == SecurityVigilanceTester.Step.LIT, 9.0, "the lamp")
	tester.push()
	check(tester.best > 0, "no time was kept")
	var desk := _prop("Desk1")
	(desk.get(&"_handle") as Interactable).use(game.player)
	check(desk.call(&"capture"), "the desk stayed shut")
	desk.call(&"restore", false)
	check(not desk.get(&"is_open"), "the desk is still open")
	var seats := 0
	for i: int in 10:
		seats += game.floors.floor_root.get_node("%sDesk%d" % [PROPS, i + 1]).find_children("*", "Seat", true, false).size()
	equal(seats, 10, "seats")
	var paper := game.floors.floor_root.get_node(PROPS + "PaperIvy/Document") as Document
	check(not JSON.stringify(paper.data).contains("{tomorrow}"), "the paper has no date")
	equal(paper.text, "security_training/exam_ivy", "the paper")


func _find(id: String) -> Prop:
	await start_game()
	await game.floors.load_floor(49)
	game.elevator.place_at(49)
	await physics_frames(2)
	return _prop(id)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop
