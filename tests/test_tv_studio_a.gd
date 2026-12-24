extends TestSuite
## Studio A of Vesper Television: reading the news, telling the weather, tea.

const LEVEL := 45


func _studio() -> bool:
	await start_game()
	return await game.floors.load_floor(LEVEL)


func _find(id: String) -> Node:
	return game.floors.floor_root.get_node("Generated/Props/" + id)


## Every story has to run to its end by itself, whatever the reader does.
func test_every_story_reaches_its_end() -> void:
	Facts.restore({})
	var prompter := StudioPrompter.new()
	add_child(prompter)
	var ended: Array[String] = []
	prompter.finished.connect(func(id: String) -> void: ended.append(id))
	for round_of: int in 2: # The second time some lines have changed.
		for i: int in StudioPrompter.stories().size():
			prompter.load_story(i)
			await get_tree().process_frame
			await get_tree().process_frame
			prompter.start()
			for step: int in 4000:
				prompter._process(0.1)
				if step % 60 == 0: # Drawn text settles its places between steps.
					await get_tree().process_frame
				if not prompter.running:
					break
			check(not prompter.running, "%s never ends" % prompter.id())
			check(prompter.was_read(), "%s was not remembered as read" % prompter.id())
	equal(ended.size(), StudioPrompter.stories().size() * 2, "stories read")
	prompter.queue_free()


func test_reading_the_news() -> void:
	await _studio()
	var desk := _find("NewsDesk")
	var station := desk.get_node(^"ReadTheNews") as PropStation
	var prompter := StudioPrompter.near(desk)
	var net := TvNet.of(desk)
	check(not net.on_air, "on the air with nobody at the desk")
	station.use(game.player)
	check(net.on_air, "sitting down did not go on the air")
	prompter.load_story(0)
	await press(&"fire")
	check(prompter.running, "the prompter did not start")
	var turned := [false]
	await wait_until(func() -> bool:
		prompter._process(0.1)
		if prompter.passed == 1 and not turned[0]:
			turned[0] = prompter.answer_cue()
		return not prompter.question.is_empty(), 20.0, "the first question")
	equal(prompter.kept, 1, "pages turned")
	prompter.answer(0)
	check(prompter.question.is_empty(), "the answer was not taken")
	await press(&"right")
	equal(prompter.story, 1, "the next story")
	await press(&"leave")
	check(not net.on_air and net.caption.is_empty(), "leaving the desk left the station on the air")
	prompter.change_speed(5)
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	prompter = StudioPrompter.near(_find("NewsDesk"))
	equal([prompter.story, prompter.speed], [1, 4], "the story and speed after coming back")
	await get_tree().create_timer(0.5).timeout # The vents fade in before the game may quit.


func test_weather_replaces_the_green() -> void:
	await _studio()
	var wall := _find("WeatherWall") as Node3D
	var net := TvNet.of(wall)
	if not net.has(&"cam3"): # Another builder's camera.
		var mount := Node3D.new()
		game.floors.floor_root.add_child(mount)
		net.add_camera(&"cam3", "Camera 3", mount)
	await wait_until(func() -> bool: return net.key_of(&"cam3") == &"weather", 3.0, "the map on camera 3")
	var news := net.camera(&"cam2")
	check(news == null or news.cull_mask & StudioA.UNSEEN_LAYER == 0, "the prompter is in camera 2's picture")
	var map := net.art(&"weather") as WeatherMap
	var before := map.page
	var clicker := StudioA.make("clicker")
	Hands.of(game.player).take(clicker)
	clicker.on_use.call(game.player)
	equal(map.page, before + 1, "the map after a click")


func test_tea_can_be_poured_and_drunk() -> void:
	await _studio()
	var table := _find("TeaTable")
	await table.call(&"_pour")
	equal(table.call(&"capture"), [1.0, 1.0] as Array[float], "tea in the cups")
	(table.get(&"_picks") as Array)[0].used.emit(game.player)
	var cup := Hands.of(game.player).item
	equal(cup.id, &"teacup", "in hand")
	for sip: int in 4:
		cup.on_use.call(game.player)
	equal(cup.verb, "", "what an empty cup offers")
	equal(table.call(&"capture"), [0.0, 1.0] as Array[float], "tea left on the table")


func test_everything_carried_can_be_used() -> void:
	await _studio()
	for thing: String in ["clicker", "umbrella", "pointer", "sun", "cloud", "clapper", "headset", "water", "sandbag"]:
		var held := StudioA.make(thing)
		Hands.of(game.player).take(held)
		for i: int in 5:
			if held.on_use.is_valid():
				held.on_use.call(game.player)
		await physics_frames(2)
		check(held.find_children("*", "MeshInstance3D", true, false).size() > 0, thing + " cannot be seen")
		Hands.of(game.player).put_down()
