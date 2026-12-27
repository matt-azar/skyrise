extends MoonSuite
## The Moon's surface: the hill and its Earthrise, the Earth set, the Well and what else lies about.


func _is_day(what: String) -> void:
	var here := base()
	check(is_equal_approx(here.daylight, 1.0), what + ": daylight is %.2f" % here.daylight)
	check(here.sun.visible and is_equal_approx(here.sun.light_energy, MoonBase.SUNSHINE), what + ": the sun is not as it was")
	check((here.sky.get_shader_parameter(&"earth_at") as Vector3).is_equal_approx(MoonBase.EARTH_AT), what + ": the Earth is elsewhere")
	# On a new floor nothing has set her size, and the shader's own holds.
	var size: Variant = here.sky.get_shader_parameter(&"earth_size")
	check(size == null or is_equal_approx(size as float, MoonSurfaceHill.USUAL), what + ": her size")
	check((-here.sun.global_basis.z).is_equal_approx(-MoonBase.SUN_AT.normalized()), what + ": sunlight comes from elsewhere")
	check(is_equal_approx(game.get_world_3d().environment.ambient_light_energy, MoonSurfaceHill.AMBIENT), what + ": the shadows are dark")
	check(not (game.floors.floor_root.find_child("Earthlight", true, false) as Node3D).visible, what + ": the Earth still shines")


func test_moon_surface_earthrise_comes_and_the_day_returns() -> void:
	var hill := await enter("SurfaceHill") as MoonSurfaceHill
	await stand_outside(hill.seats[6].global_position.x - MoonBase.middle.x, hill.seats[6].global_position.z - MoonBase.middle.z + 1.1)
	await use(hill.seats[6], "the last chair")
	equal(game.player.seat, hill.seats[6], "sitting")
	await wait_until(func() -> bool: return hill.time > 25.0, 40.0, "the sun to set")
	check(base().daylight < 0.01, "it is still day")
	check((base().sky.get_shader_parameter(&"earth_at") as Vector3).y < 0.0, "she has not set")
	await wait_until(func() -> bool: return hill.time > 76.0, 60.0, "her to rise")
	check((base().sky.get_shader_parameter(&"earth_at") as Vector3).y > 0.2, "she has not risen")
	await wait_until(func() -> bool: return hill.time < 0.0, 25.0, "the day")
	_is_day("after it")
	check("earthrise" in base().entries, "not in the log")
	# Again from another chair, and up in the middle of the night.
	game.player.stand()
	await physics_frames(5)
	game.player.sit(hill.seats[2])
	hill.seats[2].used.emit(game.player)
	await wait_until(func() -> bool: return hill.time > 40.0, 60.0, "the second night")
	game.player.stand()
	await wait_until(func() -> bool: return hill.time < 0.0 and is_equal_approx(base().daylight, 1.0), 8.0, "the day to come back")
	await physics_frames(20)
	_is_day("after standing up")


func test_moon_surface_earthrise_ends_with_the_floor() -> void:
	if game == null:
		await start_on(1)
	var usual := (game.get_node(^"Sky") as WorldEnvironment).environment
	var hill := await enter("SurfaceHill") as MoonSurfaceHill
	game.player.sit(hill.seats[6])
	hill.seats[6].used.emit(game.player)
	await wait_until(func() -> bool: return hill.time > 20.0, 40.0, "the night")
	await game.floors.load_floor(1)
	game.elevator.place_at(1)
	check(game.player.seat == null, "still sitting")
	check((game.get_node(^"Sky") as WorldEnvironment).environment == usual, "the sky stayed")
	await enter("SurfaceHill")
	await physics_frames(5)
	_is_day("on coming back")


func test_moon_surface_ladder_and_lines_carry_the_player() -> void:
	var skin := await enter("SurfaceBase") as MoonSurfaceBase
	await stand_outside(-19.7, 5.6)
	var up := skin.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == "Climb up")[0] as Interactable
	await use(up, "the ladder")
	await wait_until(func() -> bool: return not game.player.frozen, 8.0, "the climb")
	await physics_frames(90)
	check(game.player.global_position.y - MoonBase.middle.y > 3.4, "not on the roof but at %.1f" % (game.player.global_position.y - MoonBase.middle.y))
	var well := game.floors.floor_root.get_node(^"Generated/Props/SurfaceWell") as MoonSurfaceWell
	var place := MoonGround.place("well") - MoonBase.middle
	await stand_outside(place.x - 6.4, place.z - 1.0)
	var line := well.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == "Go up the line")[0] as Interactable
	await use(line, "the line")
	await wait_until(func() -> bool: return not game.player.frozen, 20.0, "the way up")
	check(game.player.global_position.y - well.global_position.y > 9.0, "not up out of the Well")


func test_moon_surface_set_works_and_remembers() -> void:
	var film := await enter("SurfaceSet") as MoonSurfaceSet
	var by := func(prompt: String) -> Interactable:
		return film.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == prompt)[0] as Interactable
	var at := func(x: float, z: float) -> void:
		var spot := film.to_global(Vector3(x, 0.12, z))
		game.player.place(spot)
		await physics_frames(4)
	await at.call(1.55, 4.5)
	await use(by.call("Clap the board"), "the board")
	equal(film.take, 12, "the take")
	await at.call(-0.95, 5.75)
	await use(by.call("Turn the lights on or off"), "the switch")
	check(not film.lights_on and not film.find_children("*", "SpotLight3D", true, false)[0].visible, "the lights stayed on")
	await at.call(0.35, 5.35)
	await use(film.get_node(^"Camera") as PropStation, "the camera")
	check((film.get_node(^"Camera") as PropStation).in_use(), "not at the camera")
	await get_tree().create_timer(0.5).timeout
	await press(&"interact")
	await get_tree().create_timer(4.0).timeout
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout # The eyes come back to the player.
	equal(film.take, 13, "the take after rolling")
	await at.call(-2.0, 1.05)
	await use(by.call("Open the door"), "the door")
	await get_tree().create_timer(1.5).timeout
	Input.action_press(&"forward")
	game.player.yaw = film.global_rotation.y + PI / 2.0
	await wait_until(func() -> bool: return film.to_local(game.player.global_position).x < -3.4, 6.0, "walking out of the door")
	Input.action_release(&"forward")
	await at.call(0.7, 1.3)
	await use(by.call("Pick up the telephone"), "the telephone")
	check(film._tone.playing, "no dial tone")
	await wait_until(func() -> bool: return not film._tone.playing, 12.0, "the handset to go back")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(film.capture()))
	film.restore({"take": 3, "lights": true, "door": false})
	film.restore(kept)
	check(film.take == 13 and not film.lights_on and film.door_open, "forgot something: %s" % film.capture())


func test_moon_surface_finds_can_be_used() -> void:
	var well := await enter("SurfaceWell") as MoonSurfaceWell
	var place := MoonGround.place("well") - MoonBase.middle
	await stand_outside(place.x - 3.6, place.z + 0.2)
	var lantern := well.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == "Take the lantern")[0] as Interactable
	await use(lantern, "the lantern")
	check(Hands.has(well, "moon_lantern"), "no lantern in hand")
	await press(Hands.USE)
	check(well.after > 0.8, "the frost is dark")
	await get_tree().create_timer(MoonSurfaceWell.FADE + 1.0).timeout
	equal(well.after, 0.0, "the frost's glow")
	Hands.of(game.player).put_down()
	var look := game.floors.floor_root.get_node(^"Generated/Props/SurfaceCanyon") as MoonSurfaceCanyon
	look.throw(game.player)
	await wait_until(func() -> bool: return not look.is_physics_processing(), 25.0, "the stone to land")
	var there := MoonGround.place("house_rock") - MoonBase.middle
	# Straight through the rock on foot.
	await stand_outside(there.x + 0.1, there.z + 7.0)
	Input.action_press(&"forward")
	var guide := func() -> bool:
		var here := game.player.global_position - MoonBase.middle
		var ahead := here.z - there.z - 0.8
		game.player.yaw = atan2(here.x - there.x - 0.32 * sin(ahead * 0.62), 0.8)
		return here.z < there.z - 6.0
	await wait_until(guide, 14.0, "walking through House Rock")
	Input.action_release(&"forward")
	check("house_rock" in base().entries, "not in the log")
	var hatch := game.floors.floor_root.get_node(^"Generated/Props/SurfaceHatch") as MoonSurfaceHatch
	await stand_outside(-9.0, -25.6)
	var by := func(prompt: String) -> Interactable:
		return hatch.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt == prompt)[0] as Interactable
	await use(by.call("Listen at the hatch"), "the hatch")
	check(hatch._below.playing, "nothing to hear")
	await use(by.call("Turn the wheel"), "the wheel")
	await get_tree().create_timer(2.0).timeout
	check(is_zero_approx(hatch._wheel.rotation.y), "the wheel turned")


func test_moon_surface_only_what_is_seen_is_drawn() -> void:
	await enter("Ground")
	var sight := base().get_node(^"Sight") as MoonSight
	var drawn := func(id: String) -> bool:
		return (game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D).visible
	await stand_outside(-60, 60)
	await physics_frames(10)
	check(not drawn.call("LivingGalley") and not drawn.call("ControlRadio"), "rooms are drawn from far away")
	check(drawn.call("SurfaceBase") and drawn.call("LanderKatydid"), "the outside is gone")
	await stand_outside(-10, 9.5)
	game.player.yaw = 0.0
	await physics_frames(10)
	check(sight.shown.get("galley", true), "nothing in the galley's port")
	check(not sight.shown.get("works", true), "the works is drawn through two walls")
	base().set_suited(false)
	await stand_on(-12, 3)
	await physics_frames(10)
	check(sight.shown.get("galley", true) and sight.shown.get("outside", true), "no view from the galley")
	check(base().sun.shadow_enabled, "no shadows in the galley's port")
	await stand_on(9, -6)
	await physics_frames(10)
	check(sight.shown.get("works", true) and drawn.call("SuitsWorksAir"), "the works is gone")
	check(not sight.shown.get("bunks", true), "the bunks are drawn from the works")
	game.player.yaw = PI # Away from the port in the north wall
	await physics_frames(10)
	check(base().sun.visible and not base().sun.shadow_enabled, "the sun's shadow is drawn behind the player")
	game.player.yaw = 0.0
	await physics_frames(10)
	check(base().sun.shadow_enabled, "no shadows in the works' port")
