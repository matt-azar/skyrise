extends CasinoSuite
## The casino's cage, count room and vault, and the Eye above them.


## Moves the mouse sideways until the vault's dial has turned this far, left if above 0.
func dial(vault: CasinoBackVault, marks: float) -> void:
	var goal := vault.lock.dial + marks
	while absf(goal - vault.lock.dial) > 0.05:
		var event := InputEventMouseMotion.new()
		event.screen_relative.x = -clampf(goal - vault.lock.dial, -25.0, 25.0) / 0.11 / Settings.mouse_sensitivity
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func key(number: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + number) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Leaves a station and waits until the camera is back.
func leave(station: ActivityStation) -> void:
	station.leave()
	await get_tree().create_timer(Player.STATION_SECONDS + 0.1).timeout


## Runs the rehearsal table's own clock on to a moment.
func run(table: CasinoBackTable, until: float) -> void:
	while table._clock < until:
		table._process(1.0 / 30.0)


func kept(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_casino_back_lock_opens_by_its_rule_only() -> void:
	var numbers := CasinoBackVault.NUMBERS
	for start: float in [0.0, 35.0, 72.0, -160.0, 233.0]:
		var lock := CasinoBackLock.new(numbers)
		lock.turn(start) # Whatever somebody did before
		lock.turn(-start * 1.7)
		lock.turn(roundf(lock.dial) - lock.dial)
		lock.turn(lock._up(lock.dial, numbers[0], 4))
		equal(lock.number(), numbers[0], "the first number")
		check(not lock.is_free(), "free after one number")
		lock.turn(-lock._down(lock.dial, numbers[1], 3))
		equal(lock.number(), numbers[1], "the second number")
		check(not lock.is_free(), "free after two numbers")
		lock.turn(lock._up(lock.dial, numbers[2], 2) + 1.0) # One mark off is near enough.
		check(lock.is_free(), "not free after the right numbers from %s: %s" % [start, [lock.off(0), lock.off(1), lock.off(2)]])
		lock.turn(9.0)
		check(not lock.is_free(), "still free with the third number wrong")


func test_casino_back_vault_opens_and_lights_its_star() -> void:
	var vault := await enter("BackVault") as CasinoBackVault
	if vault == null:
		return
	await stand(vault, Vector3(-0.2, 0, 1.3))
	await use(vault._station, "the vault's dial")
	check(vault._station.in_use(), "the dial isn't in use")
	await press(&"left")
	equal(vault.lock.number(), 1, "one tap to the left")
	await press(&"fire")
	check(not vault.is_open, "the vault opened by itself")
	await dial(vault, vault.lock._up(vault.lock.dial, 35, 4))
	await dial(vault, -vault.lock._down(vault.lock.dial, 59, 3))
	await dial(vault, vault.lock._up(vault.lock.dial, 17, 2))
	check(vault.lock.is_free(), "the notches aren't up: %s" % [[vault.lock.off(0), vault.lock.off(1), vault.lock.off(2)]])
	await press(&"fire")
	check(vault.is_open, "the vault didn't open")
	check(Casino.has_star(vault, "vault"), "no star for the vault")
	await wait_until(func() -> bool: return is_equal_approx(vault._hinge.rotation.y, CasinoBackVault.OPEN), 5.0, "the door to swing")
	var state: Variant = kept(vault)
	vault.restore({})
	check(not vault.is_open and vault._station.enabled, "an empty save left it open")
	vault.restore(state)
	check(vault.is_open and vault.known and not vault._station.enabled, "the vault forgot that it was open")
	# In through the door, to Ivy's drawer.
	var hoard := game.floors.floor_root.get_node(^"Generated/Props/BackHoard") as CasinoBackHoard
	await stand(hoard, Vector3(0, 0, -0.5))
	await use(hoard._handle, "Ivy's drawer")
	check(hoard.is_open and Captions.showing(hoard).contains("7,920"), "Ivy's drawer doesn't open")
	hoard.restore(kept(hoard))
	check(hoard.is_open, "the drawer forgot that it was open")


func test_casino_back_clues_agree_with_the_vault() -> void:
	var ledger := JSON.stringify(Document.find("casino_back/ledger"))
	check(ledger.contains("in for %d," % CasinoBackVault.NUMBERS[0]), "the ledger has another first number")
	equal(CasinoBackScale.BAGS["red"].pounds, CasinoBackVault.NUMBERS[1], "the red bag's weight")
	equal(CasinoBackDrawers.IVY, CasinoBackVault.NUMBERS[2], "Ivy's drawer")


func test_casino_back_cage_changes_money() -> void:
	var window := await enter("BackWindowCash") as CasinoBackWindow
	if window == null:
		return
	await stand(window, Vector3(0, 0, 0.85))
	await use(window._station, "the cashier's window")
	await key(2)
	equal(Casino.chips(window), 175, "chips after cashing 25")
	await wait_until(func() -> bool: return not window._busy, 3.0, "the note")
	await leave(window._station)
	await wait_until(func() -> bool: return window._take.enabled, 2.0, "a note to take")
	var state: Variant = kept(window)
	window.restore({})
	window.restore(state)
	await use(window._take, "the note")
	check(Hands.has(window, "comet_dollars"), "no note in hand")
	Hands.of(game.player).discard()
	await use(window._station, "the window again")
	await key(4)
	await wait_until(func() -> bool: return Casino.chips(window) == 200, 2.0, "chips for the dollars")
	await leave(window._station)
	var marker := await enter("BackWindowMarker") as CasinoBackWindow
	await stand(marker, Vector3(0, 0, 0.85))
	await use(marker._station, "the marker window")
	await key(1)
	await wait_until(func() -> bool: return not marker._busy, 3.0, "the marker")
	equal(Casino.chips(marker), 400, "chips after a marker")
	await key(2)
	await wait_until(func() -> bool: return Casino.chips(marker) == 200, 3.0, "the marker to be paid")
	equal(marker._markers(), 0, "markers left")
	await leave(marker._station)
	var desk := await enter("BackWindowBell") as CasinoBackWindow
	desk._ring(game.player)
	await wait_until(func() -> bool: return desk._voice.line == "casino_back/bell_1", 3.0, "Toll to answer")


func test_casino_back_count_room_machines() -> void:
	var scale := await enter("BackScale") as CasinoBackScale
	if scale == null:
		return
	await stand(scale, Vector3(0.35, 0, 0.72))
	await use(scale._slot_handles["red"], "the red bag")
	check(Hands.has(scale, "casino_bag:red"), "no bag in hand")
	await use(scale._handle, "the scale")
	await wait_until(func() -> bool: return Captions.showing(scale).contains("59 pounds"), 3.0, "the weight")
	var state: Variant = kept(scale)
	scale.restore({})
	equal(scale.on, "", "bag after an empty save")
	scale.restore(state)
	equal(scale.on, "red", "bag after loading")
	await use(scale._handle, "the bag on the scale")
	await use(scale._slot_handles["red"], "the bag's place")
	check(scale._slots["red"].visible and Hands.carried(scale) == null, "the bag wasn't put back")

	var wrapper := await enter("BackWrapper") as CasinoBackWrapper
	await stand(wrapper, Vector3(0.05, 0, 0.72))
	await use(wrapper._station, "the coin wrapper")
	await press(&"right")
	equal(wrapper.kind, 3, "the coin chosen")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return wrapper.rolls.size() == 1, 6.0, "a roll of dollars")
	Input.action_release(&"fire")
	await leave(wrapper._station)
	state = kept(wrapper)
	wrapper.restore({})
	wrapper.restore(state)
	equal(wrapper.rolls, [3] as Array[int], "rolls after loading")

	var sorter := await enter("BackSorter") as CasinoBackSorter
	await stand(sorter, Vector3(0, 0, 0.72))
	await use(sorter._handle, "the sorter")
	await wait_until(func() -> bool: return sorter.sorted_, 12.0, "the chips to be sorted")
	sorter.restore(kept(sorter))
	check(sorter.sorted_, "the sorter forgot")

	var drawers := await enter("BackDrawers") as CasinoBackDrawers
	await stand(drawers, Vector3(0.4, 0, 0.72))
	await use(drawers._handles[16], "drawer 17")
	check(Captions.showing(drawers).contains("ivy leaf"), "drawer 17 isn't Ivy's")
	drawers.restore(kept(drawers))
	equal(drawers.open_, 17, "the open drawer after loading")


func test_casino_back_table_shows_each_trick() -> void:
	var table := await enter("BackRehearsal") as CasinoBackTable
	if table == null:
		return
	table.set_case("late", 2, "cards")
	table.play()
	run(table, 8.0)
	var before := table._bets[2]
	check(not (table._cards[2][0] as HotelPlayingCard).face_up, "cards up too early")
	run(table, 12.0)
	equal(table._bets[2], before + 2, "the late bet")
	check((table._cards[2][0] as HotelPlayingCard).face_up, "the late bet came before the cards were up")
	table.set_case("palm", 0, "dice")
	table.play()
	run(table, 14.0)
	equal(table._bets[1], 2, "the palmed chip")
	table.set_case("daub", 1, "cards")
	table.play()
	run(table, 7.0)
	for i: int in 3:
		for card: HotelPlayingCard in table._cards[i]:
			equal(card.get_child_count(), 2 if i == 1 else 1, "smudges at seat %d" % (i + 1))
	table.set_case("load", 2, "dice")
	table.play()
	for second: float in [12.0, 14.6]:
		run(table, second)
		equal(table._faces[4], 6, "the loaded die")
		check((table._dice[4].basis.inverse() * Vector3.UP).distance_to(Vector3.DOWN) < 0.02, "the die doesn't lie with its six up")
	run(table, 17.9)
	for i: int in table._places.size(): # Everything is back where it began.
		check(table._places[i].distance_to(table._home(i)) < 0.01, "chip %d isn't home" % i)
	equal(table.judge(2, "load"), "right", "the right call")
	equal(table.judge(1, "load"), "seat", "the wrong seat")
	equal(table.judge(2, "palm"), "trick", "the wrong trick")
	equal(table.judge(2, "clean"), "missed", "a cheat waved through")
	table.stop()
	check(not table.is_processing(), "the table goes on after it stopped")


func test_casino_back_eye_catches_three() -> void:
	var glass := await enter("BackGlassRehearsal") as CasinoBackGlass
	if glass == null:
		return
	game.elevator.place_at(62)
	await stand(glass, Vector3(0, 0.45, 1.0))
	await use(glass._station, "the first mirror")
	var table := glass.table()
	await wait_until(func() -> bool: return glass._through and table.is_playing, 3.0, "the view down")
	await settle()
	check(game.player.camera.global_position.y < glass.global_position.y - 0.2, "the camera is still upstairs")
	var wide := glass._zoom
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return glass._zoom < wide * 0.6, 3.0, "a closer look")
	Input.action_release(&"forward")
	for i: int in 3:
		await wait_until(func() -> bool: return glass.phase == CasinoBackGlass.Phase.WATCH, 9.0, "the next case")
		var x: float = CasinoBackTable.SEATS[table.seat]
		# Turn the glass to the cheat's chips.
		var way := (table.to_global(Vector3(x, CasinoBackTable.TOP, 0.4)) - glass.view().origin).normalized()
		glass._turn = Vector2(rad_to_deg(atan2(-way.x, -way.z)) - glass.look, rad_to_deg(asin(way.y)) - glass.tilt)
		await settle()
		if i == 0: # A wrong call costs nothing.
			await press(&"fire")
			equal(glass.phase, CasinoBackGlass.Phase.CALL, "calling a seat")
			equal(glass._called, table.seat, "the seat in the middle of the glass")
			await key((CasinoBackTable.TRICKS.find(table.trick) + 1) % 5 + 1)
			equal(int(Casino.book(glass, "back").get("catches", 0)), 0, "catches after a wrong call")
		await press(&"fire")
		await key(CasinoBackTable.TRICKS.find(table.trick) + 1)
		equal(int(Casino.book(glass, "back").get("catches", 0)), i + 1, "catches")
	await wait_until(func() -> bool: return Casino.has_star(glass, "eye"), 8.0, "the star")
	await press(&"leave")
	check(not glass._station.in_use() and not table.is_playing, "the table still plays with nobody watching")
	await wait_until(func() -> bool: return not glass._cover.visible, 3.0, "the smoked glass to go")
	var other := await enter("BackGlassPitSouth") as CasinoBackGlass
	await stand(other, Vector3(0, 0.45, 1.0))
	await use(other._station, "the fourth mirror")
	await wait_until(func() -> bool: return other._through, 3.0, "the view of the pit")
	await leave(other._station)


func test_casino_back_eye_small_things() -> void:
	var file := await enter("BackFile") as CasinoBackFlip
	if file == null:
		return
	game.elevator.place_at(62)
	Casino.book(file, "back")["caught"] = ["late"]
	await stand(file, Vector3(0, -0.96, 0.95))
	await use(file._station, "the photo file")
	await press(&"right")
	await wait_until(func() -> bool: return file.page == 1 and not file._busy, 2.0, "the next card")
	check(file._stamp.visible, "a caught cheat isn't stamped")
	await leave(file._station)
	file.restore(kept(file))
	equal(file.page, 1, "the card after loading")
	var phone := await enter("BackPhone") as Prop
	await stand(phone, Vector3(0, -0.77, 0.9))
	var line := phone.get_node(^"Station") as PropStation
	await use(line, "the telephone")
	await key(2)
	await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).line == "casino_back/phone_cage_1", 4.0, "the cage to answer")
	await leave(line)
	var pair := await enter("BackBinoculars") as Prop
	await stand(pair, Vector3(0, 0, 0.8))
	await use(pair.get(&"_handle") as Interactable, "the binoculars")
	check(Hands.has(pair, "casino_binoculars"), "no binoculars in hand")
	await use(pair.get(&"_handle") as Interactable, "their hook")
	check(Hands.carried(pair) == null, "the binoculars weren't hung up")
	var coffee := await enter("BackCoffee") as Prop
	coffee.call(&"_pour", game.player)
	var cup := Hands.carried(coffee)
	check(cup != null and cup.id == &"casino_coffee", "no coffee")
	for i: int in 4:
		cup.on_use.call(game.player)
	check(Captions.showing(coffee).contains("Empty"), "the cup never empties")


func test_casino_back_eye_leaves_nothing_on_the_screen() -> void:
	var glass := await enter("BackGlassRehearsal") as CasinoBackGlass
	if glass == null:
		return
	game.elevator.place_at(62)
	await stand(glass, Vector3(0, 0.45, 1.0))
	# Out again before the camera is through, then in and out twice without a pause.
	glass._station.use(game.player)
	await get_tree().create_timer(Player.STATION_SECONDS * 0.75 + 0.1).timeout
	glass._station.leave()
	check(not glass._cover.visible, "the border stays after leaving early")
	for i: int in 2:
		glass._station.use(game.player)
		await wait_until(func() -> bool: return glass._through, 3.0, "the view down")
		await get_tree().create_timer(1.0).timeout
		check(glass._cover.visible, "the border is gone while looking through, visit %d" % i)
		glass._ask()
		check(Captions.is_asking(glass), "nothing to call")
		glass._station.leave()
		check(not Captions.is_asking(glass), "the calls stay on the screen")
	await get_tree().create_timer(1.5).timeout
	check(not glass._cover.visible, "the border stays")
	equal(Captions.showing(glass), "", "the words on the screen")
	# The floor goes away while somebody looks through.
	glass._station.use(game.player)
	await wait_until(func() -> bool: return glass._through, 3.0, "the view down")
	glass._ask()
	await game.floors.load_floor(1)
	check(game.player.station == null, "the player still looks through a glass that is gone")
	check(not Captions.is_asking(game.player), "the calls stay after the floor")
	check(not is_instance_valid(glass) or not glass._cover.is_inside_tree(), "the border stays after the floor")
