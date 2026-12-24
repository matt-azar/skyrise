extends TestSuite
## The building's cameras and the security floor's screens.


func test_security_every_floor_has_cameras() -> void:
	var schema := Building.read_json("res://data/schema/cameras.schema.json")
	for stop: Dictionary in Building.stops():
		if int(stop.get("storey", 0)) != 0:
			continue
		var path := Cctv.PLACES + String(stop.floor) + ".json"
		check(FileAccess.file_exists(path), "no cameras on %s: run scripts/cctv suggest %s" % [stop.floor, stop.floor])
		if not FileAccess.file_exists(path):
			continue
		var problems := SchemaCheck.check(Building.read_json(path), schema)
		check(problems.is_empty(), "%s: %s" % [path, "\n".join(problems)])
		var stills := Cctv.packed_stills(stop.floor, false)
		var seen := {}
		for camera: Dictionary in Cctv.on_floor(stop.floor):
			check(not seen.has(camera.id), "%s is used twice" % camera.key)
			seen[camera.id] = true
			check(stills.has(camera.id), "no still from %s: run scripts/cctv record %s" % [camera.key, stop.floor])


# At real speed: the stills are unpacked in the background.
func test_security_wall_shows_every_camera() -> void:
	await start_game()
	await game.floors.load_floor(47)
	game.elevator.place_at(47)
	var net := SecurityNet.of(game)
	check(net != null, "there is no net")
	equal(net.cells.size(), 88, "cells")
	var shown := {}
	for cell: Dictionary in net.cells:
		for i: int in int(cell.count):
			var index := int(cell.first) + i
			check(not shown.has(index), "camera %d is in two cells" % index)
			shown[index] = true
			equal(net.cell_of(index).number, cell.number, "the cell of camera %d" % index)
	equal(shown.size(), net.cameras.size(), "cameras with a screen")
	await wait_until(func() -> bool: return net.is_loaded, 60.0, "the stills")
	check(net.still(net.index_of("office/kitchen")) != null, "the office kitchen has no still")
	# These are unpacked in the background once the small ones have come.
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	var glasses: Array[MeshInstance3D] = props.get_node(^"WardenScreens").get(&"_stills")
	await wait_until(func() -> bool: return glasses.all(func(glass: MeshInstance3D) -> bool:
		return ((glass.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture != null), 10.0, "the warden's pictures")
	await wait_until(func() -> bool:
		return props.get_node(^"EyeLine").find_children("Paper", "MeshInstance3D", true, false).size() == 5, 10.0, "five prints on the line")
	# Stand in the first cell with cameras and watch them.
	var cell: Dictionary = net.cells.filter(func(each: Dictionary) -> bool: return int(each.count) > 1)[0]
	var place := net.place_of(cell)
	game.player.place(game.floors.floor_root.global_transform * (place * Vector3(-0.2, 0.05, 0.4)), 0.0, 0.0)
	await settle()
	var wall := game.floors.floor_root.get_node(^"Generated/Props/Wall") as Prop
	await use(wall.get_node("Cell%d" % int(cell.number)) as Interactable, "a cell's screens")
	var station := wall.get_node(^"Station") as PropStation
	check(station.in_use(), "nobody is watching")
	equal(net.now_watching, int(cell.first), "the first screen")
	await press(&"right")
	equal(net.now_watching, int(cell.first) + 1, "the next screen")
	await wait_until(func() -> bool: return bool(station.get(&"_armed")), 2.0, "the button")
	await press(&"fire")
	check((wall.get(&"_large") as Node3D).visible, "no closer look")
	station.leave()
	equal(net.now_watching, -1, "still watching")
	net.switch_tier(int(cell.tier), false)
	var state := net.capture()
	net.switch_tier(int(cell.tier), true)
	net.restore(JSON.parse_string(JSON.stringify(state)) as Dictionary)
	check(not net.tiers_on[int(cell.tier)], "the tier's switch was forgotten")


## With more floors than cells, neighbors share, and no camera is left out.
func test_security_floors_share_cells_when_the_wall_is_full() -> void:
	for floors: int in [20, 88, 89, 130, 170, 260]:
		var cameras: Array[Dictionary] = []
		for i: int in floors:
			for each: int in 1 + i % (5 if floors < 200 else 3):
				cameras.append({"floor": "floor_%d" % i})
		var groups := SecurityNet.share(cameras, 88)
		check(groups.size() <= 88, "%d floors take %d cells" % [floors, groups.size()])
		var next := 0
		for group: Vector2i in groups:
			equal(group.x, next, "the first camera of a cell with %d floors" % floors)
			check(group.y >= 1 and group.y <= SecurityNet.SCREENS, "%d cameras in one cell" % group.y)
			next += group.y
		equal(next, cameras.size(), "cameras with a screen for %d floors" % floors)
		if floors <= 88:
			equal(groups.size(), floors, "cells while there is room")
	var full: Array[Dictionary] = []
	for i: int in 88 * SecurityNet.SCREENS - 11: # Too many for neighbors to pair up.
		full.append({"floor": "floor_%d" % (i / 7)})
	check(SecurityNet.share(full, 88).size() <= 88, "a full wall leaves cameras out")
	var office := {"floor": "office", "level": 30}
	var lobby := {"floor": "lobby", "level": 1}
	var both: Array[Dictionary] = [lobby, lobby, office]
	equal(SecurityNet.title_for(both), SecurityNet.title_of(lobby) + " / " + SecurityNet.title_of(office), "a shared sign")
