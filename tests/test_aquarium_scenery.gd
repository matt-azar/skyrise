extends TestSuite
## What stands in the aquarium's tanks, and the tunnel through one of them.


func test_aquarium_scenery_fits() -> void:
	for id: String in Sculptor.NAMES:
		var facts: Dictionary = SeaLife.tanks()[id]
		var water := SeaLife.box(facts).grow(0.03)
		var mesh := load(Sculptor.FOLDER + id + ".res") as ArrayMesh
		if mesh == null:
			check(false, id + " is missing: run scripts/scenery")
			continue
		check(water.encloses(mesh.get_aabb()), "%s reaches outside its tank: %s in %s" % [id, mesh.get_aabb(), water])
		for hollow: Dictionary in facts.get("hollows", []):
			var dry := SeaLife.box(hollow).grow(-0.02)
			for surface: int in mesh.get_surface_count():
				var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for point: Vector3 in points:
					if dry.has_point(point):
						check(false, "%s: %s reaches into the tunnel at %s" % [id, mesh.surface_get_name(surface), point])
						break


func test_aquarium_scenery_draws_little() -> void:
	for id: String in SeaLife.tanks():
		var tank := Tank.new()
		tank.tank_id = id
		add_child(tank)
		await get_tree().process_frame
		var draws := 0
		for node: Node in tank.find_children("*", "MeshInstance3D", true, false):
			draws += (node as MeshInstance3D).mesh.get_surface_count()
		check(draws <= (18 if id == "den" else 14), # Prospera is in there too.
				 "%s has %d things to draw" % [id, draws])
		check(id == "well" or draws >= 5, "%s is empty" % id)
		tank.queue_free()


func test_aquarium_scenery_tunnel_can_be_walked() -> void:
	var tunnel := (load("res://game/props/generated/aq_tunnel.tscn") as PackedScene).instantiate() as Node3D
	add_child(tunnel)
	await physics_frames(2)
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	var space := tunnel.get_world_3d().direct_space_state
	for z: float in [-0.7, 0.0, 0.7]:
		for step: int in 33:
			query.transform.origin = Vector3(-8.0 + step * 0.5, 0.95, z)
			check(space.intersect_shape(query).is_empty(), "the tunnel is blocked at %s" % query.transform.origin)
	for z: float in [-1.0, 1.0]:
		query.transform.origin = Vector3(1.0, 0.95, z)
		check(not space.intersect_shape(query).is_empty(), "nothing holds you in at %s" % z)
	tunnel.queue_free()
