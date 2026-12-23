extends TestSuite
## Greenhouse plants that notice the player, the carillon and the tea cart.

const FOLDER := "res://game/props/generated/greenhouse_%s.tscn"


func _bring(kind: String, at: Vector3) -> Prop:
	var prop := (load(FOLDER % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	prop.global_position = at
	return prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for found: Node in prop.find_children("*", "Interactable", true, false):
		if (found as Interactable).prompt.begins_with(prompt):
			return found as Interactable
	check(false, "%s has no handle '%s'" % [prop.name, prompt])
	return null


## An empty slab over the city to stand on, away from any furniture.
func _start() -> Vector3:
	await start_game()
	var slab := StaticBody3D.new()
	Blocks.add_shape(slab, "Shape", Vector3(12, 0.2, 12), Vector3(0, -0.1, 0))
	game.floors.floor_root.add_child(slab)
	slab.global_position = Vector3(40, 600, 40)
	game.player.place(slab.global_position + Vector3.UP * 0.01, 0.0, 0.0)
	await physics_frames(3)
	return slab.global_position


## Building a plant takes a moment, and the frames after it catch up at once.
func _settle() -> void:
	for i: int in 4:
		await get_tree().process_frame
		await get_tree().physics_frame


## Runs a prop's clock without waiting for it.
func _wind(prop: Node, seconds: float) -> void:
	for i: int in ceili(seconds / 0.1):
		if prop.is_processing():
			prop.call(&"_process", 0.1)


func test_greenhouse_habit_plants() -> void:
	var here := await _start()
	var bed := _bring("mimosa", here + Vector3(0, 0.6, -1.0))
	await _settle()
	check(not bed.is_processing(), "the mimosa works while nobody touches it")
	await use(_handle(bed, "Touch"), "the mimosa")
	equal(bed.get(&"count"), 1, "touches")
	check(bed.is_processing(), "the mimosa did not fold")
	_wind(bed, 40.0)
	check(not bed.is_processing(), "the mimosa never rests")
	bed.queue_free()

	var tray := _bring("flytrap", here + Vector3(0, 0, -0.9))
	await _settle()
	tray.call(&"snap", 0)
	_wind(tray, 1.0)
	check(tray.call(&"is_shut", 0), "the trap did not shut")
	_wind(tray, 30.0)
	check(not tray.call(&"is_shut", 0) and not tray.is_processing(), "the trap did not open again")
	_handle(tray, "Take a dried fly").use(game.player)
	check(Hands.has(tray, "greenhouse_fly"), "no fly in hand")
	tray.call(&"_use", 1, game.player)
	equal(Hands.of(game.player).item, null, "in hand after feeding")
	_wind(tray, 60.0)
	check(tray.call(&"is_shut", 1), "it finished the fly at once")
	var saved: Variant = JSON.parse_string(JSON.stringify(tray.call(&"capture")))
	tray.call(&"restore", saved)
	check(tray.call(&"is_shut", 1), "it forgot the fly")
	for i: int in 3:
		_handle(tray, "Tap").use(game.player)
	equal(tray.get(&"knocks"), 3, "knocks")
	tray.queue_free()

	var chime := _bring("wind_chime", here + Vector3(0, 1.3, -1.0))
	await _settle()
	await use(_handle(chime, "Touch the chime"), "the chime")
	check(chime.is_processing(), "the chime is still")
	_wind(chime, 12.0)
	check(not chime.is_processing(), "the chime never stops")
	chime.queue_free()


func test_greenhouse_habit_watchers() -> void:
	var here := await _start()
	var plant := _bring("listener", here + Vector3(0, 0, -1.6)) as GreenhouseListener
	await look_at_point(plant.global_position + Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.6).timeout
	check(plant.seen, "it does not know it is watched")
	var before := plant.heading()
	await get_tree().create_timer(0.6).timeout
	equal(plant.heading(), before, "heading while watched")
	game.player.yaw += PI
	await get_tree().create_timer(1.6).timeout
	var way := plant.to_local(game.player.camera.global_position)
	check(absf(angle_difference(deg_to_rad(plant.heading()), atan2(way.x, way.z))) < 0.05, "it did not turn to the player")
	_handle(plant, "Say something").use(game.player)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_1
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not plant.is_processing_unhandled_input(), "it still waits for words")
	check(Captions.showing(plant).length() > 3, "nothing was said")
	plant.queue_free()

	var cactus := _bring("cereus", here + Vector3(0, 0, -1.2)) as GreenhouseCereus
	cactus.set(&"_due", false)
	Garden.of(cactus).put(&"night", false)
	await get_tree().create_timer(0.7).timeout
	equal(cactus.open, 0.0, "the bud by day")
	Garden.of(cactus).put(&"night", true)
	await wait_until(func() -> bool: return cactus.open > 0.0, 2.0, "the flower to stir")
	cactus.coax(100.0)
	_wind(cactus, 70.0)
	equal(cactus.open, 1.0, "the flower")
	check(not cactus.is_processing(), "the open flower still works")
	equal(int(cactus.capture().bloomed), Garden.of(cactus).visits, "the visit it bloomed in")
	cactus.restore({"bloomed": Garden.of(cactus).visits - 1.0})
	cactus.queue_free()


func test_greenhouse_habit_bells() -> void:
	var here := await _start()
	var bells := _bring("bells", here + Vector3(0, 0, -1.7)) as GreenhouseBells
	await _settle()
	for tune: Dictionary in GreenhouseBells.TUNES:
		for note: int in GreenhouseBells.notes_of(tune.notes):
			check(note >= 0 and note < GreenhouseBells.COUNT, "%s has a note outside the frame" % tune.title)
	await use(_handle(bells, "Play the bells"), "the music stand")
	equal(game.player.station, bells.get(&"_station"), "station in use")
	equal(bells.get(&"_next"), 0, "the flower to begin with")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_3
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	equal(bells.get(&"_played"), [4] as Array[int], "played")
	for note: int in GreenhouseBells.notes_of(GreenhouseBells.TUNES[3].notes):
		bells.ring(note)
	var waiting := bells.get(&"_waiting") as Timer
	check(not waiting.is_stopped(), "nobody will finish the tune")
	waiting.stop()
	waiting.timeout.emit()
	equal(bells.ended, Garden.of(bells).visits, "the visit it ended in")
	bells.restore(JSON.parse_string(JSON.stringify(bells.capture())))
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	bells.queue_free()


func test_greenhouse_habit_tea() -> void:
	var here := await _start()
	var bushes := _bring("tea_bushes", here + Vector3(0, 0, -1.0))
	await _settle()
	for word: String in ["Pick mint", "Pick black", "Pick chamomile", "Pick some house blend"]:
		_handle(bushes, word).use(game.player)
		check(GreenhouseTea.is_tea(Hands.of(game.player).item), word + " gave nothing")
	bushes.queue_free()
	var cart := _bring("tea_table", here + Vector3(0, 0, -0.95)) as GreenhouseTeaTable
	await _settle()
	Engine.time_scale = 8.0
	_handle(cart, "Light the burner").use(game.player)
	check(not cart.lit, "it lit under an empty kettle")
	var can := Held.new(&"greenhouse_can", "Watering can")
	can.data = {"water": 1.0}
	Hands.of(game.player).take(can)
	cart.call(&"_refresh")
	_handle(cart, "Fill the kettle from the can").use(game.player)
	check(cart.water and float(can.data.water) < 1.0, "the can filled nothing")
	Hands.of(game.player).discard()
	Hands.of(game.player).take(GreenhouseTea.leaves("blend"))
	cart.water = false
	await get_tree().process_frame
	cart.call(&"_refresh")
	await use(_handle(cart, "Fill the kettle"), "the kettle")
	await wait_until(func() -> bool: return cart.water and not cart.get(&"_busy"), 4.0, "the kettle to fill")
	await use(_handle(cart, "Light the burner"), "the burner")
	_wind(cart, GreenhouseTeaTable.BOIL + 1.0)
	check(cart.boils(), "the kettle does not boil")
	cart.call(&"_refresh")
	await use(_handle(cart, "Put in the house blend"), "the pot")
	equal(cart.leaves, "blend", "leaves in the pot")
	await use(_handle(cart, "Pour over the leaves"), "the kettle")
	await wait_until(func() -> bool: return cart.brewed > 0 and not cart.get(&"_busy"), 4.0, "the pot to fill")
	check(not cart.lit and not cart.water, "the kettle is still on")
	_wind(cart, GreenhouseTeaTable.STEEP)
	cart.call(&"_refresh")
	await use(_handle(cart, "Pour a cup"), "the pot")
	await wait_until(func() -> bool: return not cart.cup_kind.is_empty() and not cart.get(&"_busy"), 4.0, "the cup to fill")
	var saved: Variant = JSON.parse_string(JSON.stringify(cart.capture()))
	await use(_handle(cart, "Take the cup of house blend"), "the cup")
	var cup := Hands.of(game.player).item
	check(GreenhouseTea.is_cup(cup) and not cup.on_use.is_null(), "no tea in hand")
	for i: int in GreenhouseTea.SIPS:
		cup.on_use.call(game.player)
		check(not Captions.showing(cart).is_empty(), "a sip without a word")
	check(String(cup.data.kind).is_empty(), "the cup never empties")
	cart.call(&"_refresh")
	await use(_handle(cart, "Pour a cup"), "the pot")
	await wait_until(func() -> bool: return cup.data.kind == "blend" and not cart.get(&"_busy"), 4.0, "the cup in hand to fill")
	await use(_handle(cart, "Put down the cup"), "the saucer")
	equal(Hands.of(game.player).item, null, "in hand")
	cart.restore(saved)
	equal(cart.cup_sips, GreenhouseTea.SIPS, "tea left on the table")
	_handle(cart, "Touch the other cup").use(game.player)
	Engine.time_scale = 1.0
