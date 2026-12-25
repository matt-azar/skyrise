extends TestSuite
## Loose things get their light from a grid on Low and Medium.

const BOUNDS := AABB(Vector3(-6, 0, -5), Vector3(12, 4, 10))

var empty := {"bounds": BOUNDS, "bsp": PackedInt32Array()}


func test_every_place_finds_the_points_around_it() -> void:
	var found := LampLight.grid([], empty)
	var points: PackedVector3Array = found.points
	var tetrahedra: PackedInt32Array = found.tetrahedra
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i: int in 2000:
		var at := BOUNDS.position + Vector3(random.randf(), random.randf(), random.randf()) * BOUNDS.size
		var first := _leaf(found.bsp, at) * 4
		var corner := points[tetrahedra[first]]
		var sides := Basis(points[tetrahedra[first + 1]] - corner, points[tetrahedra[first + 2]] - corner, points[tetrahedra[first + 3]] - corner)
		var share := sides.inverse() * (at - corner)
		check(minf(share[share.min_axis_index()], 1.0 - share.x - share.y - share.z) > -0.001, "%s is outside what it finds" % at)


func test_the_grid_is_as_bright_as_the_lamp() -> void:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.5, 0)
	lamp.omni_range = 6.0
	lamp.omni_attenuation = 0.8
	lamp.light_energy = 2.0
	var found := LampLight.grid([lamp], empty)
	var at := 0
	for i: int in found.points.size():
		if found.points[i].distance_to(Vector3(1.4, 1, 1.4)) < found.points[at].distance_to(Vector3(1.4, 1, 1.4)):
			at = i
	var toward: Vector3 = lamp.position - found.points[at]
	var far := toward.length()
	var wanted := 2.0 * pow(1.0 - pow(far / 6.0, 4.0), 2.0) * pow(far, -0.8)
	# What the shader makes of the nine numbers for a surface that faces the lamp.
	var n := toward / far
	var c: PackedFloat64Array = [0.886227, 1.023327, 0.858086, 0.247708, 0.429043]
	var parts_of := [c[0], c[1] * n.y, c[1] * n.z, c[1] * n.x, c[2] * n.x * n.y, c[2] * n.y * n.z,
			c[3] * (3.0 * n.z * n.z - 1.0), c[2] * n.x * n.z, c[4] * (n.x * n.x - n.y * n.y)]
	var seen := 0.0
	for i: int in 9:
		seen += found.sh[at * 9 + i].r * parts_of[i]
	check(absf(seen / wanted - 1.0) < 0.1, "%f where the lamp gives %f" % [seen, wanted])
	lamp.free()


func test_lamps_come_and_go_with_the_graphics() -> void:
	await start_on(30)
	for level: int in [39, 28, 52, 74]: # A changed floor has no baked light until its next bake.
		if not game.floors.floor_root.find_children("*", "LightmapGI", true, false).is_empty():
			break
		await game.floors.load_floor(level)
	var lamps := LampLight.lamps_of(game.floors.floor_root)
	var layers := lamps.map(func(lamp: Light3D) -> int: return lamp.layers)
	var before := Settings.graphics
	Settings.set_graphics(2)
	check(lamps.any(func(lamp: Light3D) -> bool: return lamp.layers & 1 == 0 and lamp.layers != 0), "lamps on Low are not for reflections only")
	var made := MeshInstance3D.new()
	made.mesh = BoxMesh.new()
	game.floors.floor_root.add_child(made)
	await get_tree().process_frame
	await get_tree().process_frame
	equal(made.gi_mode, GeometryInstance3D.GI_MODE_DYNAMIC, "how something new is lit")
	Settings.set_graphics(1)
	equal(game.floors.floor_root.find_children("LampLight*", "LampLight", false, false).size(), 1, "how many work after another choice")
	Settings.set_graphics(0)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not game.floors.floor_root.has_node(^"LampLight"), "the grid stays on High")
	equal(lamps.map(func(lamp: Light3D) -> int: return lamp.layers), layers, "the lamps' layers on High again")
	Settings.set_graphics(before)


func _leaf(tree: PackedInt32Array, at: Vector3) -> int:
	var bytes := tree.to_byte_array()
	var node := 0
	while node >= 0:
		var place := node * 24
		var normal := Vector3(bytes.decode_float(place), bytes.decode_float(place + 4), bytes.decode_float(place + 8))
		node = bytes.decode_s32(place + (16 if normal.dot(at) > bytes.decode_float(place + 12) else 20))
	return -1 - node
