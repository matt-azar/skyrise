extends TestSuite
## The trick stage: making a film one frame at a time, and showing it. It stands
## alone, without its floor.

var player: Player
var stage: TrickSet
var camera: TrickCamera
var lamps: Array[TrickLamp] = []


func _set_up() -> void:
	player = (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	camera = TrickCamera.new() # Before the set, as a floor might have it.
	camera.position = Vector3(0, 0, 2.85)
	add_child(camera)
	for i: int in 2:
		var studio := TrickLamp.new()
		studio.number = i
		add_child(studio)
		lamps.append(studio)
	stage = TrickSet.new()
	add_child(stage)
	await get_tree().process_frame


func _use(at: Node3D, prompt: String) -> void:
	for node: Node in at.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt == prompt:
			thing.use(player)
			return
	check(false, "%s has nothing to '%s'" % [at.name, prompt])


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	player.station._station_input(event)


# At real speed: the camera counts real milliseconds.
func test_a_trick_film_is_made_and_shown() -> void:
	await _set_up()
	check(not stage.film.has_film(), "there is film before anyone made it")
	_use(camera, "Make a film")
	check(camera.in_use(), "the camera is not in use")
	_key(KEY_SPACE)
	var before := stage.puppets[0].position
	_key(KEY_R)
	_key(KEY_C)
	_use(lamps[1], "Switch the lamp off")
	_key(KEY_SPACE)
	_key(KEY_2)
	_key(KEY_C)
	_key(KEY_SPACE)
	_key(KEY_SPACE)
	_key(KEY_BACKSPACE)
	equal(stage.film.frames.size(), 3, "frames")
	equal(stage.film.seconds(), 3.0 / 8.0, "seconds")
	check(stage.puppets[0].position != before, "a step did not move the monster")
	_key(KEY_P)
	await wait_until(func() -> bool: return not camera.playing, 3.0, "the film to play back")
	player.station.leave()
	var after := stage.puppets[0].position
	var film := TrickFilm.of(self)
	check(film.texture() != null, "the film has no picture")
	film.show_at(0.0)
	check(stage.puppets[0].position.is_equal_approx(before), "the first frame is not as it was taken")
	await wait_until(func() -> bool: return not film.is_showing(), 2.0, "the set to go back")
	check(stage.puppets[0].position.is_equal_approx(after), "the set forgot how it was left")
	check(not lamps[1].on, "the film switched a lamp for good")


func test_a_trick_film_stops_at_the_end_of_the_magazine() -> void:
	await _set_up()
	_use(camera, "Make a film")
	for i: int in TrickFilm.MOST + 4:
		camera.expose()
	equal(stage.film.frames.size(), TrickFilm.MOST, "frames")
	_key(KEY_N)
	equal(stage.film.frames.size(), TrickFilm.MOST, "frames after one press")
	_key(KEY_N)
	check(not stage.film.has_film(), "the film was not thrown away")


func test_the_trick_set_remembers_and_gains_one_frame() -> void:
	await _set_up()
	stage.fit_head(1)
	for i: int in 5:
		stage.change(0, stage.puppets[0].step(stage.values(0), 2))
		stage.film.add(stage.now)
	# As a save on disk would give it back.
	stage.restore(JSON.parse_string(JSON.stringify(stage.capture())))
	equal(stage.film.frames.size(), 6, "frames after coming back")
	var last := stage.film.frames[-1]
	var eye := stage.lens_place().origin
	var way := Vector2(eye.x - last[TrickPuppet.X], eye.z - last[TrickPuppet.Z])
	check(absf(angle_difference(last[TrickPuppet.TURN], atan2(way.x, way.y))) < 0.01, "the monster is not looking at the lens")
	equal(int(stage.now[TrickPuppet.HEAD]), 1, "its head")
	stage.restore(JSON.parse_string(JSON.stringify(stage.capture())))
	equal(stage.film.frames.size(), 6, "frames after coming back again")


func test_the_trick_room_can_be_used() -> void:
	await _set_up()
	var bench := TrickBench.new()
	var board := TrickClapper.new()
	var shelf := TrickShelf.new()
	for prop: Prop in [bench, board, shelf]:
		add_child(prop)
	await get_tree().process_frame
	_use(bench, "Fit the long-nosed head")
	equal(int(stage.now[TrickPuppet.HEAD]), 1, "the head on the monster")
	_use(bench, "Fit the button-eyed head")
	_use(bench, "Wave the hand")
	_use(bench, "Switch the lamp off")
	_use(shelf, "Rock the boat")
	_use(shelf, "Launch the rocket")
	_use(shelf, "Nudge it")
	_use(stage, "Switch the street lights")
	_use(lamps[0], "Swing the lamp")
	check(not is_zero_approx(stage.now[-3]), "the set did not notice the lamp")
	_use(board, "Clap")
	await wait_until(func() -> bool: return board.take == 2, 3.0, "the take to be counted")
	for prop: Prop in [bench, board]:
		prop.call(&"restore", JSON.parse_string(JSON.stringify([prop.call(&"capture")]))[0])
	equal(board.take, 2, "takes")
	lamps[0].restore(JSON.parse_string(JSON.stringify(lamps[0].capture())))
	equal(lamps[0].swing, 1, "the lamp's swing")
	await get_tree().create_timer(0.3).timeout
