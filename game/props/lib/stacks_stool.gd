class_name LibStacksStool
extends Prop
## A round library stool to stand on. A kick sends it along the floor.

const TOP := 0.43

var _busy := false


func _ready() -> void:
	remember()
	var iron := "lib_iron_loose"
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0.2, 0.012), Vector2(0.2, 0.03), Vector2(0.185, 0.05), Vector2(0.17, 0.2), Vector2(0.168, 0.21), Vector2(0.125, 0.212)], iron, 22), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.13, 0.21), Vector2(0.12, 0.39), Vector2(0.15, 0.4), Vector2(0.155, 0.41), Vector2(0.15, TOP), Vector2(0, TOP)], iron, 22), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.135, 0), Vector2(0.135, 0.004), Vector2(0, 0.004)], "#8a6a48 r0.95", 22), Vector3(0, TOP, 0)],
		[Ironwork.spun([Vector2(0.203, 0), Vector2(0.206, 0.012), Vector2(0.203, 0.024), Vector2(0.18, 0.024)], "#22282a r0.95", 22), Vector3(0, 0.004, 0)],
	], "lib_stacks_stool"), Vector3.ZERO)
	handle("Stand on the stool", Vector3(0.34, 0.16, 0.34), Vector3(0, 0.38, 0), climb)
	handle("Kick the stool along", Vector3(0.42, 0.26, 0.42), Vector3(0, 0.14, 0), kick)


func capture() -> Variant:
	return [position.x, position.z]


func restore(state: Variant) -> void:
	var at := state as Array
	position.x = float(at[0])
	position.z = float(at[1])


func climb(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("lib_stacks_kick", Vector3(0, 0.2, 0), -14.0, 1.3)
	var from := player.global_position
	var to := to_global(Vector3(0, TOP + 0.015, 0))
	var done := 0.0
	while done < 1.0 and is_inside_tree(): # Up first, then onto it.
		done = minf(done + get_physics_process_delta_time() / 0.35, 1.0)
		var rise := smoothstep(0.0, 0.7, done)
		var over := smoothstep(0.35, 1.0, done)
		var want := Vector3(lerpf(from.x, to.x, over), lerpf(from.y, to.y, rise), lerpf(from.z, to.z, over))
		player.velocity = Vector3.ZERO
		player.carry(want - player.global_position)
		await get_tree().physics_frame
	_busy = false


func kick(player: Player) -> void:
	if _busy:
		return
	var way := global_position - player.global_position
	way.y = 0.0
	way = way.normalized()
	var space := get_world_3d().direct_space_state
	var far := 1.1
	for side: float in [-0.17, 0.0, 0.17]:
		var from := global_position + Vector3.UP * 0.2 + way.cross(Vector3.UP) * side
		var query := PhysicsRayQueryParameters3D.create(from, from + way * (far + 0.25), 1, [get_rid(), player.get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			far = minf(far, from.distance_to(hit.position) - 0.26)
	if far < 0.06:
		sound("lib_stacks_kick", Vector3.ZERO, -8.0, 1.2)
		return
	_busy = true
	sound("lib_stacks_kick", Vector3.ZERO, -6.0, randf_range(0.95, 1.05))
	var goal := global_position + way * far
	var roll := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.tween_property(self, "global_position", goal, 0.35 + far * 0.45)
	await roll.finished
	_busy = false
