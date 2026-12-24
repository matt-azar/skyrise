extends TestSuite
## Tumblewick's and Gumption, the toy store and the candy shop on level 15.

const LEVEL := 15
const FloorPiano := preload("res://game/props/mall/east15/floor_piano.gd")
const Train := preload("res://game/props/mall/east15/train_table.gd")


func test_the_floor_piano_teaches_a_tune() -> void:
	await _arrive()
	var piano := _prop("ToysPiano")
	var train := _prop("ToysTrain")
	_handle(piano, "Follow a tune").use(game.player)
	equal(piano.get(&"tune"), 0, "the first tune")
	var notes: Array = FloorPiano.TUNES[0][1]
	for i: int in notes.size():
		_stand(piano, FloorPiano.place_of(notes[i]))
		if not await wait_until(func() -> bool: return int(piano.get(&"step")) > i or int(piano.get(&"tune")) < 0, 3.0, "note %d" % i):
			return
	check(Facts.has("mall_toys.tune.twinkle,_twinkle"), "the tune was not finished")
	check(int(train.get(&"notch")) > 0, "the train did not salute")
	_stand(piano, Vector3(0, 0, 3))
	await physics_frames(3)
	_handle(piano, "Play back what you walked").use(game.player)
	check(float(piano.get(&"_replay")) >= 0.0, "it is not playing back")
	for key: int in 25:
		equal(FloorPiano.key_at(FloorPiano.place_of(key)), key, "the key under a foot")


func test_the_railway_keeps_time() -> void:
	await _arrive()
	Engine.time_scale = 4.0
	var train := _prop("ToysTrain")
	var station := await _enter("ToysTrain")
	await press(&"forward")
	check(int(train.get(&"notch")) == 1, "the throttle did not move")
	for stop: int in 6:
		# Run up to each mark, then shut the throttle.
		var goal: Array = Train.STATIONS[train.get(&"wanted")]
		train.set(&"inner", goal[1] == 1)
		train.set(&"notch", 3)
		var there := func() -> bool:
			var on_line: bool = goal[1] == -1 or bool(goal[1]) == train.get(&"_on_inner")
			var left := float(goal[2]) + 0.06 - float(train.get(&"_s"))
			var speed: float = train.get(&"speed")
			return on_line and left > 0.0 and left < speed * speed / 0.84 + 0.02
		if not await wait_until(there, 40.0, "the train to reach " + String(goal[0])):
			return
		train.set(&"notch", 0)
		if not await wait_until(func() -> bool: return int(train.get(&"delivered")) > stop, 6.0, "the stop at " + String(goal[0])):
			return
	check(not station.in_use(), "the railway did not hand over the whistle")
	_carries(&"tin_whistle")
	Hands.of(game.player).item.on_use.call(game.player)
	await wait_until(func() -> bool: return int(train.get(&"notch")) > 0, 4.0, "the train to answer")
	# Too fast by the middle line.
	train.set(&"_lap", 0.0)
	train.set(&"inner", true)
	train.set(&"notch", 6)
	await wait_until(func() -> bool: return float(train.get(&"_off")) > 0.0, 30.0, "an accident")
	await wait_until(func() -> bool: return float(train.get(&"_off")) <= 0.0, 5.0, "the clean-up")
	Engine.time_scale = 1.0


func test_the_claw_gives_prizes() -> void:
	await _arrive()
	var claw := _prop("ToysClaw")
	Engine.time_scale = 2.0
	var station := await _enter("ToysClaw")
	var before: Vector2 = claw.get(&"_at")
	Input.action_press(&"right")
	await get_tree().create_timer(0.3).timeout
	Input.action_release(&"right")
	check((claw.get(&"_at") as Vector2).x > before.x, "the claw does not steer")
	for attempt: int in 12:
		var toy: Vector3 = claw.get(&"_prizes")[0][1]
		claw.set(&"_at", Vector2(toy.x, toy.z))
		await press(&"fire")
		check(int(claw.get(&"_state")) != 0, "the claw did not drop")
		await wait_until(func() -> bool: return int(claw.get(&"_state")) == 0, 12.0, "the claw to finish")
		if int(claw.get(&"won")) > 0:
			break
	check(int(claw.get(&"won")) > 0, "twelve perfect drops won nothing")
	station.leave()
	_handle(claw, "Take your prize").use(game.player)
	_carries_kind("plush:")
	Engine.time_scale = 1.0
	claw.call(&"restore", claw.call(&"capture"))


func test_the_plush_turn_when_nobody_looks() -> void:
	await _arrive()
	var shelf := _prop("ToysPlush")
	_stand(shelf, Vector3(0.6, 0, 3.0))
	await look_at_point(shelf.global_position + Vector3.UP)
	await get_tree().create_timer(0.5).timeout
	check(shelf.call(&"is_seen"), "the shelf is not in view")
	var turns := int(shelf.get(&"turns"))
	await get_tree().create_timer(0.7).timeout
	equal(shelf.get(&"turns"), turns, "turns while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return int(shelf.get(&"turns")) > turns, 2.0, "them to turn")
	game.player.yaw -= PI
	await settle()
	_handle(shelf, "Take one").use(game.player)
	_carries_kind("plush:")
	equal((shelf.get(&"_gone") as Dictionary).size(), 1, "gaps on the shelf")
	_handle(shelf, "Take one").use(game.player)
	equal((shelf.get(&"_gone") as Dictionary).size(), 0, "gaps after putting it back")


func test_the_model_knows_where_you_are() -> void:
	await _arrive()
	var model := _prop("ToysDollhouse")
	var figure: Node3D = model.get(&"_figure")
	for at: Vector3 in [Vector3(15.9, 0, 11.4), Vector3(12.0, 0, 5.0)]:
		game.player.place(Vector3(at.x, game.player.global_position.y, at.z), 0.0, 0.0)
		await get_tree().create_timer(0.5).timeout
		var base := game.floors.floor_root.to_local(game.player.global_position)
		check(figure.position.distance_to(base / 32.0 + Vector3.UP * 0.66) < 0.01, "the figure is at %s" % figure.position)
	_handle(model, "Tap on the roof").use(game.player)
	await wait_until(func() -> bool: return game.player.rumble > 0.004, 3.0, "the answer")
	await wait_until(func() -> bool: return game.player.rumble == 0.0, 3.0, "the quiet")


func test_small_toys() -> void:
	await _arrive()
	var derby := _prop("ToysDerby")
	_handle(derby, "Wind the snail").use(game.player)
	equal(derby.get(&"mine"), 5, "the runner wound")
	Engine.time_scale = 5.0
	_handle(derby, "Start the race").use(game.player)
	await wait_until(func() -> bool: return bool(derby.get(&"_over")), 45.0, "the race to end")
	_handle(derby, "Bring them back").use(game.player)
	check(not bool(derby.get(&"_over")), "the runners did not come back")
	var marbles := _prop("ToysMarbles")
	Engine.time_scale = 2.0
	for voice: int in 4:
		_handle(marbles, "Let a marble go").use(game.player)
		await wait_until(func() -> bool: return float(marbles.get(&"_clock")) - float(marbles.get(&"_last")) > 3.4, 6.0, "the lamp")
	equal(marbles.get(&"voices"), 4, "voices in the round")
	check(Facts.has("mall_toys.round"), "no perfect round")
	await wait_until(func() -> bool: return (marbles.get(&"_marbles") as Array).is_empty(), 16.0, "the marbles to land")
	Engine.time_scale = 1.0
	var blocks := _prop("ToysBlocks")

	# H E L L from the start; the last block goes round to O.
	blocks.call(&"restore", [0, 0, 0, 0, 5])
	blocks.call(&"turn", 4)
	equal(blocks.call(&"word"), "HELLO", "the word")
	check(Facts.has("mall_toys.spelled.hello"), "nothing noticed")
	var jack := _prop("ToysJack")
	for i: int in 3:
		_handle(jack, "Turn the crank").use(game.player)
	await wait_until(func() -> bool: return bool(jack.get(&"opened")), 15.0, "the lid")
	var scope := await _enter("ToysKaleidoscope")
	Input.action_press(&"right")
	await get_tree().create_timer(0.6).timeout
	Input.action_release(&"right")
	check(float(_prop("ToysKaleidoscope").get(&"_turn")) > 0.05, "the kaleidoscope is stuck")
	scope.leave()
	var horse := await _enter("ToysHorse")
	await get_tree().create_timer(0.5).timeout
	check(float(_prop("ToysHorse").get(&"_swing")) > 0.0, "the horse is still")
	horse.leave()
	_handle(_prop("ToysShelfA"), "Take a box").use(game.player)
	_carries_kind("toy_box:")
	Hands.of(game.player).item.on_use.call(game.player)
	check(not Captions.showing(self).is_empty(), "nothing on the back of the box")
	_handle(_prop("ToysAnswers"), "Take an answer ball").use(game.player)
	_carries(&"answer_ball")
	Hands.of(game.player).item.on_use.call(game.player)
	await get_tree().create_timer(2.0).timeout
	_handle(_prop("ToysBalls"), "Take a ball").use(game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the throw")
	var fastest := 0.0
	for dropped: Node in game.floors.floor_root.find_children("*", "RigidBody3D", false, false):
		fastest = maxf(fastest, (dropped as RigidBody3D).linear_velocity.length())
	check(fastest > 3.0, "the ball was not thrown")


func test_exactly_half_a_pound() -> void:
	await _arrive()
	var bins := _prop("CandyBins")
	var scale := _prop("CandyScale")
	_handle(bins, "Scoop Sour Tremors").use(game.player)
	equal(Hands.of(game.player).item, null, "in hand without a bag")
	_handle(bins, "Take a bag").use(game.player)
	_carries(&"candy_bag")
	var bag := Hands.of(game.player).item
	while float(bag.data.ounces) < 8.0 and (bag.data.pieces as Array).size() < 60:
		_handle(bins, "Scoop Lost Marbles" if float(bag.data.ounces) < 6.0 else "Scoop Sour Tremors").use(game.player)
	check(float(bag.data.ounces) >= 8.0, "the bag holds only %s ounces" % bag.data.ounces)
	while float(bag.data.ounces) > 8.001:
		bag.on_use.call(game.player)
	_handle(scale, "Weigh it").use(game.player)
	await wait_until(func() -> bool: return int(scale.get(&"ribbons")) == 1, 4.0, "the ribbon for %s ounces" % bag.data.ounces)
	for kind: int in 14:
		bag.data.pieces = [kind]
		bag.on_use.call(game.player)
	equal((bag.data.pieces as Array).size(), 0, "pieces left")
	await get_tree().create_timer(2.6).timeout


func test_the_jar_can_be_counted() -> void:
	await _arrive()
	var jar := _prop("CandyJar")
	var station := await _enter("CandyJar")
	var shown: MultiMesh = jar.get(&"_balls")
	equal(shown.visible_instance_count, jar.get(&"count"), "gobstoppers in the jar")
	equal(jar.get(&"count"), 519, "14 layers of 37, and one")
	for key: Key in [KEY_5, KEY_2, KEY_0, KEY_ENTER]:
		await _key(key)
	equal(jar.get(&"wins"), 0, "wins after a wrong guess")
	for key: Key in [KEY_5, KEY_1, KEY_9, KEY_ENTER]:
		await _key(key)
	equal(jar.get(&"wins"), 1, "wins")
	await wait_until(func() -> bool: return Hands.has(self, "winner_photo"), 5.0, "the picture")
	check(not station.in_use(), "still at the keypad")
	equal(jar.get(&"count"), 520, "gobstoppers afterwards")
	Hands.of(game.player).item.on_use.call(game.player)


func test_taffy_and_the_rest_of_the_shop() -> void:
	await _arrive()
	var taffy := _prop("CandyTaffy")
	_handle(taffy, "Start the puller").use(game.player)
	await get_tree().create_timer(0.5).timeout
	check(float(taffy.get(&"pulled")) > 0.0, "nothing is being pulled")
	_handle(taffy, "Cut a piece").use(game.player)
	equal(Hands.of(game.player).item, null, "in hand while it runs")
	taffy.set(&"pulled", 0.85)
	_handle(taffy, "Stop the puller").use(game.player)
	_handle(taffy, "Cut a piece").use(game.player)
	_carries(&"taffy")
	check(Hands.of(game.player).item.title.begins_with("Satin"), "not satin")
	Hands.of(game.player).item.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after chewing")
	var fountain := _prop("CandyChocolate")
	_handle(fountain, "Take a marshmallow").use(game.player)
	_handle(fountain, "Dip it").use(game.player)
	equal(Hands.of(game.player).item.title, "Dipped marshmallow", "after dipping")
	Hands.of(game.player).item.on_use.call(game.player)
	var wall := _prop("CandyLollipops")
	_handle(wall, "Give them a spin").use(game.player)
	_handle(wall, "Take a lollipop").use(game.player)
	_carries(&"lollipop")
	for lick: int in 6:
		Hands.of(game.player).item.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after six licks")
	_handle(_prop("CandyHearts"), "Take a heart").use(game.player)
	_carries(&"candy_heart")


## Uses every handle in both shops twice, in case one of them has a mistake.
func test_every_handle_can_be_used() -> void:
	await _arrive()
	var uses := 0
	for round_number: int in 2:
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not (prop.name.begins_with("Toys") or prop.name.begins_with("Candy")):
				continue
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if node is ActivityStation or node is Seat:
					continue
				(node as Interactable).use(game.player)
				uses += 1
		await get_tree().create_timer(1.5).timeout
	check(uses > 90, "only %d handles" % uses)


func _arrive() -> void:
	Engine.time_scale = 1.0
	await start_game()
	await ride_to(LEVEL)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has no handle called %s" % [prop.name, prompt])
	return null


func _stand(prop: Prop, at: Vector3) -> void:
	var there := prop.to_global(at)
	there.y = game.player.global_position.y
	game.player.place(there)


func _enter(id: String) -> PropStation:
	var station := _prop(id).get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _carries(id: StringName) -> void:
	var held := Hands.of(game.player).item
	check(held != null and held.id == id, "not carrying %s" % id)


func _carries_kind(start: String) -> void:
	var held := Hands.of(game.player).item
	check(held != null and String(held.id).begins_with(start), "not carrying a " + start)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
