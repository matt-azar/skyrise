extends Prop
## The clerk's monitor, with four cameras. The car is not on any of them. Nothing
## in the game says so.

const CAMERAS: Array[Array] = [
	["1  PUMPS", Vector3(9.4, 3.2, 9.4), Vector3(1.0, 0.8, 6.6)], ["2  ROAD", Vector3(-6.0, 3.0, 9.2), Vector3(10.0, 0.6, 12.4)],
	["3  UPSTAIRS", Vector3(-9.8, 6.9, 2.8), Vector3(-19.0, 4.9, 1.6)], ["4  STORE", Vector3(19.4, 3.3, -5.4), Vector3(12.0, 0.8, 1.5)]]
const EVERY := 0.25
const CAR_LAYER := 9
const GLASS := Vector3(0, 0.21, 0.182)

var _which := 0
var _picture: SubViewport
var _camera: Camera3D
var _label: Label3D
var _next := 0.0


func _ready() -> void:
	_picture = SubViewport.new()
	SecondView.like_the_screen(_picture)
	_picture.size = Vector2i(320, 240)
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_camera.fov = 74
	_camera.set_cull_mask_value(CAR_LAYER, false)
	_picture.add_child(_camera)
	var screen := StandardMaterial3D.new()
	screen.albedo_color = Color.BLACK
	screen.roughness = 0.15
	screen.emission_enabled = true
	screen.emission_texture = _picture.get_texture()
	screen.emission_energy_multiplier = 1.4
	var glass := QuadMesh.new()
	glass.size = Vector2(0.36, 0.27)
	glass.material = screen
	part(glass, GLASS).visibility_range_end = 9.0
	_label = words("", 0.018, Vector3(-0.165, 0.325, 0.186), Color("c8fff0"), "terminal")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	handle("Next camera", Vector3(0.46, 0.4, 0.12), Vector3(0, 0.2, 0.18), func(_player: Player) -> void:
		sound("click", Vector3(0.15, 0.05, 0.2), -8.0)
		show_camera((_which + 1) % CAMERAS.size()))
	show_camera(0)


func show_camera(which: int) -> void:
	_which = which
	_label.text = "CAM %s   2:41 AM" % CAMERAS[which][0]
	_next = 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > 5.0 \
			or to_local(camera.global_position).z < 0.0 or not camera.is_position_in_frustum(to_global(GLASS)):
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	var floors := FloorManager.containing(self)
	if floors == null:
		return
	_camera.global_position = floors.floor_root.to_global(CAMERAS[_which][1])
	_camera.look_at(floors.floor_root.to_global(CAMERAS[_which][2]))
	_picture.use_occlusion_culling = get_viewport().use_occlusion_culling
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
