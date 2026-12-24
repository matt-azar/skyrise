extends Prop
## A wire bin of playground balls. They can be thrown indoors. Nobody is here
## to say otherwise.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const TINTS: Array[String] = ["#d8443c", "#f0b040", "#1f8a86", "#d86c9c", "#3a5fb0", "#5aa860"]

var _next := 0


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	for n: int in 26:
		var layer := n / 8
		var ring := 0.26 if n % 8 < 6 else 0.06
		var angle := n * TAU / 6.0 + layer * 0.5
		_marked(kit, 0.21, Transform3D(Basis.from_euler(Vector3(n, n * 2, n * 3)), Vector3(sin(angle) * ring, 0.2 + layer * 0.19, cos(angle) * ring)), n)
	part(kit.mesh(0.3), Vector3.ZERO)
	handle("Take a ball", Vector3(0.86, 0.95, 0.86), Vector3(0, 0.5, 0), func(player: Player) -> void:
		_next += 1
		sound("mall_toys_drum", Vector3(0, 0.8, 0), -20.0, 2.2)
		Hands.of(player).take(_ball(_next)))


static func _marked(kit: Kit, size: float, place: Transform3D, n: int) -> void:
	kit.ball(Vector3.ONE * size, place, TINTS[n % 6], 14)
	kit.lathe([Vector2(0.499, -0.07) * size, Vector2(0.507, 0) * size, Vector2(0.499, 0.07) * size], place, "#fbf6ea")


func _ball(n: int) -> Held:
	var item := Held.new(&"play_ball", "Playground ball", Vector3(0.2, 0.2, 0.2))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.4, 0, 0.5)), Vector3(0.2, -0.35, -0.55))
	var kit := Kit.new()
	_marked(kit, 0.21, Kit.at(0, 0.105, 0), n)
	part(kit.mesh(0.3), Vector3.ZERO, item).visibility_range_end = 0.0
	item.verb = "Throw"
	item.on_use = func(player: Player) -> void:
		var thrown := Hands.of(player).put_down()
		if thrown == null:
			return
		for old: Node in thrown.get_children(): # A ball should roll like one.
			if old is CollisionShape3D:
				old.queue_free()
		var shape := CollisionShape3D.new()
		var round_shape := SphereShape3D.new()
		round_shape.radius = 0.105
		shape.shape = round_shape
		shape.position.y = 0.105
		thrown.add_child(shape)
		var bounce := PhysicsMaterial.new()
		bounce.bounce = 0.78
		bounce.friction = 0.6
		thrown.physics_material_override = bounce
		thrown.linear_damp = 0.05
		thrown.angular_damp = 0.4
		thrown.linear_velocity = -player.camera.global_basis.z * 7.0 + Vector3.UP * 1.5
		thrown.contact_monitor = true
		thrown.max_contacts_reported = 1
		thrown.body_entered.connect(func(_what: Node) -> void:
			var hard := thrown.linear_velocity.length()
			if hard > 0.7:
				Sounds.play(thrown, "mall_toys_drum", Vector3.ZERO, clampf(-30.0 + hard * 4.0, -30.0, -6.0), 1.5))
	return item
