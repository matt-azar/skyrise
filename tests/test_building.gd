extends TestSuite
## Every stop, room and station can be reached on foot.

const CELL := 0.25
const STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## One part for each floor, named by its lowest level and its id: "04_aquarium".
func parts(_test: String) -> Array[String]:
	var made: Array[String] = []
	for stop: Dictionary in Building.stops():
		if int(stop.get("storey", 0)) == 0:
			made.append("%02d_%s" % [stop.level, stop.floor])
	return made


func test_every_stop_is_reachable(part: String) -> void:
	await start_game()
	var lowest := part.get_slice("_", 0).to_int()
	var stops := Building.stops().filter(func(stop: Dictionary) -> bool:
		return int(stop.level) - int(stop.get("storey", 0)) == lowest)
	check(not stops.is_empty(), "no stops for %s" % part)
	for stop: Dictionary in stops:
		var level := int(stop.level)
		if level != game.floors.level:
			await ride_to(level)
		equal(game.floors.level, level, "level after the ride")
		check(absf(game.player.global_position.y - Building.elevation(level)) < 0.1,
				"player is at the wrong height on level %d" % level)
		check(Facts.has("floor_entered:%d" % level), "no floor_entered for level %d" % level)
		equal(game.floors.get_child_count(), 1, "floors loaded at once")
		check(_doorway_is_clear(level), "nobody can leave the elevator on level %d" % level)
		var in_way := _in_the_way_of_the_call_button(level)
		check(in_way.is_empty(), "%s stands before the call button on level %d" % [in_way, level])
		if level == lowest:
			_check_baked_light(stop.floor)
			await _check_reachable(stop)


## Baked light finds its meshes by name, so a script that removes or renames one
## leaves it dark, and Godot warns about it.
func _check_baked_light(floor_id: String) -> void:
	var lightmap := game.floors.floor_root.get_parent().get_node_or_null(^"Lightmap") as LightmapGI
	if lightmap == null or lightmap.light_data == null:
		return
	for i: int in lightmap.light_data.get_user_count():
		var path := lightmap.light_data.get_user_path(i)
		check(lightmap.has_node(path), "%s: a script took away %s, which has baked light" % [floor_id, path])


func _doorway_is_clear(level: int) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body()
	query.collision_mask = 1
	query.transform.origin = Vector3(0, Building.elevation(level) + 0.95, 2.0)
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## What a player who stands before the elevator meets on the way to its call button.
func _in_the_way_of_the_call_button(level: int) -> String:
	var button := game.elevator.get_node(^"CallButton/Button") as Interactable
	var eye := Vector3(0.45, Building.elevation(level) + 1.6, 2.4)
	var query := PhysicsRayQueryParameters3D.create(eye, button.global_position, 1 | button.collision_layer, [game.player.get_rid()])
	query.collide_with_areas = true
	var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "nothing solid"
	return "" if hit.collider == button else String((hit.collider as Node).name)


## Every storey of the floor has to be in reach by its stairs.
func _check_reachable(stop: Dictionary) -> void:
	for node: Node in game.floors.floor_root.find_children("*", "Door", true, false):
		(node as Door).open(null, true)
	for node: Node in game.floors.floor_root.find_children("*", "StaticBody3D", true, false):
		if node is HotelSecretShelf:
			(node as HotelSecretShelf).restore(true) # A book beside it opens it.
	game.elevator.open_doors()
	await wait_until(game.elevator.is_open, 5.0, "the elevator doors")
	await physics_frames(2)
	var data := Building.read_json("res://data/floors/%s.json" % stop.floor)
	var reached := _flood(Building.elevation(int(stop.level)), 400.0 if data.get("underground", false) else 40.0)
	for room: Dictionary in data.rooms:
		var rect: Array = room.rect
		var ground := Building.elevation(game.floors.base) + Building.lift(data.id, room.get("storey", 0))
		var low: float = ground - (room.slope.drop if room.has("slope") else 0.0) - 0.3
		var inside := 0
		for at: Vector3 in reached.values():
			if at.x > rect[0] and at.x < rect[2] and at.z > rect[1] and at.z < rect[3] and at.y > low and at.y < ground + 0.3:
				inside += 1
		var area: float = (rect[2] - rect[0]) * (rect[3] - rect[1])
		for well: Dictionary in data.get("wells", []): # Nobody can walk where the floor is open.
			if int(room.get("storey", 0)) > int(well.from) and int(room.get("storey", 0)) <= int(well.to):
				var hole := Rect2(well.rect[0], well.rect[1], well.rect[2] - well.rect[0], well.rect[3] - well.rect[1])
				area -= hole.intersection(Rect2(rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1])).get_area()
		var share := inside * CELL * CELL / area
		check(share > 0.25, "%s: only %d%% of %s can be walked to" % [stop.floor, share * 100, room.id])
	var limits := Rect2(-20, -15, 40, 30)
	if data.get("underground", false): # With room for the stairs to the next section.
		for room: Dictionary in data.rooms:
			limits = limits.merge(Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).grow(9.0))
	for at: Vector3 in reached.values():
		if not limits.has_point(Vector2(at.x, at.z)):
			check(false, "%s: the player can get outside at %s" % [stop.floor, at])
			break
	for node: Node in game.floors.floor_root.find_children("*", "Area3D", true, false):
		if not node is ActivityStation or _is_outdoors(node):
			continue
		var at := (node as Node3D).global_position
		var facing := (node as Node3D).global_basis.z
		var near := false
		for spot: Vector3 in reached.values():
			var away := spot - at
			if away.y > 0.5 or away.y < -2.6:
				continue # Another storey.
			away.y = 0.0
			if away.length() < 1.5 and away.dot(facing) > 0.0:
				near = true
				break
		check(near, "%s: cannot get to %s" % [stop.floor, (node as ActivityStation).station_key()])


## Past the moon base's airlock, which this test doesn't work. test_moon goes to those.
func _is_outdoors(node: Node) -> bool:
	while node != null and not node.is_in_group(MoonBase.OUT_HERE):
		node = node.get_parent()
	return node != null


func _body() -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = Player.RADIUS
	shape.height = 1.6
	return shape


## Walks a grid from the elevator cab, up and down ramps and stairs, testing the
## player's size at each step. Returns where the feet can be.
func _flood(height: float, reach := 40.0) -> Dictionary[Vector3i, Vector3]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body()
	query.collision_mask = 1
	var space := game.get_world_3d().direct_space_state
	var start := Vector3(0, height, 0)
	var reached: Dictionary[Vector3i, Vector3] = {_cell(start): start}
	var edge: Array[Vector3] = [start]
	var blocked: Dictionary[Vector3, bool] = {} # Tried before from another side.
	var grounds: Dictionary[Vector3, float] = {}
	while not edge.is_empty():
		var from: Vector3 = edge.pop_back()
		for step: Vector2i in STEPS:
			var next := from + Vector3(step.x, 0, step.y) * CELL
			if reached.has(_cell(next)) or Vector2(next.x, next.z).length() > reach:
				continue
			var ground := _ground(space, next, grounds)
			var halfway := _ground(space, (from + next) / 2.0, grounds)
			# A slope passes through the middle. A step up onto something does not.
			if is_nan(ground) or is_nan(halfway) or absf(ground - from.y) > 0.24 \
					or absf(halfway - (ground + from.y) / 2.0) > 0.06:
				continue
			next.y = ground
			if reached.has(_cell(next)) or blocked.has(next):
				continue
			query.transform.origin = next + Vector3.UP * 0.95
			if space.intersect_shape(query, 1).is_empty():
				reached[_cell(next)] = next
				edge.append(next)
			else:
				blocked[next] = true
	return reached


## `known` keeps the answers, since every place is looked at from several sides.
func _ground(space: PhysicsDirectSpaceState3D, near: Vector3, known: Dictionary[Vector3, float]) -> float:
	if known.has(near):
		return known[near]
	var query := PhysicsRayQueryParameters3D.create(near + Vector3.UP * 0.4, near + Vector3.DOWN * 0.4, 1)
	var hit := space.intersect_ray(query)
	if hit.is_empty(): # A ray can pass exactly between two pieces of floor.
		query.from += Vector3(0.01, 0, 0.01)
		query.to += Vector3(0.01, 0, 0.01)
		hit = space.intersect_ray(query)
	known[near] = hit.position.y if not hit.is_empty() else NAN
	return known[near]


## Places above each other count as different ones.
func _cell(at: Vector3) -> Vector3i:
	return Vector3i(roundi(at.x / CELL), floori(at.y / 2.0 + 0.25), roundi(at.z / CELL))
