extends TestSuite
## The name of a level is only known once the player has been there.


func test_names_come_with_the_first_visit() -> void:
	await start_game()
	var panel := game.elevator.get_node(^"Panel") as ElevatorPanel
	var button := panel.get_node(^"Stop12") as Interactable
	var plate := game.elevator.get_node(^"Directory") as ElevatorDirectory
	equal((panel.get_node(^"Stop1") as Interactable).prompt, "L  Lobby", "the lobby's button")
	equal(button.prompt, "Level 12", "a button before the visit")
	check(not _text_in(plate).contains("Arcade"), "the cab's plate names the arcade")
	check(_text_in(plate).contains("Lobby and Mezzanine"), "the cab's plate doesn't name the lobby")
	var board := _text_in(game.floors.floor_root.get_node(^"Generated/Props/Directory"))
	check(board.contains("LOBBY") and not board.contains("ARCADE"), "the lobby's directory reads %s" % board)
	await ride_to(12)
	equal(button.prompt, "12  Arcade", "a button after the visit")
	check(_text_in(plate).contains("Arcade"), "the cab's plate doesn't name the arcade")
	game.store()
	Facts.restore({})
	await start_game(false)
	await ride_to(1)
	board = _text_in(game.floors.floor_root.get_node(^"Generated/Props/Directory"))
	check(board.contains("ARCADE") and not board.contains("PENTHOUSE"), "after loading, the lobby's directory reads %s" % board)


func test_names_come_on_the_stairs_too() -> void:
	await start_game()
	var button := game.elevator.get_node(^"Panel/Stop2") as Interactable
	var board := game.floors.floor_root.get_node(^"Generated/Props/Directory")
	equal(button.prompt, "Level 2", "before the stairs")
	game.floors.level = 2
	game.floors.announce()
	equal(button.prompt, "2  Mezzanine", "after the stairs")
	check(_text_in(board).contains("MEZZANINE"), "the lobby's directory doesn't name the mezzanine")


## One part for each floor, named by its lowest level.
func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_lists_keep_names_back":
		for stop: Dictionary in Building.stops():
			if int(stop.get("storey", 0)) == 0:
				made.append(str(int(stop.level)))
	return made


## No sign on a floor may be the name of another that the player hasn't been to. Names
## of one word, such as the conservatory, may also be a room there or a tag's.
func test_lists_keep_names_back(part: String) -> void:
	await start_game()
	var stop := Building.stop_at(part.to_int())
	await game.floors.load_floor(int(stop.level))
	var lines := _text_in(game.floors.floor_root).to_lower().split("\n")
	for other: Dictionary in Building.stops():
		if other.floor == stop.floor or other.floor == "lobby":
			continue
		var title := String(other.name).to_lower()
		for line: String in lines:
			check((" " not in title or line.strip_edges() != title) and not line.contains("%s  %s" % [String(other.label).to_lower(), title]),
					"level %s shows \"%s\"" % [part, line])


func test_a_moved_floor_takes_its_visits_along() -> void:
	var move := Building.moved()[0]
	var old := "floor_entered:%d" % int(move.from)
	var now := "floor_entered:%d" % int(move.to)
	Save.reset()
	Save.data["moved"] = [move.floor] # Saved after the move, by a version that left the visits behind.
	Save.data["facts"] = {old: {"value": 2, "tags": ["floor_entered"]}, now: {"value": 1, "tags": ["floor_entered"]}}
	Facts.restore(Save.data.facts)
	for i: int in 2: # The second time, nothing is left to move.
		Save.write()
		Save.read()
		check(not Facts.has(old), "level %d still counts as visited" % int(move.from))
		equal(int(Facts.value(now)), 3, "visits to level %d" % int(move.to))
	Facts.put(old, 1)
	Save.write()
	Save.read()
	check(Facts.has(old), "a visit to the floor that came later was moved too")
	Save.reset()
	Facts.restore({})


## Every word on or beside a node: labels and prompts, one to a line.
func _text_in(node: Node) -> String:
	var found := PackedStringArray()
	for each: Node in [node] + node.find_children("*", "", true, false):
		if each is Label3D:
			found.append((each as Label3D).text)
		elif each is Interactable:
			found.append((each as Interactable).prompt)
	return "\n".join(found)
