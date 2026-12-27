class_name CathedralRoof
## What the cathedral's roof, attic and masons' lodge share: models, paints and small helpers.

const IRON := "#25272a r0.55 m0.7"
const STEEL := "#8b9298 r0.35 m0.85"
const BRASS := "#a8843f r0.32 m0.9"
const OAK := "cathedral_oak_loose"
const ASH := "#8a6a45 r0.7" ## Handles
const ROPE := "cathedral_roof_rope"
const STONE := "cathedral_carved_loose"
const MODELS := "res://art/models/cathedral/roof_%s.glb"


## The mesh of a model from tools/cathedral, such as "wheel".
static func mesh(name: String) -> Mesh:
	var scene := (load(MODELS % name) as PackedScene).instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		found.push_front(scene)
	var made := (found[0] as MeshInstance3D).mesh
	scene.free()
	return made


## One scan from a kit packed by tools/cathedral/roof_finds.py, such as "angel" from "saints". It stands on its origin.
static func scan(kit: String, name: String) -> Mesh:
	var scene := (load("res://art/models/cathedral_roof_%s/cathedral_roof_%s.gltf" % [kit, kit]) as PackedScene).instantiate()
	var made: Mesh = null
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		if node.name == name:
			made = (node as MeshInstance3D).mesh
	scene.free()
	return made


static func near(node: Node3D, reach: float) -> bool:
	var camera := node.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(node.global_position) < reach


## A bar between two points, for a rope that moves. Give it a mesh of `rope_mesh`.
static func stretch(rope: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var long := maxf(way.length(), 0.001)
	var up := way / long
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	rope.transform = Transform3D(Basis(side, up * long, side.cross(up)), from)


## One meter long, up from its foot.
static func rope_mesh(radius: float, material := ROPE) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3.UP]), radius, Blocks.material(material), 7)


## A thing to carry, from one mesh that stands on its origin.
static func held(id: StringName, title: String, body: Mesh, pose: Transform3D) -> Held:
	var made := Held.new(id, title, body.get_aabb().size.max(Vector3.ONE * 0.03))
	var node := MeshInstance3D.new()
	node.name = "Body"
	node.mesh = body
	made.add_child(node)
	made.pose = pose
	return made


static func mallet() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.016, 0.06), Vector2(0.012, 0.13), Vector2(0, 0.13)], Vector3.ZERO, ASH, Vector3.ZERO, 10)
	made.lathe([Vector2(0, 0.125), Vector2(0.036, 0.125), Vector2(0.05, 0.17), Vector2(0.054, 0.24), Vector2(0.046, 0.265), Vector2(0, 0.27)], Vector3.ZERO, "#7a5a3a r0.65", Vector3.ZERO, 16)
	return made.build()


## Lying along +Z with its edge at the origin. `kind` is 0 for a point, 1 for a flat, 2 for a rasp.
static func chisel(kind: int) -> Mesh:
	var made := BowlingAssembly.new()
	var turned := Vector3(90, 0, 0)
	if kind == 0:
		made.lathe([Vector2(0, 0), Vector2(0.006, 0.03), Vector2(0.0065, 0.17), Vector2(0.009, 0.175), Vector2(0.009, 0.185), Vector2(0, 0.187)], Vector3.ZERO, STEEL, turned, 8)
	elif kind == 1:
		made.prism(PackedVector2Array([Vector2(-0.016, 0), Vector2(0.016, 0), Vector2(0.0065, 0.05), Vector2(-0.0065, 0.05)]), 0.004, Vector3.ZERO, STEEL, turned)
		made.lathe([Vector2(0, 0.045), Vector2(0.0065, 0.045), Vector2(0.0065, 0.17), Vector2(0.009, 0.175), Vector2(0.009, 0.185), Vector2(0, 0.187)], Vector3.ZERO, STEEL, turned, 8)
	else:
		made.box(Vector3(0.024, 0.006, 0.13), Vector3(0, 0.002, 0.03), IRON)
		made.lathe([Vector2(0, 0.09), Vector2(0.01, 0.09), Vector2(0.014, 0.13), Vector2(0.01, 0.19), Vector2(0, 0.195)], Vector3.ZERO, ASH, turned, 10)
	return made.build()


## A puff of chips, thrown by `restart`.
static func chips(parent: Node3D, at: Vector3, way: Vector3, size := 0.007, count := 9, color := "#d8cdb4") -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = Vector3(size, size * 0.5, size * 0.8)
	bit.material = Blocks.material(color + " r0.95")
	made.mesh = bit
	made.position = at
	made.direction = way
	made.spread = 40.0
	made.amount = count
	made.lifetime = 0.6
	made.one_shot = true
	made.explosiveness = 0.95
	made.emitting = false
	made.initial_velocity_min = 0.4
	made.initial_velocity_max = 1.5
	made.angular_velocity_min = -400.0
	made.angular_velocity_max = 400.0
	made.gravity = Vector3(0, -7.0, 0)
	made.scale_amount_min = 0.4
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made
