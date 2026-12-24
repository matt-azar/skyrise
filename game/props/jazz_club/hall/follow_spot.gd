class_name LullHallSpot
extends Prop
## The follow spot on its perch by the way in: a carbon arc on a yoke, with an iris, five
## gels and a shutter. Its beam is the hall's one live spotlight.
##
## Nobody stands in it, but hold it where somebody should be and something answers. Other
## parts hear "spot" {"at": [x, y, z], "on": bool} when it answers or is shut.

const GELS: Array[Array] = [["Open white", Color("fff0dc")], ["Amber", Color("ffb050")], ["Coral", Color("ff7a5c")], ["Steel blue", Color("7fa8ff")], ["Lavender", Color("c79aff")]]
const TRUNNION := Vector3(0.28, 2.42, 0.18)
const LENS := 0.62 # From the trunnion, along the barrel.
const PAN := Vector2(0.0, 1.95) # 0 points south, and a quarter turn points at the stage.
const TILT := Vector2(-0.32, 0.8)
const IRIS := Vector2(1.5, 7.0)
const MOUSE := 0.0011
const DWELL := 1.3
const HINT := "[Mouse]  Aim      [W] [S]  Iris      [Q]  Gel      [E]  Shutter      [Esc]  Climb down"
## Anything in this group is taken for a microphone. Without one, the middle of the stage is.
const MICROPHONES := &"jazz_club_microphone"
const DANCING := Rect2(-3.1, 7.7, 5.6, 4.4)

var is_open := false
var gel := 0
var iris := 3.6
var pan := 1.28
var tilt := 0.13
## What it last got an answer from: "microphone", "floor", "ball" or "".
var answered := ""

var _turn: Node3D
var _nod: Node3D
var _light: SpotLight3D
var _beam: MeshInstance3D
var _paint: ShaderMaterial
var _glass: MeshInstance3D
var _blade: MeshInstance3D
var _gel_frame: MeshInstance3D
var _station: PropStation
var _hum: AudioStreamPlayer3D
var _shadow: MeshInstance3D
var _shadow_paint: StandardMaterial3D
var _sequins: CPUParticles3D
var _on := "" # What the beam is resting on.
var _held := 0.0
var _pose := 0


func _ready() -> void:
	remember()
	_build()
	_station = station("Climb up to the spotlight", HINT, Vector3(0.3, 1.0, 0.5), Vector3(0.72, 1.15, 0), Vector3(-0.3, 2.9, -0.4), Vector3(4, 2, 2))
	var eye := _station.view.global_transform
	_station.rotation.y = PI / 2.0 # The ladder faces east.
	_station.view.global_transform = eye
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		sound("freight_iron", Vector3(0.7, 0.8, 0), -20.0, 1.5)
		_hum.playing = is_open
		set_process(true))
	_station.finished.connect(func() -> void:
		_hum.stop()
		_strike_ball(0.0)
		set_process(false))
	Blocks.light_from_probes(_turn)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"open": is_open, "gel": gel, "iris": iris, "pan": pan, "tilt": tilt}


func restore(state: Variant) -> void:
	is_open = bool(state.get("open", false))
	gel = int(state.get("gel", 0)) % GELS.size()
	iris = clampf(float(state.get("iris", iris)), IRIS.x, IRIS.y)
	pan = clampf(float(state.get("pan", pan)), PAN.x, PAN.y)
	tilt = clampf(float(state.get("tilt", tilt)), TILT.x, TILT.y)
	_show()


## Points the beam at a place on the floor's plan.
func aim_at(point: Vector3) -> void:
	var way := global_basis.inverse() * (point - _turn.global_position)
	pan = clampf(atan2(way.x, way.z), PAN.x, PAN.y)
	tilt = clampf(atan2(-way.y, Vector2(way.x, way.z).length()), TILT.x, TILT.y)
	_show()


func open_shutter(now: bool) -> void:
	is_open = now
	sound("jazz_hall_strike" if now else "jazz_hall_shutter", TRUNNION, -6.0)
	_hum.playing = now and _station.in_use()
	if not now:
		_let_go()
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * MOUSE * Settings.mouse_sensitivity
		_swing(Vector2(-by.x, by.y))
	elif event.is_action_pressed(&"interact") or (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		if _station.is_held():
			open_shutter(not is_open)
	elif event.is_action_pressed(&"extra"):
		gel = (gel + 1) % GELS.size()
		sound("jazz_hall_gel", TRUNNION, -8.0)
		Captions.say(self, GELS[gel][0], 1.6)
		_show()


func _swing(by: Vector2) -> void:
	pan = clampf(pan + by.x, PAN.x, PAN.y)
	tilt = clampf(tilt + by.y, TILT.x, TILT.y)
	_show()


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick.y != 0.0:
		iris = clampf(iris + stick.y * -3.0 * delta, IRIS.x, IRIS.y)
	var look := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up") if _station.in_use() else Vector2.ZERO
	pan = clampf(pan + (look.x - stick.x * 0.5) * 0.6 * delta, PAN.x, PAN.y)
	tilt = clampf(tilt - look.y * 0.5 * delta, TILT.x, TILT.y)
	_show()
	var ahead := _nod.global_basis.z
	_station.aim(Transform3D(Basis.looking_at(ahead + Vector3.DOWN * 0.035, Vector3.UP), _turn.global_position - ahead * 1.0 + Vector3.UP * 0.42))
	_watch(delta)


# --- What answers


## The microphone the beam is for, a little below head height.
func microphone() -> Vector3:
	var found := get_tree().get_first_node_in_group(MICROPHONES) as Node3D
	if found != null:
		return found.global_position + Vector3.UP * 1.3
	return _plan().global_transform * Vector3(4.0, 1.9, 11.0)


func _watch(delta: float) -> void:
	var on := _resting_on() if is_open else ""
	var ball_on := on == "ball"
	if on != _on:
		_let_go()
		_on = on
		_held = 0.0
		return
	if ball_on:
		_strike_ball(minf(_held / DWELL, 1.0))
	if on.is_empty() or answered == on:
		_held += delta
		return
	_held += delta
	if _held >= DWELL:
		answered = on
		_answer(on)


func _resting_on() -> String:
	var from := _nod.global_position
	var ahead := _nod.global_basis.z
	var wide := deg_to_rad(maxf(iris, 2.0))
	var mirror := get_tree().get_first_node_in_group(LullHallBall.GROUP) as Node3D
	if mirror != null and ahead.angle_to(mirror.to_global(Vector3(0, LullHallBall.HANG, 0)) - from) < wide:
		return "ball"
	if ahead.angle_to(microphone() - from) < wide:
		return "microphone"
	if DANCING.has_point(_landing()):
		return "floor"
	return ""


## Where the beam meets the ground, on the plan.
func _landing() -> Vector2:
	var home := _plan().global_transform.affine_inverse()
	var from := home * _nod.global_position
	var ahead := home.basis * _nod.global_basis.z
	if ahead.y > -0.01:
		return Vector2.INF
	var at := from - ahead * (from.y / ahead.y)
	return Vector2(at.x, at.z)


func _answer(what: String) -> void:
	var club := Lull.of(self)
	var at := microphone()
	match what:
		"microphone":
			_sequins.global_position = at + Vector3.DOWN * 0.35
			_sequins.color = (GELS[gel][1] as Color).lerp(Color.WHITE, 0.5)
			_sequins.restart()
			_sequins.emitting = true
			Sounds.play(_sequins, "jazz_hall_shimmer", Vector3.ZERO, -4.0)
			get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
				Sounds.play(_sequins, "radio_applause_polite", Vector3(-4, 0, 0), -9.0))
		"floor":
			var spot := _landing()
			at = _plan().global_transform * Vector3(spot.x, 0.022, spot.y)
			var away := _nod.global_basis.z
			_shadow.visible = true
			_shadow.global_transform = Transform3D(Basis(Vector3.UP, atan2(away.x, away.z) + PI), at)
			_shadow_paint.uv1_offset.x = _pose / 3.0
			_pose = (_pose + 1) % 3 # Somebody else, next time.
			create_tween().tween_property(_shadow_paint, "albedo_color:a", 0.75, 1.1)
			for i: int in 2:
				Sounds.play(_shadow, "step_hard_%d" % i, Vector3.ZERO, -14.0 - i * 3.0, 1.15)
				await get_tree().create_timer(0.34, false).timeout
		"ball":
			sound("jazz_hall_shimmer", TRUNNION, -14.0, 0.8)
	Lull.mark(self, "spot")
	fact("jazz_hall_spot")
	if club != null:
		club.tell(&"spot", {"what": what, "at": [at.x, at.y, at.z], "on": true})


func _let_go() -> void:
	if not answered.is_empty():
		var club := Lull.of(self)
		if club != null:
			club.tell(&"spot", {"what": answered, "on": false})
	answered = ""
	_strike_ball(0.0)
	if _shadow.visible:
		var fade := create_tween()
		fade.tween_property(_shadow_paint, "albedo_color:a", 0.0, 0.25)
		fade.tween_callback(_shadow.hide)


func _strike_ball(amount: float) -> void:
	var mirror := get_tree().get_first_node_in_group(LullHallBall.GROUP) as LullHallBall if is_inside_tree() else null
	if mirror != null and mirror.struck != amount:
		mirror.struck = amount


func _plan() -> Node3D:
	return get_parent() as Node3D


# --- Shape


func _show() -> void:
	var color: Color = GELS[gel][1]
	_turn.rotation.y = pan
	_nod.rotation.x = tilt
	_light.visible = is_open
	_light.spot_angle = iris
	_light.light_color = color
	_light.light_energy = 9.0 + 5.0 * (1.0 - inverse_lerp(IRIS.x, IRIS.y, iris))
	_beam.visible = is_open
	_beam.scale = Vector3(tan(deg_to_rad(iris)), tan(deg_to_rad(iris)), 1.0)
	_paint.set_shader_parameter(&"tint", color)
	_glass.material_override = Blocks.material("#%s g4" % color.to_html(false)) if is_open else null
	_blade.visible = not is_open
	_gel_frame.material_override = Blocks.material("#%s r0.3" % color.to_html(false))


func _build() -> void:
	const ENAMEL := "#1a1c26 r0.3"
	const COPPER := "#c77a55 r0.3 m0.9"
	const DARK := "#2b2a2b r0.55 m0.6"
	# The stand on the platform.
	tube([TRUNNION + Vector3(0, -1.3, 0), TRUNNION + Vector3(0, -0.28, 0)] as Array[Vector3], 0.026, DARK)
	for i: int in 3:
		var way := Vector3(sin(i * TAU / 3.0 + 0.4), 0, cos(i * TAU / 3.0 + 0.4))
		tube([TRUNNION + Vector3(0, -0.95, 0), TRUNNION + Vector3(0, -1.29, 0) + way * 0.27] as Array[Vector3], 0.014, DARK)
	BarMesh.merge(self)
	_turn = pivot(TRUNNION)
	tube([Vector3(-0.21, 0, 0), Vector3(-0.21, -0.24, 0), Vector3(0, -0.29, 0), Vector3(0.21, -0.24, 0), Vector3(0.21, 0, 0)] as Array[Vector3], 0.015, DARK, _turn)
	BarMesh.merge(_turn)
	_nod = pivot(Vector3.ZERO, _turn)
	var body: Array[Vector2] = [Vector2(0.0, -0.42), Vector2(0.13, -0.42), Vector2(0.165, -0.37), Vector2(0.17, 0.05), Vector2(0.14, 0.1), Vector2(0.115, 0.14), Vector2(0.115, 0.48), Vector2(0.135, 0.5), Vector2(0.135, 0.6), Vector2(0.118, 0.6), Vector2(0.114, 0.55)]
	lathe(body, Vector3.ZERO, ENAMEL, _nod).rotation.x = PI / 2.0
	for y: float in [-0.36, 0.03, 0.47]:
		var out := 0.171 if y < 0.1 else 0.118
		lathe([Vector2(out, y), Vector2(out + 0.006, y), Vector2(out + 0.006, y + 0.018), Vector2(out, y + 0.018)] as Array[Vector2], Vector3.ZERO, COPPER, _nod).rotation.x = PI / 2.0
	for i: int in 5: # The chimney, with its louvers.
		box(Vector3(0.15 - i * 0.012, 0.012, 0.2 - i * 0.012), Vector3(0, 0.175 + i * 0.022, -0.18), DARK, _nod)
	for side: float in [-1.0, 1.0]:
		cylinder(0.035, 0.03, Vector3(side * 0.19, 0, 0), COPPER, _nod).rotation.z = PI / 2.0
		cylinder(0.018, 0.05, Vector3(side * 0.06, -0.03, -0.44), "#e6dabd r0.3", _nod).rotation.x = PI / 2.0
	tube([Vector3(0.07, 0.06, -0.41), Vector3(0.07, 0.06, -0.52), Vector3(-0.07, 0.06, -0.52), Vector3(-0.07, 0.06, -0.41)] as Array[Vector3], 0.011, "#e6dabd r0.3", _nod)
	box(Vector3(0.07, 0.05, 0.003), Vector3(0.1, 0.09, -0.425), "#3a1812 r0.1 g0.4", _nod) # Smoked glass to look in at the arc.
	box(Vector3(0.012, 0.09, 0.03), Vector3(0, 0.16, 0.3), COPPER, _nod)
	BarMesh.merge(_nod)
	_gel_frame = box(Vector3(0.2, 0.05, 0.008), Vector3(0, 0.15, LENS - 0.09), "#fff0dc r0.3", _nod)
	_glass = cylinder(0.113, 0.006, Vector3(0, 0, LENS - 0.05), "#3a3f4c r0.08 m0.4", _nod)
	_glass.rotation.x = PI / 2.0
	_blade = cylinder(0.112, 0.004, Vector3(0, 0, LENS - 0.035), DARK, _nod)
	_blade.rotation.x = PI / 2.0
	_light = SpotLight3D.new()
	_light.position.z = LENS + 0.05
	_light.rotation.y = PI
	_light.spot_range = 24.0
	_light.spot_angle_attenuation = 0.25
	_light.spot_attenuation = 0.25
	_light.light_specular = 0.4
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_nod.add_child(_light)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/jazz_club/hall/beam.gdshader") as Shader
	var cone := CylinderMesh.new()
	cone.top_radius = 15.0
	cone.bottom_radius = 0.0
	cone.height = 15.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.rings = 4
	cone.radial_segments = 28
	var tool := SurfaceTool.new() # Lying along Z from the lens, one meter out for each meter along.
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(cone), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 7.5)))
	tool.set_material(_paint)
	_beam = part(tool.commit(), Vector3(0, 0, LENS - 0.6), _nod)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hum = loop("loop_jazz_hall_arc", TRUNNION, -24.0, 10.0)
	_shadow_paint = StandardMaterial3D.new()
	_shadow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_paint.albedo_color = Color(0, 0, 0, 0)
	_shadow_paint.albedo_texture = load("res://art/textures/jazz_hall/shadows.png") as Texture2D
	_shadow_paint.uv1_scale = Vector3(1.0 / 3.0, 1, 1)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1.3, 3.2)
	sheet.center_offset = Vector3(0, 0, -1.35)
	sheet.material = _shadow_paint
	_shadow = part(sheet, Vector3.ZERO)
	_shadow.top_level = true
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.visible = false
	_sequins = CPUParticles3D.new()
	var glint := QuadMesh.new()
	glint.size = Vector2(0.05, 0.05)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	shine.vertex_color_use_as_albedo = true
	var star := GradientTexture2D.new()
	star.width = 32
	star.height = 32
	star.fill = GradientTexture2D.FILL_RADIAL
	star.fill_from = Vector2(0.5, 0.5)
	star.fill_to = Vector2(0.95, 0.5)
	star.gradient = Gradient.new()
	star.gradient.set_color(0, Color.WHITE)
	star.gradient.set_color(1, Color.BLACK)
	star.gradient.add_point(0.25, Color(0.5, 0.5, 0.5))
	shine.albedo_texture = star
	glint.material = shine
	_sequins.mesh = glint
	_sequins.top_level = true
	_sequins.emitting = false
	_sequins.one_shot = true
	_sequins.amount = 60
	_sequins.lifetime = 0.45
	_sequins.explosiveness = 0.0
	_sequins.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_sequins.emission_sphere_radius = 0.42
	_sequins.gravity = Vector3.ZERO
	_sequins.initial_velocity_max = 0.0
	_sequins.scale_amount_min = 0.3
	_sequins.scale_amount_max = 1.0
	_sequins.one_shot = true
	_sequins.lifetime = 1.8
	var twinkle := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.06, 1), Vector2(0.14, 0.1), Vector2(0.5, 0.0), Vector2(0.58, 0.8), Vector2(0.66, 0.0), Vector2(1, 0)]:
		twinkle.add_point(point)
	_sequins.scale_amount_curve = twinkle
	add_child(_sequins)
