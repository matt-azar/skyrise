extends TestSuite
## The record library on the radio floor: bins, returns, the hi-fi, the desk.

const PROPS := "Generated/Props/"


func test_records_go_out_and_come_back() -> void:
	await start_game()
	await _arrive()
	var slugs := {}
	for record: Dictionary in RadioRecord.all():
		slugs[record.slug] = true
		check((record.notes as Array).size() > 0 and (record.colors as Array).size() == 3, record.slug + " lacks notes or colors")
	equal(slugs.size(), RadioRecord.all().size(), "different slugs")
	check(slugs.has("blue_hour_standing"), "the signature is missing")
	var bin := _prop("LibraryBinLp2")
	var station := bin.get_node(^"Station") as PropStation
	var before := (bin.get(&"slugs") as Array).duplicate()
	check(before.size() > 2, "the bin is empty")
	game.player.place(bin.to_global(Vector3(0, 0.02, 0.85)), 0.0, 0.0)
	await physics_frames(3)
	station.use(game.player)
	await physics_frames(3)
	await press(&"right")
	await press(&"right")
	await press(&"left")
	equal(bin.get(&"current"), 1, "sleeve showing")
	await press(&"fire")
	await wait_until(func() -> bool: return Hands.carried(game) != null, 6.0, "the record to be taken")
	var slug: String = before[1]
	equal(RadioRecord.slug_of(Hands.carried(game)), slug, "record in hand")
	equal(game.player.station, null, "station after taking")
	check(slug not in bin.get(&"slugs") and RadioRecord.is_out(game, slug), "the bin still has it")
	Hands.of(game.player).item.on_use.call(game.player)
	await physics_frames(5)
	check(Hands.carried(game).has_node(^"Back"), "no notes on the back")
	_handle("LibraryDesk", "Returns").use(game.player)
	equal(Hands.carried(game), null, "in hand after returning")
	await wait_until(func() -> bool: return slug in bin.get(&"slugs"), 8.0, "the record to be filed")
	equal(bin.get(&"slugs"), before, "order in the bin")


func test_a_lost_record_finds_its_way_back() -> void:
	await start_game()
	await _arrive()
	var before: Array = (_prop("LibraryBinLp1").get(&"slugs") as Array).duplicate()
	var slug: String = before.back()
	_prop("LibraryBinLp1").call(&"remove", slug)
	Hands.of(game.player).take(RadioRecord.held(slug))
	Hands.of(game.player).put_down()
	await game.floors.load_floor(1)
	await game.floors.load_floor(52)
	await _bins_filled()
	equal(_prop("LibraryBinLp1").get(&"slugs"), before, "records after a new visit")


# At real speed: records keep the time of the sound.
func test_the_hi_fi_plays_both_ways() -> void:
	await start_game()
	await _arrive()
	var hifi := _prop("LibraryHifi")
	_prop("LibraryBinLp2").call(&"remove", "room_four_am")
	Hands.of(game.player).take(RadioRecord.held("room_four_am"))
	_handle("LibraryHifi", "Platter").use(game.player)
	equal(hifi.get(&"slug"), "room_four_am", "record on the platter")
	equal(Hands.carried(game), null, "in hand")
	await wait_until(func() -> bool: return hifi.get(&"needle"), 6.0, "the needle to drop")
	game.player.place(hifi.to_global(Vector3(0, 0.02, 0.9)), 0.0, 0.0)
	var station := hifi.get_node(^"Station") as PropStation
	station.use(game.player)
	hifi.call(&"_play_from", 20.0)
	await physics_frames(20)
	var from: float = hifi.get(&"_at")
	Input.action_press(&"left")
	var voice := hifi.get_node(^"Voice") as Voice
	await wait_until(func() -> bool: return voice.is_speaking(), 12.0, "the voice under the record")
	check(float(hifi.get(&"_at")) < from - 0.8, "the record did not go backward")
	Input.action_release(&"left")
	await physics_frames(3)
	station.leave()
	var air := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	check(air < 0 or AudioServer.get_bus_volume_db(air) > -1.0, "the station stayed quiet after the headphones")
	_handle("LibraryHifi", "Platter").use(game.player)
	equal(RadioRecord.slug_of(Hands.carried(game)), "room_four_am", "record taken back")


func test_requests_catalog_shelf_and_ladder() -> void:
	await start_game()
	await _arrive()
	var desk := _prop("LibraryDesk")
	desk.call(&"request", "moth_lagoon")
	check(desk.is_processing(), "nobody will see to the request")
	desk.call(&"_deliver")
	await physics_frames(2)
	check("moth_lagoon" not in _prop("LibraryBinLp2").get(&"slugs"), "pulled, and still in the bin")
	(desk.get_node(^"Delivery/Take") as Interactable).use(game.player)
	equal(RadioRecord.slug_of(Hands.carried(game)), "moth_lagoon", "record from the desk")
	_handle("LibraryDesk", "Stamp").use(game.player)
	var catalog := _prop("LibraryCatalog")
	for i: int in 12:
		catalog.call(&"slide", i)
		check(catalog.get_node("Drawer%d/Card" % i) is Document, "no card in drawer %d" % i)
	catalog.call(&"slide", -1)
	var shelf := _prop("LibraryRowBS1")
	_handle("LibraryRowBS1", "Gap").use(game.player)
	shelf.call(&"pull_at", Vector3(0.3, 1.4, 0.15))
	check(shelf.has_node(^"Pulled"), "nothing came off the shelf")
	var ladder := _prop("LibraryLadder")
	game.player.place(ladder.to_global(Vector3(-0.5, 0.02, 1.2)), 0.0, 0.0)
	await physics_frames(2)
	var from := ladder.position
	_handle("LibraryLadder", "Push").use(game.player)
	await wait_until(func() -> bool: return not ladder.is_physics_processing(), 12.0, "the ladder to stop")
	check(ladder.position.distance_to(from) > 1.5, "the ladder hardly moved")
	var station := ladder.get_node(^"Station") as PropStation
	station.use(game.player)
	Input.action_press(&"left")
	from = game.player.global_position
	await physics_frames(60)
	Input.action_release(&"left")
	check(game.player.global_position.distance_to(from) > 0.4, "the ladder left its rider behind")
	station.leave()
	await physics_frames(30)
	var saved: Variant = ladder.call(&"capture")
	ladder.call(&"restore", saved)


func _arrive() -> void:
	await ride_to(52)
	await _bins_filled()


## The bins wait a few frames for the decks to say what is out.
func _bins_filled() -> void:
	await wait_until(func() -> bool: return not (_prop("LibraryBinShellac").get(&"slugs") as Array).is_empty(), 8.0, "the bins to fill")


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node(PROPS + id) as Node3D


func _handle(id: String, part: String) -> Interactable:
	return _prop(id).get_node(NodePath(part)) as Interactable
