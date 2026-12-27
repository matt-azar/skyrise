extends RomeSuite
## The Tiber and the triumphal way: Cassius's swim, the scarfs, the crown, the Ides, and
## the smaller things to do on level 31's north and east sides.


## The thing on a prop whose prompt starts like this.
func thing(prop: Node, prompt: String) -> Interactable:
	for found: Node in prop.find_children("*", "Area3D", true, false):
		if found is Interactable and (found as Interactable).prompt.begins_with(prompt):
			return found as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
	return null


## Puts the player down once they have got up from whatever they were at, and lets them settle.
func go(prop: Node3D, at: Vector3) -> void:
	await seconds(0.7)
	await stand(prop, at)
	await seconds(0.3)


## Uses something from a seat, where the eyes are lower.
func use_seated(thing_to_use: Interactable, what: String) -> void:
	await seconds(0.7)
	var player := game.player
	var way := (thing_to_use.global_position - player.camera.global_position).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await settle()
	equal(player.target, thing_to_use, "looking from the seat at " + what)
	await press(&"interact")


func away_and_back() -> void:
	await game.floors.load_floor(1)
	await game.floors.load_floor(31)
	game.elevator.place_at(31)
	await physics_frames(3)


func seconds(count: float) -> void:
	await physics_frames(ceili(count * Engine.physics_ticks_per_second))


## Swims as somebody would who can see where to go, until a phase is over.
func swim_through(swim: RomeTiberSwim, phase: int, most: float) -> void:
	var side := &"left"
	var pulls := 0
	while swim.phase == phase and pulls < most / 0.6:
		var way := swim.goal() - swim.at
		var off := wrapf(atan2(-way.x, -way.y) - swim.heading, -PI, PI)
		side = &"right" if side == &"left" else &"left"
		if absf(off) > 0.35:
			side = &"left" if off > 0.0 else &"right"
		await press(side)
		await seconds(0.6)
		pulls += 1
	check(swim.phase != phase, "still in phase %d after %d strokes, %.0f m to go" % [phase, pulls, swim.left_to_go()])


func test_rome_tiber_swim_brings_caesar_to_shore() -> void:
	var swim := await enter("TiberJetty") as RomeTiberSwim
	await stand(swim, Vector3(0, 0, 1.0))
	await use(swim.seat, "the end of the jetty")
	equal(swim.phase, RomeTiberSwim.DARED, "Cassius dares")
	await seconds(0.6)
	await press(&"fire")
	await wait_until(func() -> bool: return swim.phase == RomeTiberSwim.OUT, 4.0, "the leap")
	await swim_through(swim, RomeTiberSwim.OUT, 90.0)
	equal(swim.phase, RomeTiberSwim.SEEKING, "Caesar calls")
	await swim_through(swim, RomeTiberSwim.SEEKING, 60.0)
	check(swim.carrying, "Caesar is not carried")
	await swim_through(swim, RomeTiberSwim.HOME, 90.0)
	await wait_until(func() -> bool: return not swim.seat.in_use(), 5.0, "the shore")
	equal(int(rome().memory.get("caesar_saved", 0)), 1, "times saved")
	await wait_until(func() -> bool: return rome().times_played("1.2") > 0, 5.0, "the scene")
	await away_and_back()
	equal((await enter("TiberJetty") as RomeTiberSwim).rescues, 1, "rescues after coming back")


func test_rome_tiber_swim_can_be_given_up_and_never_drowns_anyone() -> void:
	var swim := await enter("TiberJetty") as RomeTiberSwim
	await stand(swim, Vector3(0, 0, 1.0))
	await use(swim.seat, "the end of the jetty")
	await seconds(0.6)
	await press(&"fire")
	await wait_until(func() -> bool: return swim.phase == RomeTiberSwim.OUT, 4.0, "the leap")
	var start := swim.left_to_go()
	Input.action_press(&"fire") # Held under for as long as it goes.
	await seconds(1.0)
	check(swim._duck > 0.8, "Space did not duck")
	await seconds(4.0)
	check(swim._duck < 0.2, "nobody came up for air")
	Input.action_release(&"fire")
	await seconds(25.0) # Two great waves, and no stroke at all.
	equal(swim.phase, RomeTiberSwim.OUT, "still afloat")
	check(swim.left_to_go() < start, "the river carries an idler the wrong way")
	await press(&"leave")
	await physics_frames(5)
	check(not swim.seat.in_use() and game.player.station == null, "Esc did not leave the river")
	equal(swim.get_node_or_null(^"Flood"), null, "the river left behind")
	equal(int(rome().memory.get("caesar_saved", 0)), 0, "nobody was saved")


func test_rome_tiber_scarfs_come_off_every_image() -> void:
	await enter("TiberImage0")
	var pulled := 0
	for i: int in 5:
		var image := await enter("TiberImage%d" % i) as RomeTiberImage
		await stand(image, Vector3(0.1, 0, 1.35))
		await use(image._handle, "the scarf on image %d" % i)
		check(not image.decked, "image %d kept its scarf" % i)
		pulled += 1
		equal(image.bare(), pulled, "bare images")
		await seconds(1.4)
	check(bool(rome().memory.get("tribunes_silent", false)), "the tribunes were not silenced")
	await wait_until(func() -> bool: return rome().times_played("1.1") > 0, 25.0, "the scene")
	await away_and_back()
	var last := await enter("TiberImage4") as RomeTiberImage
	check(not last.decked, "the scarf came back by itself")
	await stand(last, Vector3(0.1, 0, 1.35))
	await use(last._handle, "the bare bust")
	check(last.decked, "the scarf did not go back")


func test_rome_tiber_crown_is_refused_three_times_then_worn() -> void:
	var dais := await enter("TiberDais") as RomeTiberCrown
	check(not dais._take.enabled, "the coronet may be taken too early")
	await stand(dais, Vector3(0, 0, 2.2))
	await use(dais.offer, "the coronet")
	await seconds(0.6)
	for i: int in 3:
		await press(&"fire")
		await press(&"fire") # Once more does nothing.
		await wait_until(func() -> bool: return dais.refusals == i + 1, 12.0, "refusal %d" % (i + 1))
		await wait_until(func() -> bool: return not dais.busy, 40.0, "the crowd after %d" % (i + 1))
	equal(dais.refusals, 3, "refusals")
	check(rome().times_played("1.2") > 0, "the scene was not played")
	await press(&"leave")
	await seconds(0.3)
	await use(dais._take, "the coronet to take")
	check(Hands.has(dais, "rome_tiber_crown"), "the coronet is not in the hand")
	await press(Hands.USE)
	check(RomeTiberWreath.worn_by(game.player) != null, "the coronet is not worn")
	check(bool(rome().memory.get("crowned", false)), "Rome does not know")
	await stand(dais, Vector3(0, 0.36, -0.1))
	await use(dais.throne, "the empty chair")
	equal(game.player.seat, dais.throne, "sitting in Caesar's chair")
	check(bool(rome().memory.get("sat_crowned", false)), "Rome did not see it")
	await press(&"leave")
	await seconds(0.3)
	await press(Hands.USE)
	await physics_frames(3)
	check(RomeTiberWreath.worn_by(game.player) == null, "the coronet will not come off")
	check(Hands.has(dais, "rome_tiber_crown"), "the coronet did not come back to the hand")
	await away_and_back()
	equal((await enter("TiberDais") as RomeTiberCrown).refusals, 3, "refusals after coming back")


func test_rome_tiber_ides_change_the_floor() -> void:
	var calendar := await enter("TiberCalendar") as RomeTiberCalendar
	var seer := await enter("TiberBooth") as RomeTiberSoothsayer
	rome().set_storm(0.4)
	await stand(seer, Vector3(0, 0, 1.3))
	await use(seer._handle, "the veiled figure")
	equal(seer.asked, 1, "questions")
	check(not seer.is_the_ides(), "the Ides came early")
	await stand(calendar, Vector3(0, 0, 0.9))
	await use(calendar.board, "the calendar")
	await press(&"right")
	equal(calendar.day, 14, "the pin is only lifted")
	await press(&"fire")
	equal(calendar.day, 15, "the day")
	check(rome().storm > 0.95 and seer.is_the_ides(), "no storm on the Ides")
	await press(&"leave")
	await seconds(0.2)
	var dais := await enter("TiberDais") as RomeTiberCrown
	await wait_until(func() -> bool: return dais._mantle.visible, 6.0, "the mantle on the chair")
	await away_and_back()
	calendar = await enter("TiberCalendar") as RomeTiberCalendar
	equal(calendar.day, 15, "the day after coming back")
	dais = await enter("TiberDais") as RomeTiberCrown
	check(dais._mantle.visible, "the mantle was cleared away")
	await stand(calendar, Vector3(0, 0, 0.9))
	await use(calendar.board, "the calendar again")
	await press(&"left")
	await press(&"fire")
	check(absf(rome().storm - 0.4) < 0.01, "the weather did not go back")


func test_rome_tiber_mirrors_show_names() -> void:
	for i: int in 2:
		var mirror := await enter("TiberMirror%d" % i) as RomeTiberMirror
		await stand(mirror, Vector3(0, 0, 1.0))
		var bronze := thing(mirror, "Rub")
		for k: int in 3:
			await use(bronze, "the bronze")
		equal(mirror.rubs, 3, "rubs")
		await seconds(0.8)
		check(mirror._name.modulate.a > 0.8, "no name in mirror %d" % i)
	await away_and_back()
	equal((await enter("TiberMirror0") as RomeTiberMirror).rubs, 3, "still bright")


func test_rome_tiber_chariot_runs_seven_laps() -> void:
	var chariot := await enter("TiberChariot") as RomeTiberChariot
	await stand(chariot, Vector3(0, 0, 1.9))
	await use(chariot.stand, "the reins")
	var flicks := 0
	while not chariot._finished and flicks < 120:
		await press(&"fire")
		await seconds(0.6)
		flicks += 1
	check(chariot._finished, "%d laps after %d flicks" % [chariot.laps(), flicks])
	check(chariot.best > 5.0, "no time was kept")
	var best := chariot.best
	await press(&"leave")
	await away_and_back()
	check(absf((await enter("TiberChariot") as RomeTiberChariot).best - best) < 0.01, "the best time was lost")


## Seven laps with a flick whenever `when` says so. Returns the seconds they took.
func race(chariot: RomeTiberChariot, when: Callable) -> float:
	chariot._begin()
	chariot.best = 0.0
	var gone := 0.0
	while not chariot._finished and gone < 120.0:
		if when.call():
			chariot.flick()
		chariot._process(1.0 / 60.0)
		gone += 1.0 / 60.0
	return gone


func test_rome_tiber_chariot_rewards_good_timing() -> void:
	var chariot := await enter("TiberChariot") as RomeTiberChariot
	await stand(chariot, Vector3(0, 0, 1.9))
	await use(chariot.stand, "the reins")
	chariot.set_process(false)
	var on_the_beat := race(chariot, func() -> bool: return chariot.timing() > 0.85)
	var hammered := race(chariot, func() -> bool: return chariot._since > 0.09)
	var steady := race(chariot, func() -> bool: return chariot._since > 0.7)
	check(on_the_beat < 30.0, "well timed flicks took %.1f s" % on_the_beat)
	check(steady > on_the_beat + 4.0 and steady < 80.0, "flicks out of time took %.1f s, and well timed ones %.1f s" % [steady, on_the_beat])
	check(hammered > steady, "hammering the key took %.1f s, and steady flicks %.1f s" % [hammered, steady])
	check(chariot.stand.hint.contains("Race again"), "nothing says how to race again")
	chariot.set_process(true)
	await wait_until(func() -> bool: return chariot.speed < 2.9, 6.0, "the team to slow down")
	await press(&"fire")
	check(not chariot._finished, "the race did not start again")


func test_rome_tiber_swim_says_which_way_and_warns_of_waves() -> void:
	var swim := await enter("TiberJetty") as RomeTiberSwim
	swim.at = Vector2.ZERO
	swim.heading = 0.0
	equal(swim._bearing(Vector2(0, -10)), "ahead", "straight on")
	equal(swim._bearing(Vector2(-10, -1)), "to the left", "on the left")
	equal(swim._bearing(Vector2(10, -1)), "to the right", "on the right")
	equal(swim._bearing(Vector2(0, 10)), "behind you", "behind")
	swim.phase = RomeTiberSwim.OUT
	swim._hit = false
	swim._wave_past = -10.0
	swim._guide()
	check(swim.seat.hint.contains("wave"), "nothing warns of the wave")
	swim._hit = true
	swim.phase = RomeTiberSwim.HOME
	swim._guide()
	check(swim.seat.hint.contains("fire"), "nothing says where to bring him")
	swim.phase = RomeTiberSwim.IDLE


func test_rome_tiber_river_gives_and_takes() -> void:
	var rod := await enter("TiberFishing")
	await go(rod, Vector3(0, 0, 0.9))
	await use(rod.get("line") as Interactable, "the rod")
	await press(&"fire")
	await wait_until(func() -> bool: return int(rod.get("state")) == 2, 9.0, "a bite")
	await press(&"fire")
	await wait_until(func() -> bool: return int(rod.get("caught")) == 1, 7.0, "the catch")
	await press(&"leave")
	var heap := await enter("TiberPebbles")
	await go(heap, Vector3(0, 0, 0.9))
	await use(thing(heap, "Take a flat pebble"), "the pebbles")
	check(Hands.has(heap, "rome_tiber_pebble"), "no pebble in the hand")
	await go(heap, Vector3(-1.0, 0, 0.2))
	game.player.yaw = 0.35
	game.player.pitch = -0.2
	await settle()
	await press(Hands.USE)
	await wait_until(func() -> bool: return (heap.get("_flying") as Array).is_empty(), 6.0, "the pebble")
	check(int(heap.get("best")) >= 1, "a low throw did not skip")
	var tears := await enter("TiberTears")
	var river := RomeTiberRiver.of(tears)
	var low := river.level
	await go(tears, Vector3(-0.15, -0.75, 1.05))
	for i: int in 5:
		await use(thing(tears, "Pour"), "the vials")
	check(river.level > low + 0.12, "the river did not rise")
	await away_and_back()
	equal(int((await enter("TiberFishing")).get("caught")), 1, "the catch after coming back")
	tears = await enter("TiberTears")
	equal(int(tears.get("poured")), 5, "the tears after coming back")
	check(RomeTiberRiver.of(tears).level > low + 0.12, "the river sank")


func test_rome_tiber_boat_laurel_and_course() -> void:
	var boat := await enter("TiberBoat")
	await go(boat, Vector3(1.55, 0.1, 0.55))
	var bench := boat.get("seat") as Seat
	bench.use(game.player) # From the stones beside it; every_seat walks there.
	await physics_frames(3)
	equal(game.player.seat, bench, "in the boat")
	await use_seated(thing(boat, "Dip"), "the oar")
	equal(int(boat.get("dips")), 1, "dips")
	await press(&"leave")
	var stall := await enter("TiberStall")
	await go(stall, Vector3(-0.3, 0, 1.1))
	await use(thing(stall, "Take a paper laurel"), "the laurels")
	await press(Hands.USE)
	var worn := RomeTiberWreath.worn_by(game.player)
	check(worn != null and not worn.gilt, "the laurel is not worn")
	var mark := await enter("TiberCourse")
	await go(mark, Vector3.ZERO)
	await wait_until(func() -> bool: return int(mark.get("touched")) == 1, 12.0, "Antony")
	await away_and_back()
	equal(int((await enter("TiberCourse")).get("touched")), 1, "the touch is remembered")
