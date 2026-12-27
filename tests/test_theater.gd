extends TestSuite
## The movie theater: running a film, and everything that hangs on it.

const FLOOR := 10

var theater: Theater
var props: Node


func _visit() -> void:
	await start_on(FLOOR)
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


## Puts the player at `from`, looking at `to`, both from the prop's origin.
func _aim_at(prop: Node3D, from: Vector3, to: Vector3) -> void:
	var eye := prop.to_global(from)
	var way := (prop.to_global(to) - eye).normalized()
	game.player.set_physics_process(false)
	game.player.place(eye - Vector3.UP * (game.player.camera.global_position.y - game.player.global_position.y),
			atan2(-way.x, -way.z), asin(way.y))


func test_a_film_runs_from_the_rack_to_the_screen() -> void:
	await _visit()
	var projector := props.get_node(^"Projector") as Projector
	_use(props.get_node(^"ReelRack"), "Take " + Theater.reel_title("skyscrapers"))
	equal(Reels.carried(self), "skyscrapers", "the can in hand")
	await get_tree().process_frame
	_aim_at(projector, Vector3(0.9, 1.5, 0.1), Vector3(0, 0.65, 0.0)) # Low on the machine, nowhere near the arm.
	await physics_frames(2)
	var found := game.player._find_target()
	equal(found.prompt if found != null else "", "Put on " + Theater.reel_title("skyscrapers"), "what the projector offers")
	game.player.set_physics_process(true)
	_use(projector, "Put on " + Theater.reel_title("skyscrapers"))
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
	var up := row.angle(2)
	(row.get_node(^"Seat3") as Seat).use(game.player)
	await wait_until(func() -> bool: return absf(row.angle(2)) < 0.05, 2.0, "the cushion to come down")
	game.player.stand()
	await wait_until(func() -> bool: return absf(row.angle(2) - up) < 0.05, 2.0, "the cushion to tip up")


func test_somebody_in_the_beam_shades_the_picture() -> void:
	await _visit()
	theater.mount("subway")
	theater.thread()
	theater.set_curtains(true)
	theater.set_lamp(true)
	theater.start()
	await wait_until(func() -> bool: return theater.beam() > 0.05, 8.0, "the beam")
	equal(theater._screen.get_shader_parameter(&"shaded"), 0.0, "shade with nobody in the beam")
	game.player.place(game.floors.floor_root.global_position + Vector3(14, 3.2, 5.2), 0.0, 0.0)
	await physics_frames(4)
	await get_tree().process_frame
	equal(theater._screen.get_shader_parameter(&"shaded"), 1.0, "shade from the balcony")
	var shade: Vector4 = theater._screen.get_shader_parameter(&"shade")
	check(shade.x > 0.4 and shade.x < 0.6 and shade.y > 0.0 and shade.y < 1.0, "the head is off the screen: %s" % shade)
	theater.stop()
	await get_tree().create_timer(1.0).timeout


func test_the_trick_film_reaches_the_screen() -> void:
	await _visit()
	var trick := TrickFilm.of(self)
	check(not trick.has_film(), "a film before anybody made one")
	for i: int in 6:
		trick.add(trick.stage.first_places())
	theater.mount(Theater.TRICK)
	theater.thread()
	theater.set_curtains(true)
	theater.set_lamp(true)
	theater.film.with_leader = false
	theater.start()
	check(absf(theater.film.length() - 6 / TrickFilm.RATE - 2.0 * FilmPrint.CARD) < 0.01, "the reel lasts %s" % theater.film.length())
	await wait_until(func() -> bool: return theater.finished, 15.0, "the trick film to end")
	theater.stop()
	theater.film.with_leader = true
	await get_tree().create_timer(1.0).timeout


func test_the_tills_face_whoever_works_behind_the_counter() -> void:
	await _visit()
	var space := game.player.get_world_3d().direct_space_state
	for id: String in ["Counter", "CounterB"]:
		var counter := props.get_node(NodePath(id)) as ConcessionCounter
		var drawer := counter._drawer
		check((counter.global_basis.inverse() * drawer.global_basis.z).z < -0.5, id + "'s drawer opens at the customer")
		var body := PhysicsShapeQueryParameters3D.new()
		var room := BoxShape3D.new()
		room.size = Vector3(2.2, 1.6, 0.9)
		body.shape = room
		body.transform = Transform3D(counter.global_basis, counter.to_global(Vector3(0, 1.0, -0.9)))
		body.collision_mask = 1
		equal(space.intersect_shape(body).size(), 0, "things in the way behind " + id)


## Whoever points at the kettle can start it, and the doors below are for the scoop.
func test_popcorn_starts_from_where_one_stands() -> void:
	await _visit()
	var machine := props.get_node(^"Popcorn") as PopcornMachine
	for at: Vector3 in [Vector3(0, 0.02, 1.1), Vector3(0.3, 0.02, 1.5)]:
		game.player.place(machine.to_global(at), 0.0)
		await physics_frames(3)
		for spot: Array in [[PopcornMachine.KETTLE, "Start the kettle"], [Vector3(0.05, 1.735, 0.31), "Start the kettle"], [Vector3(0, 0.95, 0), "Empty popcorn bin"]]:
			await look_at_point(machine.to_global(spot[0]))
			equal(game.player.target.prompt if game.player.target != null else "", spot[1], "from %s, looking at %s" % [at, spot[0]])
	await look_at_point(machine.to_global(PopcornMachine.KETTLE))
	await press(&"interact")
	equal(machine.stage, PopcornMachine.Stage.WARMING, "stage after the switch")
	await press(&"interact")
	equal(machine.stage, PopcornMachine.Stage.OFF, "stage after the switch again")


## Every picture on both levels, with the doors open either way.
func test_nothing_stands_between_the_camera_and_a_picture() -> void:
	await _visit()
	game.player.place(game.player.global_position + Vector3(0, -30, 0))
	game.player.set_physics_process(false)
	var space := game.player.get_world_3d().direct_space_state
	var doors := game.floors.floor_root.find_children("*", "Door", true, false)
	var seen := 0
	for side: float in [0.0, 1.0, -1.0]:
		for door: Door in doors:
			door.restore(side)
		await physics_frames(3)
		for node: Node in game.floors.floor_root.find_children("*", "DecorWall", true, false):
			var wall := node as DecorWall
			for i: int in wall.items.size():
				wall.look_at_item(i, true)
				seen += 1
				var eye := wall._station.view.global_position
				var lens := PhysicsShapeQueryParameters3D.new()
				lens.shape = SphereShape3D.new()
				(lens.shape as SphereShape3D).radius = 0.1
				lens.transform = Transform3D(Basis.IDENTITY, eye)
				lens.collision_mask = 1
				var ray := PhysicsRayQueryParameters3D.create(eye, eye.lerp(wall.to_global(wall.items[i].at), 0.9), 1)
				check(space.intersect_shape(lens).is_empty() and space.intersect_ray(ray).is_empty(),
						"%s, picture %d: something is in the way" % [wall.name, i])
	check(seen > 20, "only %d pictures were looked at" % seen)
