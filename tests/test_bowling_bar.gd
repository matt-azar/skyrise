extends TestSuite
## The Eleventh Frame's bar: mixing, pouring, serving, and everything in the lounge that can be used.

const PROPS := "res://game/props/generated/%s.tscn"
const SCRIPTS := "res://game/props/bowling/"


func test_recipes_are_known_by_name() -> void:
	var cards: Array = Document.find("bowling_bar/recipes").pages
	equal(cards.size(), (BarDrinks.data().recipes as Array).size(), "recipe cards")
	for i: int in cards.size():
		var entry: Dictionary = BarDrinks.data().recipes[i]
		equal(cards[i][0].title, entry.name, "card")
		var mix := {"parts": entry.parts, "method": entry.method, "glass": entry.glass, "garnish": entry.garnish, "ice": entry.ice, "order": (entry.parts as Dictionary).keys()}
		equal(BarDrinks.judge(mix).id, entry.id, "right " + String(entry.name))
		var bare := mix.duplicate()
		bare.garnish = {}
		equal(BarDrinks.judge(bare).id, "", String(entry.name) + " without its garnish")
		check(String(BarDrinks.judge(bare).note).begins_with("Almost"), "no hint about the garnish")
		var wrong := mix.duplicate()
		wrong.method = "build" if entry.method != "build" else "shake"
		check(String(BarDrinks.judge(wrong).note).begins_with("Almost"), "no hint about how to mix " + String(entry.name))
		var room := BarGlass.room_in(entry.glass)
		var ounces := 0.0
		for id: String in entry.parts:
			check(not BarDrinks.bottle(id).is_empty(), "no bottle called " + id)
			ounces += float(entry.parts[id])
		check(ounces + (3 * BarGlass.CUBE_OUNCES if entry.glass != "coupe" else 0.0) < room, "%s runs over" % entry.name)


func test_anything_else_gets_a_name() -> void:
	var ids: Array = BarDrinks.data().bottles.map(func(bottle: Dictionary) -> String: return bottle.id)
	for first: String in ids:
		for second: String in ids:
			var mix := {"parts": {first: 2.0, second: 1.0}, "method": "stir", "glass": "rocks", "garnish": {}, "ice": true}
			var called: String = BarDrinks.judge(mix).name
			check(called.length() > 4 and not called.contains("%"), "%s and %s make '%s'" % [first, second, called])
	equal(BarDrinks.judge({"parts": {}, "method": "build", "glass": "rocks", "garnish": {}, "ice": true}).name, "Tomorrow's Water", "a glass of ice")


func test_glass_holds_what_is_poured() -> void:
	for kind: String in BarGlass.SHAPES:
		var glass := BarGlass.make(kind)
		add_child(glass)
		var last := glass.surface()
		for i: int in 5:
			glass.pour(Color.RED if i % 2 == 0 else Color.BLUE, 0.5, 1.0)
			check(glass.surface() > last, kind + " does not fill")
			last = glass.surface()
		check(is_equal_approx(glass.total(), 5.0), kind + " lost some")
		glass.add_ice(2)
		var again := BarGlass.from_state(JSON.parse_string(JSON.stringify(glass.capture())))
		check(is_equal_approx(again.surface(), glass.surface()), kind + " is not the same after saving")
		again.free()
		glass.stir()
		equal(glass.bands.size(), 1, "bands after stirring")
		glass.sip(9.0)
		check(glass.total() < 0.001, kind + " is not empty")
		glass.queue_free()


func test_mix_and_serve() -> void:
	await start_game()
	var bar := await _place("bowling_bar_mixing", Vector3(0, 1.08, -0.7), 0.0)
	var seat := await _place("bowling_reserved", Vector3(1.4, 1.08, -0.7), 0.0)
	var player := game.player
	var station := bar.get(&"station_view") as PropStation
	await use(station, "the bar mat")
	equal(player.station, station, "station")
	await wait_until(func() -> bool: return not Input.is_action_pressed(&"fire"), 1.0, "the key to be let go")
	bar.call(&"choose", "highball")
	await press(&"fire")
	bar.call(&"choose", "ice")
	for i: int in 3:
		await press(&"fire")
	for part: Array in [["seltzer", 3.9], ["grenadine", 0.9]]:
		bar.call(&"choose", part[0])
		Input.action_press(&"fire")
		bar.call(&"_act")
		await wait_until(func() -> bool: return float((bar.get(&"mix").parts as Dictionary).get(part[0], 0.0)) >= part[1], 6.0, "pouring " + String(part[0]))
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return String(bar.get(&"_pouring")).is_empty(), 3.0, "the bottle to go back")
	bar.call(&"choose", "cherry")
	await press(&"fire")
	await press(&"leave")
	var item := Hands.of(player).item
	check(item != null and item.id == &"drink:dots_usual", "found %s in hand" % (item.title if item != null else "nothing"))
	check("dots_usual" in BarDrinks.made(), "the card is not ticked")
	var before := (item.data.glass as BarGlass).total()
	item.on_use.call(player)
	check((item.data.glass as BarGlass).total() < before, "sipping took nothing")
	# The last stool.
	await get_tree().create_timer(0.7).timeout # Its prompt follows what is carried twice a second.
	_handle(seat, "Serve it here").use(player)
	equal(Hands.of(player).item, null, "in hand after serving")
	equal(seat.get(&"served"), "dots_usual", "served")
	player.place(player.global_position, PI, 0.0)
	seat.set(&"_wait", 11.0)
	await wait_until(func() -> bool: return seat.get(&"finished"), 3.0, "the drink to be finished behind the player's back")
	var saved: Variant = JSON.parse_string(JSON.stringify(seat.call(&"capture")))
	seat.call(&"restore", saved)
	check(seat.get(&"finished"), "forgot the empty glass")
	await get_tree().create_timer(0.7).timeout
	_handle(seat, "Clear the glass").use(player)
	equal(seat.get(&"tips"), 2, "tips")


func test_shake_and_strain() -> void:
	await start_game()
	var bar := await _place("bowling_bar_mixing", Vector3(0, 1.08, -0.7), 0.0)
	(bar.get(&"station_view") as PropStation).use(game.player)
	var vessel := bar.get(&"_vessel") as BarGlass
	vessel.add_ice(3)
	for part: Array in [["gin", 1.0], ["rye", 1.0], ["rum", 1.0]]:
		var entry := BarDrinks.bottle(part[0])
		vessel.pour(Color(String(entry.tint)), entry.stops, part[1])
	bar.set(&"mix", {"parts": {"gin": 1.0, "rye": 1.0, "rum": 1.0}, "method": "build", "glass": "", "garnish": {}, "ice": true, "order": []})
	for step: String in ["tin", "rocks"]:
		bar.call(&"choose", step)
		bar.call(&"_act")
		await wait_until(func() -> bool: return not bar.get(&"_busy"), 6.0, step)
	for i: int in 3:
		bar.call(&"choose", "cherry")
		bar.call(&"_act")
	check(absf((bar.get(&"_glass") as BarGlass).total() - 3.0) < 0.05, "some of it was lost in the pour")
	bar.call(&"choose", "rocks")
	bar.call(&"_act")
	equal(game.player.station, null, "station after picking the drink up")
	equal(Hands.of(game.player).item.id, &"drink:turkey", "in hand")


func test_draw_a_beer() -> void:
	await start_game()
	var taps := await _place("bowling_beer_taps", Vector3(0, 1.08, -0.6), 0.0)
	var station := taps.get(&"station_view") as PropStation
	await use(station, "the taps")
	if game.player.station == null:
		return
	Input.action_press(&"back") # Tips the glass.
	await get_tree().create_timer(0.5).timeout
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return (taps.get(&"_glass") as BarGlass).total() > 14.0, 8.0, "the pint to fill")
	Input.action_release(&"fire")
	Input.action_release(&"back")
	await physics_frames(5)
	check((taps.get(&"_glass") as BarGlass).foam > 0.005, "no head on it")
	await press(&"leave")
	equal(Hands.of(game.player).item.title, "Eleventh Frame Lager", "in hand")


func test_small_things_work() -> void:
	await start_game()
	var player := game.player
	var fridge := await _place("bowling_bar_fridge", Vector3(0, 0, -1), 0.0)
	_handle(fridge, "Open the fridge").use(player)
	_handle(fridge, "Take a cold bottle").use(player)
	equal(Hands.of(player).item.id, &"beer_bottle", "from the fridge")
	for i: int in 7: # The cap, then the beer.
		Hands.of(player).item.on_use.call(player)
	equal(Hands.of(player).item.title, "Empty bottle", "after drinking")
	var till := await _place("bowling_bar_register", Vector3(1, 0.9, -1), 0.0)
	_handle(till, "Ring it up").use(player)
	check((till.find_children("*", "Document", true, false)[0] as Document).enabled, "the slip cannot be read")
	var back := await _place("bowling_back_bar", Vector3(0, 0, -3), 0.0)
	_handle(back, "Turn off the shelf lights").use(player)
	_handle(back, "Open the drawer").use(player)
	var state: Variant = JSON.parse_string(JSON.stringify(back.call(&"capture")))
	back.call(&"restore", state)
	check(not back.get(&"lit") and true in state.open, "the back bar forgot")
	for kind: Array in [["bowling_matchbooks", "Take a matchbook", &"matchbook"], ["bowling_ashtray", "Take the matchbook", &"matchbook"], ["bowling_coasters", "Take a coaster", &"coaster"]]:
		var prop := await _place(kind[0], Vector3(-1, 1, -1), 0.0)
		_handle(prop, kind[1]).use(player)
		equal(Hands.of(player).item.id, kind[2], kind[0])
		if kind[2] == &"matchbook":
			Hands.of(player).item.on_use.call(player)
			Hands.of(player).item.on_use.call(player)
			equal(int(Hands.of(player).item.data.left), 9, "matches left")
	for quick: Array in [["bowling_nut_bowl", "Have some nuts"], ["bowling_bar_rag", "Wipe the bar"], ["bowling_bar_siphon", "Squirt the siphon"], ["bowling_bar_ice_well", "Take some ice"], ["bowling_bar_sink", "Turn on the tap"]]:
		var prop := await _place(quick[0], Vector3(-1, 1, -1), 0.0)
		_handle(prop, quick[1]).use(player)
	await get_tree().create_timer(2.2).timeout


func test_phone() -> void:
	await start_game()
	var phone := await _place("bowling_bar_phone", Vector3(0, 1.08, -0.6), 0.0)
	await use(phone.get(&"station_view") as Interactable, "the phone")
	for digit: String in "3551162":
		phone.call(&"dial", int(digit))
		await wait_until(func() -> bool: return not phone.get(&"_turning"), 2.0, "the dial")
	check(Captions.showing(self).begins_with("Busy"), "its own number should be busy")
	await press(&"leave")
	check(not phone.is_processing(), "the phone is still working after hanging up")


func test_coat_pockets() -> void:
	await start_game()
	var player := game.player
	var check_room := await _place("bowling_coat_check", Vector3(0, 0, -2), 0.0)
	var pockets := _handle(check_room, "Check the pockets")
	pockets.use(player)
	equal(Hands.of(player).item.id, &"matchbook", "first find")
	pockets.use(player)
	check((check_room.get(&"_claim") as Document).enabled, "no claim ticket")
	pockets.use(player)
	equal(Hands.of(player).item.id, &"pencil", "third find")
	pockets.use(player)
	equal(Hands.of(player).item.id, &"pencil", "fourth find")
	_handle(check_room, "Take a ticket").use(player)
	equal(Hands.of(player).item.title, "Ticket No. 12", "ticket")
	check_room.call(&"restore", JSON.parse_string(JSON.stringify(check_room.call(&"capture"))))
	equal(check_room.get(&"ticket"), 13, "next ticket")


func test_lights_switch_and_remember() -> void:
	await start_game()
	var player := game.player
	var switch_plate := await _place("bowling_light_switch", Vector3(0, 1.2, -1), 0.0)
	for kind: String in ["bowling_table_lamp", "bowling_cone_sconce", "bowling_sputnik_lamp", "bowling_pendant_row", "bowling_neon_sign", "bowling_neon_lounge"]:
		var lamp := await _place(kind, Vector3(0, 1.5, -2), 0.0)
		check(lamp.get(&"on"), kind + " starts dark")
		check(lamp.find_children("*", "OmniLight3D", true, false).size() <= 2, kind + " has too many lights")
		_handle(switch_plate, "Switch the lights").use(player)
		check(not lamp.get(&"on"), kind + " stays on")
		var saved: Variant = lamp.call(&"capture")
		_handle(switch_plate, "Switch the lights").use(player)
		check(lamp.get(&"on"), kind + " stays off")
		lamp.call(&"restore", saved)
		check(not lamp.get(&"on"), kind + " forgot")
		lamp.free()


func test_lounge_seats_have_room() -> void:
	await start_game()
	var head := SphereShape3D.new()
	head.radius = 0.12
	for kind: String in ["bowling_booth", "bowling_club_chair", "bowling_sofa_curved", "bowling_balcony_counter", "bowling_bar_stool"]:
		var prop := await _place(kind, Vector3(0, 0, -4), 0.0)
		await physics_frames(2)
		var seats := prop.find_children("*", "Seat", true, false)
		check(not seats.is_empty(), "nowhere to sit on " + kind)
		for seat: Seat in seats:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = head
			query.transform = Transform3D(Basis.IDENTITY, seat.eye())
			query.collision_mask = 1
			check(game.get_world_3d().direct_space_state.intersect_shape(query).is_empty(), "no headroom on %s %s" % [kind, seat.name])
		prop.free()


## Puts a prop in the running game, at a place counted from the player.
func _place(kind: String, at: Vector3, yaw: float) -> Node3D:
	var prop := (load(PROPS % kind) as PackedScene).instantiate() as Node3D
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.player.global_position + at
	prop.rotation.y = yaw
	# Building it makes for a slow frame, and the camera only turns between frames.
	for i: int in 6:
		await get_tree().process_frame
	await physics_frames(2)
	return prop


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called '%s'" % [prop.name, prompt])
	return Interactable.new()
