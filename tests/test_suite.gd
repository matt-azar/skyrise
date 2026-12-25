class_name TestSuite
extends Node
## Base for test files: checks, and a running game to test against.

var runner: Node
var game: Game


func check(condition: bool, message: String) -> void:
	if not condition:
		runner.call(&"fail", message)


func equal(found: Variant, wanted: Variant, message: String) -> void:
	check(found == wanted, "%s: found %s, wanted %s" % [message, found, wanted])


## Splits a long test in parts that scripts/test can run side by side. The test is
## called once with each of these. A test that takes no argument has none.
func parts(_test: String) -> Array[String]:
	return []


## Starts the real main scene. With `fresh`, forgets any earlier save.
func start_game(fresh := true) -> void:
	await _open_game(fresh, 0)


## Starts a new game with the player in the elevator at a level, its doors opening.
## Much faster than starting in the lobby and then loading the floor.
func start_on(level: int) -> void:
	await _open_game(true, level)


func _open_game(fresh: bool, level: int) -> void:
	await clean_up()
	DirAccess.make_dir_recursive_absolute(Save.directory)
	if fresh:
		Save.reset()
		Facts.restore({})
		for file: String in ["save.json", "save.json.bad"]:
			if FileAccess.file_exists(Save.directory.path_join(file)):
				DirAccess.remove_absolute(Save.directory.path_join(file))
	if level != 0:
		_keep(level)
		Save.data["player"] = {"level": level, "in_elevator": true}
		Save.write()
	game = (load("res://game/main.tscn") as PackedScene).instantiate() as Game
	game.get_node(^"Floors").connect(&"changed", _keep_floor)
	add_child(game)
	await game.ready_to_play
	if level != 0: # Physics gets to know the floor, as it does during a ride.
		await physics_frames(3)


## Lets the next test have this floor without loading it from disk again.
func _keep_floor() -> void:
	if game.floors.level != 0:
		_keep(game.floors.level)


func _keep(level: int) -> void:
	var id: String = Building.stop_at(level).floor
	var lit := Building.lit_path(id)
	runner.call(&"keep", lit if ResourceLoader.exists(lit) else Building.scene_path(id))


func clean_up() -> void:
	get_tree().paused = false
	if game != null:
		game.queue_free()
		game = null
		await get_tree().process_frame


func physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Lets both the game and its physics catch up, however busy the computer is.
func settle() -> void:
	for i: int in 3:
		await get_tree().process_frame
		await get_tree().physics_frame
	await get_tree().process_frame


## Waits for something to become true. Fails the test after `seconds` on the
## game's own clock, so neither a slow computer nor a fast run changes the result.
func wait_until(condition: Callable, seconds: float, what: String) -> bool:
	var deadline := Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)
	while not condition.call():
		if Engine.get_physics_frames() > deadline:
			check(false, "timed out waiting for " + what)
			return false
		await get_tree().physics_frame
	return true


## Waits for something that another thread is reading or working out, which takes as
## long as it takes however fast the game's clock runs. Fails after `seconds` of real time.
func wait_for_work(condition: Callable, seconds: float, what: String) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			check(false, "timed out waiting for " + what)
			return false
		await get_tree().process_frame
	return true


func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Turns the player to look straight at a point.
func look_at_point(point: Vector3) -> void:
	var player := game.player
	var eye := player.global_position + Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)
	var way := (point - eye).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await settle()


## Looks at something and uses it the way a person would.
func use(thing: Interactable, what: String) -> void:
	await look_at_point(thing.global_position)
	equal(game.player.target, thing, "looking at " + what)
	await press(&"interact")


func ride_to(level: int) -> void:
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(2)
	_keep(level) # Reading it from disk takes as long as it takes, and is not timed.
	game.elevator.ride_to(level)
	await wait_until(func() -> bool: return game.elevator.destination == 0 and game.elevator.is_open(),
			30.0, "the ride to level %d" % level)
