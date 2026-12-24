extends Prop
## The follow spot on the balcony. It can be swung over the whole stage.

const SPEED := 0.6
const GELS: Array[Color] = [Color("#fff2dc"), Color("#ffae3c"), Color("#ff7a3a"), Color("#6fd0cc")]
const BEAM := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint : source_color;
varying float far;
void vertex() { far = VERTEX.z; }
void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint * 0.13 * rim * rim * exp(-far * 0.45);
}"

var on := true
var gel := 0
var pan := -1.0
var tilt := 0.66

var _turn: Node3D
var _nod: Node3D
var _light: SpotLight3D
var _beam: MeshInstance3D
var _paint: ShaderMaterial
var _glass: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	QuizSet.join(self, &"quiz_spotlight")
	remember()
	_turn = pivot(Vector3(0, 1.28, 0))
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, -0.2, 0), Vector3(side * 0.21, -0.17, 0), Vector3(side * 0.21, 0.03, 0)], 0.016, "#5b5e63 r0.5", _turn)
	_nod = pivot(Vector3.ZERO, _turn)
	var body: Array[Vector2] = [Vector2(0.01, -0.42), Vector2(0.12, -0.42), Vector2(0.15, -0.36), Vector2(0.16, 0.1), Vector2(0.13, 0.14), Vector2(0.13, 0.5), Vector2(0.155, 0.51), Vector2(0.155, 0.56), Vector2(0.125, 0.56), Vector2(0.12, 0.5)]
	lathe(body, Vector3.ZERO, "#14213d r0.25", _nod).rotation.x = PI / 2.0
	lathe([Vector2(0.161, -0.02), Vector2(0.166, -0.02), Vector2(0.166, 0.03), Vector2(0.161, 0.03)] as Array[Vector2], Vector3.ZERO, "#d06a28 r0.25", _nod).rotation.x = PI / 2.0
	for i: int in 4:
		box(Vector3(0.18, 0.012, 0.05), Vector3(0, 0.155, -0.28 + i * 0.09), "#121316 r0.8", _nod)
	tube([Vector3(0.1, 0, -0.4), Vector3(0.12, -0.02, -0.55), Vector3(-0.12, -0.02, -0.55), Vector3(-0.1, 0, -0.4)], 0.012, "#121316 r0.8", _nod)
	_glass = cylinder(0.12, 0.01, Vector3(0, 0, 0.52), "#fff2dc g3", _nod)
	_glass.rotation.x = PI / 2.0
	_light = SpotLight3D.new()
	_light.position.z = 0.6
	_light.rotation.y = PI
	_light.spot_range = 20.0
	_light.spot_angle = 6.5
	_light.spot_angle_attenuation = 0.35
	_light.spot_attenuation = 0.4
	_light.light_energy = 7.0
	_light.light_specular = 0.3
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_nod.add_child(_light)
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = BEAM
	var cone := CylinderMesh.new()
	cone.top_radius = 1.05
	cone.bottom_radius = 0.12
	cone.height = 8.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.rings = 6
	var tool := SurfaceTool.new() # Turned to lie along Z, as the shader counts it.
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(cone), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 4.0)))
	tool.set_material(_paint)
	_beam = part(tool.commit(), Vector3(0, 0, 0.56), _nod)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_station = station("Work the spotlight", "[A] [D] [W] [S]  Aim   [E]  On and off   [Q]  Change the gel   [Esc]  Step away", Vector3(0.5, 0.6, 0.5), Vector3(0, 1.28, -0.3), Vector3(0.3, 1.72, -0.75), Vector3(0, 0.6, 3.0))
	QuizSet.face_back(_station)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	Blocks.light_from_probes(self)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"on": on, "gel": gel, "pan": pan, "tilt": tilt}


func restore(state: Variant) -> void:
	on = bool(state.on)
	gel = int(state.gel) % GELS.size()
	pan = float(state.pan)
	tilt = float(state.tilt)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		on = not on
		sound("switch", Vector3(0, 1.3, 0), -6.0)
	elif event.is_action_pressed(&"extra"):
		gel = (gel + 1) % GELS.size()
		sound("click", Vector3(0, 1.3, 0.4), -8.0)
	_show()


func _process(delta: float) -> void:
	var stick := _station.stick()
	pan = clampf(pan - stick.x * SPEED * delta, -1.4, 0.35)
	tilt = clampf(tilt + stick.y * SPEED * 0.7 * delta, -0.05, 1.05)
	_show()
	var eye := _turn.to_global(Vector3(0.34, 0.46, -0.7))
	var focus := _nod.to_global(Vector3(0, 0, 9.0))
	_station.aim(Transform3D(Basis.looking_at(focus - eye, Vector3.UP), eye))


func _show() -> void:
	_turn.rotation.y = pan
	_nod.rotation.x = tilt
	_light.visible = on
	_beam.visible = on
	_glass.visible = on
	_light.light_color = GELS[gel]
	_paint.set_shader_parameter(&"tint", GELS[gel])
