class_name GymRingMirror
extends GymRingProp
## A wall of mirror that shows the room, though never the player. A second camera
## draws it from behind the glass, on every other frame, and only while somebody
## in the same room looks at it.
##
## The origin is the middle of the glass, which faces +Z.

const FAR := 700.0 # Far enough for the buildings across the street.
const NOT_IN_MIRRORS := HotelBallMirror.GLASS_LAYER

@export var wide := 6.0
@export var high := 2.2
@export var dots := 200 ## For each meter.
@export var deep := 7.4 ## Meters of room in front of the glass.
@export var aside := 3.0 ## And beyond its ends.
## The walls of its room, on the plan. Nobody beyond them can see the glass.
@export var west := -8.0
@export var east := 8.0

var is_drawing := false

var _glass: MeshInstance3D
var _view: SubViewport
var _eye: Camera3D
var _seen: StandardMaterial3D
var _plain: Material
var _odd := false


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, high)
	_glass = part(quad, Vector3.ZERO)
	_plain = Blocks.material("#aab4ba r0.06 m1")
	_glass.material_override = _plain
	_glass.layers = NOT_IN_MIRRORS
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-wide / 2.0, -high / 2.0, -0.05), Vector3(wide, high, 0.1))
	near.screen_entered.connect(func() -> void: set_process(true))
	near.screen_exited.connect(func() -> void:
		_stop()
		set_process(false))
	add_child(near)
	set_process(false)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	if eye.z < 0.06 or eye.z > deep or absf(eye.x) > wide / 2.0 + aside or absf(eye.y) > 2.2 \
			or camera.global_position.x < west or camera.global_position.x > east:
		_stop()
		return
	if _view == null:
		_make()
	if not is_drawing:
		is_drawing = true
		_odd = false
		_glass.material_override = _seen
	camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
	_odd = not _odd
	if not _odd:
		return
	_eye.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, -eye.z))
	_eye.set_frustum(high, Vector2(eye.x, -eye.y), eye.z, FAR)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _stop() -> void:
	if is_drawing:
		is_drawing = false
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_glass.material_override = _plain


func _make() -> void:
	_view = SubViewport.new()
	SecondView.like_the_screen(_view)
	_view.size = Vector2i(roundi(wide * dots), roundi(high * dots))
	_view.positional_shadow_atlas_size = 0
	_view.mesh_lod_threshold = 4.0
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~NOT_IN_MIRRORS
	var around := get_world_3d().environment
	if around != null: # The same light without the costly parts.
		around = around.duplicate() as Environment
		around.ssao_enabled = false
		around.ssil_enabled = false
		around.ssr_enabled = false
		around.glow_enabled = false
		around.volumetric_fog_enabled = false
		_eye.environment = around
	_view.add_child(_eye)
	_eye.current = true
	_seen = StandardMaterial3D.new()
	_seen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seen.albedo_texture = _view.get_texture()
	_seen.albedo_color = Color(0.92, 0.95, 0.94)
	_seen.disable_fog = true
	_seen.uv1_scale = Vector3(-1, 1, 1) # Left stays left.
	_seen.uv1_offset = Vector3(1, 0, 0)
