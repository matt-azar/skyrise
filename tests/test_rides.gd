extends TestSuite
## Floors come in a little at a time while the elevator moves, and arrive whole.

const LARGE := 6 # The museum: many props that keep their state or need each other.


func test_a_ride_brings_the_whole_floor() -> void:
	await start_game()
	await ride_to(LARGE)
	var beetle := game.floors.floor_root.get_node(^"Generated/Props/SmallBeetle") as Prop
	beetle.call(&"turn")
	beetle.call(&"turn")
	game.floors.capture()
	var saved: Dictionary = (Save.section("floors")[str(LARGE)] as Dictionary).duplicate(true)
	check(saved.size() > 10, "only %d things keep their state" % saved.size())
	await ride_to(12)
	equal(game.floors.get_child_count(), 1, "floors after leaving")
	await ride_to(LARGE)
	check(game.floors.is_complete, "the doors opened on part of a floor")
	check(game.floors.floor_root.can_process(), "the floor sleeps")
	_check_whole()
	game.floors.capture()
	var found: Dictionary = Save.section("floors")[str(LARGE)]
	for path: String in saved:
		if path.ends_with("/GlobeGlobe"): # It turns by itself.
			continue
		equal(found.get(path), saved[path], "state of " + path)
	equal(found.size(), saved.size(), "things that keep their state")


func test_a_second_ride_waits_its_turn() -> void:
	await start_game()
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(2)
	game.elevator.ride_to(LARGE)
	await wait_until(func() -> bool: return game.floors.level == 0, 10.0, "the old floor to go")
	game.elevator.ride_to(12)
	equal(game.elevator.destination, LARGE, "destination after another button")
	await wait_until(func() -> bool: return game.elevator.destination == 0 and game.elevator.is_open(), 60.0, "the ride")
	equal(game.floors.level, LARGE, "level")
	_check_whole()
	# Asked directly, one floor after the other comes and goes.
	game.floors.load_floor(12)
	await game.floors.load_floor(4)
	equal(game.floors.level, 4, "level after two at once")
	equal(game.floors.get_child_count(), 1, "floors after two at once")
	_check_whole()


func test_a_game_saved_during_a_ride_goes_on_there() -> void:
	await start_game()
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(2)
	game.elevator.ride_to(LARGE)
	await wait_until(func() -> bool: return game.floors.level == LARGE and not game.floors.is_complete, 30.0, "a part of the floor")
	game.store()
	Save.reset()
	await start_game(false) # The old game closes with its floor half in.
	equal(game.floors.level, LARGE, "level")
	_check_whole()


func test_what_props_load_is_there() -> void:
	var lists := Building.read_json(FloorManager.LOADS)
	for stop: Dictionary in Building.stops():
		var id: String = stop.floor
		check(lists.has(id), "%s has no floor %s. Run scripts/bench --loads." % [FloorManager.LOADS, id])
		for path: String in lists.get(id, []):
			check(ResourceLoader.exists(path), "%s lists %s, which is gone. Run scripts/bench --loads." % [FloorManager.LOADS, path])


## Compares the floor with a fresh copy of its scene.
func test_floors_change_places_in_one_frame() -> void:
	await start_game()
	await game.floors.load_floor(LARGE)
	var beetle := game.floors.floor_root.get_node(^"Generated/Props/SmallBeetle") as Prop
	beetle.call(&"turn")
	var turned: Variant = beetle.call(&"capture")
	await _change_at_once(12)
	await _change_at_once(LARGE)
	beetle = game.floors.floor_root.get_node(^"Generated/Props/SmallBeetle") as Prop
	equal(beetle.call(&"capture"), turned, "the beetle's state")
	# The elevator can be called while the next floor is still being read.
	game.floors.load_floor(12, false, true)
	await ride_to(4)
	equal(game.floors.level, 4, "level after a ride")
	equal(game.floors.get_child_count(), 1, "floors after a ride")
	_check_whole()


func test_floors_below_the_street() -> void:
	var stops: Array = Building.data().stops
	var below := {"level": -12.0, "label": "B12", "name": "Below", "floor": "arcade"}
	stops.append(below)
	await start_game()
	await game.floors.load_floor(1)
	game.player.place(Vector3(0, 0.02, 3), 0.0, 0.0)
	await physics_frames(20)
	await _change_at_once(-12, true)
	equal(game.floors.base, -12, "base")
	check(game.floors.holds(-12), "it does not hold its own level")
	game.floors.capture()
	check(Save.section("floors").has("-12"), "nothing is saved for level -12")
	await _change_at_once(1, true)
	await ride_to(12)
	stops.erase(below)


func test_a_scene_asked_for_early_is_used() -> void:
	await start_game()
	var path := Building.lit_path("arcade")
	if not ResourceLoader.exists(path):
		path = Building.scene_path("arcade")
	ResourceLoader.load_threaded_request(path)
	var early := ResourceLoader.load_threaded_get(path)
	ResourceLoader.load_threaded_request(path) # Asked again, and not fetched yet.
	await _change_at_once(12)
	equal(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_LOADED, "status")
	check(ResourceLoader.load_threaded_get(path) == early, "the floor was read twice")


## Changes the floor and checks that no frame passes without one. A player who
## stands where both have a floor must not notice.
func _change_at_once(level: int, stands := false) -> void:
	var floors := game.floors
	var old := floors.floor_root
	var at := game.player.global_position
	var heard: Array[int] = []
	var left: Array[int] = []
	var gaps: Array[int] = []
	var listen := func() -> void:
		heard.append(Engine.get_process_frames())
		equal(floors.level, level, "level when it changed")
		check(floors.floor_root != null and floors.is_complete and floors.floor_root.can_process(), "changed came before the floor")
	var watch := func() -> void:
		if floors.floor_root == null or not floors.is_complete:
			gaps.append(Engine.get_process_frames())
	floors.changed.connect(listen)
	get_tree().process_frame.connect(watch)
	old.tree_exiting.connect(func() -> void: left.append(Engine.get_process_frames()))
	var done := await floors.load_floor(level, false, true)
	floors.changed.disconnect(listen)
	get_tree().process_frame.disconnect(watch)
	check(done, "level %d did not load" % level)
	equal(heard.size(), 1, "times it changed")
	equal(left, heard, "frames in which the old floor left and the new one was there")
	check(gaps.is_empty(), "%d frames without a floor" % gaps.size())
	check(floors.floor_root != old, "the old floor stayed")
	check(not stands or game.player.global_position.distance_to(at) < 0.05, "the player moved to %s from %s" % [game.player.global_position, at])
	_check_whole()
	await wait_until(func() -> bool: return floors.get(&"_old") == null, 20.0, "the old floor to be freed")


func _check_whole() -> void:
	var stop := Building.stop_at(game.floors.level)
	var copy := (load(Building.scene_path(stop.floor)) as PackedScene).instantiate()
	var missing := PackedStringArray()
	for node: Node in copy.find_children("*", "", true, true):
		var path := copy.get_path_to(node)
		if copy.get_node(^"Generated").is_ancestor_of(node) and node.get_parent().get_parent() != copy.get_node(^"Generated"):
			continue # Props change what is inside them.
		var here := game.floors.floor_root.get_node_or_null(path)
		if here == null:
			missing.append(path)
		elif here.owner != null and not game.floors.floor_root.is_ancestor_of(here):
			missing.append(path)
	check(missing.is_empty(), "%s came without %s" % [stop.floor, ", ".join(missing.slice(0, 5))])
	copy.free()
