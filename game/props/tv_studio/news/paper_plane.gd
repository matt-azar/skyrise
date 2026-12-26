class_name PaperPlane
extends Node3D
## A paper airplane in flight. It trades height for speed, drifts a little, and
## becomes something to pick up again where it lands.

const GROUP := &"tv_paper_planes"
const BINS := &"tv_news_bins"
const SPEED := 5.2
const LONGEST := 12.0

var item: Held

var _velocity := Vector3.ZERO
var _bank := 0.0
var _curl := 0.0
var _age := 0.0
var _from := Vector3.ZERO


static func make() -> Held:
	var held := Held.new(&"paper_plane", "Paper airplane", Vector3(0.13, 0.04, 0.24))
	held.verb = "Throw"
	held.own_throw = true
	held.mass = 0.02
	held.pose = Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.18, -0.17, -0.42))
	held.add_child(_folded())
	held.add_to_group(GROUP)
	held.on_use = func(player: Player) -> void:
		var hands := Hands.of(player)
		var start := hands.global_transform
		var floors := FloorManager.containing(player.target) if player.target != null else null
		var home: Node = floors.floor_root if floors != null else _home(player)
		var flight := PaperPlane.new()
		flight.item = hands.give()
		home.add_child(flight)
		flight._launch(start, player.velocity)
	return held


static func _home(player: Player) -> Node:
	var floors := player.get_tree().root.find_children("*", "FloorManager", true, false)
	return (floors[0] as FloorManager).floor_root if not floors.is_empty() else player.get_parent()


static func _folded() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0, 0.03, -0.13)
	var tail := Vector3(0, 0.03, 0.11)
	var keel := Vector3(0, 0.0, 0.11)
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(side * 0.068, 0.043, 0.11)
		var fold := Vector3(side * 0.012, 0.034, 0.11)
		for corners: Array in [[nose, fold, tip], [nose, keel, fold], [nose, tail, keel]]:
			var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
			for corner: Vector3 in corners:
				tool.set_normal(normal if normal.y >= 0.0 else -normal)
				tool.add_vertex(corner)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("efe8d6")
	paper.roughness = 0.85
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.emission_enabled = true
	paper.emission = Color("efe8d6")
	paper.emission_energy_multiplier = 0.08
	tool.set_material(paper)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	return node


func _launch(eye: Transform3D, push: Vector3) -> void:
	add_child(item)
	item.transform = Transform3D.IDENTITY
	global_position = eye * Vector3(0.12, -0.1, -0.4)
	_from = global_position
	_velocity = -eye.basis.z * SPEED + Vector3.UP * 0.5 + push * 0.5
	_curl = randf_range(-0.35, 0.35)
	Sounds.play(self, "page", Vector3.ZERO, -16.0, 1.6)


func _physics_process(delta: float) -> void:
	_age += delta
	var speed := _velocity.length()
	# Wings hold it up as long as it is quick enough.
	_velocity += Vector3.DOWN * 9.8 * delta * clampf(1.06 - speed * speed / 27.0, 0.08, 1.0)
	_velocity -= _velocity * 0.12 * delta
	_velocity = _velocity.rotated(Vector3.UP, _curl * delta)
	_bank = lerpf(_bank, -_curl * 1.2, delta * 2.0)
	var next := global_position + _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next + _velocity.normalized() * 0.12, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() or _age > LONGEST:
		_land()
		return
	for bin: Node in get_tree().get_nodes_in_group(BINS):
		var top := (bin as Node3D).global_position + Vector3.UP * 0.35
		if Vector2(next.x - top.x, next.z - top.z).length() < 0.24 and next.y < top.y + 0.15 and next.y > top.y - 0.35:
			Sounds.play(bin as Node3D, "page", Vector3.UP * 0.3, -6.0, 0.8)
			Captions.say(self, "In the basket from %d feet." % roundi(_from.distance_to(top) * 3.28))
			queue_free()
			return
	global_position = next
	if speed > 0.1:
		look_at(next + _velocity)
		rotate_object_local(Vector3.FORWARD, _bank)


func _land() -> void:
	set_physics_process(false)
	var at := global_transform
	remove_child(item)
	var lying := Hands.Dropped.new(item)
	get_parent().add_child(lying)
	lying.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	lying.linear_velocity = _velocity * -0.08
	queue_free()
