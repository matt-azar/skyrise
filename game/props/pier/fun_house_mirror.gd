class_name PierFunHouseMirror
extends PierFunHousePart
## A bent mirror in the hall. It draws the pier from behind the glass only while it is one
## of the two nearest in view. The rest of the time it has a dull reflection that costs
## nothing. See fun_house_mirror.gdshader for the bending.

const GROUP := &"fun_house_mirrors"
const GLASS := Vector2(1.1, 2.06)
const MIDDLE := 1.29
const SHOWS_FROM := 8.0 # Metres.
const FULL := Vector2i(600, 960)
const ONLY_HERE := 6 # The render layer that people's own eyes never see, as in the theater.
const STAYS := 9.0 # Seconds somebody can watch the balloon before it goes.

## tall, squat, wavy, over (upside down) or true.
@export var sort := "true"

## True while it draws the pier.
var live := false

var _paint: ShaderMaterial
var _picture: SubViewport
var _lens: Camera3D
var _window := Vector2.ONE
var _shown := 0.0
var _turn := 0
var _balloon: Node3D
var _watched := 0.0
var _time := 0.0


func build() -> void:
	add_to_group(GROUP)
	reach = SHOWS_FROM + 1.0
	process_priority = 20 # After the eyes have settled, or the picture would lag.
	var quad := QuadMesh.new()
	quad.size = GLASS
	quad.center_offset = Vector3(0, MIDDLE, 0)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/pier/fun_house_mirror.gdshader") as Shader
	quad.material = _paint
	var glass := part(quad, Vector3(0, 0, 0.03))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var margin := Vector2(1.25, 1.25)
	match sort:
		"tall":
			_paint.set_shader_parameter(&"bend", Vector2(0.5, -0.14))
			margin = Vector2(3.2, 1.2)
		"squat":
			_paint.set_shader_parameter(&"bend", Vector2(-0.12, 0.32))
			margin = Vector2(1.5, 2.6)
		"wavy":
			_paint.set_shader_parameter(&"waves", Vector3(0.13, 6.5, 1.0))
			margin = Vector2(2.6, 1.2)
		"over":
			_paint.set_shader_parameter(&"bend", Vector2(0.1, -0.62))
			margin = Vector2(1.6, 2.2)
	_window = GLASS * margin
	if sort == "true":
		_make_balloon()


## The pane's middle, in the world.
func middle() -> Vector3:
	return to_global(Vector3(0, MIDDLE, 0.03))


## True if a camera could see the glass from the front.
func in_view(camera: Camera3D) -> bool:
	if camera == null or to_local(camera.global_position).z < 0.12 or camera.global_position.distance_to(middle()) > SHOWS_FROM:
		return false
	for plane: Plane in camera.get_frustum():
		if plane.distance_to(middle()) > 1.2:
			return false
	return true


func woke() -> void:
	if not awake:
		_stop()
		_shown = 0.0
		_paint.set_shader_parameter(&"live", 0.0)


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	var place := _place_in_line(camera)
	live = place < 2
	if live:
		_draw_from(camera, place == 0)
	else:
		_stop()
	_shown = move_toward(_shown, 1.0 if live else 0.0, delta * 6.0)
	_paint.set_shader_parameter(&"live", _shown)
	if _balloon != null:
		_float(delta, camera)


## 0 for the nearest mirror in view, 1 for the next.
func _place_in_line(camera: Camera3D) -> int:
	if not in_view(camera):
		return 99
	var mine := camera.global_position.distance_squared_to(middle())
	var before := 0
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other := node as PierFunHouseMirror
		if other != self and other.awake and other.in_view(camera) and camera.global_position.distance_squared_to(other.middle()) < mine:
			before += 1
	return before


func _stop() -> void:
	live = false
	if _picture != null:
		_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _draw_from(camera: Camera3D, every_frame: bool) -> void:
	if _picture == null:
		_make_lens()
	_turn += 1
	if not every_frame and _turn % 2 == 0:
		_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	# The eye as far behind the glass as the real one is before it, looking out square.
	var eye := to_local(camera.global_position) - Vector3(0, 0, 0.03)
	var away := maxf(eye.z, 0.12)
	_lens.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, 0.03 - away))
	_lens.global_transform = global_transform * _lens.transform
	var offset := Vector2(eye.x, MIDDLE - eye.y) # Its right is this prop's left.
	_lens.set_frustum(_window.y, offset, away, 40.0)
	_paint.set_shader_parameter(&"to_lens", _lens.global_transform.affine_inverse())
	_paint.set_shader_parameter(&"offset", offset)
	_paint.set_shader_parameter(&"near", away)
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _make_lens() -> void:
	_picture = SubViewport.new()
	_picture.size = Vector2i(roundi(FULL.y * _window.x / _window.y), FULL.y) if _window.x < _window.y else Vector2i(FULL.y, roundi(FULL.y * _window.y / _window.x))
	_picture.msaa_3d = Viewport.MSAA_DISABLED
	_picture.use_occlusion_culling = get_viewport().use_occlusion_culling
	_picture.positional_shadow_atlas_size = 0
	_picture.mesh_lod_threshold = 3.0
	add_child(_picture)
	_lens = Camera3D.new()
	_lens.cull_mask = 3 | ((1 << (ONLY_HERE - 1)) if sort == "true" else 0)
	var sky := get_viewport().find_world_3d().environment
	if sky != null:
		var plain := sky.duplicate() as Environment
		plain.ssao_enabled = false
		_lens.environment = plain
	_picture.add_child(_lens)
	_paint.set_shader_parameter(&"window", Vector2(_window.y * _picture.size.x / _picture.size.y, _window.y))
	_paint.set_shader_parameter(&"seen", _picture.get_texture())


## A child's balloon, beside whoever is looking. It is in this mirror and nowhere else.
func _make_balloon() -> void:
	_balloon = pivot(Vector3(0.55, 0, 1.7))
	var rubber := part(Shapes.lathe(PackedVector2Array([Vector2(0.0001, -0.17), Vector2(0.03, -0.155), Vector2(0.08, -0.1), Vector2(0.125, -0.02), Vector2(0.13, 0.05), Vector2(0.1, 0.115), Vector2(0.05, 0.145), Vector2(0.0001, 0.153)]), Blocks.material("#b5261c r0.3")), Vector3(0, 1.5, 0), _balloon)
	var knot := ball(0.013, Vector3(0, 1.33, 0), "#b5261c r0.3", _balloon)
	var thread := tube([Vector3(0, 1.33, 0), Vector3(0.012, 1.15, 0.01), Vector3(-0.01, 0.95, 0.0), Vector3(0.0, 0.82, 0)], 0.003, "#d8d0bc r0.8", _balloon)
	for mesh: MeshInstance3D in [rubber, knot, thread] as Array[MeshInstance3D]:
		mesh.layers = 1 << (ONLY_HERE - 1)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end = 0.0


func _float(delta: float, camera: Camera3D) -> void:
	if camera != null:
		camera.set_cull_mask_value(ONLY_HERE, false)
	if live and not in_view(camera):
		return
	_watched += delta if live or _watched > STAYS else 0.0
	var gone := maxf(_watched - STAYS, 0.0) # Let go of, it drifts out over the well.
	_balloon.position = Vector3(0.55 + sin(_time * 0.8) * 0.02 + gone * 0.05, sin(_time * 1.1) * 0.015 + gone * gone * 0.09, 1.7 + gone * 0.28)
	_balloon.rotation.z = sin(_time * 0.8) * 0.03
	_balloon.visible = gone < 9.0
	if gone > 60.0:
		_watched = 0.0
