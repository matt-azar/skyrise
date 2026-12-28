class_name HotelBallMirror
extends Prop
## A mirror that really shows the room, though never the player. It only draws
## while someone stands close in front of it, and is plain silver otherwise.
##
## The origin is the middle of the glass, facing +Z. The frame is data.

## Things only mirrors show, such as a hat the player wears.
const ONLY_MIRRORS := 1 << 18
const GLASS_LAYER := 1 << 19

@export var wide := 0.8
@export var high := 1.2
@export var reach := 3.5
@export var dots := 420 ## For each metre.

var size := Vector2.ONE

var _glass: MeshInstance3D
var _view: SubViewport
var _eye: Camera3D
var _seen: StandardMaterial3D
var _plain: Material


func _ready() -> void:
	size = Vector2(wide, high)
	var quad := QuadMesh.new()
	quad.size = size
	_glass = part(quad, Vector3.ZERO)
	_plain = Blocks.material("#c8ccd0 r0.04 m1")
	_glass.material_override = _plain
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-size.x / 2.0, -size.y / 2.0, -0.05), Vector3(size.x, size.y, 0.1))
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
	if eye.z < 0.06 or eye.length() > reach or not SecondView.is_in_view(camera, self, size):
		_stop()
		return
	if _view == null:
		_make()
	if _view.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_glass.material_override = _seen
	# From behind the glass, through exactly its outline.
	_eye.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, -eye.z))
	_eye.set_frustum(size.y, Vector2(eye.x, -eye.y), eye.z, 45.0)


func _stop() -> void:
	if _view != null and _view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_glass.material_override = _plain


func _make() -> void:
	_view = SubViewport.new()
	SecondView.mirror(_view)
	_view.size = Vector2i(size * dots)
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~GLASS_LAYER
	_view.add_child(_eye)
	_eye.current = true
	_glass.layers = GLASS_LAYER
	_seen = StandardMaterial3D.new()
	_seen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seen.albedo_texture = _view.get_texture()
	_seen.albedo_color = Color(0.93, 0.95, 0.94)
	_seen.uv1_scale = Vector3(-1, 1, 1) # Left stays left.
	_seen.uv1_offset = Vector3(1, 0, 0)
