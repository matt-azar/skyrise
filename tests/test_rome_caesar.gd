extends TestSuite
## Caesar's house on level 32, used the way a visitor would.

const HERE := "Generated/Props/Caesar"
const LEVEL := 32


func _enter(x: float, z: float) -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	_stand(x, z)
	await physics_frames(20)


func _stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(LEVEL) + 0.03, z), 0.0, 0.0)


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath(HERE + id)) as Prop


func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _times(action: StringName, count: int) -> void:
	for i: int in count:
		await press(action)


func test_rome_caesar_dream_runs_and_can_be_left() -> void:
	await _enter(15.6, -8.0)
	var bed := _thing("Bed") as RomeCaesarBed
	var fountain := _thing("Fountain") as RomeCaesarFountain
	await use(_find(bed, "Lie down"), "the bed")
	await _wait(0.9)
	await press(&"fire")
	check(bed.asleep and fountain.dreaming, "nobody fell asleep")
	fountain.seconds = 46.0
	await _wait(0.3)
	check(fountain._jets.visible and fountain._flood.visible, "the statue is dry")
	check(fountain._robes[0].visible, "no cloaks have come")
	var eye := game.player.camera
	var to := (fountain.place_of(0) - eye.global_position).normalized()
	bed._bed.rest = Basis.looking_at(to)
	bed._bed._look(Vector2.ZERO)
	bed._bed._turn = Vector2.ZERO
	bed._bed._look(Vector2.ZERO)
	await wait_until(func() -> bool: return fountain.seen.has(true), 8.0, "something to be noticed")
	await press(&"leave")
	await _wait(0.8)
	await _wait(0.3)
	check(not bed.asleep and not fountain.dreaming and not fountain._flood.visible, "the dream went on without its sleeper")
	await _wait(0.8)
	await use(_find(bed, "Lie down"), "the bed again")
	await _wait(0.9)
	await press(&"fire")
	fountain.seconds = 67.5
	await wait_until(func() -> bool: return not bed.asleep, 4.0, "morning")
	equal(int(RomeCaesarHouse.memory(bed).dreams), 1, "dreams dreamt")
	check(game.player.station != null, "the sleeper should wake up in bed")
	await press(&"leave")
	await _wait(0.8)


func test_rome_caesar_tablet_is_read_twice() -> void:
	await _enter(15.1, -8.4)
	var tablet := _thing("Tablet") as RomeCaesarTablet
	var rome := Rome.of(tablet)
	await use(_find(tablet, "Piece"), "the tablet")
	await _wait(0.6)
	# A wrong guess first: it goes back to the row.
	await press(&"fire")
	if RomeCaesarTablet.WANTS[0][tablet._slot] == tablet._choice:
		await press(&"right")
	await press(&"fire")
	equal(tablet.filled[0].count(true), 0, "a wrong piece stayed")
	for face: int in 2:
		if tablet.side != face:
			await press(&"forward")
			await _wait(1.2)
		equal(tablet.side, face, "the side showing")
		for n: int in 5:
			await press(&"fire")
			for turn: int in 5:
				if tablet._slot >= 0 and RomeCaesarTablet.WANTS[face][tablet._slot] != tablet._choice:
					await press(&"right")
			await press(&"fire")
			equal(tablet.filled[face].count(true), n + 1, "pieces in place")
		check(tablet.finished[face], "side %d should be finished" % face)
	await wait_until(func() -> bool: return rome.has_played("2.2"), 14.0, "the scene to be played")
	var saved: Variant = JSON.parse_string(JSON.stringify(tablet.capture()))
	tablet.filled = [[false, false, false, false, false], [false, false, false, false, false]]
	tablet.restore(saved)
	check(tablet.finished[0] and tablet.finished[1], "the readings were forgotten")
	await press(&"leave")
	await _wait(0.8)


func test_rome_caesar_omens() -> void:
	await _enter(10.6, -10.9)
	var altar := _thing("Altar") as RomeCaesarAltar
	var board := _thing("Omens") as RomeCaesarOmens
	await use(_find(altar, "Pour wine"), "the wine")
	await use(_find(altar, "Put incense"), "the incense")
	equal(altar.burned, 1, "incense")
	_stand(10.0, -11.3)
	await use(_find(_thing("Chickens"), "Throw grain"), "the chickens")
	await _wait(1.2)
	_stand(9.9, -13.3)
	var ox := _thing("Ox") as RomeCaesarBeast
	await use(_find(ox, "Open the clay ox"), "the ox")
	await _wait(0.6)
	await _times(&"fire", 4)
	check(not ox.taken.has(false), "organs still inside: %s" % [ox.taken])
	await press(&"fire")
	await press(&"leave")
	await _wait(0.8)
	_stand(11.4, -10.1)
	var birds := _thing("Staff") as RomeCaesarBirds
	await use(_find(birds, "Read the flight"), "the staff")
	for flight: int in 3:
		await wait_until(func() -> bool: return birds._asking, 10.0, "flight %d" % flight)
		var key := InputEventKey.new()
		key.physical_keycode = (KEY_0 + birds.birds) as Key
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await _wait(0.1)
	equal(birds.right, 3, "flights counted right")
	await press(&"leave")
	await _wait(0.8)
	equal(board.count(), 5, "answers on the board")
	check(board._answers[4].text.contains("No heart"), "the board says %s" % board._answers[4].text)
	altar.restore(altar.capture())
	equal(altar.poured, 1, "cups poured")


func test_rome_caesar_hunt_ends_with_a_heart() -> void:
	await _enter(16.5, -0.5)
	var desk := _thing("Desk") as RomeCaesarCipher
	equal(RomeCaesarCipher.shifted("XYZ A", 3), "ABC D", "the cipher")
	await use(_find(desk, "Turn the cipher"), "the wheel")
	await _wait(0.5)
	await _times(&"right", 3)
	check(desk.solved[0], "the first slip should be read")
	equal(desk._words.text, RomeCaesarCipher.PLAIN[0], "the words on the wax")
	await press(&"leave")
	await _wait(0.8)
	for spot: Array in [[1, 10.9, 12.9], [2, 10.5, -13.7], [3, 17.4, -2.2], [4, 16.9, 9.6]]:
		var slip := _thing("Slip%d" % spot[0]) as RomeCaesarSlip
		_stand(spot[1], spot[2])
		if int(spot[0]) == 3: # Reached across the couch, from the table.
			_stand(18.3, -3.15)
		await physics_frames(4)
		await use(slip._handle, "slip %d" % spot[0])
	equal(desk.found(), [0, 1, 2, 3, 4] as Array[int], "slips on the desk")
	_stand(16.5, -0.5)
	await _wait(0.5)
	await use(_find(desk, "Turn the cipher"), "the wheel again")
	await _wait(0.5)
	for i: int in range(1, 5):
		if desk.slip != i:
			await press(&"back")
		equal(desk.slip, i, "the slip on the wax")
		while desk.shift != RomeCaesarCipher.SHIFTS[i]:
			await press(&"right")
	check(not desk.solved.has(false), "slips unread: %s" % [desk.solved])
	await press(&"leave")
	await _wait(0.8)
	_stand(13.42, 5.6)
	await _wait(0.5)
	var box := _thing("Strongbox") as RomeCaesarStrongbox
	await use(_find(box, "Turn the letters"), "the strongbox")
	await _wait(0.5)
	for i: int in 5:
		var want := RomeCaesarStrongbox.WORD.unicode_at(i) - 65
		while not box.open and box.dials[i] != want:
			await press(&"back")
		if not box.open:
			await press(&"right")
	check(box.open, "it should have opened, at %s" % box.letters())
	await _wait(1.6)
	await use(_find(box, "Take the clay heart"), "the heart")
	check(Hands.has(box, "clay_heart"), "no heart in hand")
	_stand(9.9, -13.3)
	await _wait(0.5)
	var ox := _thing("Ox") as RomeCaesarBeast
	await use(_find(ox, "Open the clay ox"), "the ox")
	await _wait(0.6)
	await press(&"fire")
	check(ox.whole and RomeCaesarHouse.has_heart(ox) and not Hands.has(ox, "clay_heart"), "the heart is not in the ox")
	await press(&"leave")
	await _wait(0.8)
	var saved: Variant = JSON.parse_string(JSON.stringify([desk.capture(), box.capture(), ox.capture()]))
	desk.restore(saved[0])
	box.restore(saved[1])
	ox.restore(saved[2])
	check(box.open and box.emptied and ox.whole and desk.solved[4], "the hunt was forgotten")


func test_rome_caesar_wine_for_eight() -> void:
	await _enter(14.0, -5.0)
	var bowl := _thing("Krater") as RomeCaesarKrater
	for mix: Array in [["strong", 4, 1, 0, ["Casca", "Antony"]], ["even", 2, 2, 0, ["Metellus", "Cinna"]], ["weak", 1, 4, 0, ["Brutus", "Publius"]], ["honey", 2, 2, 1, ["Trebonius", "Ligarius"]]]:
		_stand(14.0, -5.0)
		await _wait(0.6)
		await use(_find(bowl, "Mix the wine"), "the bowl")
		await _wait(0.5)
		await _times(&"left", mix[1])
		await _times(&"right", mix[2])
		await _times(&"forward", mix[3])
		await press(&"fire")
		await _wait(0.5)
		equal(String(Hands.of(game.player).item.data.kind), mix[0], "the mixture")
		for who: String in mix[4]:
			var guest := _thing("Guest" + who) as RomeCaesarGuest
			var front := guest.to_global(Vector3(0, 0, 0.62))
			_stand(front.x, front.z)
			await physics_frames(4)
			await use(guest._handle, who)
			check(guest.served, who + " was not pleased")
		Hands.of(game.player).discard()
	check(bool(RomeCaesarHouse.memory(bowl).get("served", false)), "the guests are not all served")
	var casca := _thing("GuestCasca") as RomeCaesarGuest
	_stand(9, 6)
	await wait_until(func() -> bool: return not casca.full, 12.0, "Casca's cup to be emptied")
	casca.restore(casca.capture())
	check(casca.served, "Casca forgot")
	bowl.wine = 3
	bowl.restore(bowl.capture())
	equal(bowl.wine, 3, "wine left in the bowl")


func test_rome_caesar_goes_forth_in_his_robe() -> void:
	await _enter(14.75, -8.0)
	var robe := _thing("Robe") as RomeCaesarRobe
	var door := _thing("Door") as RomeCaesarDoor
	for word: String in ["Lift", "Throw", "Take up"]:
		await use(_find(robe, word), "the robe")
	check(robe.is_worn() and game.player.has_node(^"CaesarRobe"), "not dressed")
	robe.restore(robe.capture())
	check(robe.is_worn(), "the robe was forgotten")
	_stand(9.6, 14.0)
	await _wait(0.3)
	await use(_find(door, "Go forth"), "the summons")
	equal(door.went, "forth", "the way he went")
	await wait_until(func() -> bool: return Rome.of(door).has_played("2.2"), 50.0, "the scene to be played")


func test_rome_caesar_stays_at_home() -> void:
	await _enter(9.7, 9.2)
	var door := _thing("Door") as RomeCaesarDoor
	var rome := Rome.of(door)
	await use(_find(door, "Bar the door"), "the bar")
	await wait_until(func() -> bool: return rome.has_played("2.2"), 50.0, "the scene to be played")
	check(rome.storm < 0.2, "it still rains: %s" % rome.storm)
	check(door._shut, "the door should be barred")
	_stand(9.8, 11.5)
	await physics_frames(4)
	await use(_find(door, "Unbar"), "the barred door")
	await wait_until(func() -> bool: return not door._shut and door._bodies[0].collision_layer == 1, 6.0, "the door to open")
	door.restore(door.capture())
	equal(door.went, "home", "the way he went")


func test_rome_caesar_small_things() -> void:
	await _enter(13.8, 0.3)
	var calendar := _thing("Calendar") as RomeCaesarCalendar
	await use(_find(calendar, "Move the peg"), "the calendar")
	await _wait(0.4)
	await press(&"back")
	check(Captions.showing(calendar).begins_with("March 15. The Ides"), "the calendar says %s" % Captions.showing(calendar))
	calendar.restore(calendar.capture())
	equal(calendar.day, 15, "the peg")
	await press(&"leave")
	await _wait(0.8)
	_stand(15.72, 0.1)
	await _wait(0.5)
	var seal := _thing("Seal") as RomeCaesarSeal
	await use(_find(seal, "Seal"), "the seal")
	await wait_until(func() -> bool: return seal.sealed == 1, 3.0, "a sealed letter")
	seal.restore(seal.capture())
	equal(seal.sealed, 1, "letters")
	_stand(16.4, 0.2)
	await use(_find(_thing("Map"), "Study"), "the map")
	await press(&"right")
	await press(&"leave")
	await _wait(0.8)
	_stand(18.7, 14.3)
	await _wait(0.5)
	await use(_find(_thing("Bust"), "Speak into his right"), "his right ear")
	_stand(18.7, 12.6)
	await use(_find(_thing("Bust"), "Speak into his left"), "his left ear")
	_stand(18.8, 9.1)
	await use(_find(_thing("Clock"), "Ask"), "the clock")
	_stand(10.5, -13.6)
	var shrine := _thing("Shrine") as RomeCaesarShrine
	await use(_find(shrine, "Leave honey"), "the shrine")
	check(shrine.fed, "no cakes")
	shrine.restore(shrine.capture())
	_stand(12.5, -13.3)
	await use(_find(_thing("Hearth"), "Taste"), "the porridge")
	_stand(16.1, -3.9)
	var supper := _thing("Supper") as RomeCaesarSupper
	await use(_find(supper, "Tear off"), "the bread")
	equal(supper.eaten.bread, 1, "bread")
	supper.restore(JSON.parse_string(JSON.stringify(supper.capture())))
	equal(supper.eaten.bread, 1, "bread remembered")


func test_rome_caesar_rain_follows_the_storm() -> void:
	await _enter(12, 9)
	var pool := _thing("Pool") as RomeCaesarPool
	Rome.of(pool).set_storm(0.0)
	equal(pool.rain, 0.0, "rain on a clear night")
	check(not pool._fall.visible, "it rains from a clear sky")
	Rome.of(pool).set_storm(1.0)
	equal(pool.rain, 1.0, "rain in a storm")
	Rome.of(pool).strike(0.5)
	await _wait(0.4)
	check(pool._light.light_energy > 0.5, "the pool does not flash")
