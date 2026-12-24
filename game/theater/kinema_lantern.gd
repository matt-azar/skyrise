class_name KinemaLantern
extends Prop
## A magic lantern and the sheet it throws at. Push the carrier for the next
## slide. Two of the slides have a handle of their own.
##
## The lantern looks toward -Z. Whoever works it stands on the +Z side.

## From the table to the sheet, in meters.
@export_range(1.5, 6.0) var throw := 3.2
## The ceiling, for the cords that hold the sheet.
@export var ceiling := 3.6

const LENS := Vector3(0, 1.13, -0.46)
const CLOTH := Vector2(2.6, 2.0)
const PICTURE := Vector2(2.2, 1.65)
const SHEET_AT := 1.86 # Its middle.
const SHARP := 0.62
const PUSH_SECONDS := 0.45
## Picture, how it moves (see the shader), its light on the room, and what it is.
const SLIDES: Array[Array] = [
	["notice", 0, Color(1.0, 0.72, 0.42), "A notice for the audience"],
	["garden", 0, Color(0.7, 0.8, 0.55), "A garden in Newport, painted by hand, 1917"],
	["comet", 0, Color(0.6, 0.68, 0.75), "The Great Comet of 1881"],
	["skeleton", 1, Color(1.0, 0.86, 0.6), "Death Takes Off His Head, 1659. Turn the handle."],
	["eclipse", 0, Color(0.68, 0.75, 0.7), "The Total Eclipse of 1878"],
	["room", 0, Color(0.5, 0.5, 0.6), "A room. The slide has no label."],
	["", 2, Color(1.0, 0.6, 0.4), "A chromatrope. Turn the handle."],
]

var slide := 0
var lit := false
var focus := 0.25
var handle_turns := 0.0

var _table: PropStation
var _sheet: ShaderMaterial
var _beam: ShaderMaterial
var _beam_cone: MeshInstance3D
var _bounce: OmniLight3D
var _flame: StandardMaterial3D
var _panes: Array[StandardMaterial3D] = []
var _carrier: Node3D
var _tube: Node3D
var _crank: Node3D
var _bright := 0.0
var _push := 1.0
var _handle_speed := 0.0
var _switch: Interactable
var _pictures: Array[Texture2D] = [] # Held, or changing slides would load them again.


func _ready() -> void:
	remember()
	for one: Array in SLIDES:
		_pictures.append(null if String(one[0]).is_empty() else KinemaSpinner.picture("slide_%s.jpg" % one[0]))
	_build_sheet()
	_build_lantern()
	_switch = handle("Light the lamp", Vector3(0.1, 0.12, 0.12), Vector3(0.22, 1.0, 0.08), func(_by: Player) -> void: set_lit(not lit))
	handle("Push the slide", Vector3(0.62, 0.13, 0.09), Vector3(0, LENS.y, -0.21), func(_by: Player) -> void: change(1))
	_table = station("Work the lantern", "[A] [D]  Slides     [W] [S]  Focus     Hold [E]  Turn the handle     [Q]  Lamp",
			Vector3(0.36, 0.5, 0.3), Vector3(0, 1.14, 0.06), Vector3(0.56, 1.76, 0.95), Vector3(0.1, 1.6, -throw))
	_table.field_of_view = 55.0
	_table.pressed.connect(_feel)
	_table.began.connect(func() -> void:
		if not lit:
			set_lit(true))
	_show_slide(0, 0)
	_push = 1.0
	_tell()
	Blocks.light_from_probes(self)


func _build_sheet() -> void:
	_sheet = KinemaSpinner.paint("kinema_sheet")
	_sheet.set_shader_parameter(&"cloth", CLOTH)
	_sheet.set_shader_parameter(&"picture", PICTURE)
	part(KinemaSpinner.quad(CLOTH, _sheet), Vector3(0, SHEET_AT, -throw))
	var top := SHEET_AT + CLOTH.y / 2.0
	cylinder(0.014, CLOTH.x + 0.18, Vector3(0, top, -throw), "brass").rotation.z = PI / 2.0
	cylinder(0.01, CLOTH.x, Vector3(0, SHEET_AT - CLOTH.y / 2.0, -throw), "walnut").rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		ball(0.024, Vector3(side * (CLOTH.x / 2.0 + 0.09), top, -throw), "brass")
		tube([Vector3(side * 1.05, top, -throw), Vector3(side * 1.05, maxf(ceiling, top + 0.02), -throw)], 0.004, "#4a1013 r0.9")
	Blocks.add_shape(self, "Sheet", Vector3(CLOTH.x, CLOTH.y, 0.05), Vector3(0, SHEET_AT, -throw))
	_bounce = lamp(Vector3(0, SHEET_AT, -throw + 0.7), Color.WHITE, 0.0, 4.2)
	_bounce.light_specular = 0.0
	_bounce.hide()
	_beam = ShaderMaterial.new()
	_beam.shader = load("res://game/theater/beam.gdshader") as Shader
	_beam_cone = part(_cone(), Vector3.ZERO)
	_beam_cone.hide()


## The light in the air, from the lens to the edges of the picture.
func _cone() -> ArrayMesh:
	const SIDES := 32
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_beam)
	for i: int in SIDES + 1:
		var angle := TAU * i / SIDES
		var way := Vector2(sin(angle), cos(angle))
		tool.set_uv(Vector2(0, 0))
		tool.add_vertex(LENS + Vector3(way.x * 0.03, way.y * 0.03, -0.02))
		tool.set_uv(Vector2(1, 0))
		tool.add_vertex(Vector3(way.x * PICTURE.x * 0.49, SHEET_AT + way.y * PICTURE.y * 0.49, -throw + 0.01))
	for i: int in SIDES:
		for index: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + index)
	return tool.commit()


func _build_lantern() -> void:
	const GOLD := "#d49445 r0.33 m0.6"
	_tube = pivot(LENS)
	cylinder(0.05, 0.13, Vector3(0, 0, 0.03), GOLD, _tube).rotation.x = PI / 2.0
	cylinder(0.058, 0.02, Vector3(0, 0, -0.035), GOLD, _tube).rotation.x = PI / 2.0
	_flame = Blocks.paint("#fff0cf r0.4").duplicate()
	_flame.emission_enabled = true
	_flame.emission = Color(1.0, 0.82, 0.5)
	_flame.emission_energy_multiplier = 0.0
	var front := cylinder(0.042, 0.004, Vector3(0, 0, -0.046), GOLD, _tube)
	front.rotation.x = PI / 2.0
	front.material_override = _flame
	for side: float in [-1.0, 1.0]: # Red glass in the doors, so that the flame can be watched.
		var pane := box(Vector3(0.004, 0.07, 0.045), Vector3(side * 0.1325, 1.15, 0.06), "metal")
		var red := Blocks.paint("#6a1410 r0.2").duplicate() as StandardMaterial3D
		red.emission_enabled = true
		red.emission = Color(1.0, 0.2, 0.06)
		red.emission_energy_multiplier = 0.0
		pane.material_override = red
		_panes.append(red)
	_carrier = pivot(Vector3(0, LENS.y, -0.21))
	box(Vector3(0.92, 0.012, 0.016), Vector3(0, 0.05, 0), "#3a2216 r0.5", _carrier)
	box(Vector3(0.92, 0.012, 0.016), Vector3(0, -0.05, 0), "#3a2216 r0.5", _carrier)
	box(Vector3(0.9, 0.09, 0.004), Vector3.ZERO, "#5a6a70 r0.08 a0.4", _carrier)
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	bars.mesh = Blocks.box_mesh(Vector3(0.012, 0.09, 0.016), "#3a2216 r0.5")
	bars.instance_count = SLIDES.size() + 1
	for i: int in bars.instance_count:
		bars.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i - SLIDES.size() / 2.0) * 0.13, 0, 0)))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = bars
	drawn.visibility_range_end = 10.0
	_carrier.add_child(drawn)
	_crank = pivot(Vector3(0.175, LENS.y + 0.075, -0.21))
	cylinder(0.016, 0.02, Vector3.ZERO, GOLD, _crank).rotation.z = PI / 2.0
	box(Vector3(0.006, 0.06, 0.01), Vector3(0.012, 0.025, 0), GOLD, _crank)
	cylinder(0.008, 0.035, Vector3(0.03, 0.052, 0), "#2c1a12 r0.45", _crank).rotation.z = PI / 2.0


func _feel(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		change(1)
	elif event.is_action_pressed(&"left"):
		change(-1)
	elif event.is_action_pressed(&"extra"):
		set_lit(not lit)
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		focus = clampf(focus + (0.03 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -0.03), 0.0, 1.0)


func set_lit(on: bool) -> void:
	lit = on
	_switch.prompt = "Put out the lamp" if lit else "Light the lamp"
	sound("lamp_strike" if lit else "switch", LENS, -16.0, 1.5 if lit else 1.2)
	if lit:
		fact("magic_lantern")


func change(step: int) -> void:
	if _push < 1.0:
		return
	var before := slide
	slide = posmod(slide + step, SLIDES.size())
	_show_slide(before, slide)
	_push = 0.0
	sound("kinema_slide", _carrier.position, -8.0, randf_range(0.95, 1.05))
	Captions.say(self, SLIDES[slide][3])


## True for slides with a handle.
func moves() -> bool:
	return SLIDES[slide][1] > 0


func _show_slide(from: int, to: int) -> void:
	_sheet.set_shader_parameter(&"slide_a", _pictures[from])
	_sheet.set_shader_parameter(&"kind_a", SLIDES[from][1])
	_sheet.set_shader_parameter(&"slide_b", _pictures[to])
	_sheet.set_shader_parameter(&"kind_b", SLIDES[to][1])


func blur() -> float:
	return maxf(absf(focus - SHARP) - 0.012, 0.0) * 0.085


func _process(delta: float) -> void:
	if not lit and _bright == 0.0 and _push >= 1.0 and not _table.in_use():
		return
	_bright = move_toward(_bright, 1.0 if lit else 0.0, delta * (0.9 if lit else 3.0))
	_push = minf(_push + delta / PUSH_SECONDS, 1.0)
	focus = clampf(focus - _table.stick().y * delta * 0.22, 0.0, 1.0)
	_handle_speed = lerpf(_handle_speed, 1.0 if _table.is_held() else 0.0, 1.0 - exp(-5.0 * delta))
	if moves():
		handle_turns = fposmod(handle_turns + _handle_speed * delta, 600.0)
	_tell()


func _tell() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var flicker := _bright * (0.96 + 0.025 * sin(time * 11.0) + 0.015 * sin(time * 27.0))
	var pushed := smoothstep(0.0, 1.0, _push)
	_sheet.set_shader_parameter(&"push", pushed)
	_sheet.set_shader_parameter(&"handle", handle_turns)
	_sheet.set_shader_parameter(&"blur", blur())
	_sheet.set_shader_parameter(&"lamp", flicker * 0.95)
	_beam.set_shader_parameter(&"strength", flicker * 1.3)
	_beam.set_shader_parameter(&"along", -global_basis.z.normalized() if is_inside_tree() else Vector3.FORWARD)
	_beam_cone.visible = _bright > 0.0
	_bounce.visible = _bright > 0.0
	_bounce.light_energy = flicker * 0.75
	_bounce.light_color = _bounce.light_color.lerp(SLIDES[slide][2], 0.12)
	_flame.emission_energy_multiplier = flicker * 5.0
	for pane: StandardMaterial3D in _panes:
		pane.emission_energy_multiplier = flicker * 2.0
	_tube.position.z = LENS.z - (focus - 0.5) * 0.07
	_carrier.position.x = lerpf(_carrier.position.x, (SLIDES.size() / 2.0 - 0.5 - slide) * 0.13, pushed)
	_crank.visible = moves()
	_crank.rotation.x = -handle_turns * TAU


func capture() -> Dictionary:
	return {"slide": slide, "lit": lit, "focus": focus}


func restore(state: Dictionary) -> void:
	slide = clampi(int(state.get("slide", 0)), 0, SLIDES.size() - 1)
	focus = float(state.get("focus", 0.25))
	lit = bool(state.get("lit", false))
	_switch.prompt = "Put out the lamp" if lit else "Light the lamp"
	_show_slide(slide, slide)
	_push = 1.0
	_bright = 1.0 if lit else 0.0
	_tell()
