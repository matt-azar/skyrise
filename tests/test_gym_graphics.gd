extends TestSuite
## The club's painted walls, signs, posters and photographs.

const GENERATED := "res://game/props/generated/%s.tscn"


func _put(kind: String, values: Dictionary = {}) -> Node3D:
	var prop := (load(GENERATED % kind) as PackedScene).instantiate() as Node3D
	for key: String in values:
		prop.set(key, values[key])
	add_child(prop)
	return prop


func test_every_print_exists() -> void:
	var printed := GymPrint.table()
	for item: Dictionary in Building.read_json("res://data/floors/gym.json").props:
		if item.kind == "gym_graphics_print":
			check(printed.has(item.set.art), "%s shows %s, which is on no sheet" % [item.id, item.set.art])


func test_prints_can_be_read() -> void:
	await start_game()
	for id: String in GymPrint.table():
		if id.begins_with("#"):
			continue
		var sign := _put("gym_graphics_print", {"art": id, "look": true, "mount": "frame" if id == "swim" else "plate", "hangs": 0.3 if id == "lintel_pool" else 0.0})
		sign.global_position = Vector3(500, 100, 0)
		var station := sign.get_node(^"Station") as PropStation
		station.use(game.player)
		equal(game.player.station, station, id)
		await physics_frames(1)
		station.leave()
		await physics_frames(1)
		sign.queue_free()
	check(Facts.has("item_read:gym_graphics/mile"), "reading was not announced")


func test_paint_is_whole() -> void:
	var kinds: Dictionary = Building.read_json("res://data/props/gym_graphics.json").props
	for kind: String in kinds:
		for i: int in (kinds[kind].boxes as Array).size():
			var outline := PackedVector2Array()
			var whole := 0.0
			for point: Array in kinds[kind].boxes[i].get("points", []):
				outline.append(Vector2(point[0], point[1]))
			for j: int in outline.size():
				whole += outline[j].cross(outline[(j + 1) % outline.size()]) / 2.0
			var cut := 0.0
			var triangles := Geometry2D.triangulate_polygon(outline)
			for j: int in range(0, triangles.size(), 3):
				cut += absf((outline[triangles[j + 1]] - outline[triangles[j]]).cross(outline[triangles[j + 2]] - outline[triangles[j]])) / 2.0
			check(outline.is_empty() or absf(cut - absf(whole)) < absf(whole) * 0.02 + 0.0005, "%s, shape %d, was not cut out right: %.3f of %.3f" % [kind, i, cut, absf(whole)])


func test_one_more_runner_each_visit() -> void:
	var runner := _put("gym_graphics_runner_sky", {"comes": 3})
	check(not runner.visible, "there too early")
	var state: Variant = JSON.parse_string(JSON.stringify(runner.call(&"capture")))
	runner.queue_free()
	for visit: int in [2, 3, 4]:
		runner = _put("gym_graphics_runner_sky", {"comes": 3})
		runner.call(&"restore", state)
		equal(runner.visible, visit >= 3, "there on visit %d" % visit)
		state = JSON.parse_string(JSON.stringify(runner.call(&"capture")))
		runner.queue_free()
