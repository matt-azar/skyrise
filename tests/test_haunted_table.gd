extends TestSuite
## The Merrow House's dining room, kitchen, pantry and conservatory, used the
## way a player would.

const GROUND := 66

var _kept: PackedScene


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")


func _house() -> HauntedHouse:
	return HauntedHouse.of(game.floors.floor_root)


func _start() -> void:
	await start_game()
	_kept = load(Building.scene_path("haunted_house")) as PackedScene # So that reading it is not timed.
	await ride_to(GROUND)


## Stands in front of a prop, at an offset from its origin on this storey's floor.
func _go_to(id: String, offset: Vector3) -> Prop:
	var prop := _props().get_node(id) as Prop
	check(prop != null, "no prop called " + id)
	var at := prop.global_position + prop.global_basis * offset
	game.player.place(Vector3(at.x, Building.elevation(GROUND) + 0.02, at.z), prop.global_rotation.y, 0.0)
	await settle()
	return prop


## The usable part of a prop whose words contain some text.
func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.containsn(words):
			return node as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, words])
	return null


func test_haunted_table_supper() -> void:
	await _start()
	var player := game.player
	var news: Array[StringName] = []
	_house().news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	var table := await _go_to("TableTable", Vector3(0, 0, 1.9)) as HauntedTable
	equal(HauntedSupper.left(table), 6, "things missing at first")
	table.serve()
	check(not HauntedSupper.is_served(table), "served before anything was laid")
	# Each thing, from where the slate says it is.
	var sideboard := await _go_to("TableSideboard", Vector3(-0.6, 0, 1.0)) as HauntedFitted
	await use(_find(sideboard, "left cupboard"), "the cupboard")
	await get_tree().create_timer(0.6).timeout
	await use(_find(sideboard, "soup plate"), "the soup plates")
	check(Hands.has(table, "soup_plate"), "no plate in hand")
	await _go_to("TableTable", Vector3(-0.3, 0, -1.6))
	await get_tree().process_frame
	await use(_find(table, "Lay the soup plate"), "the plate's place")
	check(HauntedSupper.is_laid(table, "soup_plate"), "the plate was not laid")
	check(Hands.of(player).item == null, "the plate is still in hand")
	var dresser := await _go_to("TableKitchenDresser", Vector3(-0.6, 0, 1.0)) as HauntedFitted
	await use(_find(dresser, "left drawer"), "the drawer")
	await get_tree().create_timer(0.6).timeout
	await use(_find(dresser, "silver spoon"), "the spoons")
	_find(table, "silver spoon").use(player)
	await _go_to("TableKitchenDresser", Vector3(0.6, 0, 0.9))
	await use(_find(dresser, "wine glass"), "the glasses")
	_find(table, "wine glass").use(player)
	var shelf := await _go_to("TableKitchenNorth", Vector3(-0.7, 0, 1.0))
	await use(_find(shelf, "white candle"), "the candles")
	_find(table, "white candle").use(player)
	var roses := await _go_to("TableGardenRoses", Vector3(0, 0, 1.3))
	await use(_find(roses, "rose"), "the roses")
	_find(table, "black rose").use(player)
	equal(HauntedSupper.left(table), 1, "things missing before the soup")
	var cooker := await _go_to("TableKitchenRange", Vector3(0, 0, 1.6)) as HauntedRange
	_find(cooker, "tureen").use(player)
	check(Hands.of(player).item == null, "cold soup was served")
	await use(_find(cooker, "Light the range"), "the fire")
	cooker.season(0)
	await wait_until(func() -> bool: return HauntedSupper.seasoned(table).get("salt", 0) == 1, 6.0, "the salt")
	await use(_find(cooker, "tureen"), "the tureen")
	check(Hands.has(table, "tureen"), "no tureen in hand")
	await _go_to("TableTable", Vector3(-0.3, 0, 1.7))
	await use(_find(table, "tureen"), "the tureen's place")
	equal(HauntedSupper.left(table), 0, "things missing at last")
	await get_tree().process_frame
	await use(_find(table, "serve"), "the lid")
	check(&"table_served" in news, "nobody heard")
	await wait_until(func() -> bool: return table.ghost.is_here(), 12.0, "Mrs. Tansy")
	check((_props().get_node(^"TableChair4") as HauntedDiningChair).is_out, "Pip's chair is still in")
	await wait_until(func() -> bool: return _house().is_rested("tansy"), 45.0, "Mrs. Tansy to rest")
	check(&"table_done" in news, "nobody heard the end")
	check((_props().get_node(^"TableGardenFountain") as Prop).get("running"), "the fountain is still dry")


func test_haunted_table_kitchen() -> void:
	await _start()
	var player := game.player
	var first := await _go_to("TableKitchenHatch", Vector3(0, 0, 1.0)) as HauntedDumbwaiter
	var second := _props().get_node(^"TableHatch") as HauntedDumbwaiter
	Hands.of(player).take(HauntedSupper.held("soup_plate"))
	await get_tree().process_frame # Its words follow what is in hand.
	await use(_find(first, "Put it in"), "the dumbwaiter")
	await use(_find(first, "rope"), "the rope")
	await wait_until(func() -> bool: return second.load_held != null, 8.0, "the plate upstairs")
	second.send()
	await wait_until(func() -> bool: return first.load_held != null, 8.0, "the plate back")
	await wait_until(func() -> bool: return first._handle.prompt.contains("soup plate"), 2.0, "its words")
	_find(first, "Take the soup plate").use(player)
	check(Hands.has(first, "soup_plate"), "the plate did not come back")
	Hands.of(player).discard()
	first.send()
	await wait_until(func() -> bool: return first.get("_odd").size() > 0, 8.0, "something nobody sent")
	# The cat drinks once nobody looks.
	var saucer := await _go_to("TableKitchenSaucer", Vector3(-1.2, 0, 0)) as HauntedSaucer
	Hands.of(player).take(HotelFood.held("milk", "Milk", Vector3.ONE * 0.1))
	await use(_find(saucer, "cat"), "the saucer")
	check(saucer.full, "the saucer is empty")
	await look_at_point(player.global_position + Vector3(-1, 1.6, 0))
	await wait_until(func() -> bool: return saucer.suppers == 1, 12.0, "the cat")
	var trapdoor := await _go_to("TableKitchenTrapdoor", Vector3(0.3, 0, 1.2)) as HauntedTrapdoor
	await use(_find(trapdoor, "Open the trapdoor"), "the trapdoor")
	check(trapdoor.is_open, "the trapdoor is shut")
	# The hidden board needs spirit light.
	var shelf := await _go_to("TableKitchenNorth", Vector3(0.6, 0, 1.0))
	var board := _find(shelf, "loose board")
	check(not board.enabled, "the board shows without the lantern")
	Hands.of(player).discard()
	var lantern := HauntedLantern.new()
	Hands.of(player).take(lantern)
	lantern.turn(true)
	await wait_until(func() -> bool: return board.enabled, 3.0, "the board to show")
	await use(board, "the board")
	await get_tree().create_timer(0.7).timeout
	await use(_find(shelf, "birthday candle"), "the birthday candle")
	check(Hands.has(shelf, "birthday_candle"), "no birthday candle")


func test_haunted_table_garden() -> void:
	await _start()
	var player := game.player
	var bench := await _go_to("TableGardenBench", Vector3(0.5, 0, 1.1))
	await use(_find(bench, "watering can"), "the can")
	var barrel := await _go_to("TableGardenBarrel", Vector3(0, 0, 1.1))
	await use(_find(barrel, "barrel"), "the barrel")
	var plant := await _go_to("TableGardenPlant3", Vector3(0, 0, 1.2)) as HauntedPlant
	await use(_find(plant, "Water it"), "the plant")
	equal(plant.state_now, &"watered", "after watering")
	await look_at_point(plant.global_position + Vector3(0, 1, 6))
	await wait_until(func() -> bool: return plant.state_now == &"alive", 14.0, "the plant")
	equal((_props().get_node(^"TableGardenIvy") as HauntedIvy).word, 4, "the ivy's word")
	Hands.of(player).discard()
	var horace := await _go_to("TableGardenFlytrap", Vector3(0, 0, 1.4)) as HauntedFlytrap
	Hands.of(player).take(HauntedSupper.morsel("bun", "Bun", ["Good."]))
	await get_tree().process_frame
	await use(_find(horace, "Feed him"), "Horace")
	await wait_until(func() -> bool: return horace.meals == 1, 4.0, "Horace")
	var roses := await _go_to("TableGardenRoses", Vector3(0, 0, 1.1)) as HauntedRoses
	var lantern := HauntedLantern.new()
	Hands.of(player).take(lantern)
	equal(roses.openness(), 0.0, "roses in plain light")
	lantern.turn(true)
	await wait_until(func() -> bool: return roses.openness() > 0.3, 5.0, "the roses to open")
	var cage := await _go_to("TableGardenBirdcage", Vector3(0, 0, 1.1)) as HauntedClockworkBird
	await use(_find(cage, "Open the cage"), "the cage")
	await use(_find(cage, "Wind"), "the bird")
	await wait_until(func() -> bool: return cage.is_out, 4.0, "the bird to fly")


func test_haunted_table_is_remembered() -> void:
	await _start()
	var table := _props().get_node(^"TableTable") as HauntedTable
	HauntedSupper.lay(table, "black_rose")
	var plant := _props().get_node(^"TableGardenPlant4") as HauntedPlant
	plant.water()
	(_props().get_node(^"TableKitchenRange") as HauntedRange).set_lit(true)
	(_props().get_node(^"TableSideboard") as HauntedFitted).set_open(1, true, 0.0)
	await ride_to(1)
	await ride_to(GROUND)
	table = _props().get_node(^"TableTable") as HauntedTable
	equal(HauntedSupper.left(table), 5, "things missing after coming back")
	check((_props().get_node(^"TableKitchenRange") as HauntedRange).lit, "the range went out")
	check((_props().get_node(^"TableSideboard") as HauntedFitted).is_open(1), "the cupboard is shut")
	check((_props().get_node(^"TableGardenPlant4") as HauntedPlant).state_now != &"dead", "the plant is dead again")
