extends MoonSuite
## Katydid the lander: climbing in, flying, landing, and getting her back.


func _aboard() -> MoonLander:
	var ship := await enter("LanderKatydid") as MoonLander
	await physics_frames(3)
	var foot := ship.ladder_foot().origin - MoonBase.middle
	await stand_outside(foot.x, foot.z)
	await use(ship.seat, "the ladder")
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 8.0, "the climb")
	return ship


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)


func test_moon_lander_lifts_off_and_lands_by_hand() -> void:
	var ship := await _aboard()
	var heard: Array[StringName] = []
	base().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	await press(&"hop")
	equal(ship.state, MoonLander.State.FLYING, "in the air")
	await _hold(&"sprint", 3.0)
	await wait_until(func() -> bool: return ship.flight.height() > 12.0, 12.0, "climbing")
	var from := ship.flight.at
	await _hold(&"forward", 5.0)
	var moved := Basis(Vector3.UP, -ship.flight.yaw) * (ship.flight.at - from)
	check(moved.z > 5.0, "forward moved her %s" % moved)
	from = ship.flight.at
	await _hold(&"right", 6.0)
	moved = Basis(Vector3.UP, -ship.flight.yaw) * (ship.flight.at - from)
	check(moved.x < -3.0, "right moved her %s" % moved)
	await get_tree().create_timer(6.0).timeout
	check((ship.flight.speed * Vector3(1, 0, 1)).length() < 0.6, "she drifts at %.2f with the stick let go" % ship.flight.speed.length())
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return ship.flight.speed.y < -0.6, 6.0, "going down")
	Input.action_release(&"crouch")
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 90.0, "landing")
	equal(ship.landings, 1, "landings")
	check(float(ship.last.speed) < 6.0, "she came down at %.1f" % ship.last.speed)
	for what: StringName in [&"launched", &"thump", &"landed"]:
		check(what in heard, "no news of " + what)
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "climbing down")
	await physics_frames(30)
	check(game.player.global_position.distance_to(ship.global_position) < 7.0, "the player is elsewhere")
	check(absf(game.player.global_position.y - MoonGround.height(game.player.global_position)) < 0.7, "not on the ground")


func test_moon_lander_descends_by_itself_and_waits_for_the_pilot() -> void:
	var ship := await _aboard()
	await press(&"extra")
	await wait_until(func() -> bool: return ship.state == MoonLander.State.FLYING, 4.0, "the descent")
	check(ship.flight.height() > 650.0, "too low to begin")
	check(ship.flight.guided, "nobody is flying")
	await wait_until(func() -> bool: return not ship.flight.guided, 150.0, "the handover")
	var off := (ship.flight.at - MoonGround.place("home_pad")) * Vector3(1, 0, 1)
	check(off.length() < 90.0 and ship.flight.height() > 25.0, "handed over %.0f m off and %.0f m up" % [off.length(), ship.flight.height()])
	check(ship.flight.fuel > 25.0, "only %.0f%% left" % ship.flight.fuel)
	await press(&"leave") # She sets herself down.
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 120.0, "setting herself down")
	check("descent" in base().entries, "nothing in the log")
	check(ship.best.is_empty(), "the computer's landing was marked")


func test_moon_lander_never_fails() -> void:
	var ship := await _aboard()
	ship.lift_off()
	# Straight at the station, fast.
	ship.flight.at = MoonBase.middle + Vector3(2, 9, 30)
	ship.flight.speed = Vector3(0, -7, -9)
	ship.flight.lean = Vector2(0.4, 0.3)
	ship.flight.assist = false
	ship.flight.throttle = 0.0
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 60.0, "a hard landing")
	var off := (ship.global_position - MoonBase.middle) * Vector3(1, 0, 1)
	check(off.length() > MoonLanderFlight.BASE_REACH, "she stands on the station")
	check(ship.global_basis.y.y > 0.95, "she leans")
	ship.lift_off()
	ship.flight.assist = true
	ship.flight.fuel = 0.0
	ship.flight.reserve = 0.0
	ship.flight.at += Vector3.UP * 60.0
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 120.0, "landing without fuel")
	ship.lift_off()
	ship.flight.at = MoonBase.middle + Vector3(262, 0, 0)
	ship.flight.at.y = MoonGround.height(ship.flight.at) + 30.0
	ship.flight.speed = Vector3(14, 0, 0)
	ship.flight.climb = 0.0
	await get_tree().create_timer(10.0).timeout
	var far := ((ship.flight.at - MoonBase.middle) * Vector3(1, 0, 1)).length()
	check(far < 286.0, "%.0f m out, past the solid ground" % far)
	await press(&"leave")
	await press(&"leave")
	await wait_until(func() -> bool: return ship.state == MoonLander.State.READY and ship.is_home(), 6.0, "going straight home")


func test_moon_lander_lands_on_pads_and_is_called_home() -> void:
	var ship := await _aboard()
	for id: String in ["far_pad", "rim_pad"]:
		ship.lift_off()
		ship.flight.at = MoonGround.place(id) + Vector3(1.0, 6.0, 0.5)
		ship.flight.speed = Vector3.ZERO
		ship.flight.climb = -0.25
		await wait_until(func() -> bool: return ship.state == MoonLander.State.READY, 40.0, "landing at " + id)
		check(id in base().entries, "no entry for " + id)
		check(absf(float(ship.last.off) - 3.7) < 1.5, "%.1f feet off" % ship.last.off)
	check("feather" in base().entries, "that was soft: %.2f" % ship.last.speed)
	check(MoonLander.letter(ship.best.marks) in ["A", "B"], "a soft landing got %s" % MoonLander.letter(ship.best.marks))
	var saved := ship.capture()
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "climbing down")
	var marks := float(ship.best.marks)
	ship.best = {}
	ship.stand_at(MoonGround.place("home_pad"), 0.0)
	ship.restore(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	check(absf(float(ship.best.marks) - marks) < 0.01, "the best was forgotten")
	equal(MoonLander.pad_at(ship.global_position), "rim_pad", "where she stood")
	var post := await enter("LanderHomePad") as MoonLanderPad
	var at := MoonGround.place("home_pad") - MoonBase.middle + MoonLanderPad.POST * 1.13
	await stand_outside(at.x, at.z)
	await get_tree().create_timer(1.0).timeout # The eyes are still on their way from the rim.
	await use(post.find_children("*", "Interactable", true, false).filter(func(one: Node) -> bool: return (one as Interactable).prompt.begins_with("Call"))[0] as Interactable, "the switch")
	equal(ship.state, MoonLander.State.COMING_HOME, "called")
	equal(MoonLander.pad_at(MoonBase.middle + Vector3(ship.capture().at[0], 0, ship.capture().at[1])), "home_pad", "saved on the way")
	await wait_until(func() -> bool: return ship.state == MoonLander.State.STANDING, 120.0, "coming home")
	check(ship.is_home(), "she is somewhere else")
	equal(ship.collision_layer, 1, "solid again")


func test_moon_lander_instruments_tell_the_truth() -> void:
	var ship := await _aboard()
	ship.hold_moment(0, 18.288, 80, 0, 1.524, -0.762, 3.048)
	await settle()
	var felt := ship.flight.felt() * MoonLander.FEET
	check(felt.distance_to(Vector3(5, -2.5, 10)) < 0.1, "the pilot feels %s" % felt)
	var screen := (ship.panel.find_children("*", "Label3D", true, false).filter(func(one: Node) -> bool: return (one as Label3D).text.begins_with("PROG"))[0] as Label3D).text
	check("60 FT" in screen, "sixty feet reads as " + screen)
	check(not ship.panel.is_lit(&"contact"), "contact in the air")
	ship.held = false
	ship.seat.let_go()
	check(ship.is_home(), "let go in the air, and she isn't home")
