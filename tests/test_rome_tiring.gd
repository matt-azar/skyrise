extends RomeSuite
## The tiring house: the toy theater, the prompt-book, the wardrobe, the properties and the press.

const TOY := "res://data/julius_caesar/tiring_toy.json"


func tiring(prop: String) -> Node3D:
	var found := await enter("Tiring" + prop, 34)
	if game.floors.level != 34:
		game.floors.level = 34
	return found


func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


func seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


func held() -> Held:
	return Hands.of(game.player).item


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frames(2)


## Everything the little plays ask for exists: puppets, poses, places, sounds and lines.
func test_rome_tiring_plays_are_whole() -> void:
	var data: Dictionary = Building.read_json(TOY)
	equal((data.scenes as Dictionary).size(), 18, "little plays")
	for id: String in data.scenes:
		var scene: Dictionary = data.scenes[id]
		check(ResourceLoader.exists(RomeTiringTheatre.ART + String(scene.place) + ".webp"), "no scenery for " + String(scene.place))
		check(RomeTiringTheatre.MOODS.has(scene.light), "no light called " + String(scene.light))
		var said := 0
		for beat: Array in scene.beats:
			match String(beat[0]):
				"in", "go", "out", "hold":
					check(RomeTiringPuppet.CAST.has(beat[1]), "%s: no puppet called %s" % [id, beat[1]])
				"do":
					check(RomeTiringPuppet.CAST.has(beat[1]), "%s: no puppet called %s" % [id, beat[1]])
				"say":
					said += 1
					check(not Voice.text_of(beat[2]).is_empty(), "%s: no line %s" % [id, beat[2]])
				"put":
					check(RomeTiringTheatre.thing(beat[1]).get_surface_count() > 0, "%s: no thing called %s" % [id, beat[1]])
				"light":
					check(RomeTiringTheatre.MOODS.has(beat[1]), "%s: no light called %s" % [id, beat[1]])
				"noise":
					check(beat[1] in ["thunder", "comet", "paper"] or ResourceLoader.exists("res://art/sounds/rome_tiring_%s.ogg" % beat[1]), "%s: no noise called %s" % [id, beat[1]])
		check(said >= 2, "%s says only %d lines" % [id, said])


func test_rome_tiring_theatre_plays_a_scene() -> void:
	var toy := await tiring("Theatre")
	await stand(toy, Vector3(0.0, 0, 1.6))
	await use(find(toy, "Play Act 1, scene 1"), "the first drawer")
	equal(toy.get("mode"), RomeTiringTheatre.PLAYING, "after pulling a drawer")
	equal(toy.get("picked"), 0, "the drawer")
	await wait_until(func() -> bool: return (toy.get("puppets") as Dictionary).size() >= 2, 12.0, "puppets to come on")
	for i: int in 60: # Hurrying it along with the next-line key.
		if toy.get("mode") != RomeTiringTheatre.PLAYING:
			break
		await press(&"fire")
		await seconds(0.7)
	await wait_until(func() -> bool: return toy.get("mode") == RomeTiringTheatre.CHOOSING, 90.0, "the end of the scene")
	check((toy.get("seen") as Dictionary).has("1.1"), "the scene was not remembered")
	await press(&"right")
	equal(toy.get("picked"), 1, "the next drawer")
	await press(&"forward")
	equal(toy.get("picked"), 10, "the drawer below")
	var state: Variant = saved(toy)
	toy.call("restore", {})
	equal(toy.get("picked"), 0, "an empty save")
	toy.call("restore", state)
	equal(toy.get("picked"), 10, "the drawer after loading")
	check((toy.get("seen") as Dictionary).has("1.1"), "forgot what it has played")
	await press(&"leave")
	check(game.player.station == null, "still at the theater")


## Each scene is run through quickly from end to end, so that no beat trips.
func test_rome_tiring_all_eighteen() -> void:
	var toy := await tiring("Theatre")
	await stand(toy, Vector3(0, 0, 1.8))
	for i: int in 18:
		toy.call("pick", i)
		toy.call("begin")
		var beats: Array = toy.get("_beats")
		for beat: Array in beats:
			toy.call("_do", beat)
		equal((toy.get("_beats") as Array).size(), beats.size(), "beats of scene %d" % i)
		toy.set("_beat", beats.size())
		toy.set("_wait", 0.0)
		await wait_until(func() -> bool: return toy.get("mode") == RomeTiringTheatre.CHOOSING, 5.0, "scene %d to end" % i)
	toy.call("_finish_ending")
	equal((toy.get("puppets") as Dictionary).size(), 0, "puppets left on the stage")


func test_rome_tiring_puppets_by_hand() -> void:
	var toy := await tiring("Theatre")
	toy.call("pick", 7) # The Capitol
	await stand(toy, Vector3(0.0, 0, 1.6))
	await use(find(toy, "Play with the toy theater"), "the stage")
	await press(&"extra")
	equal(toy.get("mode"), RomeTiringTheatre.BY_HAND, "after taking the puppets")
	await seconds(3.0)
	var mine := toy.call("mine_now") as RomeTiringPuppet
	var from := mine.position.x
	Input.action_press(&"right")
	await seconds(0.8)
	Input.action_release(&"right")
	check(mine.position.x > from + 0.05, "it did not walk")
	await press(&"fire")
	check(not Captions.showing(self).is_empty(), "it said nothing")
	await key(KEY_C)
	check(mine.is_down, "it did not fall")
	await key(KEY_C)
	await seconds(0.5)
	check(not mine.is_down, "it did not get up")
	await key(KEY_2)
	equal(toy.get("hand"), 1, "the second puppet")
	await key(KEY_V)
	equal((toy.call("mine_now") as RomeTiringPuppet).in_hand, "dagger", "what it stabs with")
	await key(KEY_T)
	await press(&"leave")
	check((toy.get("puppets") as Dictionary).is_empty(), "the puppets were not put away")
	await seconds(1.0)
	await stand(toy, Vector3(-1.7, 0, 1.1))
	await use(find(toy, "Shake the thunder sheet"), "the thunder sheet")
	await stand(toy, Vector3(1.6, 0, 1.1))
	await use(find(toy, "Wind on the scenery"), "the wheel")
	equal(toy.get("picked"), 8, "the scene after winding")


func test_rome_tiring_book() -> void:
	var notes: Array = Building.read_json(RomeTiringPage.NOTES).notes
	var placed := 0
	for page: Dictionary in RomeTiringPage.layout():
		for line: Dictionary in page.lines:
			placed += int(line.has("note"))
	equal(placed, notes.size(), "notes in the margins")
	var book := await tiring("Book")
	await stand(book, Vector3(0, 0, 0.85))
	await use(find(book, "Read the prompt-book"), "the book")
	await press(&"right")
	equal(book.get("spread"), 1, "after turning a page")
	await key(KEY_3)
	equal(book.call("scene_now"), "3.1", "the third act")
	await press(&"back")
	equal(book.call("scene_now"), "3.2", "the next scene")
	await press(&"fire")
	var marked: int = book.get("ribbon")
	equal(marked, book.get("spread"), "where the ribbon lies")
	await key(KEY_1)
	equal(book.call("scene_now"), "1.1", "the first act")
	await press(&"extra")
	equal(book.get("spread"), marked, "back at the ribbon")
	await wait_until(func() -> bool: return int(book.get("whispered")) > 0, 20.0, "the prompter")
	check(Captions.showing(self).contains("whispered"), "said: " + Captions.showing(self))
	var state: Variant = saved(book)
	book.call("restore", {})
	equal(book.get("spread"), 0, "an empty save")
	book.call("restore", state)
	equal(book.get("ribbon"), marked, "the ribbon after loading")
	await press(&"leave")


func test_rome_tiring_clothes() -> void:
	var rail := await tiring("RailCloaks")
	await stand(rail, Vector3(-0.74, 0, 1.0))
	await use(find(rail, "Put on Caesar's mantle"), "the mantle")
	equal(RomeTiringWorn.garment_on(self), "crimson", "worn")
	var hats := await tiring("Hats")
	await stand(hats, Vector3(-0.87, 0, 0.95))
	await use(find(hats, "Put on the laurel"), "the laurel")
	equal(RomeTiringWorn.hat_on(self), "laurel", "on the head")
	var tin := await tiring("Mirror")
	await stand(tin, Vector3(0, 0, 1.2))
	await use(find(tin, "Look in the mirror"), "the mirror")
	check(Captions.showing(self).contains("laurel"), "said: " + Captions.showing(self))
	await stand(hats, Vector3(-0.87, 0, 0.95))
	await use(find(hats, "Take off the laurel"), "the laurel's peg")
	await stand(rail, Vector3(-0.74, 0, 1.0))
	await use(find(rail, "Take off Caesar's mantle"), "the empty hanger")
	equal(RomeTiringWorn.garment_on(self) + RomeTiringWorn.hat_on(self), "", "still worn")
	var doublet := await tiring("Doublet")
	await stand(doublet, Vector3(0, 0, 1.0))
	await use(find(doublet, "Pluck the doublet open"), "the doublet")


func test_rome_tiring_wooden_actor() -> void:
	var actor := await tiring("Actor")
	await stand(actor, Vector3(0, 0, 1.4))
	await use(find(actor, "Dress the wooden actor"), "the wooden actor")
	await press(&"fire")
	check((actor.get("known") as Dictionary).is_empty(), "it is somebody with nothing on")
	for i: int in 3: # Casca: each is the first choice of its kind.
		await press(&"right")
		await press(&"back")
	await press(&"fire")
	check((actor.get("known") as Dictionary).has("CASCA"), "it is not Casca: " + Captions.showing(self))
	var state: Variant = saved(actor)
	actor.call("restore", {})
	check((actor.call("who") as Array).is_empty(), "an empty save is somebody")
	actor.call("restore", state)
	equal((actor.call("who") as Array)[3], "CASCA", "after loading")
	await press(&"leave")
	for role: Array in parts_of(actor):
		check(role[0] in actor.get("HEADS") and role[1] in actor.get("BODIES") and role[2] in actor.get("HANDS"), "nobody can dress as " + String(role[3]))
		check(ResourceLoader.exists(Voice.RECORDINGS + String(role[4]) + ".ogg"), "no recording of " + String(role[4]))


func parts_of(actor: Node) -> Array:
	return (actor.get_script() as Script).get_script_constant_map()["PARTS"] as Array


func test_rome_tiring_chest() -> void:
	var chest := await tiring("Chest")
	await stand(chest, Vector3(0, 0, 0.95))
	await use(find(chest, "Open the chest"), "the chest")
	await seconds(1.0)
	await use(find(chest, "Make the clock strike"), "the clock")
	await use(find(chest, "Try on the chimney pot"), "the chimney pot")
	equal(RomeTiringWorn.hat_on(self), "pot", "on the head")
	await use(find(chest, "Put back the chimney pot"), "where the pot was")
	var state: Variant = saved(chest)
	chest.call("restore", {})
	chest.call("restore", state)
	check(find(chest, "Shut the chest") != null, "the chest forgot it was open")


func test_rome_tiring_properties() -> void:
	var shelf := await tiring("Shelf")
	var prompts: Dictionary[String, String] = {"dagger": "Take a dagger", "bladder": "Take a bladder", "glove": "Take a burning hand", "crown": "Take a coronet", "letter": "Take a letter", "star": "Take a comet"}
	for what: String in prompts:
		var thing := find(shelf, prompts[what])
		await stand(shelf, Vector3(clampf(shelf.to_local(thing.global_position).x, -1.3, 1.3), 0, 1.0))
		await use(thing, what)
		check(held() != null and held().id == StringName("tiring_" + what), "not holding a " + what)
		await press(Hands.USE)
		await seconds(0.3)
		if held() != null:
			Hands.of(game.player).discard()
	await stand(shelf, Vector3(-0.9, 0, 1.2))
	await use(find(shelf, "Check the property list"), "the list")
	await press(&"fire") # Seven daggers, says the list, and there are eight.
	check((shelf.get("checked") as Dictionary).is_empty(), "wrote down a wrong count")
	await press(&"right")
	await press(&"fire")
	equal((shelf.get("checked") as Dictionary).size(), 1, "written down")
	for i: int in 6:
		await press(&"fire")
	equal(shelf.get("times"), 1, "lists finished")
	check(game.player.station == null, "still at the list")
	var state: Variant = saved(shelf)
	shelf.call("restore", {})
	equal(shelf.get("times"), 0, "an empty save")
	shelf.call("restore", state)
	equal(shelf.get("times"), 1, "after loading")


func test_rome_tiring_bier_gets_its_leg() -> void:
	var tub := await tiring("Tub")
	await stand(tub, Vector3(0.1, 0, 1.0))
	await use(find(tub, "Take the odd leg"), "the odd leg")
	var bier := await tiring("Bier")
	await stand(bier, Vector3(0.3, 0, 1.1))
	await use(find(bier, "Try the bier"), "the bier")
	check(bier.get("fitted"), "the leg was not fitted")
	check(held() == null, "still holding the leg")
	var state: Variant = saved(bier)
	bier.call("restore", {"fitted": false})
	bier.call("restore", state)
	check(bier.get("fitted"), "the bier forgot its leg")
	await stand(tub, Vector3(0.1, 0, 1.0))
	await use(find(tub, "Take the soothsayer's staff"), "the staff")
	await press(Hands.USE)
	Hands.of(game.player).discard()
	var lute := await tiring("Lute")
	await stand(lute, Vector3(0, 0, 1.0))
	await use(find(lute, "Take the spare lute"), "the lute")
	await press(Hands.USE)
	Hands.of(game.player).discard()
	var box := await tiring("Heart")
	await stand(box, Vector3(0, -0.64, 0.9))
	await use(find(box, "Open the box"), "the box")


func test_rome_tiring_press() -> void:
	var press_ := await tiring("Press")
	await stand(press_, Vector3(0, 0, 1.3))
	await use(find(press_, "Print a playbill"), "the press")
	await press(&"right")
	await press(&"back")
	await press(&"right")
	await press(&"fire")
	await wait_until(func() -> bool: return (press_.get("printed") as Array).size() == 1, 8.0, "a bill")
	equal((press_.get("printed") as Array)[0], [1, 1, 0, 0] as Array[int], "the words on it")
	var state: Variant = saved(press_)
	press_.call("restore", {})
	press_.call("restore", state)
	equal((press_.get("printed") as Array).size(), 1, "bills after loading")
	await press(&"leave")
	await seconds(1.0)
	await stand(press_, Vector3(0, 0, 1.3))
	await use(find(press_, "Take the playbill"), "the bill on the string")
	check(held() != null, "no bill in hand")
	Hands.of(game.player).discard()


func test_rome_tiring_small_things() -> void:
	var cushion := await tiring("Cushion")
	var was: int = cushion.get("at")
	await stand(cushion, Vector3(-0.78, -0.47, 1.1))
	var warm: Interactable = null
	for node: Node in cushion.find_children("*", "Area3D", true, false):
		if warm == null and node is Interactable:
			warm = node as Interactable
	await use(warm, "the cushion")
	check(Captions.showing(self).contains("arm"), "said: " + Captions.showing(self))
	game.player.yaw += PI
	await wait_until(func() -> bool: return cushion.get("at") != was, 8.0, "it to move while nobody looks")
	var state: Variant = saved(cushion)
	cushion.call("restore", {})
	cushion.call("restore", state)
	equal(cushion.get("at"), was + 1, "the warm one after loading")
	var rack := await tiring("Rack")
	await stand(rack, Vector3(0, 0, 1.1))
	await use(find(rack, "Touch Portia"), "Portia")
	check(Captions.showing(self).contains("Portia"), "said: " + Captions.showing(self))
	for id: String in ["Tankard", "Sweets", "Purse"]:
		var thing := await tiring(id)
		var table := await tiring("PlayersTable")
		await stand(table, Vector3(table.to_local(thing.global_position).x, 0, 1.35))
		await use(thing.find_children("*", "Area3D", true, false)[0] as Interactable, id)
		check(not Captions.showing(self).is_empty(), id + " says nothing")
	for id: String in ["Powder", "Pots", "Beard", "CallBell"]:
		var thing := await tiring(id)
		var table := await tiring("Dressing")
		await stand(table, Vector3(clampf(table.to_local(thing.global_position).x, -0.6, 0.6), 0, 1.15))
		await use(thing.find_children("*", "Area3D", true, false)[0] as Interactable, id)
		check(not Captions.showing(self).is_empty(), id + " says nothing")
