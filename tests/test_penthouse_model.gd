extends PenthouseSuite
## The observatory's telescope and instruments, and the hidden model room.

const SIGHTS_CLEAR := 1.5 # How near a wall a sight may be, in meters.

var _walls: Array[Array] = []


func test_sights_are_in_the_open() -> void:
	var telescope := await enter("ModelTelescope")
	var station := telescope.get_node(^"Station") as PropStation
	station.use(game.player)
	await physics_frames(2)
	var sights := telescope.get_node(^"Sights") as PenthouseSights
	var eye: Vector3 = telescope.call(&"eye")
	check(eye.y > Building.elevation(80), "the telescope is not at the top of the tower")
	for node: Node in (game.get_node(^"City") as Node).find_children("Buildings*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		_walls.append([mesh.generate_triangle_mesh(), mesh.get_aabb()])
	var city := game.get_node(^"City") as City
	for sight: Dictionary in PenthouseSights.LIST:
		var at := sights.place_of(sight.id)
		var way := at - eye
		var bearing := rad_to_deg(atan2(way.x, -way.z))
		var height := rad_to_deg(asin(way.normalized().y))
		check(absf(bearing) < 76.0 and height > -72.0, "%s is out of the telescope's reach" % sight.id)
		var hit := _first_wall(eye, at)
		check(hit == Vector3.INF or hit.distance_to(at) < SIGHTS_CLEAR, "%s is hidden behind a wall at %s" % [sight.id, hit])
		# Buildings that step back count as solid for `pick`, so only far misses matter.
		var picked := city.pick(eye, way.normalized())
		check(picked.is_empty() or eye.distance_to(picked.point) > way.length() - 40.0, "%s is behind another building" % sight.id)
	station.leave()
	await physics_frames(2)
	check(telescope.get_node_or_null(^"Sights") == null, "the sights stay loaded after use")


func _first_wall(from: Vector3, to: Vector3) -> Vector3:
	var best := Vector3.INF
	for chunk: Array in _walls:
		if (chunk[1] as AABB).intersects_segment(from, to) == null:
			continue
		var hit: Dictionary = (chunk[0] as TriangleMesh).intersect_segment(from, to)
		if not hit.is_empty() and (best == Vector3.INF or from.distance_to(hit.position) < from.distance_to(best)):
			best = hit.position
	return best


func test_finding_counting_and_the_logbook() -> void:
	var telescope := await enter("ModelTelescope")
	var station := telescope.get_node(^"Station") as PropStation
	station.use(game.player)
	await physics_frames(3)
	var sights := telescope.get_node(^"Sights") as PenthouseSights
	telescope.call(&"point_at", sights.place_of("chess"), 2.0)
	await wait_until(func() -> bool: return "chess" in PenthouseModelKit.seen(), 4.0, "the chess board to be found")
	telescope.call(&"point_at", sights.place_of("window"), 4.0)
	await wait_until(func() -> bool: return "window" in PenthouseModelKit.seen(), 5.0, "the window to be found")
	telescope.call(&"zoom", 0.1)
	await get_tree().create_timer(2.0).timeout
	check(float(telescope.get(&"field")) < 1.3, "the wheel does not reach high power")
	await get_tree().process_frame
	for i: int in 3:
		await press(&"fire")
	equal(int(Facts.value(PenthouseModelKit.TALLY, 0)), 3, "lights counted")
	station.leave()
	await get_tree().create_timer(0.8).timeout
	check(absf(game.player.camera.fov - Settings.field_of_view) < 0.1, "the view stays narrow")
	var book := game.floors.floor_root.get_node(^"Generated/Props/ModelLectern/Logbook") as PenthouseLogbook
	book.use(game.player)
	equal(book.waiting(), 3, "the count waiting to be written")
	book.write_down()
	equal(Facts.value(PenthouseModelKit.COUNTS, []), [3], "the count written down")
	equal(book.waiting(), 0, "the count is only written once")
	var pages := str(book.data.pages)
	check("Chess on a roof" in pages, "the find is not in the book")
	check("It is ours" in pages, "A.V.'s last entry is missing")
	book.leave()


func test_instruments() -> void:
	var orrery := await enter("ModelOrrery")
	var script: Script = orrery.get_script()
	equal(script.call(&"date_text", -24838.0), "Thursday, December 31, 1931", "the orrery's first date")
	equal(script.call(&"date_text", 0.0), "Saturday, January 1, 2000", "the calendar")
	var crank := orrery.get_node(^"Station") as PropStation
	crank.use(game.player)
	Input.action_press(&"right")
	await get_tree().create_timer(1.0).timeout
	Input.action_release(&"right")
	check(float(orrery.get(&"days")) > -24835.0, "the crank does not move the planets")
	crank.leave()
	var projector := game.floors.floor_root.get_node(^"Generated/Props/ModelProjector") as PenthouseProjector
	projector.switch(true)
	check(projector.is_on and projector.get_node_or_null(^"Sky") != null, "no stars")
	var chart := game.floors.floor_root.get_node(^"Generated/Props/ModelChartTable")
	chart.call(&"choose", 3)
	projector.switch(false)
	var state: Variant = orrery.call(&"capture")
	orrery.call(&"restore", state)


# At real speed: the dollhouse loads in the background.
func test_dollhouse_follows_the_player() -> void:
	var house := await enter("ModelDollhouse") as PenthouseDollhouse
	await stand(house, Vector3(0.5, 0, 2.2))
	await wait_until(house.is_built, 20.0, "the dollhouse")
	await physics_frames(3)
	for i: int in 2: # On a busy computer, all three can fall in one drawn frame, and the figure moves once in each.
		await get_tree().process_frame
	check(house.storeys.size() >= 2, "only one storey")
	check(house.storeys[0].rooms.has("salon"), "no salon in the dollhouse")
	var figure := house.get(&"_figure") as Node3D
	var wanted := house.spot(0, Vector2(game.player.global_position.x, game.player.global_position.z))
	check(figure.position.distance_to(wanted) < 0.01, "the brass figure is in the wrong place")
	var other := house.get(&"_other") as Node3D
	check(house.other_room != "model_room" and not house.other_room.is_empty(), "the green figure is in this room")
	await look_at_point(other.global_position)
	var before := other.position
	house.set(&"_since", 100.0)
	await get_tree().create_timer(1.2).timeout
	equal(other.position, before, "it moved while watched")
	game.player.pitch = 1.3
	await wait_until(func() -> bool: return other.position != before, 4.0, "it to move unseen")
	var glass := house.get_node(^"Station") as PropStation
	glass.use(game.player)
	for i: int in house.stops().size():
		house.call(&"_show_room", 1)
	glass.leave()


func test_tower_dial_and_workbench() -> void:
	var tower := await enter("ModelTower")
	var station := tower.get_node(^"Station") as PropStation
	station.use(game.player)
	equal(int(tower.get(&"level")), 80, "the dial starts here")
	tower.call(&"turn_to", 4)
	equal((tower.get(&"_title") as Label3D).text, Visited.UNKNOWN, "the name of a level before a visit")
	Facts.announce(&"floor_entered", "12")
	tower.call(&"turn_to", 12)
	equal((tower.get(&"_title") as Label3D).text, "Arcade", "the name of level 12")
	station.leave()
	equal(int(tower.get(&"level")), 80, "the light returns to this level")
	var bench := game.floors.floor_root.get_node(^"Generated/Props/ModelWorkbench")
	for i: int in 5:
		bench.call(&"_work_on", game.player)
	equal(PenthouseWorkbench.done(), 4, "the tiny chair is finished")
	await get_tree().create_timer(0.8).timeout # Its sounds end first.
