class_name B17Find
extends Prop
## A small thing to find in Malebolge: a demon's horn, a loose stone on the bridge over the pitch, or a
## flake of the monks' gilding.

@export_enum("horn", "stone", "flake") var what := "horn"

var used := false

var _thing: Node3D
var _use: Interactable


func _ready() -> void:
	match what:
		"horn":
			_thing = _show("horn", Color("#7d7060"), 0.25)
			_thing.scale = Vector3.ONE * 1.25
			_use = handle("Blow the horn", Vector3(0.75, 0.5, 0.5), Vector3(0, 0.12, 0), _blow)
		"stone":
			var block := part(_rock(), Vector3(0, 0.13, 0))
			var gray := B17Pit.of(self).stone(Color("#2c2c2f"), 0.0, Vector2(0.35, 0.2))
			gray.set_shader_parameter(&"roughness", 0.95)
			block.material_override = gray
			_thing = block
			_use = handle("Push the stone off", Vector3(0.6, 0.5, 0.6), Vector3(0, 0.15, 0), _push)
		"flake":
			FloorManager.when_complete(_hang)


## A broken block with flat faces, 0.4 m wide.
static func _rock() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.23
	ball.height = 0.36
	ball.radial_segments = 14
	ball.rings = 8
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var cuts: Array[Plane] = []
	for i: int in 11:
		cuts.append(Plane(Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized(), dice.randf_range(0.11, 0.17)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	tool.set_color(Color(0.8, 0.8, 0.8))
	for at: Vector3 in ball.get_faces():
		for cut: Plane in cuts:
			var over := cut.distance_to(at)
			if over > 0.0:
				at -= cut.normal * over
		tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


func _show(id: String, color: Color, gilt: float) -> MeshInstance3D:
	var mesh := part(B17Pit.thing(id), Vector3.ZERO)
	mesh.material_override = B17Pit.of(self).stone(color, gilt)
	return mesh


func _blow(_player: Player) -> void:
	_use.enabled = false
	sound("b17_horn", Vector3.UP, 4.0)
	var lift := create_tween()
	lift.tween_property(_thing, "position:y", 1.1, 0.5).set_trans(Tween.TRANS_SINE)
	lift.tween_callback(B17Pit.of(self).rouse)
	lift.tween_interval(2.6)
	lift.tween_property(_thing, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	lift.tween_interval(8.0)
	lift.tween_callback(func() -> void: _use.enabled = true)


## It rolls over the edge and falls into the pitch. Another comes loose later.
func _push(_player: Player) -> void:
	_use.enabled = false
	used = true
	sound("b17_scrape", Vector3.ZERO, -4.0)
	var away := Vector3(1.1, 0, 0)
	var deep := -17.2 - position.y
	var time := sqrt(2.0 * absf(deep) / 9.8)
	var falls := create_tween()
	falls.tween_property(_thing, "position", Vector3(0.55, 0.13, 0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	falls.parallel().tween_property(_thing, "rotation:z", -2.5, 0.6)
	falls.tween_method(func(t: float) -> void:
		_thing.position = Vector3(0.55 + away.x * t, 0.13 - 4.9 * t * t, 0)
		_thing.rotation.z = -2.5 - 5.0 * t, 0.0, time, time)
	falls.tween_callback(func() -> void:
		var there := position + basis * _thing.position
		B17Pit.of(self).strike_pitch(there)
		sound("b17_plunge", _thing.position, 2.0)
		_thing.visible = false)
	falls.tween_interval(20.0)
	falls.tween_callback(func() -> void:
		_thing.position = Vector3(0, 0.13, 0)
		_thing.rotation = Vector3.ZERO
		_thing.visible = true
		_use.enabled = true)


## Looks for the rock behind it, and lies on that.
func _hang() -> void:
	var from := global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from - global_basis.z * 6.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var at := Vector3(0, 0, -2.0)
	var way := Vector3.BACK
	if not hit.is_empty():
		at = to_local(hit.position)
		way = (global_basis.inverse() * (hit.normal as Vector3)).normalized()
	_thing = pivot(at + way * 0.03)
	_thing.basis = Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)
	var leaf := part(B17Pit.thing("flake"), Vector3.ZERO, _thing)
	leaf.material_override = B17Pit.of(self).stone(Color("#6a6d74"), 1.0)
	leaf.scale = Vector3.ONE * 1.3
	_use = handle("Pull off the gilding", Vector3(0.7, 0.8, 0.5), at + way * 0.1, _pull)


func _pull(_player: Player) -> void:
	used = true
	_use.enabled = false
	_use.collision_layer = 0
	sound("b17_leaf", _thing.position, -3.0)
	var leaf := _thing.get_child(0) as Node3D
	var ground := to_local(Vector3(0, global_position.y - 1.35, 0)).y
	var falls := create_tween()
	falls.tween_method(func(t: float) -> void:
		leaf.position = Vector3(0.35 * sin(t * 9.0) * t, lerpf(0.0, ground - _thing.position.y, t * t), 0.15 + 0.7 * t)
		leaf.rotation = Vector3(-1.4 * t, 0.8 * sin(t * 7.0), 1.2 * sin(t * 8.0) * (1.0 - t)), 0.0, 1.0, 2.6)
