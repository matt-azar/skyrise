extends TestSuite
## The movie theater: running a film, and everything that hangs on it.

const FLOOR := 10

var theater: Theater
var props: Node


func _visit() -> void:
	await start_game()
	await ride_to(FLOOR)
	props = game.floors.floor_root.get_node(^"Generated/Props")
	theater = Theater.of(self)


func _use(at: Node3D, prompt: String) -> bool:
	for node: Node in at.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt == prompt:
			thing.use(game.player)
			return true
	check(false, "%s has nothing to '%s'" % [at.name, prompt])
	return false


func test_a_film_runs_from_the_rack_to_the_screen() -> void:
	await _visit()
	var projector := props.get_node(^"Projector") as Projector
	_use(props.get_node(^"ReelRack"), "Take " + Theater.reel_title("skyscrapers"))
	equal(Reels.carried(self), "skyscrapers", "the can in hand")
	_use(projector, "Hang a reel")
	equal(theater.reel, "skyscrapers", "the reel on the projector")
	equal(Reels.carried(self), "", "hands after hanging the reel")
	_use(projector, "Start the motor")
	check(not theater.film.running, "an unthreaded film ran")
	_use(projector, "Stop the motor")
	_use(projector, "Thread the film")
	var gate := projector.get_node(^"Gate") as ThreadStation
	gate.pick(3) # Out of order, so nothing happens.
	for i: int in gate.points.size():
		gate.pick(i)
	await wait_until(func() -> bool: return theater.threaded, 3.0, "the film to be threaded")
	check(game.player.station == null, "the player is still threading")
	_use(props.get_node(^"BoothPanel"), "Open the curtain")
	_use(projector, "Strike the lamp")
	_use(projector, "Start the motor")
	check(theater.is_showing(), "the film is not showing")
	await wait_until(func() -> bool: return theater.film.at > 1.0, 4.0, "the film to move")
	check(theater.beam() > 0.01, "no light reaches the screen")


func test_a_still_film_burns_under_the_lamp() -> void:
	await _visit()
	theater.mount("moon")
	theater.thread()
	theater.set_lamp(true)
	await wait_until(func() -> bool: return theater.burn > 0.0, Theater.BURN_AFTER + 2.0, "the film to burn")
	await wait_until(func() -> bool: return not theater.threaded, 4.0, "the film to break")
	await get_tree().create_timer(2.5).timeout # Until the sound of it has ended.


func test_the_theater_remembers_its_film() -> void:
	await _visit()
	theater.mount("usher")
	theater.thread()
	theater.set_house(2)
	theater.set_curtains(true)
	await ride_to(1)
	await ride_to(FLOOR)
	theater = Theater.of(self)
	equal(theater.reel, "usher", "the reel")
	check(theater.threaded and theater.curtains_open, "the film or curtain was forgotten")
	equal(theater.house, 2, "the house lights")


func test_the_unlabeled_film_shows_the_seats() -> void:
	await _visit()
	_use(props.get_node(^"LostReel"), "Take the film can")
	equal(Reels.carried(self), Theater.UNLABELED, "the can in hand")
	theater.mount(Theater.UNLABELED)
	check(theater.film.live != null, "the unlabeled film has no picture")
	await physics_frames(3)
	check(not game.player.camera.get_cull_mask_value(Theater.ONLY_ON_FILM), "the audience can be seen without the film")


func test_the_cutting_room_makes_a_reel() -> void:
	await _visit()
	var table := props.get_node(^"CuttingTable") as Prop
	var bench: CuttingBench = table.get(&"bench")
	var shots := bench.cut.size()
	bench.remove_shot(0)
	bench.add_shot("moon", 40.0)
	bench.add_shot("moon", 90000.0)
	equal(bench.cut.size(), shots + 1, "shots on the reel")
	for shot: Dictionary in bench.cut:
		check(shot.from >= 0.0 and shot.to <= float(FilmPrint.films()[shot.film].seconds), "a shot leaves its film")
	bench.make_print()
	_use(table, "Take your film")
	equal(Reels.carried(self), Theater.HOUSE_CUT, "the can in hand")
	theater.mount(Theater.HOUSE_CUT)
	equal(theater.film.clips.size(), shots + 1, "shots on the screen")


func test_foley_plays_with_the_film() -> void:
	await _visit()
	var stage := get_tree().get_first_node_in_group(FoleyStage.GROUP) as FoleyStage
	stage.record()
	await get_tree().create_timer(0.4).timeout
	(props.get_node(^"Thunder") as FoleyProp).play()
	(props.get_node(^"MakerBell") as FoleyProp).play()
	stage.record()
	equal(stage.take.map(func(hit: Array) -> String: return hit[1]), ["foley_thunder", "foley_bell"], "the take")
	equal(FoleyStage.saved_take().size(), 2, "sounds kept")


func test_seats_tip_down_and_up() -> void:
	await _visit()
	var row := props.get_node(^"RowAWest") as SeatRow
	var hinge: Node3D = row._hinges[2]
	var up := hinge.rotation.x
	(row.get_node(^"Seat3") as Seat).use(game.player)
	await wait_until(func() -> bool: return absf(hinge.rotation.x) < 0.05, 2.0, "the cushion to come down")
	game.player.stand()
	await wait_until(func() -> bool: return absf(hinge.rotation.x - up) < 0.05, 2.0, "the cushion to tip up")
