class_name CathedralRoofGull
extends Prop
## A live gull. It turns its head, faces the wind when nobody is watching, and sidles off if the
## player comes too near.

@export var sidles := Vector3(0.5, 0, 0) ## Where it goes to, and back.

var _body: Node3D
var _head: Node3D
var _time := 0.0
var _next := 1.0
var _aside := false
var _want := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	part(CathedralRoof.mesh("live_gull"), Vector3.ZERO, _body)
	_head = pivot(Vector3(0, 0.275, 0.092), _body)
	var head := part(CathedralRoof.mesh("live_gull_head"), Vector3.ZERO, _head)
	head.visibility_range_end = 40.0
	_next = 1.0 + absf(position.x) * 0.31
	MobyCraft.only_near(self, 11.0)


func _process(delta: float) -> void:
	_next -= delta
	_head.rotation.y = lerp_angle(_head.rotation.y, _want, 1.0 - exp(-14.0 * delta))
	if _next > 0.0:
		return
	_next = randf_range(1.2, 4.5)
	_want = randf_range(-1.2, 1.2)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var off := to_local(camera.global_position) - _body.position
	if Vector2(off.x, off.z).length() < 1.5: # One eye on whoever it is.
		_want = clampf(angle_difference(_body.rotation.y, atan2(off.x, off.z)) - 1.2, -1.5, 1.5)
		if Vector2(off.x, off.z).length() < 0.95:
			_sidle()
	elif randf() < 0.12:
		sound("cathedral_roof_gull_%d" % randi_range(0, 1), Vector3(0, 0.3, 0), -9.0, randf_range(0.92, 1.1))
	var here := Cathedral.of(self)
	if here != null and not here.is_watched(global_position + Vector3.UP * 0.2):
		var into := global_basis.inverse() * -CathedralRoofVane.wind(self)
		_body.rotation.y = atan2(into.x, into.z) + randf_range(-0.2, 0.2)


func _sidle() -> void:
	_aside = not _aside
	var goal := sidles if _aside else Vector3.ZERO
	var steps := create_tween()
	var from := _body.position
	for i: int in 4: # Small steps, with its body quite still.
		var to := from.lerp(goal, (i + 1) / 4.0)
		steps.tween_property(_body, "position", to + Vector3.UP * 0.012, 0.09)
		steps.tween_property(_body, "position", to, 0.06)
	sound("cathedral_roof_gull_feet", Vector3.ZERO, -16.0)
