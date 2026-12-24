class_name GymPoolGear
## The small things by the pool that can be carried, thrown in and fished out.

const BOARD_COLORS: Array[String] = [GymClub.COBALT, GymClub.WHITE, GymClub.SKY]


## A new thing to carry, by its id: kickboard, buoy, duck, ball, ring_buoy, towel, hook or dive_rings.
static func make(id: String, tint := 0) -> Held:
	match id:
		"kickboard":
			return kickboard(tint)
		"buoy":
			return buoy()
		"duck":
			return duck()
		"ball":
			return ball()
		"ring_buoy":
			return ring_buoy()
		"towel":
			return towel()
		"hook":
			return hook()
		"megaphone":
			return megaphone()
	return dive_rings()


static func _add(item: Node3D, mesh: Mesh, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	item.add_child(node)
	return node


static func _hoop(radius: float, thick: float, material: String, from := 0.0, to := TAU, steps := 24) -> ArrayMesh:
	var path := PackedVector3Array()
	for i: int in steps + 1:
		var angle := lerpf(from, to, float(i) / steps)
		path.append(Vector3(cos(angle) * radius, 0, sin(angle) * radius))
	return Shapes.tube(path, thick, Blocks.material(material), 10)


static func _throws(item: Held, speed: float) -> void:
	item.verb = "Throw"
	item.on_use = func(player: Player) -> void:
		GymPoolThings.throw(player, speed)
		Sounds.play(player, "gym_pool_towel", Vector3.ZERO, -16.0, 1.5)


static func kickboard(tint := 0) -> Held:
	var item := Held.new(&"kickboard", "Kickboard", Vector3(0.29, 0.034, 0.46))
	var outline := PackedVector2Array([Vector2(-0.14, -0.22), Vector2(0.14, -0.22), Vector2(0.145, 0.08)])
	for i: int in 9:
		var angle := PI * i / 8.0
		outline.append(Vector2(cos(angle) * 0.145, 0.09 + sin(angle) * 0.14))
	outline.append(Vector2(-0.145, 0.08))
	var color := BOARD_COLORS[tint % 3]
	_add(item, Shapes.prism(outline, 0.032, Blocks.material(color)), Vector3(0, 0.017, 0), Vector3(-90, 0, 0))
	_add(item, Blocks.box_mesh(Vector3(0.291, 0.0335, 0.05), GymClub.COBALT if color == GymClub.WHITE else GymClub.WHITE), Vector3(0, 0.017, 0.02))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.1, 0)), Vector3(0.16, -0.34, -0.55))
	item.data["density"] = 0.35
	item.mass = 0.4
	return item


static func buoy() -> Held:
	var item := Held.new(&"buoy", "Pull buoy", Vector3(0.26, 0.13, 0.2))
	for side: float in [-1.0, 1.0]:
		_add(item, Blocks.rounded_mesh(Vector3(0.115, 0.125, 0.2), 0.055, GymClub.WHITE), Vector3(side * 0.068, 0.065, 0))
	_add(item, Blocks.box_mesh(Vector3(0.05, 0.05, 0.12), GymClub.COBALT), Vector3(0, 0.065, 0))
	item.data["density"] = 0.3
	item.mass = 0.3
	return item


static func duck() -> Held:
	var item := Held.new(&"rubber_duck", "Rubber duck", Vector3(0.09, 0.105, 0.11))
	item.verb = "Squeeze"
	var yellow := Blocks.material("#f2c21e r0.35")
	_add(item, Shapes.sphere(Vector3(0.088, 0.066, 0.115), yellow), Vector3(0, 0.034, 0))
	_add(item, Shapes.sphere(Vector3(0.062, 0.06, 0.06), yellow), Vector3(0, 0.08, 0.022))
	_add(item, Shapes.sphere(Vector3(0.034, 0.03, 0.05), yellow), Vector3(0, 0.052, -0.05), Vector3(-35, 0, 0))
	_add(item, Shapes.sphere(Vector3(0.032, 0.012, 0.034), Blocks.material(GymClub.ORANGE), 12), Vector3(0, 0.074, 0.055))
	for side: float in [-1.0, 1.0]:
		_add(item, Shapes.sphere(Vector3.ONE * 0.0085, Blocks.material("#14161a r0.2"), 8), Vector3(side * 0.02, 0.09, 0.045))
		_add(item, Shapes.sphere(Vector3(0.012, 0.036, 0.062), yellow, 12), Vector3(side * 0.042, 0.04, -0.008))
	item.on_use = func(player: Player) -> void:
		Sounds.play(player, "gym_pool_quack", Vector3.ZERO, -6.0, randf_range(0.93, 1.1))
	item.data["density"] = 0.42
	item.mass = 0.12
	return item


static func ball() -> Held:
	var item := Held.new(&"polo_ball", "Water polo ball", Vector3(0.21, 0.21, 0.21))
	_add(item, Shapes.sphere(Vector3.ONE * 0.21, Blocks.material(GymClub.YELLOW)), Vector3(0, 0.105, 0))
	for turn: Vector3 in [Vector3.ZERO, Vector3(90, 0, 0), Vector3(0, 0, 90)]:
		_add(item, _hoop(0.1035, 0.0025, GymClub.INK), Vector3(0, 0.105, 0), turn)
	_throws(item, 8.0)
	item.data["density"] = 0.28
	item.mass = 0.42
	return item


static func ring_buoy() -> Held:
	var item := Held.new(&"ring_buoy", "Ring buoy", Vector3(0.7, 0.11, 0.7))
	for quarter: int in 4:
		var middle := quarter * PI / 2.0
		_add(item, _hoop(0.29, 0.055, GymClub.WHITE, middle + 0.2, middle + PI / 2.0 - 0.2, 10), Vector3(0, 0.055, 0))
		_add(item, _hoop(0.29, 0.057, GymClub.COBALT, middle - 0.2, middle + 0.2, 5), Vector3(0, 0.055, 0))
	_add(item, _hoop(0.355, 0.006, "#e8e2cf r0.9"), Vector3(0, 0.055, 0))
	item.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.3, -0.42, -0.75))
	_throws(item, 6.5)
	item.data["density"] = 0.25
	item.mass = 0.9
	return item


static func towel() -> Held:
	var item := Held.new(&"towel", "Towel", Vector3(0.3, 0.09, 0.32))
	for i: int in 3:
		_add(item, Blocks.rounded_mesh(Vector3(0.3, 0.032, 0.32), 0.014, "#f6f3ea r0.98"), Vector3(0, 0.016 + i * 0.028, 0))
	_add(item, Blocks.box_mesh(Vector3(0.302, 0.03, 0.035), GymClub.COBALT), Vector3(0, 0.072, 0.09))
	item.verb = "Dry off"
	item.on_use = func(player: Player) -> void:
		var pool := GymPool.of(player)
		Sounds.play(player, "gym_pool_towel", Vector3.ZERO, -6.0)
		if pool != null and pool.is_wet():
			pool.dry()
			Captions.say(player, "Dry. Warm, too.")
		else:
			Captions.say(player, "You are dry already. It is still a good towel.")
	item.data["density"] = 1.1
	item.mass = 0.5
	return item


## A long pole with a crook. It fetches whatever lies in the water ahead.
static func hook() -> Held:
	var item := Held.new(&"rescue_hook", "Rescue hook", Vector3(0.3, 0.05, 2.2))
	_add(item, Shapes.tube(PackedVector3Array([Vector3(0, 0.02, 1.1), Vector3(0, 0.02, -1.1)]), 0.016, Blocks.material(GymClub.YELLOW)))
	var crook := PackedVector3Array()
	for i: int in 13:
		var angle := PI * 1.35 * i / 12.0
		crook.append(Vector3(0.16 - cos(angle) * 0.16, 0.02, -1.1 - sin(angle) * 0.16))
	_add(item, Shapes.tube(crook, 0.012, Blocks.material("chrome")))
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.12, 0.08, 0)), Vector3(0.3, -0.36, -1.15))
	item.verb = "Reach"
	item.on_use = _reach
	item.data["density"] = 0.8
	item.mass = 1.4
	return item


static func _reach(player: Player) -> void:
	var pool := GymPool.of(player)
	if pool == null:
		return
	var ahead := -player.camera.global_basis.z
	var best: Hands.Dropped = null
	var closest := 0.72
	for body: Hands.Dropped in pool.things.bodies():
		var way := body.global_position - player.camera.global_position
		if way.length() < 7.0 and way.normalized().dot(ahead) > closest:
			closest = way.normalized().dot(ahead)
			best = body
	if best == null:
		Captions.say(player, "Nothing out there to reach.")
		return
	pool.ripple(pool.to_local(best.global_position), 0.4)
	pool.sound("gym_pool_wade", pool.to_local(best.global_position), -8.0)
	best.freeze = true
	var flat := Vector3(ahead.x, 0, ahead.z).normalized()
	var land := player.global_position + flat * 0.55 + Vector3.UP * 0.06
	var tween := best.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(best, ^"global_position", Vector3(land.x, best.global_position.y, land.z) + flat * 0.7, 1.1)
	tween.tween_property(best, ^"global_position", land + Vector3.UP * 0.15, 0.45)
	tween.tween_callback(best.set.bind(&"freeze", false))


static func megaphone() -> Held:
	var item := Held.new(&"megaphone", "Megaphone", Vector3(0.24, 0.26, 0.4))
	var horn: Array[Vector2] = [Vector2(0.035, -0.17), Vector2(0.045, 0.0), Vector2(0.12, 0.17), Vector2(0.125, 0.18), Vector2(0.115, 0.17), Vector2(0.035, 0.0)]
	_add(item, Shapes.lathe(PackedVector2Array(horn), Blocks.material(GymClub.WHITE)), Vector3(0, 0.14, 0), Vector3(-90, 0, 0))
	_add(item, Blocks.cylinder_mesh(Vector3(0.095, 0.05, 0.095), GymClub.COBALT), Vector3(0, 0.14, 0.17), Vector3(90, 0, 0))
	_add(item, Blocks.rounded_mesh(Vector3(0.035, 0.12, 0.05), 0.012, GymClub.INK), Vector3(0, 0.04, 0.03))
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.32, -0.45))
	item.verb = "Play back"
	item.data["line"] = 0
	item.on_use = func(player: Player) -> void:
		var pool := GymPool.of(player)
		if pool != null:
			pool.announce("megaphone_%d" % (int(item.data["line"]) % 6 + 1), player.camera.global_position)
		item.data["line"] = int(item.data["line"]) + 1
	return item


static func dive_rings() -> Held:
	var item := Held.new(&"dive_rings", "Dive rings", Vector3(0.18, 0.09, 0.18))
	for i: int in 5:
		_add(item, _hoop(0.078, 0.009, GymPoolDiveRing.COLORS[i], 0.0, TAU, 16), Vector3(0, 0.01 + i * 0.018, 0))
	item.verb = "Throw in"
	item.on_use = func(player: Player) -> void:
		var pool := GymPool.of(player)
		if pool != null:
			GymPoolDiveRing.scatter(pool, player)
	return item


static func one_ring(tint: String) -> Mesh:
	return _hoop(0.078, 0.009, tint, 0.0, TAU, 16)
