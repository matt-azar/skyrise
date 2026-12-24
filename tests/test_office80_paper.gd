extends TestSuite
## The typing pool: sheets, sums, the copier, the shredder and the stamps.

const PROPS := "res://game/props/generated/office80_%s.tscn"


func test_typed_pages_keep_every_strike() -> void:
	var typed := Office80TypedSheet.from_text("Dear  Bob,\nno")
	typed.back()
	typed.strike("x")
	equal(typed.lines(), PackedStringArray(["Dear  Bob,", "nx"]), "lines")
	equal(typed.strikes.size(), 11, "strikes")
	typed.white_out()
	equal(typed.lines()[1], "n", "after white-out")
	typed.white_out()
	equal(typed.lines()[1], "", "after more white-out")
	for i: int in 60:
		typed.space()
	check(not typed.strike("a"), "typed past the margin")
	var again := Office80TypedSheet.from_sheet(JSON.parse_string(JSON.stringify(typed.sheet())) as Dictionary)
	equal(again.lines(), typed.lines(), "lines after saving")
	equal(again.strikes.size(), typed.strikes.size(), "strikes after saving")
	for page: String in Building.read_json("res://data/office80/typing.json"):
		var lines: Array = Building.read_json("res://data/office80/typing.json")[page]
		for line: String in lines:
			check(line.length() <= Office80TypedSheet.COLUMNS, "%s: too long: %s" % [page, line])


func test_calculator_adds_up() -> void:
	var cases: Dictionary[String, String] = {
		"5 plus 3 equals": "8", "5 plus plus equals": "10", "9 minus 1 2 equals": "-3", "2 times 3 plus 4 equals": "10",
		"1 0 0 plus 5 percent": "105", "7 over 0 equals": "E", "1 point 5 times 3 equals": "4.5", "2 plus 2 equals 6 plus 1 equals total": "11",
	}
	for keys: String in cases:
		var sums := Office80Tally.new()
		for key: String in keys.split(" "):
			sums.press("n" + key if key.is_valid_int() else key)
		equal(sums.shown(), cases[keys], keys)


func test_copies_change_and_wear() -> void:
	var sheet := Document.find("office80_paper/coffee")
	var copy := Office80Sheets.copy_of(sheet)
	equal(copy.name, "copy of memo about coffee", "name")
	equal(copy.pages[0][0].title, "MEMORANDUM", "first copy")
	equal(int(sheet.get("copy", 0)), 0, "the original changed")
	for i: int in 12:
		copy = Office80Sheets.copy_of(copy)
	equal(copy.name, "copy of memo about coffee", "name of a later copy")
	check(copy.pages[0] != Office80Sheets.copy_of(sheet).pages[0], "copies never wear out")


func test_paper_moves_through_the_machines() -> void:
	Facts.restore({})
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	var typewriter := _make("typewriter")
	var station := typewriter.get_node(^"Station") as PropStation
	station.use(player)
	for letter: String in "Hi":
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = letter.unicode_at(0)
		key.physical_keycode = OS.find_keycode_from_string(letter)
		station._station_input(key)
	var pages: Office80TypedSheet = typewriter.get(&"typed")
	check(pages.lines()[-1].ends_with("isHi"), "typed " + pages.lines()[-1])
	station.leave()
	(typewriter as Office80PaperProp).give_to(player, typewriter.call(&"take_out"))

	# Laid on the copier's glass and copied, then the 26th copy.
	var copier := _make("copier")
	await copier.call(&"_use_glass", player)
	check(Hands.of(player).item == null, "still in hand")
	var original: Dictionary = copier.get(&"original")
	check(original.has("strikes"), "nothing on the glass")
	Facts.put("office80.copies", 24)
	equal(String(copier.call(&"_next_copy").name), "copy of typed page", "25th copy")
	check(String(copier.call(&"_next_copy").picture).ends_with("copy_other.png"), "the 26th copy is ordinary")
	check(copier.call(&"_next_copy").has("strikes"), "the 27th copy is not ordinary")

	# Stamped, stapled and put in a tray.
	var stamps := _make("stamps")
	(stamps as Office80PaperProp).give_to(player, Document.find("office80_paper/potluck"))
	stamps.call(&"_take", player, 1)
	equal(Hands.of(player).item.id, &"office80_stamp", "in hand")
	stamps.set(&"sheet", await (load("res://game/props/office80/stamps.gd") as GDScript).stamped(stamps.get(&"sheet"), 1, stamps))
	equal((stamps.get(&"sheet").pages[0] as Array)[-1].stamp, "DENIED", "stamp")
	stamps.call(&"_return", player)
	var stapled: Dictionary = (load("res://game/props/office80/stapler.gd") as GDScript).join(original, stamps.get(&"sheet"))
	equal((stapled.pages as Array).size(), 2, "stapled pages")
	var tray := _make("in_tray")
	(tray as Office80PaperProp).give_to(player, stapled)
	tray.call(&"_use", player, 0)
	equal((tray.get(&"stacks")[0] as Array).size(), 1, "sheets in the tray")
	tray.call(&"_use", player, 0)
	equal(String(OfficePaper.sheet_of(Hands.of(player).item).name), "stapled papers", "taken back")

	# Everything survives a save.
	for prop: Node in [typewriter, copier, stamps, tray]:
		prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))
	for node: Node in [typewriter, copier, stamps, tray, player]:
		node.queue_free()
	await get_tree().process_frame


func test_someone_finishes_the_page_once() -> void:
	Facts.restore({})
	var typewriter := _make("typewriter")
	var typed := Office80TypedSheet.from_text("I was here a moment ago")
	var state := {"sheet": typed.capture(), "by_player": true}
	typewriter.call(&"restore", state)
	equal((typewriter.get(&"typed") as Office80TypedSheet).lines().size(), 3, "lines after coming back")
	typewriter.call(&"restore", state)
	equal((typewriter.get(&"typed") as Office80TypedSheet).lines().size(), 1, "lines the second time")
	typewriter.queue_free()
	await get_tree().process_frame


func _make(kind: String) -> Prop:
	var made := (load(PROPS % kind) as PackedScene).instantiate() as Prop
	add_child(made)
	return made
