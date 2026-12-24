extends TestSuite
## The prints and posters on the museum's walls.


func test_museum_prints_hang_and_can_be_read() -> void:
	await start_game()
	var names: Array[String] = []
	var sheets := Building.read_json("res://data/museum/prints.json")
	for sheet: String in sheets:
		check(ResourceLoader.exists("res://art/textures/museum_prints/%s.webp" % sheet), "no sheet called " + sheet)
		var pictures: Dictionary = sheets[sheet].pictures
		for id: String in pictures:
			names.append(id)
			var data: Dictionary = pictures[id]
			check(absf(float(data.size[0]) / data.size[1] - float(data.at[2]) / data.at[3]) < 0.01, id + " is stretched")
	var hung: Array[String] = []
	for prop: Dictionary in Building.read_json("res://data/floors/museum.json").props:
		if prop.kind == "museum_print":
			hung.append(prop.set.picture)
	names.sort()
	hung.sort()
	equal(hung, names, "pictures on the walls")
	var scene := load("res://game/props/generated/museum_print.tscn") as PackedScene
	for id: String in ["rhinoceros", "whales"]:
		var made := scene.instantiate() as Prop
		made.set(&"picture", id)
		game.floors.floor_root.add_child(made)
		var station := made.get_node(^"Station") as PropStation
		station.use(game.player)
		equal(game.player.station, station, "station in use")
		await press(&"leave")
		equal(game.player.station, null, "station after leaving")
