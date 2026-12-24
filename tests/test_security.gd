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
