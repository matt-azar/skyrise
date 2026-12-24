extends Prop
## An acoustic screen on casters. It rolls away from whoever pushes it.

const PUSH := 0.7
const SIZE := Vector3(1.24, 1.5, 0.44)

var _home := Vector3.ZERO
var _moving: Tween


func _ready() -> void:
	remember()
	_home = position
	for side: float in [-1.0, 1.0]:
		handle("Push the screen", Vector3(1.2, 1.3, 0.06), Vector3(0, 0.85, side * 0.07), _push)


func capture() -> Variant:
	var moved := position - _home
	return [moved.x, moved.z]


func restore(state: Variant) -> void:
	position = _home + Vector3(float(state[0]), 0, float(state[1]))


func _push(player: Player) -> void:
	if _moving != null and _moving.is_running():
		return
	var side := signf(to_local(player.global_position).z)
	var way := (global_basis * Vector3(0, 0, -side)).normalized()
	var far := _room_ahead(way, player)
	if far < 0.05:
		sound("radio_tape_clunk", Vector3(0, 0.1, 0), -14.0, 0.6)
		return
	sound("radio_curtain", Vector3(0, 0.1, 0), -12.0, 0.7)
	_moving = create_tween().set_trans(Tween.TRANS_SINE)
	_moving.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_moving.tween_property(self, "global_position", global_position + way * far, 0.35 + far * 0.6)


## How far it can roll before it meets something.
func _room_ahead(way: Vector3, player: Player) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	query.shape = shape
	query.transform = Transform3D(global_basis.orthonormalized(), global_position + Vector3.UP * (SIZE.y / 2.0 + 0.06))
	query.motion = way * PUSH
	query.collision_mask = 1
	query.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.cast_motion(query)[0] * PUSH
