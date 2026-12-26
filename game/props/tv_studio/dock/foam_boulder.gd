extends Prop
## A boulder that weighs nothing. Pick it up, and throw it.

@export var size := 0.5


func _ready() -> void:
	add_child(_rock(size))
	handle("Lift the boulder", Vector3.ONE * size, Vector3(0, size * 0.45, 0), func(player: Player) -> void:
		var held := Held.new(&"foam_boulder", "Boulder", Vector3(size, size * 0.8, size) * 0.9)
		held.add_child(_rock(size))
		held.pose = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.25 - size * 0.62, -0.55 - size * 0.5))
		held.mass = 0.4
		held.verb = "Throw"
		held.own_throw = true
		held.made_of = &"soft"
		held.on_use = func(by: Player) -> void: _throw(by)
		Hands.of(player).take(held)
		if not Facts.has("tv.boulder"):
			Facts.put("tv.boulder")
			Captions.say(player, "Painted foam.")
		queue_free()).name = "Lift"


static func _throw(by: Player) -> void:
	var rock := Hands.of(by).put_down()
	if rock == null:
		return
	rock.gravity_scale = 0.75
	rock.linear_velocity = -by.camera.global_basis.z * 6.5 + Vector3.UP * 2.2
	rock.angular_velocity = by.camera.global_basis.x * -3.0
	rock.physics_material_override = PhysicsMaterial.new()
	rock.physics_material_override.bounce = 0.45
	rock.contact_monitor = true
	rock.max_contacts_reported = 2
	rock.body_entered.connect(func(_hit: Node) -> void:
		if rock.linear_velocity.length() > 0.8:
			Sounds.play(rock, "tv_attic_foam", Vector3.ZERO, -4.0, randf_range(0.6, 0.75)))
	Sounds.play(by.camera, "tv_attic_curtain", Vector3(0, 0, -0.5), -14.0, 2.0)


## A round stone, knocked about, with one chipped corner showing yellow foam.
static func _rock(wide: float) -> Node3D:
	var root := Node3D.new()
	var bumps := FastNoiseLite.new()
	bumps.seed = 11
	bumps.frequency = 1.1
	var arrays := Shapes.arrays_of(Shapes.sphere(Vector3.ONE, null, 14), 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tools: Array[SurfaceTool] = []
	for paint: String in ["#77757a r0.95", "#d8b85a r1"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(paint))
		tools.append(tool)
	for i: int in range(0, points.size(), 3):
		var corners: Array[Vector3] = []
		for j: int in 3:
			var point := points[i + j]
			var dent := 1.0 + bumps.get_noise_3dv(point * 1.3) * 0.5
			point = (point * dent * Vector3(1.0, 0.84, 0.95)).clamp(Vector3(-0.52, -0.36, -0.52), Vector3(0.52, 0.5, 0.52))
			corners.append((point + Vector3(0, 0.36, 0)) * wide)
		var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		if normal.is_zero_approx():
			continue
		var middle := (corners[0] + corners[1] + corners[2]) / 3.0 / wide
		var tool := tools[1 if middle.distance_to(Vector3(0.3, 0.62, 0.3)) < 0.15 else 0]
		for corner: Vector3 in corners:
			tool.set_normal(normal)
			tool.add_vertex(corner)
	for tool: SurfaceTool in tools:
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(node)
	return root
