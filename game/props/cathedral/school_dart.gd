class_name CathedralSchoolDart
extends Node3D
## A paper dart folded from an old service sheet. Thrown, it glides until it meets
## something, and can be picked up where it lies.

const MOST := 8
const GROUP := &"cathedral_school_darts"
const LASTS := 14.0

var velocity := Vector3.ZERO

var _time := 0.0
var _turn := 0.0


## One to hold. F throws it.
static func make() -> Held:
	var held := Held.new(&"paper_dart", "Paper dart", Vector3(0.1, 0.04, 0.24))
	held.verb = "Throw"
	held.own_throw = true
	var dart := MeshInstance3D.new()
	dart.mesh = shape()
	held.add_child(dart)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.12, 0)), Vector3(0.17, -0.14, -0.42))
	held.mass = 0.02
	held.on_use = func(player: Player) -> void:
		var from := player.camera.global_transform
		Hands.of(player).discard()
		var thrown := CathedralSchoolDart.new()
		thrown.velocity = -from.basis.z * 5.2 + player.velocity * 0.5
		var floors := FloorManager.containing(player)
		var home: Node = floors.floor_root if floors != null else player.get_parent()
		home.add_child(thrown)
		thrown.global_position = from * Vector3(0.12, -0.08, -0.4)
	return held


static func shape() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("e6dcc2")
	paper.roughness = 0.95
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paper)
	var nose := Vector3(0, 0.0, -0.12)
	for side: float in [-1.0, 1.0]:
		for corner: Vector3 in [nose, Vector3(side * 0.055, 0.008, 0.11), Vector3(side * 0.006, 0, 0.11), nose, Vector3(side * 0.006, 0, 0.11), Vector3(0, -0.035, 0.10)]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _ready() -> void:
	add_to_group(GROUP)
	var all := get_tree().get_nodes_in_group(GROUP)
	if all.size() > MOST:
		all[0].queue_free()
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape()
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(mesh)
	_turn = randf_range(-0.35, 0.35)
	Sounds.play(self, "cathedral_school_dart", Vector3.ZERO, -8.0)


func _physics_process(delta: float) -> void:
	_time += delta
	# A dart trades height for speed, so that it noses up, slows, and dips again.
	var speed := velocity.length()
	velocity.y -= 9.8 * delta * (1.0 - clampf(speed * speed / 16.0, 0.0, 0.93))
	velocity = velocity.rotated(Vector3.UP, _turn * delta)
	velocity *= 1.0 - 0.16 * delta
	var to := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, to + velocity.normalized() * 0.1, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.6:
		_land((hit.position as Vector3) + Vector3.UP * 0.036)
		return
	if not hit.is_empty(): # Off a wall it only flutters down.
		velocity = velocity.bounce(hit.normal) * 0.25
		to = global_position
	global_position = to
	var flat := velocity if velocity.length() > 0.05 else Vector3.DOWN * 0.1 + Vector3.FORWARD
	if absf(flat.normalized().y) < 0.99:
		look_at(global_position + flat)
	rotate_object_local(Vector3.BACK, _turn * 0.9 + sin(_time * 2.6) * 0.08)
	if _time > LASTS:
		set_physics_process(false)


func _land(at: Vector3) -> void:
	set_physics_process(false)
	global_position = at
	rotation = Vector3(0, rotation.y, 0)
	var use := Interactable.new()
	use.prompt = "Pick up the dart"
	add_child(use)
	Blocks.add_shape(use, "Shape", Vector3(0.22, 0.16, 0.3), Vector3.ZERO)
	use.used.connect(func(player: Player) -> void:
		Hands.of(player).take(make())
		queue_free())
