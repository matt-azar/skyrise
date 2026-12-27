class_name CathedralRoof
## What the cathedral's roof, attic and masons' lodge share: models, paints and small helpers.

const IRON := "#25272a r0.55 m0.7"
const STEEL := "#8b9298 r0.35 m0.85"
const BRASS := "#a8843f r0.32 m0.9"
const OAK := "cathedral_oak_loose"
const ASH := "#8a6a45 r0.7" ## Handles
const ROPE := "cathedral_roof_rope"
const STONE := "cathedral_carved_loose"
const TOOLS := "res://art/models/cathedral_workshop/lodge.glb"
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
	return tool("mallet")


## Lying along +Z with its edge at the origin. `kind` is 0 for a point, 1 for a flat, 2 for a rasp, 3 for a claw.
static func chisel(kind: int) -> Mesh:
	return tool(["point", "flat", "rasp", "claw"][kind])


## One of the masons' tools from tools/cathedral/workshop_models.py.
static func tool(name: String) -> Mesh:
	var scene := (load(TOOLS) as PackedScene).instantiate()
	var made := (scene.find_child(name, true, false) as MeshInstance3D).mesh
	scene.free()
	return made


## A puff of chips, thrown by `restart`.
static func chips(parent: Node3D, at: Vector3, way: Vector3, size := 0.007, count := 9, color := "#d8cdb4") -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var scale := 1.0
	if color == "#d8cdb4": # Stone: a broken spall, 17 mm across.
		made.mesh = tool("chip")
		scale = size / 0.007
	else:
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
	made.scale_amount_min = 0.4 * scale
	made.scale_amount_max = scale
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made
