extends TestSuite
## The Merrow House's chapel, showroom and back hall, used the way a player would.


func test_haunted_trade_service() -> void:
	await start_on(66)
	await physics_frames(3)
	var house := HauntedHouse.of(game.floors.floor_root)
	var bier := _prop("TradeBier") as HauntedJosiahsCoffin
	var lid := bier.coffin.lid.find_children("*", "Interactable", true, false)[0] as Interactable
	_stand_by("TradeBier", Vector3(0, 0, 1.3))
	lid.use(game.player)
	check(not house.is_rested("josiah") and not bier.is_closing, "the lid closed before the service")
	for id: String in ["TradeCandelabrumW", "TradeCandelabrumE"]:
		(_prop(id) as HauntedCandelabrum).light_all()
	check(HauntedService.is_done(bier, "candles"), "six candles are not enough")
	var board := _prop("TradeHymns") as HauntedHymnBoard
	for row: int in 3:
		board.choose_row(row)
		for digit: String in ["129", "171", "199"][row]:
			board.slide_in(digit.to_int())
	equal(board.numbers, [129, 171, 199] as Array[int], "hymn numbers")
	check(HauntedService.is_done(bier, "hymns"), "the hymns do not count")
	var rope := _prop("TradeRope") as HauntedBellRope
	for i: int in 7:
		rope._toll()
	check(HauntedService.is_done(bier, "bell"), "seven tolls do not count")
	var organ := _prop("TradeOrgan") as HauntedOrgan
	for i: int in HauntedOrgan.NOTES_WANTED:
		organ.keys.press(60 + i)
	equal(organ.voice.sounding(), HauntedOrgan.NOTES_WANTED, "notes sounding")
	for i: int in HauntedOrgan.NOTES_WANTED:
		organ.keys.release(60 + i)
	check(HauntedService.is_done(bier, "organ"), "playing the organ does not count")
	check(not HauntedService.is_ready(bier), "ready without a eulogy")
	HauntedService.finish(bier, "eulogy")
	check(HauntedService.is_ready(bier), "not ready after five steps")
	await wait_until(func() -> bool: return bier.ghost.is_here(), 5.0, "Josiah to come")
	lid.use(game.player)
	check(bier.is_closing, "the lid cannot be closed")
	for i: int in 400: # Gently: push, let go, push.
		if bier.is_closing:
			bier.push_lid(bier._speed < 0.3, 0.05)
	check(house.is_rested("josiah"), "Josiah is not at rest")
	equal(game.player.station, null, "station after the lid closed")


func test_haunted_trade_eulogy_and_organ() -> void:
	var lectern := await _go_to("TradeLectern", Vector3(0, 0, -0.9)) as HauntedLectern
	if lectern == null:
		return
	(lectern.get_node(^"Station") as PropStation).use(game.player)
	for i: int in 4:
		lectern.choose(i % 3)
		equal(lectern.part_read, i + 1, "parts read")
		lectern._busy = false
	await press(&"leave")
	await physics_frames(2)
	equal(Captions._find(lectern)._choices.text, "", "choices after leaving the lectern")
	var organ := _prop("TradeOrgan") as HauntedOrgan
	_stand_by("TradeOrgan", Vector3(0, 0, 1.4))
	organ.pull_stop(HauntedOrgan.NEMO)
	check(organ.is_playing, "Vox Nemo does not play")
	await wait_until(func() -> bool: return organ.voice.sounding() >= 4, 5.0, "the hymn's first chord")
	organ.pull_stop(HauntedOrgan.NEMO)
	equal(organ.voice.sounding(), 0, "notes after pushing the stop in")
	organ.seat.use(game.player)
	organ.voice.wind = 0.0
	organ.keys.press(60)
	await wait_until(func() -> bool: return organ._helper, 6.0, "somebody to pump")
	await press(&"leave")
	equal(organ.voice.sounding(), 1, "a key held by the test")
	organ.keys.release_all()


func test_haunted_trade_congregation() -> void:
	var pew := await _go_to("TradePew4w", Vector3(0, 0, 0.9)) as HauntedPew
	if pew == null:
		return
	var people := _prop("TradeCongregation") as HauntedCongregation
	(pew.find_children("*", "Seat", true, false)[2] as Seat).use(game.player)
	await wait_until(func() -> bool: return people.arrived >= 2, 14.0, "two to arrive")
	check(people._veils[0].amount > 0.5, "the first cannot be seen")
	game.player.stand()
	await wait_until(func() -> bool: return people.arrived == 0, 2.0, "them to leave")


func test_haunted_trade_showroom() -> void:
	var casket := await _go_to("TradeShopCommuter", Vector3(0.9, 0, 0.6)) as HauntedCasket
	if casket == null:
		return
	Sounds.set_up()
	var effects := AudioServer.get_bus_effect_count(AudioServer.get_bus_index(Sounds.ROOM_BUS))
	var bed := casket.coffin.get_node(^"Station") as PropStation
	equal(bed.collision_layer, 0, "layer of the bed in a shut coffin")
	casket.swing(true)
	bed.use(game.player)
	await wait_until(func() -> bool: return casket._open < 0.02 and casket.is_processing(), 8.0, "the lid to close")
	equal(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(Sounds.ROOM_BUS)), effects + 1, "effects while shut in")
	casket.knock()
	await press(&"leave")
	equal(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(Sounds.ROOM_BUS)), effects, "effects after getting out")
	var board := _prop("TradeShopSamples") as HauntedSampleBoard
	board.choose(0, 3)
	board.choose(1, 3)
	var yours := _prop("TradeShopYours") as HauntedCasket
	equal([yours.coffin.model.wood, yours.coffin.model.handles], ["#0f0d0e r0.18", "rope"], "the display coffin")
	var measure := _prop("TradeShopMeasure") as HauntedMeasure
	measure.measure(1.8)
	equal(measure.inches, 71, "inches")
	var stone := _prop("TradeShopStone2") as HauntedHeadstone
	stone.lines = PackedStringArray([""])
	stone._is_new = false
	for letter: String in "Here lies\nthe cake":
		stone.carve(letter)
	var saved: Variant = stone.capture()
	stone.carve("\b")
	stone.restore(saved)
	equal(stone.lines, PackedStringArray(["HERE LIES", "THE CAKE"]), "words on the stone")
	var bees := _prop("TradeShopBees") as HauntedCasket
	bees.swing(true)
	check(not bees.is_open, "the bees' coffin was not locked")
	HauntedHouse.of(bees).rest("josiah")
	bees.swing(true)
	check(bees.is_open, "the bees' coffin stays locked")
	bees.call(&"tell_bees")
	equal(HauntedHouse.of(bees).memory.bees_told, ["josiah"], "what the bees were told")


func test_haunted_trade_press() -> void:
	var press_ := await _go_to("TradeShopPress", Vector3(0, 0, 1.0)) as HauntedCardPress
	if press_ == null:
		return
	(press_.get_node(^"Station") as PropStation).use(game.player)
	for letter: String in "Matt":
		press_.set_type(letter)
	press_.print_card()
	await wait_until(func() -> bool: return Hands.has(press_, "funeral_card"), 4.0, "the card")


func test_haunted_trade_back_hall() -> void:
	var hearse := await _go_to("TradeBackHearse", Vector3(-1.6, 0, 1.2)) as HauntedHearse
	if hearse == null:
		return
	var seat := hearse.get_node(^"DriversSeat") as Seat
	seat.use(game.player)
	equal(game.player.seat, seat, "seat on the box")
	hearse.drive(true)
	var bishop := _prop("TradeBackBishop") as HauntedBishop
	await wait_until(func() -> bool: return bishop.veil.amount > 0.5, 4.0, "Bishop to be seen")
	hearse.drive(false)
	game.player.stand()
	(_prop("TradeBackApples").find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	check(Hands.has(bishop, "trade_apple"), "no apple in hand")
	await wait_until(func() -> bool: return bishop._offer.collision_layer != 0, 2.0, "Bishop to notice")
	bishop._offer.use(game.player)
	check(not Hands.has(bishop, "trade_apple"), "the apple was not taken")
	var bench := _prop("TradeBackBench") as HauntedWorkbench
	bench.strokes = HauntedWorkbench.STROKES
	bench.blows = HauntedWorkbench.NAILS * HauntedWorkbench.BLOWS - 1
	bench.hammer()
	await wait_until(func() -> bool: return bench.is_done(), 2.0, "the last nail")
	equal(bench.finished, 1, "coffins made")
	var clock := _prop("TradeBackClock") as HauntedTimeClock
	clock.punch(5)
	await wait_until(func() -> bool: return clock.punched == 1, 2.0, "the card to be punched")
	var pile := _prop("TradeBackShavings") as HauntedShavings
	var before := pile.amount
	pile.sweep()
	equal(pile.amount, before, "shavings left without a broom")
	(_prop("TradeBackBroom").find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	pile.sweep()
	check(pile.amount < before, "the broom does not sweep")


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null(NodePath("Generated/Props/" + id)) as Node3D
	check(found != null, "no " + id)
	return found


func _stand_by(id: String, spot: Vector3) -> void:
	var prop := _prop(id)
	var ground := Vector3(prop.global_position.x, Building.elevation(66) + 0.02, prop.global_position.z)
	game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)


func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_on(66)
	_stand_by(id, spot)
	await physics_frames(3)
	return _prop(id)


func test_haunted_trade_phone_waits() -> void:
	await start_on(66)
	var phones := game.floors.floor_root.find_children("*", "HauntedTradePhone", true, false)
	var phone := phones[0] as HauntedTradePhone
	var house := HauntedHouse.of(phone)
	house.memory.erase(HauntedTradePhone.WRONG_NUMBER)
	phone._was_heard = false
	game.player.place(phone.to_global(Vector3(0, -0.7, 0.8)))
	await physics_frames(2)
	var station := phone.get_node(^"Station") as PropStation
	for turn: int in 2:
		station.use(game.player)
		equal(phone._voice.is_speaking(), turn == 0, "the wrong number is on the line, turn %d" % turn)
		station.leave()
		await physics_frames(2)
	check(house.memory.has(HauntedTradePhone.WRONG_NUMBER), "the wrong number is not remembered")
