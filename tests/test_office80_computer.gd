extends TestSuite
## The computer room on the 1986 floor: the adventure, the terminals and the machines.

## The whole adventure, played well.
const WALKTHROUGH := """
s; open drawer; take flashlight and slip; ask operator about stairs; s
take pencil; stand on chair; take batteries out of the clock; put them in the flashlight; get down; turn the flashlight on
look under typewriter; take small key; w; take mug, sugar and canister; e; e; fill mug with coffee; put sugar in mug
w; s; move painting; dial 10-17-86; take all from safe; n; n
put mug on switchboard; write 26-0417 on slip; put slip in canister; put canister in tube; wait; wait; take canister; take crank
e; n; take paper; s; e; put paper in printer; put index tape in drive; press button; read printout; w
u; u; u; unlock door with brass key; n; look up me; n; put crank on carriage; turn crank to 8; turn crank
n; open box 9-c-26; take file; sign it with the pen; n; give file to person"""


func test_the_adventure_can_be_won() -> void:
	var story := Office80Expedition.new()
	story.context = {"glow": "green", "name": "INES", "minutes": 21, "carrying": "a paper cup"}
	story.start()
	var last := ""
	for line: String in WALKTHROUGH.replace("\n", "; ").split(";", false):
		last = story.command(line)
	check(story.won, "the walkthrough did not win: " + last)
	equal(story.score(), 100, "score")
	check(last.contains("green") and last.contains("GIVE FILE TO PERSON") and last.contains("a paper cup") and last.contains("21 minutes"),
			"the ending does not notice the player: " + last)


func test_the_adventure_keeps_its_place() -> void:
	var story := Office80Expedition.new()
	story.start()
	var half := WALKTHROUGH.replace("\n", "; ").split(";", false)
	for i: int in 40:
		story.command(half[i])
	var again := Office80Expedition.new()
	again.restore(JSON.parse_string(JSON.stringify(story.capture())))
	equal(again.score(), story.score(), "score after a save")
	for i: int in range(40, half.size()):
		again.command(half[i])
	check(again.won, "the restored game could not be won")
	again.restore({"room": "nowhere", "places": {"mug": 4}})
	equal(again.room, "car", "room after a damaged save")


func test_the_parser_understands_people() -> void:
	var story := Office80Expedition.new()
	story.start()
	for pair: Array in [
		["go south", "Reception"], ["look in the drawer", "flashlight"], ["get lamp", "flashlight|Taken|Got it"], ["x it", "PROPERTY"],
		["take", "What do you want to take"], ["slip", "Taken|Got it"], ["drop all", "Flashlight: Dropped"], ["pick up everything", "Flashlight:"],
		["take the moon", "no moon|'moon'"], ["frobnicate slip", "frobnicate"], ["slip", "verb"], ["ask about ivy", "temp"], ["undo", "did not happen"],
		["walk to typing pool", "Typing Pool"], ["take batteries", "out of reach"], ["climb on the chair", "climb"], ["n", "Reception"], ["i", "carrying"],
	]:
		var answer := story.command(pair[0])
		var fits := false
		for wanted: String in String(pair[1]).split("|"):
			fits = fits or answer.contains(wanted)
		check(fits, "'%s' was answered: %s" % [pair[0], answer])
	story.restore({"room": "brandt", "places": {"smallkey": "you", "archivekey": "you"}})
	check(story.command("drop key").contains("Which"), "two keys were not told apart")
	check(story.command("brass").contains("Dropped"), "'brass' did not answer the question")


func test_junk_does_not_break_the_parser() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1986
	var phrases: Array[String] = []
	for verb: String in Office80Expedition.VERBS:
		phrases.append_array(Array(String(Office80Expedition.VERBS[verb]).split("|")))
	var things: Dictionary = Building.read_json(Office80Expedition.DATA).objects
	var words: Array[String] = ["", "all", "it", "me", "and", "and and", "the", "%s", "%d %s", "all except", "10-17-86", "9-c-26", "((", "éü☃", "from", "of of", "north", "-1", "99999999999999999999"]
	for id: String in things:
		words.append(String(things[id].name))
	var joins: Array[String] = ["", "in", "on", "with", "to", "about", "under", "out of", "from", "and", ".", ","]
	for game_number: int in 5:
		var story := Office80Expedition.new()
		story.start()
		var rooms: Array = Building.read_json(Office80Expedition.DATA).rooms.keys()
		story.restore({"room": rooms[dice.randi() % rooms.size()], "flags": {"light": true, "known": true, "buzzed": true}, "places": {"flashlight": "you", "batteries": "flashlight", "pen": "you", "pencil": "you"}})
		for i: int in 160:
			var line := "%s %s %s %s" % [phrases[dice.randi() % phrases.size()], words[dice.randi() % words.size()],
					joins[dice.randi() % joins.size()], words[dice.randi() % words.size()]]
			var answer := story.command(line)
			if answer.strip_edges().is_empty() or answer.contains("%s") and not line.contains("%"):
				check(false, "no proper answer to '%s': '%s'" % [line, answer])
	var empty := Office80Expedition.new()
	for line: String in ["", " ", ".", ";;;", "and", "?", "\t", "a".repeat(5000), "then then", "undo", "again", "%s %d"]:
		check(not empty.command(line).is_empty(), "no answer to '%s'" % line.left(10))


func test_the_terminal_answers() -> void:
	var tessera := Office80Tessera.new()
	check(tessera.screen().contains("VESPER"), "no banner")
	tessera.enter("ines")
	check(tessera.hides, "the password shows")
	check(tessera.enter("x").contains("NOTHING BROKE"), "Ines was not greeted")
	for pair: Array in [
		["1", "MEMOS"], ["9", "26-0417"], ["n", "AGENCY"], ["", "MEMOS"], ["99", "NOT BEEN WRITTEN"], ["", "MAIN MENU"],
		["2", "PERSONNEL"], ["brandt", "EXT 101"], ["ivy", "RECEPTION"], ["ivy", "TYPING POOL"], ["pat lindgren", "RECORD CREATED"], ["Pat Lindgren", "EXPECTED"],
		["ines", "ALREADY HERE|OKAFOR"], ["%s", "NOT A NAME"], ["", "MAIN MENU"],
		["3", "POLICIES"], ["26-0417", "WHOEVER IS PRESENT"], ["123456", "12-3456"], ["dog", "SIX DIGITS"], ["", "MAIN MENU"],
		["5", "IVY"], ["4", "TAPE LIBRARY"], ["", "MAIN MENU"], ["6", "TWENTY-SEVENTH"], ["s", "Reception"], ["quit", "MAIN MENU"],
	]:
		var answer := tessera.enter(pair[0])
		var fits := false
		for wanted: String in String(pair[1]).split("|"):
			fits = fits or answer.contains(wanted)
		check(fits, "'%s' was answered: %s" % [pair[0], answer])
	var again := Office80Tessera.new()
	again.restore(JSON.parse_string(JSON.stringify(tessera.capture())))
	equal(again.story.room, "reception", "room in the game after a save")
	equal(again.user, "INES", "name after a save")
	for id: int in range(1, Office80Tessera.words().memos.size() + 1):
		tessera.page = "memos"
		var lines := Office80Screen._wrapped(tessera.enter(str(id))).size()
		check(lines <= Office80Screen.ROWS - 1, "memo %d takes %d lines" % [id, lines])


func test_typing_on_the_screen() -> void:
	Save.reset()
	var player := _make_player()
	var terminal := _make_prop("office80_terminal", Vector3(0, 0.74, 0))
	var screen := terminal.get(&"screen") as Office80Screen
	screen.use(player)
	for letter: String in "ines":
		_type(screen, letter)
	check(screen.text().ends_with("OPERATOR NAME: ines"), "typing does not show: " + screen.text())
	_type(screen, "\n")
	_type(screen, "\n")
	screen._finish_typing()
	check(screen.text().contains("MAIN MENU"), "no menu: " + screen.text())
	await get_tree().process_frame
	screen.leave()
	await get_tree().process_frame
	await get_tree().process_frame
	check(screen.viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "an idle terminal keeps drawing")
	check(Save.section("stations").size() == 1, "the terminal kept nothing")
	Save.reset()


func test_a_tape_can_be_read() -> void:
	var player := _make_player()
	var rack := _make_prop("office80_tape_rack")
	var drive := _make_prop("office80_tape_drive", Vector3(2, 0, 0))
	var tessera := Office80Tessera.new()
	tessera.mounted = func() -> Array: return [["DRIVE 1", drive.call(&"ready_reel")]]
	tessera.page = "tapes"
	check(tessera.enter("1").contains("NOT READY"), "an empty drive was ready")
	_use(rack, "payroll tape", player)
	equal(Office80Reel.carried(self), "payroll", "reel in hand")
	_use(drive, "Open", player)
	drive._process(0.1)
	_use(drive, "Mount", player)
	equal(Hands.of(player).item, null, "in hand after mounting")
	_use(drive, "Load the tape", player)
	for i: int in 300:
		drive._process(1.0 / 60.0)
	equal(drive.call(&"ready_reel"), "payroll", "reel being read")
	check(tessera.enter("1").contains("PAYROLL.OCT"), "the terminal does not list the tape")
	check(tessera.enter("1").contains("TEMP (IVY)"), "the file is empty")
	_use(drive, "Unload", player)
	for i: int in 150:
		drive._process(1.0 / 60.0)
	_use(drive, "Take the payroll", player)
	_use(rack, "Hang", player)
	check("payroll" in rack.call(&"capture"), "the reel did not go back")


func test_the_printer_makes_paper() -> void:
	var player := _make_player()
	var printer := _make_prop("office80_line_printer")
	for button: String in ["calendar", "banner"]:
		_use(printer, button, player)
		check(printer.get(&"busy"), "nothing is printing")
		check(not printer.call(&"print_job", "payroll"), "two jobs at once")
		for i: int in 1200:
			printer._process(1.0 / 60.0)
		_use(printer, "Tear", player)
		equal(OfficePaper.sheet_of(Hands.of(player).item).get("name"), button, "sheet in hand")


func test_disks_and_lamps() -> void:
	var player := _make_player()
	var disks := _make_prop("office80_disk_drive")
	_use(disks, "Open the lid", player)
	check(not disks.call(&"capture").open, "the lid opened on spinning disks")
	_use(disks, "Start", player)
	for i: int in 150:
		disks._process(1.0 / 60.0)
	_use(disks, "Open the lid", player)
	disks._process(0.1)
	_use(disks, "Lift", player)
	check(Hands.has(self, "office80_disk_pack"), "no pack in hand")
	disks._process(0.1)
	_use(disks, "Lower", player)
	check(disks.get(&"has_pack"), "the pack did not go back")
	var processor := _make_prop("office80_mainframe", Vector3(2, 0, 0))
	processor.call(&"restore", {"switches": 0, "running": true})
	for number: int in [10, 9, 8, 7, 6, 1]:
		for thing: Interactable in _handles(processor):
			if thing.prompt == "Flip switch %d" % number:
				thing.use(player)
	equal(processor.get(&"_message"), "HELLO", "answer to 1986")
	for rule: int in 40:
		processor.call(&"_step")


## Everything usable can be pointed at by somebody standing in front of it.
func test_nothing_is_out_of_reach() -> void:
	_make_player()
	for kind: String in Building.read_json("res://data/props/office80_computer.json").props:
		var prop := _make_prop(kind, Vector3(0, 0.74 if kind.ends_with("terminal") else 0.0, 0))
		await physics_frames(2)
		for thing: Interactable in _handles(prop):
			if not thing.enabled:
				continue
			var at := (thing.get_children().filter(func(node: Node) -> bool: return node is CollisionShape3D)[0] as Node3D).global_position
			var eye := Vector3(at.x * 0.7, 1.67, 0.95)
			var ray := PhysicsRayQueryParameters3D.create(eye, eye + (at - eye).normalized() * Player.REACH, 1 | Interactable.LAYER)
			ray.collide_with_areas = true
			var hit := thing.get_world_3d().direct_space_state.intersect_ray(ray)
			equal(hit.get("collider"), thing, "%s: pointing at '%s'" % [kind, thing.prompt])
		for speaker: Node in prop.find_children("*", "AudioStreamPlayer3D", true, false):
			speaker.call(&"stop")
		await physics_frames(2)
		prop.free()
	await get_tree().create_timer(0.2).timeout


func _make_player() -> Player:
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	player.place(Vector3(0, 0, 5))
	return player


func _make_prop(kind: String, at := Vector3.ZERO) -> Node3D:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	prop.position = at
	add_child(prop)
	return prop


func _handles(prop: Node) -> Array[Interactable]:
	var found: Array[Interactable] = []
	found.assign(prop.find_children("*", "Interactable", true, false))
	return found


func _use(prop: Node, words: String, player: Player) -> void:
	for thing: Interactable in _handles(prop):
		if thing.enabled and thing.prompt.contains(words):
			thing.use(player)
			return
	check(false, "nothing says '%s'" % words)


func _type(screen: Office80Screen, letter: String) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.unicode = 0 if letter == "\n" else letter.unicode_at(0)
	key.keycode = KEY_ENTER if letter == "\n" else OS.find_keycode_from_string(letter.to_upper())
	key.physical_keycode = key.keycode
	screen._station_input(key)
