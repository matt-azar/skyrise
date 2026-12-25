extends TestSuite
## The old posters, plates and photographs on the hospital's walls.

const LEVEL := 39


func test_hospital_prints_hang_once_and_unstretched() -> void:
	var names: Array[String] = []
	var sheets := Building.read_json("res://data/hospital/prints.json")
	for sheet: String in sheets:
		check(ResourceLoader.exists("res://art/textures/hospital_prints/%s.webp" % sheet), "no sheet called " + sheet)
		var pictures: Dictionary = sheets[sheet].pictures
		for id: String in pictures:
			names.append(id)
			var data: Dictionary = pictures[id]
			check(absf(float(data.size[0]) / data.size[1] - float(data.at[2]) / data.at[3]) < 0.015, id + " is stretched")
	var hung: Array[String] = []
	for prop: Dictionary in Building.read_json("res://data/floors/hospital.json").props:
		if prop.kind == "hospital_print":
			hung.append(prop.set.picture)
	names.sort()
	hung.sort()
	equal(hung, names, "pictures on the walls")
	# Each one says where it came from and that it may be here.
	var assets := FileAccess.get_file_as_string("res://docs/assets.csv")
	for id: String in names:
		check(assets.contains(".webp (%s)" % id), id + " is missing from docs/assets.csv")


func test_hospital_prints_are_on_walls_with_nothing_over_them() -> void:
	await _enter()
	var space := game.get_world_3d().direct_space_state
	for made: Node3D in _all():
		var station := made.get_node(^"Station") as PropStation
		var box := (station.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D)
		var size := (box.shape as BoxShape3D).size
		var out := made.global_basis.z
		for across: float in [-0.46, 0.0, 0.46]:
			for up: float in [-0.46, 0.0, 0.46]:
				var at := box.global_position + made.global_basis.x * size.x * across + Vector3.UP * size.y * up
				at += out * (0.02 - out.dot(at - made.global_position))
				var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - out * 0.1, 1))
				check(not wall.is_empty() and absf((wall.position as Vector3).distance_to(at) - 0.02) < 0.012, "%s isn't flat on a wall" % made.name)
				var ray := PhysicsRayQueryParameters3D.create(at + out * 0.9, at + out * 0.03)
				ray.collide_with_areas = true
				ray.hit_from_inside = true
				ray.exclude = [game.player.get_rid(), station.get_rid()]
				var front := space.intersect_ray(ray)
				if not front.is_empty():
					var thing := front.collider as Node
					check(not str(thing.get_path()).contains("/Props/") and not thing is Interactable, "%s is behind %s" % [made.name, thing.get_path()])


func test_hospital_prints_can_be_looked_at() -> void:
	await _enter()
	for id: String in ["PrintsElephant", "PrintsApothecary", "PrintsPetShow"]:
		var station := game.floors.floor_root.find_child(id, true, false).get_node(^"Station") as PropStation
		station.use(game.player)
		equal(game.player.station, station, "station in use")
		await press(&"leave")
		equal(game.player.station, null, "station after leaving")


func _enter() -> void:
	await start_game()
	_keep(LEVEL)
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await settle()


func _all() -> Array[Node]:
	return game.floors.floor_root.find_children("Prints*", "Prop", true, false)
