extends MobySuite
## The bower in the Arsacides, the still pool and the white room.

const SCRIPTS := "res://game/props/moby/"


func _press(station: PropStation, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	station.pressed.emit(event)


## Uses one of a prop's handles by its prompt.
func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "no handle called " + prompt)
	return null


## Walks to a place on the plan, looks at the handle and uses it.
func _work(prop: Node, prompt: String, from: Vector2) -> void:
	await stand_on(0, from.x, from.y)
	await use(_handle(prop, prompt), prompt)


func _sit_at(prop: Node, prompt: String) -> PropStation:
	var station := _handle(prop, prompt) as PropStation
	station.use(game.player)
	await wait_until(func() -> bool: return station.in_use() and station._armed, 3.0, prompt)
	return station


## Every sentence in quotation marks must be the book's own.
func test_moby_bower_quotes_are_exact() -> void:
	var words := ""
	for chapter: Dictionary in Building.read_json("res://data/moby_dick/book.json").chapters:
		words += " " + " ".join(PackedStringArray(chapter.paragraphs))
	words = words.replace("_", "")
	var sources := PackedStringArray([FileAccess.get_file_as_string("res://data/documents/moby_bower.json"), FileAccess.get_file_as_string("res://data/voices/moby_bower.json")])
	for file: String in DirAccess.get_files_at(SCRIPTS):
		if file.begins_with("bower_") and file.ends_with(".gd"):
			sources.append(FileAccess.get_file_as_string(SCRIPTS + file))
	var mark := RegEx.create_from_string("“([^”]+)”")
	var count := 0
	for source: String in sources:
		for found: RegExMatch in mark.search_all(source):
			var text := found.get_string(1).trim_suffix(".").trim_suffix(",")
			if text == "Ship *, of Nantucket. December 24, 1840. South of everything. All well. Let him go on":
				continue
			count += 1
			for piece: String in text.split("! Dar’st"): # The narrator speaks between these two.
				check(words.contains(piece), "not in the book: " + piece)
	check(count > 40, "only %d quotations found" % count)


func test_moby_bower_bones_are_measured() -> void:
	var measures := await enter("BowerMeasures") as MobyBowerMeasures
	var rods := measures.get_parent().get_node(^"BowerRods")
	await _measure(measures, "Fifth")
	equal(measures.found.size(), 0, "figures without a rod")
	await _work(rods, "Cut a green rod", Vector2(-5.9, -7.7))
	check(Hands.has(rods, MobyBowerMeasures.ROD), "no rod in hand")
	for id: String in ["Fifth", "Fifth", "Skull", "First", "Tenth"]:
		await _measure(measures, id)
	equal(measures.found, ["fifth", "skull", "first", "tenth"] as Array[String], "figures")
	check(not ship().has_logged("bower"), "logged too early")
	await _measure(measures, "Smallest")
	await wait_until(func() -> bool: return ship().has_logged("bower"), 9.0, "the log")
	var book := measures.get_parent().get_node(^"BowerNotebook") as Document
	equal((book.data.pages as Array)[1].size(), 3 + 5, "lines in the notebook")
	var kept := measures.capture()
	measures.restore({"found": ["nonsense"]})
	equal(measures.found.size(), 0, "nonsense kept")
	measures.restore(kept)
	equal(measures.found.size(), 5, "figures remembered")


func _measure(measures: Node, id: String) -> void:
	(measures.get_node(id) as Interactable).use(game.player)
	await physics_frames(2)


func test_moby_bower_every_measure_can_be_reached() -> void:
	var measures := await enter("BowerMeasures") as MobyBowerMeasures
	var from := {"length": Vector3(-7.55, 0, 1.0), "skull": Vector3(-4.75, 0, 2.2), "first": Vector3(-2.2, 0, 1.9), "fifth": Vector3(-0.5, 0, 0.0), "tenth": Vector3(1.55, 0, 2.0),
			"ribs": Vector3(0.5, 0, 0.0), "spine": Vector3(3.35, 0, 1.2), "largest": Vector3(2.35, 0, 0.9), "smallest": Vector3(7.1, 0, 2.1), "flukes": Vector3(6.1, 0, 1.8)}
	for id: String in MobyBowerMeasures.PLACES:
		await stand(measures, from[id])
		var thing := measures.get_node(id.to_pascal_case()) as Interactable
		await look_at_point(thing.global_position)
		await physics_frames(3)
		equal(game.player.target, thing, "in sight for " + id)
	for piece: Array in [["BowerAltar", "Lay sandalwood", Vector3(-5.6, 0, 1.35)], ["BowerSights", "Whisper", Vector3(6.75, 0, 2.0)], ["BowerSights", "Knock", Vector3(-1.9, 0, 0)], ["BowerSights", "See the view", Vector3(-4.5, 0, -2.3)],
			["BowerSights", "Set the jaw", Vector3(-1.6, 0, 3.2)]]:
		await stand(measures, piece[2])
		var thing := _handle(measures.get_parent().get_node(NodePath(piece[0])), piece[1])
		await look_at_point(thing.global_position)
		await physics_frames(3)
		equal(game.player.target, thing, "in sight for " + String(piece[1]))


func test_moby_bower_chest_can_be_walked_into() -> void:
	var grove := await enter("BowerGrove")
	await stand(grove, Vector3(2.9, 0, 0.35))
	await look_at_point(grove.to_global(Vector3(-3.0, 1.6, 0.35)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return grove.to_local(game.player.global_position).x < -1.0, 6.0, "walking up the chest")
	Input.action_release(&"forward")


func test_moby_bower_skull_spouts_and_speaks() -> void:
	var altar := await enter("BowerAltar")
	await stand(altar, Vector3(-5.6, 0, 1.35))
	await _work(altar, "Lay sandalwood", Vector2(-5.6, -10.0))
	check(float(altar.get("blowing")) > 0.0, "he did not blow")
	await wait_until(func() -> bool: return float(altar.get("blowing")) <= 0.0, 9.0, "the end of the spout")
	var sights := altar.get_parent().get_node(^"BowerSights")
	await _work(sights, "Whisper into", Vector2(6.75, -9.4))
	await wait_until(func() -> bool: return int(sights.get("_next")) == 1, 5.0, "an answer from the spine")
	await _work(sights, "Set the jaw", Vector2(-1.6, -8.4))
	check(float(sights.get("swinging")) > 0.0, "the jaw hangs still")
	var view := await _sit_at(sights, "See the view")
	check(view.view.global_position.y - altar.global_position.y > 3.0, "his forehead is higher than that")
	view.leave()


func test_moby_bower_loom_weaves_by_itself_and_by_hand() -> void:
	var loom := await enter("BowerLoom") as MobyBowerLoom
	await stand(loom, Vector3(0, 0, 1.2))
	var station := await _sit_at(loom, "Weave")
	var before := loom.rows.size()
	_press(station, &"extra")
	_press(station, &"left")
	_press(station, &"forward")
	var chosen := [loom.figure, loom.middle - loom.wide / 2.0]
	_press(station, &"fire")
	await wait_until(func() -> bool: return loom.rows.size() == before + 1 and not loom._busy, 3.0, "a row")
	equal([loom.rows[-1][1], loom.rows[-1][3]], chosen, "the row that was chosen")
	while loom.rows.size() < MobyBowerLoom.ROWS - 1:
		loom.rows.append(MobyBowerLoom._own_row(loom.rows.size()))
	_press(station, &"fire")
	await wait_until(func() -> bool: return loom.mats == 1, 3.0, "a finished mat")
	equal(loom.finished.size(), MobyBowerLoom.ROWS, "rows in the mat")
	loom._alone()
	equal(loom.rows.size(), 0, "it wove while somebody was at it")
	station.leave()
	await stand(loom, Vector3(-2, 0, 6)) # Past the skeleton, looking the other way
	await look_at_point(loom.to_global(Vector3(-2, 1.6, 12)))
	await physics_frames(2)
	loom._alone()
	equal(loom.rows.size(), 1, "rows it wove alone")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(loom.capture()))
	loom.rows.clear()
	loom.restore(kept)
	equal(loom.rows.size(), 1, "rows remembered")


func test_moby_bower_marbles_roll_out_of_the_ring() -> void:
	var ring := await enter("BowerMarbles")
	await stand(ring, Vector3(0, 0, 1.0))
	var station := await _sit_at(ring, "Play marbles")
	ring.call("flick", 1.0)
	await wait_until(func() -> bool: return not ring.get("_shooting"), 12.0, "the marbles to stop")
	equal(int(ring.get("shots")), 1, "shots")
	check(int(ring.call("out")) > 0, "a hard shot moved nothing out")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ring.call("capture")))
	var count := int(ring.call("out"))
	ring.call("_set_out")
	ring.call("restore", kept)
	equal(int(ring.call("out")), count, "marbles remembered")
	station.leave()


func test_moby_bower_calf_comes_to_a_still_hand() -> void:
	var pool := await enter("BowerPool") as MobyBowerPool
	await stand(pool, Vector3(0, 0, 4.0))
	await look_at_point(pool.to_global(Vector3(0, 0.4, 1.0)))
	var station := await _sit_at(pool, "Trail a hand")
	await wait_until(func() -> bool: return pool.visitor != null, 8.0, "somebody curious")
	check(pool.visitor.is_calf, "a mother came to a bare hand")
	await wait_until(func() -> bool: return pool.visitor.mode == MobyBowerWhale.STAY, 25.0, "the calf at the edge")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return pool._breath_age >= 0.0, 14.0, "a small spout")
	Input.action_release(&"fire")
	check(pool.visitor.showing > 0.5, "it never turned over to look")
	_press(station, &"extra")
	check(pool.whales[0].listening > 0.0, "nobody listens to humming")
	station.leave()
	check(pool.visitor == null, "it was not let go")
	pool.restore(JSON.parse_string(JSON.stringify(pool.capture())))
	equal(pool.met, 1, "meetings remembered")


func test_moby_bower_mother_comes_to_the_lance() -> void:
	var pool := await enter("BowerPool") as MobyBowerPool
	var rest := pool.get_parent().get_node(^"BowerLance")
	await stand(rest, Vector3(0, 0, 1.0))
	await _work(rest, "Take Starbuck", Vector2(-17.4, -0.5))
	check(Hands.has(rest, MobyBowerPool.LANCE), "no lance in hand")
	await stand(pool, Vector3(0, 0, 4.0))
	await look_at_point(pool.to_global(Vector3(0, 0.4, 1.0)))
	var station := await _sit_at(pool, "Trail a hand")
	await wait_until(func() -> bool: return pool.visitor != null, 8.0, "somebody large")
	check(not pool.visitor.is_calf, "a calf came to the lance")
	station.leave()
	await get_tree().create_timer(1.0).timeout
	await stand(rest, Vector3(0, 0, 1.0))
	await _work(rest, "Lay the lance down", Vector2(-17.4, -0.5))
	check(not Hands.has(rest, MobyBowerPool.LANCE), "still holding it")


func test_moby_bower_whales_knock_back() -> void:
	var pool := await enter("BowerPool") as MobyBowerPool
	await stand(pool, Vector3(0, 0, 4.0))
	for i: int in 3:
		(pool.get_node(^"Tap1") as Interactable).use(game.player)
		await get_tree().create_timer(0.4).timeout
	await wait_until(func() -> bool: return pool.answered == 1, 4.0, "their reply")
	equal(pool._answers.size(), 3 + 1 + 3, "knocks in the reply")


func test_moby_bower_white_room_fades_and_comes_back() -> void:
	var room := await enter("BowerWhiteRoom") as MobyBowerWhite
	await stand(room, Vector3(1.5, 0, 3.5))
	await physics_frames(5)
	check(room.staying > 0.0, "nobody noticed the visitor")
	room.staying = MobyBowerWhite.BEGINS + MobyBowerWhite.LASTS
	await physics_frames(3)
	check(room.blank > 0.99, "not blank")
	await stand(room, Vector3(1.5, 0, 6.5)) # Out by the south door
	await wait_until(func() -> bool: return room.blank < 0.05, MobyBowerWhite.COMES_BACK + 4.0, "the room to come back")


func test_moby_bower_white_things_change_unseen() -> void:
	var room := await enter("BowerWhiteRoom") as MobyBowerWhite
	await stand(room, Vector3(4.0, 0, 1.6))
	await look_at_point(room.to_global(Vector3(0, 0.6, 0)))
	await physics_frames(3)
	room.staying = 25.0
	var haunt := room.haunt
	for i: int in 12:
		room.move_black()
	equal(room.haunt, haunt, "it moved in plain sight")
	await look_at_point(room.to_global(Vector3(9, 1.0, 1.6)))
	await physics_frames(3)
	for i: int in 40:
		if room.haunt == haunt:
			room.move_black()
	check(room.haunt != haunt, "the black thing never moves")
	var prints := room.prints
	for i: int in 3:
		room._behind_their_back()
	check(room.prints > prints, "the bear has not come nearer")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(room.capture()))
	prints = room.prints
	room.prints = 0
	room.restore(kept)
	equal(room.prints, prints, "prints remembered")


func test_moby_bower_white_things_work() -> void:
	var room := await enter("BowerWhiteRoom") as MobyBowerWhite
	var props := room.get_parent()
	var colt := props.get_node(^"BowerWhiteColt")
	await _work(props.get_node(^"BowerWhiteRobe"), "Shake the robe", Vector2(17.9, -11.9))
	check(bool(colt.get("up")), "the colt did not start")
	var stones := props.get_node(^"BowerWhiteStones")
	await _work(stones, "Mark a joyful day", Vector2(13.5, -6.9))
	await _work(stones, "Mark a joyful day", Vector2(13.5, -6.9))
	equal(int(stones.get("count")), 2, "joyful days")
	stones.call("restore", JSON.parse_string(JSON.stringify(stones.call("capture"))))
	equal(int(stones.get("count")), 2, "joyful days remembered")
	var flag := props.get_node(^"BowerWhiteFlag")
	await _work(flag, "Haul on", Vector2(10.0, -14.0))
	await wait_until(func() -> bool: return (flag.get("_moving") as Node3D).position.y > 4.0, 4.0, "the flag at the top")
	await _work(props.get_node(^"BowerWhiteVeil"), "Lift the veil", Vector2(13.2, -12.9))
	await _work(props.get_node(^"BowerWhiteFlowers"), "Smell the", Vector2(9.9, -7.0))
	await _work(props.get_node(^"BowerWhiteMusic"), "Wind the", Vector2(9.9, -10.4))
	await _work(props.get_node(^"BowerWhiteSea"), "Stir the", Vector2(14.0, -7.8))
	await _work(props.get_node(^"BowerWhiteBird"), "Read the tally", Vector2(16.2, -8.0))
	var globe := props.get_node(^"BowerWhiteGlobe")
	var station := await _sit_at(globe, "Look into")
	_press(station, &"fire")
	await physics_frames(4)
	check(float((globe.get("_own") as ShaderMaterial).get_shader_parameter(&"storm")) > 0.9, "no snow")
	station.leave()
	(props.get_node(^"BowerWhiteSaddle/Seat1") as Seat).use(game.player)
	await physics_frames(3)
	check((props.get_node(^"BowerWhiteSaddle/Seat1") as Seat).sitter != null, "not in the saddle")
	game.player.stand()
	await physics_frames(3)


func test_moby_bower_easel_keeps_its_picture() -> void:
	var room := await enter("BowerWhiteRoom") as MobyBowerWhite
	var easel := room.get_parent().get_node(^"BowerWhiteEasel")
	var station := await _sit_at(easel, "Paint")
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return (easel.get("dabs") as Array).size() > 30, 5.0, "a stroke")
	Input.action_release(&"right")
	Input.action_release(&"fire")
	station.leave()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(easel.call("capture")))
	easel.call("restore", {})
	equal((easel.get("dabs") as Array).size(), 0, "dabs on a clean canvas")
	easel.call("restore", kept)
	check((easel.get("dabs") as Array).size() > 30, "the picture is lost")
	await _work(easel, "Turn down the lamp", Vector2(17.2, -7.2))
	await wait_until(func() -> bool: return room.dusk > 0.95, 5.0, "dusk")


func test_moby_bower_white_book_holds_the_chapter() -> void:
	var book := (await enter("BowerWhiteBook")) as Node3D
	var chapter: Dictionary = (Building.read_json("res://data/moby_dick/book.json").chapters as Array)[43]
	var pages: Array[String] = book.get("_pages")
	check(" ".join(pages).contains("Wonder ye then at the fiery hunt?"), "the end is missing")
	check(String(chapter.title).contains("Whiteness"), "the wrong chapter")
	for page: String in pages:
		var label := (book.get("_labels") as Array)[0] as Label
		label.text = page
		check(label.get_line_count() * label.get_line_height() <= 890, "a page runs over: %d lines" % label.get_line_count())
	var station := await _sit_at(book, "Read the white book")
	_press(station, &"right")
	equal(int(book.get("leaf")), 1, "leaf")
	station.leave()
	book.call("restore", {"leaf": 999})
	equal(int(book.get("leaf")), int(book.call("leaves")) - 1, "last leaf")
