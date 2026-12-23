extends TestSuite
## Every stop, room and station can be reached on foot.

const CELL := 0.25
const STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


func test_every_stop_loads_and_is_reachable() -> void:
	await start_game()
	for stop: Dictionary in Building.stops():
		var level := int(stop.level)
		if level != game.floors.level:
			await ride_to(level)
		equal(game.floors.level, level, "level after the ride")
		check(absf(game.player.global_position.y - Building.elevation(level)) < 0.1,
				"player is at the wrong height on level %d" % level)
		check(Facts.has("floor_entered:%d" % level), "no floor_entered for level %d" % level)
		equal(game.floors.get_child_count(), 1, "floors loaded at once")
		await _check_reachable(stop)


func _check_reachable(stop: Dictionary) -> void:
	for node: Node in game.floors.floor_root.find_children("*", "Door", true, false):
		(node as Door).open(null, true)
	game.elevator.open_doors()
	await wait_until(game.elevator.is_open, 5.0, "the elevator doors")
	await physics_frames(2)
	var data := Building.read_json("res://data/floors/%s.json" % stop.floor)
	var reached := _flood(Building.elevation(int(stop.level)), data.rooms)
	for room: Dictionary in data.rooms:
		var rect: Array = room.rect
		var inside := 0
		for cell: Vector2i in reached:
			var at := Vector2(cell) * CELL
			if at.x > rect[0] and at.x < rect[2] and at.y > rect[1] and at.y < rect[3]:
				inside += 1
		var area: float = (rect[2] - rect[0]) * (rect[3] - rect[1])
		var share := inside * CELL * CELL / area
		check(share > 0.25, "%s: only %d%% of %s can be walked to" % [stop.floor, share * 100, room.id])
	for cell: Vector2i in reached:
		if absf(cell.x * CELL) > 20.0 or absf(cell.y * CELL) > 15.0:
			check(false, "%s: the player can get outside at %s" % [stop.floor, Vector2(cell) * CELL])
			break
	for node: Node in game.floors.floor_root.find_children("*", "Area3D", true, false):
		if not node is ActivityStation:
			continue
		var at := (node as Node3D).global_position
		var facing := (node as Node3D).global_basis.z
		var near := false
		for cell: Vector2i in reached:
			var away := Vector3(cell.x * CELL - at.x, 0, cell.y * CELL - at.z)
			if away.length() < 1.5 and away.dot(facing) > 0.0:
				near = true
				break
		check(near, "%s: cannot get to %s" % [stop.floor, (node as ActivityStation).station_key()])


## Walks a grid from the elevator cab, testing the player's size at each step.
func _flood(height: float, rooms: Array) -> Dictionary[Vector2i, bool]:
	var shape := CylinderShape3D.new()
	shape.radius = Player.RADIUS
	shape.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := game.get_world_3d().direct_space_state
	var reached: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var edge: Array[Vector2i] = [Vector2i.ZERO]
	while not edge.is_empty():
		var cell: Vector2i = edge.pop_back()
		for step: Vector2i in STEPS:
			var next := cell + step
			if reached.has(next) or next.length() * CELL > 40.0:
				continue
			var at := Vector2(next) * CELL
			query.transform.origin = Vector3(at.x, height + FloorGenerator.ground_at(rooms, at) + 0.95, at.y)
			if space.intersect_shape(query, 1).is_empty():
				reached[next] = true
				edge.append(next)
	return reached
