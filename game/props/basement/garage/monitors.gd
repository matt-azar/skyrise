extends Prop
## The watchman's screen, facing +Z, and the button that goes round the cameras. It
## shows a black sedan in bay 107 that is not in the bay itself.

const RATE := 8.0
const SIZE := Vector2i(384, 288)

## Where each camera hangs, from the floor's origin, and where it points:
## [name, x, y, z, yaw, pitch]. Heights count from the lower deck.
@export var cameras: Array = []

var _view: SubViewport
var _eye: Camera3D
var _glass: ShaderMaterial
var _title: Label3D
var _shown := 0
var _wait := 0.0
var _awake := false


func _ready() -> void:
	rounded(Vector3(0.62, 0.52, 0.5), 0.04, Vector3(0, 0.29, -0.02), "#3a3d3a r0.6")
	rounded(Vector3(0.56, 0.44, 0.03), 0.03, Vector3(0, 0.3, 0.235), "#141515 r0.5")
	for side: int in [-1, 1]:
		rounded(Vector3(0.5, 0.022, 0.024), 0.008, Vector3(0, 0.3 + side * 0.194, 0.255), "#8a8d88 r0.4 m0.6")
		rounded(Vector3(0.022, 0.41, 0.024), 0.008, Vector3(side * 0.248, 0.3, 0.255), "#8a8d88 r0.4 m0.6")
		for i: int in 7:
			box(Vector3(0.006, 0.014, 0.3), Vector3(side * 0.311, 0.2 + i * 0.032, -0.07), "#0d0e0e r0.8")
	for i: int in 8:
		box(Vector3(0.028, 0.006, 0.26), Vector3(-0.19 + i * 0.054, 0.551, -0.06), "#0d0e0e r0.8")
	rounded(Vector3(0.36, 0.3, 0.09), 0.04, Vector3(0, 0.27, -0.29), "#2c2f2c r0.7")
	for x: float in [-0.23, 0.23]:
		rounded(Vector3(0.09, 0.035, 0.38), 0.012, Vector3(x, 0.018, -0.02), "#141515 r0.6")
	for x: float in [-0.2, -0.15]:
		cylinder(0.014, 0.022, Vector3(x, 0.085, 0.245), "#8a8d88 r0.4 m0.6").rotation.x = PI / 2.0
		box(Vector3(0.003, 0.012, 0.004), Vector3(x, 0.092, 0.258), "#141515 r0.6")
	cylinder(0.007, 0.01, Vector3(-0.09, 0.085, 0.245), "#b31d10 r0.3 g1.5").rotation.x = PI / 2.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.46, 0.345)
	var shader := Shader.new()
	shader.code = "
shader_type spatial;
render_mode unshaded;
uniform sampler2D feed : source_color, filter_linear;
uniform float on = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void fragment() {
	vec2 at = UV - 0.5;
	at *= 1.0 + dot(at, at) * 0.18;
	at += 0.5;
	vec3 seen = texture(feed, at).rgb;
	float grey = pow(dot(seen, vec3(0.33, 0.56, 0.11)), 0.8) * 1.5;
	grey += (hash(floor(at * vec2(384.0, 288.0)) + floor(TIME * 12.0)) - 0.5) * 0.09;
	grey *= 0.88 + 0.12 * sin(at.y * 288.0 * 3.14159);
	float frame = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	ALBEDO = mix(vec3(0.012, 0.016, 0.014), vec3(0.72, 1.0, 0.86) * grey, on * frame);
}"
	_glass = ShaderMaterial.new()
	_glass.shader = shader
	quad.material = _glass
	part(quad, Vector3(0, 0.31, 0.253))
	_title = words("", 0.022, Vector3(-0.2, 0.155, 0.256), Color("d8ffe8"), "terminal")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cylinder(0.018, 0.02, Vector3(0.22, 0.09, 0.25), "#b3482a r0.4").rotation.x = PI / 2.0
	words("NEXT", 0.016, Vector3(0.165, 0.09, 0.253), Color("d9cdb0"), "sign")
	handle("Next camera", Vector3(0.6, 0.5, 0.1), Vector3(0, 0.29, 0.27), func(_player: Player) -> void:
		sound("garage_click", Vector3(0, 0.2, 0.2), -8.0)
		_shown = (_shown + 1) % maxi(cameras.size(), 1)
		_aim())
	_view = SubViewport.new()
	SecondView.like_the_screen(_view)
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_eye = Camera3D.new()
	_eye.fov = 68.0
	_eye.far = 70.0
	_eye.cull_mask = 1 | (1 << (GarageCar.ONLY_ON_CAMERA - 1))
	_view.add_child(_eye)
	_glass.set_shader_parameter(&"feed", _view.get_texture())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _aim())
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_aim)


func _aim() -> void:
	var power := Basement.of(self).power()
	_glass.set_shader_parameter(&"on", 1.0 if power else 0.0)
	_title.text = String(cameras[_shown][0]) if power and not cameras.is_empty() else ""
	if cameras.is_empty():
		return
	var spot: Array = cameras[_shown]
	_eye.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(spot[5]), deg_to_rad(spot[4]), 0)),
			FloorManager.containing(self).floor_root.global_position + Vector3(spot[1], spot[2], spot[3]))
	_wait = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	player.camera.set_cull_mask_value(GarageCar.ONLY_ON_CAMERA, false)
	_awake = player.global_position.distance_to(global_position) < 6.0 and Basement.of(self).power()
	_wait = 1.0 / RATE if _awake else 0.5
	if _awake:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
