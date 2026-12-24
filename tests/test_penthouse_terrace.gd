extends PenthouseSuite
## The penthouse's terrace, conservatory and studio.

const FOLDER := "Generated/Props/"


## The loops here need a moment to be let go after their floor is.
func clean_up() -> void:
	await super()
	await get_tree().create_timer(0.4).timeout


func _find(id: String) -> Node3D:
	return game.floors.floor_root.get_node(FOLDER + id) as Node3D


func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, words])
	return null


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frames(2)


func test_lamps_fire_and_jets_are_remembered() -> void:
	var fire := await enter("TerraceFire")
	var lights := _find("TerraceStringLights")
	_handle(fire, "Light the fire").use(game.player)
	_handle(lights, "Turn off").use(game.player)
	_handle(_find("TerraceHotTub"), "Start the jets").use(game.player)
	await physics_frames(3)
	var level := game.floors.level
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	check(_find("TerraceFire").get(&"is_lit"), "the fire went out")
	check(not _find("TerraceStringLights").get(&"is_on"), "the string lights came back on")
	check(_find("TerraceHotTub").get(&"jets"), "the jets stopped")


## Looking takes a drawn frame as well as a physics one, which a busy computer may skip.
func _look(at: Vector3) -> void:
	await look_at_point(at)
	for i: int in 3:
		await get_tree().process_frame
		await get_tree().physics_frame


func _reach(thing: Interactable, what: String) -> void:
	await _look(thing.global_position)
	equal(game.player.target, thing, "looking at " + what)
	await press(&"interact")


func test_a_person_can_reach_things() -> void:
	var fire := await enter("TerraceFire")
	await stand(fire, Vector3(0, 0, -1.15))
	await _reach(_handle(fire, "Light the fire"), "the fire bowl")
	var tub := _find("TerraceHotTub")
	await stand(tub, Vector3(0.5, 0, -2.1))
	await _look(tub.to_global(Vector3(0.45, 0.9, -0.6)))
	check(game.player.target is Seat, "cannot get in the tub")
	await stand(tub, Vector3(1.55, 0, -1.55))
	await _reach(_handle(tub, "Start the jets"), "the jets")
	var viewer := _find("TerraceViewer")
	await stand(viewer, Vector3(0, 0, -0.95))
	await _look(viewer.to_global(Vector3(0, 1.42, -0.1)))
	check(game.player.target is PropStation, "cannot reach the viewer")
	var tap := _find("TerraceTap")
	await stand(tap, Vector3(0, 0, 0.85))
	await _reach(_handle(tap, "Turn on"), "the tap")
	var easel := _find("TerraceEasel")
	await stand(easel, Vector3(0, 0, 1.2))
	await _look(easel.to_global(Vector3(0, 1.4, 0.05)))
	check(game.player.target is PropStation, "cannot reach the easel")


func test_the_viewer_runs_out() -> void:
	var viewer := await enter("TerraceViewer")
	var station := viewer.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.6).timeout
	await press(&"fire")
	await physics_frames(2)
	check(float(viewer.call(&"seconds_left")) > 170.0, "a dime bought nothing")
	viewer.set(&"_left", 0.05)
	await get_tree().create_timer(0.7).timeout
	check(float(viewer.get(&"_shut")) > 0.9, "the shutter stayed open")
	station.leave()


# At real speed: the roofs load in the background.
func test_paper_planes_fly_far_and_land() -> void:
	var stand_at := await enter("TerracePlanes")
	var station := stand_at.get_node(^"Station") as PropStation
	for fold: int in 3:
		stand_at.set(&"_fold", fold)
		station.use(game.player)
		await get_tree().create_timer(0.3).timeout
		await _hold(&"fire", 0.8)
		check(stand_at.call(&"is_flying"), "the plane never left the hand")
		await wait_until(PenthouseRoofs.is_ready, 20.0, "the roofs")
		var seconds := 0.0
		while stand_at.call(&"is_flying") and seconds < 900.0:
			stand_at.call(&"_fly", 0.02)
			seconds += 0.02
		check(seconds > 15.0 and seconds < 900.0, "fold %d flew for %.0f s" % [fold, seconds])
		print("      fold %d: %.0f s, best %d m" % [fold, seconds, stand_at.get(&"best")])
		station.leave()
	check(int(stand_at.get(&"best")) > 150, "nothing flew far")


func test_a_lantern_goes_up() -> void:
	var box := await enter("TerraceLanterns")
	await stand(box, Vector3(0, 0, 1.4))
	_handle(box, "Take a paper lantern").use(game.player)
	var held := Hands.carried(game)
	held.on_use.call(game.player)
	held.on_use.call(game.player)
	await get_tree().create_timer(1.0).timeout
	check(Hands.carried(game) == null and held.get_parent() == box, "it was not let go")
	equal(int(box.get(&"released")), 1, "lanterns let go")


func test_putting_a_round() -> void:
	var green := await enter("TerracePutting")
	var station := green.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.3).timeout
	await _hold(&"fire", 0.5)
	equal(int(green.get(&"_strokes")), 1, "strokes")
	for hole: int in 9: # Put it just short of each cup.
		green.set(&"_at", Vector2(green.get(&"CUPS")[green.get(&"HOLES")[hole][1]]) - Vector2(0.12, 0))
		green.set(&"_speed", Vector2(0.6, 0))
		green.set(&"_rolling", true)
		await wait_until(func() -> bool: return int(green.get(&"_hole")) != hole or int(green.get(&"best")) > 0, 4.0, "hole %d" % (hole + 1))
	check(int(green.get(&"best")) > 0, "no card was kept")
	station.leave()


func test_water_revives_the_ivy() -> void:
	var ivy := await enter("TerraceIvy")
	_handle(_find("TerraceCan"), "Take").use(game.player)
	_handle(ivy, "").use(game.player)
	equal(int(ivy.get(&"waterings")), 0, "an empty can watered it")
	_handle(_find("TerraceTap"), "").use(game.player)
	await physics_frames(2)
	_handle(ivy, "").use(game.player)
	equal(int(ivy.get(&"waterings")), 1, "waterings")
	await get_tree().create_timer(1.6).timeout
	check((ivy.get(&"_well") as Node3D).visible, "it is still dry")


func test_seeds_come_up_while_away() -> void:
	var bench := await enter("TerraceBench")
	_handle(bench, "Open the drawer").use(game.player)
	_handle(bench, "Take a packet").use(game.player)
	bench.call(&"_tend", game.player)
	equal(int(bench.get(&"stage")), 1, "sown")
	_handle(_find("TerraceCan"), "Take").use(game.player)
	Hands.carried(game).data["water"] = 1.0
	bench.call(&"_tend", game.player)
	equal(int(bench.get(&"stage")), 2, "watered")
	var level := game.floors.level
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	equal(int(_find("TerraceBench").get(&"stage")), 3, "nothing came up")


func test_lemons_fish_bird_breakfast_and_chimes() -> void:
	var tree := await enter("TerraceCitrus")
	_handle(tree, "Pick a lemon").use(game.player)
	for bite: int in 3:
		Hands.carried(game).on_use.call(game.player)
	await physics_frames(2)
	check(Hands.carried(game) == null, "the lemon is never finished")
	var pool := _find("TerracePool")
	await stand(pool, Vector3(1.8, 0, 0.5))
	_handle(pool, "Feed the fish").use(game.player)
	await wait_until(func() -> bool: return (pool.get(&"_food") as Array).is_empty(), 25.0, "the fish to eat")
	_handle(pool, "Stop the fountain").use(game.player)
	_handle(_find("TerraceBirdcage"), "Wind up").use(game.player)
	check(_find("TerraceBirdcage").call(&"is_singing"), "the bird is silent")
	var table := _find("TerraceBreakfast")
	_handle(table, "Pour").use(game.player)
	_handle(table, "Take some toast").use(game.player)
	Hands.carried(game).on_use.call(game.player)
	_handle(_find("TerraceChimes"), "Ring").use(game.player)
	_handle(_find("TerraceWeather"), "Spin").use(game.player)
	await get_tree().create_timer(3.5).timeout
	check(float(table.get(&"_full")[1]) > 0.9, "the coffee was not poured")


func test_the_swing_swings_with_someone_on_it() -> void:
	var swing := await enter("TerraceSwing")
	await stand(swing, Vector3(0, 0, 1.2))
	var seat := swing.find_child("Seat1", true, false) as Seat
	seat.use(game.player)
	await get_tree().create_timer(1.0).timeout
	for push: int in 3:
		await press(&"fire")
		await get_tree().create_timer(0.3).timeout
	check(absf(float(swing.get(&"_angle"))) > 0.01, "it hangs still")
	check(game.player.camera.global_position.distance_to(seat.eye()) < 0.12, "the eyes left the seat")
	game.player.stand()


func test_a_painting_is_painted_hung_and_kept() -> void:
	var easel := await enter("TerraceEasel")
	var station := easel.get_node(^"Station") as PropStation
	await stand(easel, Vector3(0, 0, 1.2))
	station.use(game.player)
	await get_tree().create_timer(0.7).timeout
	var camera := game.player.camera
	var from := camera.unproject_position(easel.to_global(Vector3(-0.25, 1.5, 0.05)))
	var to := camera.unproject_position(easel.to_global(Vector3(0.25, 1.3, 0.05)))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = from
	station._station_input(click)
	var move := InputEventMouseMotion.new()
	move.position = to
	var began := Time.get_ticks_usec()
	station._station_input(move)
	print("      a long stroke took %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	click.pressed = false
	station._station_input(click)
	var canvas := easel.get(&"canvas") as PenthouseCanvas
	check(canvas.painted, "nothing was painted")
	var middle := canvas.image().get_pixel(128, 96)
	check(middle.b > middle.r and middle.r < 0.5, "the paint is not night blue but %s" % middle)
	# Another color from the palette, by pointing at it.
	var tray := easel.get(&"_tray") as Node3D
	click.pressed = true
	click.position = camera.unproject_position(tray.to_global(easel.call(&"_spot_of", 3)))
	station._station_input(click)
	equal(int(easel.get(&"color")), 3, "the color picked")
	station.leave()
	check(canvas.pack().length() < 60000, "the painting takes %d bytes" % canvas.pack().length())
	await physics_frames(3)
	_handle(easel, "Take the painting").use(game.player)
	check(Hands.has(game, "painting"), "the painting is not in hand")
	var frame := _find("TerraceFrame2")
	_handle(frame, "").use(game.player)
	check(frame.get(&"canvas") != null, "it was not hung")
	var level := game.floors.level
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	var again := _find("TerraceFrame2").get(&"canvas") as PenthouseCanvas
	check(again != null and again.image().get_pixel(128, 96).b > 0.1, "the painting is gone")
	check(not (_find("TerraceEasel").get(&"canvas") as PenthouseCanvas).painted, "the easel is not bare")


func test_a_pot_is_thrown_fired_and_kept() -> void:
	var wheel := await enter("TerraceWheel")
	var station := wheel.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.3).timeout
	for i: int in 30:
		wheel.call(&"press_clay", 0.8, -0.002)
	await physics_frames(3)
	await press(&"fire")
	check(Hands.has(game, "pot"), "no pot in hand")
	var kiln := _find("TerraceKiln")
	_handle(kiln, "").use(game.player)
	await wait_until(func() -> bool: return kiln.call(&"is_firing"), 4.0, "the kiln")
	kiln.set(&"_left", 0.05)
	await get_tree().create_timer(0.3).timeout
	_handle(kiln, "Take the pot out").use(game.player)
	check(int(Hands.carried(game).data.glaze) >= 0, "it is not glazed")
	var shelf := _find("TerracePotShelf")
	shelf.call(&"_use", game.player, 1)
	var level := game.floors.level
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	check(_find("TerracePotShelf").call(&"capture")[1] != null, "the shelf forgot the pot")
