extends Node
## Looks a floor over for faults of layout, then quits. Use through scripts/survey.
## --survey=FOLDER says where to, on the floor of --level. Without a window it writes
## what stands where to faults.json and geometry.bin, for tools/survey.py. With one it
## takes a plan of each storey, and with --rooms also a picture from two corners of every room.

const LANE := 0.05 # The grid that a doorway is tried on.
const PLAN_CUT := 2.15 # Plans show what is below this height.
const SAMPLES := 300 # Points on the surface of each prop.
const SEEN := 1 << 19 # A layer for what hides other things.
const NEAR_WALL := 0.03

var _game: Game
var _space: PhysicsDirectSpaceState3D
var _walk: Node # Its way of finding where the player can get to is the test's own.
var _eye: SubViewport
var _faults: Array[Dictionary] = []
var _stairs: Array[Dictionary] = []
var _data: Dictionary


func _ready() -> void:
	_game = get_parent() as Game
	var folder := Args.value("survey")
	DirAccess.make_dir_recursive_absolute(folder)
	_game.hud.hide()
	_game.player.frozen = true
	_game.player.collision_layer = 0
	_game.player.set_process(false)
	while not _game.floors.is_complete:
		await get_tree().process_frame
	for i: int in 10:
		await get_tree().physics_frame
	get_tree().call_group(CctvRecorder.SPARING, &"all_drawn", true)
	await get_tree().process_frame
	var stop := Building.stop_at(_game.floors.level)
	_data = Building.read_json("res://data/floors/%s.json" % stop.floor)
	_space = _game.get_world_3d().direct_space_state
	_walk = (load("res://tests/test_building.gd") as GDScript).new() as Node
	_walk.set(&"game", _game)
	if DisplayServer.get_name() == "headless":
		_look_at_doors()
		for i: int in 3:
			await get_tree().physics_frame
		_look_at_openings()
		_look_at_stairs()
		_look_at_props()
		_write_geometry(folder)
		_write_solids(folder)
		_store(folder.path_join("faults.json"), JSON.stringify({"base": Building.elevation(_game.floors.base), "faults": _faults, "stairs": _stairs}, " "))
		await _ask_what_flickers(folder)
	else:
		await _take_pictures(folder)
	_walk.free()
	printerr("shots saved")
	_game.quit()


func _open_elevator() -> void:
	_game.elevator.open_doors()
	for i: int in 600: # In the finale it may be shut for good.
		if _game.elevator.is_open():
			return
		await get_tree().physics_frame


func _root() -> Node3D:
	return _game.floors.floor_root


func _store(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


## A place as the floor's data gives it: x, height over the lowest storey, z.
func _spot(at: Vector3) -> Array:
	return [snappedf(at.x, 0.01), snappedf(at.y - Building.elevation(_game.floors.base), 0.01), snappedf(at.z, 0.01)]


## The wall, room or prop of the floor that a node belongs to, such as "Props/Desk".
func _owner_of(node: Node) -> String:
	var path := String(_root().get_path_to(node)).trim_prefix("Generated/")
	return "/".join(path.split("/").slice(0, 2))


func _bodies_of(node: Node) -> Array[RID]:
	var out: Array[RID] = []
	for body: Node in [node] + node.find_children("*", "CollisionObject3D", true, false):
		if body is CollisionObject3D:
			out.append((body as CollisionObject3D).get_rid())
	return out


## Swings every door both ways, and leaves all of them open.
func _look_at_doors() -> void:
	for node: Node in _root().find_children("*", "Door", true, false):
		var door := node as Door
		var query := PhysicsShapeQueryParameters3D.new()
		var leaf := BoxShape3D.new()
		leaf.size = Vector3(door.width - 0.16, door.height - 0.16, 0.03)
		query.shape = leaf
		query.collision_mask = 1
		query.exclude = _bodies_of(door)
		var hinge := door.global_transform * Transform3D(Basis.IDENTITY, Vector3(-door.width / 2.0, 0, 0))
		for side: int in [-1, 1]:
			for step: int in range(10, 96, 5):
				var turned := hinge * Transform3D(Basis(Vector3.UP, side * deg_to_rad(step)), Vector3.ZERO)
				query.transform = turned * Transform3D(Basis.IDENTITY, Vector3(door.width / 2.0 + 0.02, door.height / 2.0 + 0.03, 0))
				var met := {}
				for hit: Dictionary in _space.intersect_shape(query, 8):
					if (hit.collider as Node) != door.get_parent():
						met[_owner_of(hit.collider)] = true
				if not met.is_empty():
					_faults.append({"what": "door", "door": String(_root().get_path_to(door)).trim_prefix("Generated/"), "at": _spot(door.global_position),
							"side": side, "degrees": step, "hits": met.keys()})
					break
		door.open(null, true)
		door.process_mode = Node.PROCESS_MODE_DISABLED


## Tries to walk through each doorway and gap of the walls.
func _look_at_openings() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _walk.call(&"_body")
	query.collision_mask = 1
	for node: Node in _root().find_children("*", "Door", true, false):
		query.exclude += _bodies_of(node)
	for wall: Dictionary in _data.walls:
		for opening: Dictionary in wall.get("openings", []):
			if opening.kind == "window" or opening.get("sill", 0.0) > 0.1 or opening.width < 0.7 or wall.get("bottom", 0.0) > 0.0 or String(opening.id).contains("elevator"):
				continue
			var body := _root().get_node_or_null("Generated/Walls/" + String(wall.id).to_pascal_case()) as Node3D
			if body == null:
				continue
			var middle := body.global_transform * Vector3(opening.at, 0, 0)
			var across := roundi(opening.width / 2.0 / LANE)
			var deep := roundi(0.9 / LANE)
			var free := {}
			var grounds: Dictionary[Vector3, float] = {}
			var in_way := {}
			for v: int in range(-deep, deep + 1):
				for u: int in range(-across, across + 1):
					var at := middle + body.global_basis * Vector3(u * LANE, 0, v * LANE)
					var ground: float = _walk.call(&"_ground", _space, at, grounds)
					if is_nan(ground):
						continue
					query.transform.origin = Vector3(at.x, ground + 0.95, at.z)
					var hits := _space.intersect_shape(query, 4)
					if hits.is_empty():
						free[Vector2i(u, v)] = true
					for hit: Dictionary in hits:
						in_way[_owner_of(hit.collider)] = in_way.get(_owner_of(hit.collider), 0) + 1
			var edge: Array[Vector2i] = []
			for u: int in range(-across, across + 1):
				if free.has(Vector2i(u, -deep)):
					edge.append(Vector2i(u, -deep))
			var seen := {}
			var through := false
			while not edge.is_empty() and not through:
				var here: Vector2i = edge.pop_back()
				through = here.y == deep
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if free.has(here + step) and not seen.has(here + step):
						seen[here + step] = true
						edge.append(here + step)
			if not through:
				in_way.erase("Walls/" + String(wall.id).to_pascal_case())
				_faults.append({"what": "doorway", "wall": wall.id, "opening": opening.id, "at": _spot(middle), "in_way": in_way})


## Measures how far somebody can walk straight on from the foot and from the head of each
## flight, up to 3 m, in three lanes. Less than about 1.2 m feels cramped.
func _look_at_stairs() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _walk.call(&"_body")
	query.collision_mask = 1
	for flight: Dictionary in _data.get("stairs", []):
		var foot := Transform3D(Basis(Vector3.UP, deg_to_rad(flight.get("yaw", 0.0))), Vector3(flight.at[0],
				Building.elevation(_game.floors.base) + Building.lift(_data.id, flight.get("storey", 0)) + flight.get("y", 0.0), flight.at[1]))
		for end: String in ["foot", "head"]:
			var way := 1.0 if end == "foot" else -1.0
			var start := Vector3.ZERO if end == "foot" else Vector3(0, flight.rise, -flight.run)
			var free: Array[float] = []
			var in_way := {}
			for lane: float in [-1.0, 0.0, 1.0]:
				var gone := Player.RADIUS + 0.03
				var height := (foot * start).y
				while gone < 3.0:
					var at := foot * (start + Vector3(lane * maxf(flight.width / 2.0 - Player.RADIUS - 0.12, 0.0), 0, way * gone))
					at.y = height
					var ground: float = _walk.call(&"_ground", _space, at, {} as Dictionary[Vector3, float])
					if is_nan(ground) or absf(ground - height) > 0.25:
						in_way["an edge or a step"] = true
						break
					height = ground
					query.transform.origin = Vector3(at.x, ground + 0.95, at.z)
					var hits := _space.intersect_shape(query, 4)
					if not hits.is_empty():
						for hit: Dictionary in hits:
							in_way[_owner_of(hit.collider)] = true
						break
					gone += 0.05
				free.append(snappedf(gone + Player.RADIUS, 0.01))
			_stairs.append({"flight": flight.id, "end": end, "at": _spot(foot * start), "width": flight.width, "free": free, "in_way": in_way.keys(),
					"steep": snappedf(rad_to_deg(atan2(flight.rise, flight.run)), 0.1)})


## Finds props that stand inside something, poke through a wall or hang in the air.
func _look_at_props() -> void:
	var walls: Array[Dictionary] = []
	for wall: Dictionary in _data.walls:
		var body := _root().get_node_or_null("Generated/Walls/" + String(wall.id).to_pascal_case()) as Node3D
		if body != null:
			walls.append({"body": body, "half": float(wall.get("thickness", 0.2)) / 2.0})
	seed(1)
	for prop: Node in _root().get_node(^"Generated/Props").get_children():
		var points := _points_on(prop)
		if points.is_empty():
			continue
		var exclude := _bodies_of(prop)
		var inside := {}
		var pokes := {}
		for at: Vector3 in points:
			var query := PhysicsPointQueryParameters3D.new()
			query.position = at
			query.collision_mask = 1
			query.exclude = exclude
			for hit: Dictionary in _space.intersect_point(query, 4):
				var whose := _owner_of(hit.collider)
				inside[whose] = inside.get(whose, 0) + 1
		for wall: Dictionary in walls:
			var whose := "Walls/" + String((wall.body as Node).name)
			if not inside.has(whose):
				continue
			var front := 0
			var back := 0
			var turn := (wall.body as Node3D).global_transform.affine_inverse()
			for at: Vector3 in points:
				var side := (turn * at).z
				front += 1 if side > wall.half + 0.015 else 0
				back += 1 if side < -wall.half - 0.015 else 0
			if mini(front, back) >= 3:
				pokes[whose] = [snappedf(float(front) / points.size(), 0.01), snappedf(float(back) / points.size(), 0.01)]
		var kind := (prop as Node).scene_file_path.get_file().get_basename()
		var said := {"prop": String(prop.name), "kind": kind, "at": _spot((prop as Node3D).global_position)}
		if not pokes.is_empty():
			_faults.append(said.merged({"what": "through_wall", "walls": pokes}))
		var deep := {}
		for whose: String in inside:
			var share := float(inside[whose]) / points.size()
			if share > (0.45 if whose.begins_with("Walls") else 0.3): # Less is a thing that leans or hangs there.
				deep[whose] = snappedf(share, 0.01)
		if not deep.is_empty():
			_faults.append(said.merged({"what": "inside", "of": deep}))
		_look_under(points, _feet_of(prop), exclude, said)


## Some of the lowest corners of what a prop shows.
func _feet_of(prop: Node) -> PackedVector3Array:
	var lowest := INF
	var out := PackedVector3Array()
	var parts := _meshes_in(prop)
	for part: Dictionary in parts:
		for at: Vector3 in part.corners:
			lowest = minf(lowest, at.y)
	for part: Dictionary in parts:
		for at: Vector3 in part.corners:
			if at.y < lowest + 0.02 and out.size() < 400:
				out.append(at)
	return out


func _look_under(points: PackedVector3Array, feet: PackedVector3Array, exclude: Array[RID], said: Dictionary) -> void:
	var around := AABB(points[0], Vector3.ZERO)
	var gap := INF
	for at: Vector3 in points:
		around = around.expand(at)
	for at: Vector3 in feet:
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.02, at + Vector3.DOWN * 3.0, 1, exclude)
		var hit := _space.intersect_ray(ray)
		if not hit.is_empty():
			gap = minf(gap, at.y - (hit.position as Vector3).y)
	if gap < 0.03 or gap > 1.5:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = around.size + Vector3.ONE * NEAR_WALL * 2.0
	query.shape = shape
	query.transform.origin = around.get_center()
	query.collision_mask = 1
	query.exclude = exclude
	var touches := {}
	for hit: Dictionary in _space.intersect_shape(query, 16):
		touches[_owner_of(hit.collider)] = true
	for whose: String in touches:
		if whose.begins_with("Walls") or whose.begins_with("Rooms"):
			return
	_faults.append(said.merged({"what": "hangs", "gap": snappedf(gap, 0.01), "size": [snappedf(around.size.x, 0.01), snappedf(around.size.y, 0.01), snappedf(around.size.z, 0.01)],
			"touches": touches.keys()}))


## Points spread evenly over all that a prop shows.
func _points_on(prop: Node) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for part: Dictionary in _meshes_in(prop):
		corners.append_array(part.corners)
	var sums := PackedFloat32Array()
	var sum := 0.0
	for i: int in range(0, corners.size(), 3):
		sum += (corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i]).length()
		sums.append(sum)
	var out := PackedVector3Array()
	if sum <= 0.0:
		return out
	for i: int in SAMPLES:
		var n := mini(sums.bsearch(sum * (i + 0.5) / SAMPLES), sums.size() - 1) * 3
		var a := randf()
		var b := randf()
		if a + b > 1.0:
			a = 1.0 - a
			b = 1.0 - b
		out.append(corners[n] + (corners[n + 1] - corners[n]) * a + (corners[n + 2] - corners[n]) * b)
	return out


## Every surface a node draws, as triangles in the world.
func _meshes_in(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var shown := node as MeshInstance3D
		if shown == null or shown.mesh == null or not shown.is_visible_in_tree() or shown.skeleton != NodePath() and shown.skin != null:
			continue
		var place := shown.global_transform
		for i: int in shown.mesh.get_surface_count():
			var arrays := Shapes.arrays_of(shown.mesh, i)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var corners := points
			if arrays[Mesh.ARRAY_INDEX] != null and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				corners = PackedVector3Array()
				for n: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
					corners.append(points[n])
			var material := shown.get_active_material(i)
			out.append({"node": shown, "surface": i, "corners": corners.slice(0, corners.size() / 3 * 3), "flipped": place.basis.determinant() < 0.0,
					"material": "" if material == null else (material.resource_path.get_file() if material.resource_path != "" else str(material.get_instance_id()))})
	return out


func _write_geometry(folder: String) -> void:
	var file := FileAccess.open(folder.path_join("geometry.bin"), FileAccess.WRITE)
	var list: Array = []
	for part: Dictionary in _meshes_in(_root()):
		var corners: PackedVector3Array = part.corners
		file.store_buffer(corners.to_byte_array())
		list.append([String(_root().get_path_to(part.node)).trim_prefix("Generated/"), part.material, corners.size() / 3, part.flipped])
	_store(folder.path_join("geometry.json"), JSON.stringify(list))


## What stops the player: the size and place of every upright box, and whose it is.
## tools/survey.py finds those that show nothing where they stand.
func _write_solids(folder: String) -> void:
	var list: Array = []
	for node: Node in _root().find_children("*", "CollisionShape3D", true, false):
		var solid := node as CollisionShape3D
		var body := solid.get_parent() as PhysicsBody3D
		if body == null or solid.disabled or body.collision_layer & 1 == 0 or solid.shape == null or not body.can_process() or solid.shape is ConcavePolygonShape3D:
			continue
		var around := solid.shape.get_debug_mesh().get_aabb()
		var place := solid.global_transform * Transform3D(Basis.from_scale(around.size), around.get_center())
		list.append([String(_root().get_path_to(solid)).trim_prefix("Generated/"),
				[place.basis.x, place.basis.y, place.basis.z, place.origin].map(func(v: Vector3) -> Array: return [v.x, v.y, v.z])])
	_store(folder.path_join("solids.json"), JSON.stringify(list))


## tools/survey.py finds surfaces in the same plane. Those that the player can see count.
func _ask_what_flickers(folder: String) -> void:
	var said: Array = []
	if OS.execute("python3", [ProjectSettings.globalize_path("res://tools/survey.py"), "planes", folder], said, true) != 0:
		printerr("survey: ", said)
		return
	await _open_elevator()
	var reached: Dictionary = _walk.call(&"_flood", Building.elevation(_game.floors.level), 400.0 if _data.get("underground", false) else 40.0)
	_store(folder.path_join("reached.json"), JSON.stringify(reached.values().map(_spot)))
	var eyes: Array[Vector3] = []
	for at: Vector3 in reached.values():
		eyes.append(at + Vector3.UP * 1.6)
	_make_all_solid()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var planes: Array = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("planes.json")))
	for fault: Dictionary in planes:
		var seen := 0
		for point: Array in fault.points:
			var at := Vector3(point[0], point[1], point[2])
			var normal := Vector3(fault.normal[0], fault.normal[1], fault.normal[2])
			var tried := 0
			var step := maxi(1, eyes.size() / 1500)
			for i: int in range(0, eyes.size(), step):
				var away := eyes[i] - at
				if away.length() > 9.0 or away.normalized().dot(normal) < 0.12:
					continue
				tried += 1
				if tried > 60:
					break
				var ray := PhysicsRayQueryParameters3D.create(eyes[i], at + normal * 0.002, SEEN)
				if _space.intersect_ray(ray).is_empty():
					seen += 1
					break
		fault["seen"] = seen
	_store(folder.path_join("planes.json"), JSON.stringify(planes, " "))


## Gives everything that can't be seen through a body of its exact shape, on a layer of its own.
func _make_all_solid() -> void:
	for part: Dictionary in _meshes_in(_root()) + _meshes_in(_game.elevator):
		var plain := (part.node as MeshInstance3D).get_active_material(part.surface) as BaseMaterial3D
		if plain != null and plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var faces := PackedVector3Array()
		var corners: PackedVector3Array = part.corners
		for i: int in range(0, corners.size(), 3): # A shape of nothing but slivers is an error.
			if (corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i]).length() > 0.00001:
				faces.append_array(corners.slice(i, i + 3))
		if faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var solid := CollisionShape3D.new()
		solid.shape = shape
		var body := StaticBody3D.new() # One each, as a single body can't hold so many.
		body.collision_layer = SEEN
		body.add_child(solid)
		_game.floors.add_child(body)
		body.global_transform = Transform3D.IDENTITY


func _take_pictures(folder: String) -> void:
	# The window stays small, and only what is kept is drawn large.
	_eye = SubViewport.new()
	_eye.size = Vector2i(800, 500)
	_eye.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.positional_shadow_atlas_size = 2048
	_eye.use_occlusion_culling = true
	var camera := Camera3D.new()
	_eye.add_child(camera)
	_game.floors.add_child(_eye)
	camera.make_current()
	if Args.has("rooms"):
		await _picture_rooms(folder, camera)
	_eye.size = Vector2i(2400, 1800)
	_eye.use_occlusion_culling = false
	await _picture_plans(folder, camera)
	_eye.queue_free()


func _keep(path: String) -> void:
	for i: int in 2:
		await get_tree().process_frame
	_eye.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_eye.get_texture().get_image().save_jpg(path, 0.88)


func _picture_plans(folder: String, camera: Camera3D) -> void:
	_eye.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_game.city_is_visible(false)
	_game.elevator.hide()
	var whole := Rect2(_data.rooms[0].rect[0], _data.rooms[0].rect[1], 0, 0)
	var storeys := {}
	for room: Dictionary in _data.rooms:
		whole = whole.expand(Vector2(room.rect[0], room.rect[1])).expand(Vector2(room.rect[2], room.rect[3]))
		storeys[int(room.get("storey", 0))] = true
	whole = whole.grow(0.3)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(whole.size.y, whole.size.x * _eye.size.y / _eye.size.x)
	camera.near = 0.01
	camera.far = 6.0
	camera.rotation = Vector3(-PI / 2.0, 0, 0)
	for storey: int in storeys:
		camera.global_position = Vector3(whole.get_center().x, Building.elevation(_game.floors.base) + Building.lift(_data.id, storey) + PLAN_CUT, whole.get_center().y)
		await _keep(folder.path_join("bare_%d.jpg" % storey))
		_store(folder.path_join("plan_%d.json" % storey), JSON.stringify([camera.global_position.x, camera.global_position.z, camera.size]))


func _picture_rooms(folder: String, camera: Camera3D) -> void:
	for node: Node in _root().find_children("*", "Door", true, false):
		(node as Door).open(null, true)
	await _open_elevator()
	var reached := (_walk.call(&"_flood", Building.elevation(_game.floors.level), 400.0 if _data.get("underground", false) else 40.0) as Dictionary).values()
	camera.near = 0.04
	camera.far = 6000.0
	camera.fov = 80.0
	for room: Dictionary in _data.rooms:
		var ends := _far_ends(room, reached)
		if ends.is_empty():
			print("survey: nobody can stand in ", room.id)
		for i: int in ends.size():
			var from := ends[i] + Vector3.UP * 1.67
			var to := ends[1 - i] + Vector3.UP * 0.9
			if Vector2(from.x - to.x, from.z - to.z).length() < 0.6:
				to = Vector3((room.rect[0] + room.rect[2]) / 2.0 + 0.1, from.y - 0.8, (room.rect[1] + room.rect[3]) / 2.0 + 0.1)
			camera.look_at_from_position(from, to)
			await _keep(folder.path_join("room_%s_%d.jpg" % [room.id, i + 1]))


## The two places the player can stand in that are nearest two corners of a room.
func _far_ends(room: Dictionary, reached: Array) -> Array[Vector3]:
	var ground := Building.elevation(_game.floors.base) + Building.lift(_data.id, room.get("storey", 0))
	var rect := Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).grow(-0.35)
	var ends: Array[Vector3] = []
	for corner: Vector2 in [rect.position, rect.end]:
		var best := Vector3.INF
		for at: Vector3 in reached:
			if absf(at.y - ground) < 1.5 and rect.has_point(Vector2(at.x, at.z)) \
					and Vector2(at.x, at.z).distance_squared_to(corner) < Vector2(best.x, best.z).distance_squared_to(corner):
				best = at
		if best.is_finite():
			ends.append(best)
	return ends
