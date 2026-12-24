extends Prop
## The manager's monitor. Four cameras, one of which is on a floor below this
## one that the elevator does not mention.

const CAMERAS: Array[Array] = [["CAM 1  HALL", Vector3(-7.6, 3.3, 14.4), Vector3(6, 0.5, 5)], ["CAM 2  STALLS", Vector3(7.4, 3.3, 5.5), Vector3(14, 0.8, -1)], ["CAM 3  FREEZER", Vector3(19.4, 2.5, -7.8), Vector3(15.4, 0.5, -14)], ["CAM 4  LEVEL 13", Vector3.ZERO, Vector3.ZERO]]
const EVERY := 0.2

var _which := 0
var _picture: SubViewport
var _camera: Camera3D
var _label: Label3D
var _screen: StandardMaterial3D
var _noise: NoiseTexture2D
var _next := 0.0


func _ready() -> void:
	_picture = SubViewport.new()
	_picture.size = Vector2i(400, 300)
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_camera.fov = 78
	_picture.add_child(_camera)
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color.BLACK
	_screen.roughness = 0.2
	_screen.emission_enabled = true
	_screen.emission_energy_multiplier = 1.1
	var glass := QuadMesh.new()
	glass.size = Vector2(0.4, 0.3)
	glass.material = _screen
	part(glass, Vector3(0, 0.23, 0.212))
	_label = words("", 0.02, Vector3(-0.18, 0.355, 0.216), Color("d8ffe0"), "terminal")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_noise = NoiseTexture2D.new()
	_noise.width = 128
	_noise.height = 96
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_VALUE
	grain.frequency = 0.6
	_noise.noise = grain
	handle("Next camera", Vector3(0.52, 0.42, 0.1), Vector3(0, 0.22, 0.22), func(_player: Player) -> void:
		sound("click", Vector3(0.2, 0.1, 0.2), -8.0)
		show_camera((_which + 1) % CAMERAS.size())
		if _which == 3:
			Captions.say(self, "There is no 13 in the elevator."))
	show_camera(0)


func show_camera(which: int) -> void:
	_which = which
	_label.text = CAMERAS[which][0]
	_screen.emission_texture = _noise if which == 3 else _picture.get_texture()
	_next = 0.0


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 6.0:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	if _which == 3:
		(_noise.noise as FastNoiseLite).seed = randi() % 1000
		_screen.emission_energy_multiplier = randf_range(0.25, 0.5)
		return
	_screen.emission_energy_multiplier = 1.1
	var root := FloorManager.containing(self)
	var origin := root.floor_root.global_position if root != null and root.floor_root != null else Vector3.ZERO
	_camera.global_position = origin + (CAMERAS[_which][1] as Vector3)
	_camera.look_at(origin + (CAMERAS[_which][2] as Vector3))
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
