extends Prop
## The wall of mirror behind the dumbbells. A second camera draws the room from
## behind the glass, only while the player is near and looking. They are not in it.

@export var size := Vector2(4.4, 1.75)
@export var middle := Vector3(0, 1.38, 0.03)

const NEAR := 6.5
const DOTS := 250.0 # A meter.

var _view: SubViewport
var _camera: Camera3D
var _seen: VisibleOnScreenNotifier3D
var _said := false


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(size * DOTS)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/gym/training_mirror.gdshader") as Shader
	look.set_shader_parameter(&"view", _view.get_texture())
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = look
	var glass := part(quad, middle)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(middle - Vector3(size.x, size.y, 0.1) / 2.0, Vector3(size.x, size.y, 0.1))
	add_child(_seen)
	_seen.screen_entered.connect(set_process.bind(true))
	set_process(false)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position) if camera != null else Vector3(0, 0, 99)
	var is_seen := _seen.is_on_screen() and eye.z > 0.1 and eye.z < NEAR and absf(eye.x) < size.x / 2.0 + 3.5 and eye.y > 0.0 and eye.y < 3.6
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if not is_seen:
		if not _seen.is_on_screen():
			set_process(false)
		return
	var away := eye.z - middle.z
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, middle.z - away))
	_camera.set_frustum(size.y, Vector2(eye.x - middle.x, middle.y - eye.y), maxf(away, 0.05), away + 16.0)
	if not _said and away < 1.5 and absf(eye.x) < 1.5:
		_said = true
		Captions.say(self, "The mirror has the whole room in it, and nobody.")
