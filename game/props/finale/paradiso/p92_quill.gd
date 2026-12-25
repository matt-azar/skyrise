class_name P92Quill
extends Node3D
## The swan's quill in the well. It goes to where the player writes, and home again.

const LEAN := Vector3(0.16, 0.5, -0.74)
const WRITING := Vector3(0.30, 0.35, -0.72)

var _home := Vector3.ZERO
var _to := Vector3.ZERO
var _turn := LEAN
var _writing := false
var _stroke := 0.0
var _time := 0.0


func set_up(book: P92Book) -> void:
	_home = position
	_to = position
	rotation = LEAN
	var paint := book.metal(Color("#eeb04c"), Vector2.ONE, Color(0.80, 0.82, 0.87))
	paint.set_shader_parameter(&"turn_at", 0.0)
	var made := (load(FinaleGround.LAND % "p92_quill") as PackedScene).instantiate()
	for piece: Node in made.get_children():
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = paint
		add_child(copy)
	made.free()


func write_at(at: Vector3) -> void:
	_writing = true
	_stroke = 0.35
	_to = at
	_turn = WRITING


func go_home() -> void:
	_writing = false
	_to = _home
	_turn = LEAN


func is_home() -> bool:
	return not _writing and position.distance_to(_home) < 0.05


func _process(delta: float) -> void:
	_time += delta
	_stroke = maxf(_stroke - delta, 0.0)
	var goal := _to
	var far := Vector2(position.x - goal.x, position.z - goal.z).length()
	goal.y += minf(far * 0.35, 3.0) # Over the page, not through it.
	if _stroke > 0.0:
		goal += Vector3(sin(_time * 21.0) * 0.5, 0, cos(_time * 17.0) * 0.9 - 1.2)
	position = position.lerp(goal, 1.0 - exp(-7.0 * delta))
	rotation = rotation.lerp(_turn + Vector3(sin(_time * 0.6) * 0.012, 0, cos(_time * 0.47) * 0.015), 1.0 - exp(-4.0 * delta))
