class_name HauntedBathMirror
extends HauntedNursery
## The mirror over the basin. A second camera draws the room from behind the
## glass, a little late. Steam fogs it, and it can be wiped. The origin is on the
## wall, at the glass's middle.

const SIZE := Vector2(0.72, 0.94)
const DOTS := Vector2i(432, 564)
const MASK := Vector2i(108, 141)
const LATE := 3.4 # Lower is later.
const FADE_SECONDS := 110.0

var fog := 0.0

var _is_wiped := false

var _view: SubViewport
var _camera: Camera3D
var _look: ShaderMaterial
var _wiped: Image
var _texture: ImageTexture
var _handle: Interactable
var _near: VisibleOnScreenNotifier3D
var _eye := Vector3(0, 0, 1)


func _ready() -> void:
	_view = SubViewport.new()
	SecondView.like_the_screen(_view)
	_view.size = DOTS
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_wiped = Image.create_empty(MASK.x, MASK.y, false, Image.FORMAT_L8)
	_texture = ImageTexture.create_from_image(_wiped)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/haunted/nursery/bath_mirror.gdshader") as Shader
	_look.set_shader_parameter(&"view", _view.get_texture())
	_look.set_shader_parameter(&"wiped", _texture)
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = _look
	part(quad, Vector3(0, 0, 0.02)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.055, SIZE.y + 0.1, 0.035), 0.012, Vector3(side * (SIZE.x / 2.0 + 0.022), 0, 0.017), "haunted_wood", frame)
		rounded(Vector3(SIZE.x + 0.1, 0.055, 0.035), 0.012, Vector3(0, side * (SIZE.y / 2.0 + 0.022), 0.017), "haunted_wood", frame)
	part(HauntedShapes.prism(HauntedToyTheater.moth(0.11), 0.014, Blocks.material("haunted_brass")), Vector3(0, SIZE.y / 2.0 + 0.1, 0.022), frame)
	fuse(frame)
	_near = VisibleOnScreenNotifier3D.new()
	_near.aabb = AABB(-Vector3(SIZE.x, SIZE.y, 0.1) / 2.0, Vector3(SIZE.x, SIZE.y, 0.1))
	add_child(_near)
	_near.screen_entered.connect(set_process.bind(true))
	_handle = handle("Look closer", Vector3(SIZE.x, SIZE.y, 0.04), Vector3(0, 0, 0.02), _touch)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position) if camera != null else Vector3(0, 0, 99)
	var is_seen := _near.is_on_screen() and eye.z > 0.1 and eye.z < 7.0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if is_seen:
		if _eye.distance_to(eye) > 2.0:
			_eye = eye
		_eye = _eye.lerp(eye, 1.0 - exp(-LATE * delta))
		_eye.z = maxf(_eye.z, 0.12)
		_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(_eye.x, _eye.y, 0.02 - (_eye.z - 0.02)))
		_camera.set_frustum(SIZE.y, Vector2(_eye.x, -_eye.y), maxf(_eye.z - 0.02, 0.05), _eye.z + 14.0)
	var is_steaming := not get_tree().get_nodes_in_group(HauntedBathTub.GROUP).is_empty()
	fog = clampf(fog + (delta * 0.07 if is_steaming else -delta / FADE_SECONDS), 0.0, 1.0)
	_look.set_shader_parameter(&"fog", fog)
	_handle.prompt = "Wipe the mirror" if fog > 0.2 else "Look closer"
	if fog <= 0.0 and _is_wiped:
		_is_wiped = false
		_wiped.fill(Color.BLACK)
		_texture.update(_wiped)
	if not _near.is_on_screen() and fog <= 0.0 and not is_steaming and away() > 8.0:
		set_process(false)


func _touch(player: Player) -> void:
	if fog < 0.2:
		say("The silvering has gone at the edges.")
		return
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var hit := from + way * (-from.z / minf(way.z, -0.01))
	wipe(Vector2(hit.x / SIZE.x + 0.5, 0.5 - hit.y / SIZE.y))


func wipe(at: Vector2) -> void:
	_is_wiped = true
	for step: int in 22:
		var angle := PI * (1.12 + 0.76 * step / 21.0)
		_dab(at + Vector2(cos(angle) * 0.24, (sin(angle) + 0.7) * 0.18), 15.0)
	_texture.update(_wiped)
	sound("hotel_lib_squeak", Vector3((at.x - 0.5) * SIZE.x, 0, 0.05), -8.0, randf_range(0.85, 1.1))


func _dab(at: Vector2, radius: float) -> void:
	var middle := at * Vector2(MASK)
	for x: int in range(maxi(int(middle.x - radius), 0), mini(int(middle.x + radius) + 2, MASK.x)):
		for y: int in range(maxi(int(middle.y - radius), 0), mini(int(middle.y + radius) + 2, MASK.y)):
			var near_it := 1.0 - Vector2(x, y).distance_to(middle) / radius
			if near_it > 0.0:
				_wiped.set_pixel(x, y, Color(minf(_wiped.get_pixel(x, y).r + near_it, 1.0), 0, 0))
