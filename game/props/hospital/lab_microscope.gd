class_name HospitalLabMicroscope
extends Prop
## Miss Vale's microscope: ten slides, four lenses, focus, and a lamp with three
## settings, because salt, snow and vitamin C are different things in polarized
## light. F takes a photograph, and the last four hang on the board beside it.
## The slide with no label is this room. The origin is on the bench top.

## Name, and what is written under it.
const SLIDES: Array[Array] = [
	["Pond water", "The fountain on 14. The green ones are called Volvox. They roll because they like to."],
	["Blood, one drop", "Mr. Quill's. The big pale one is on duty."],
	["Snow", "Caught on the ledge, Jan. 14. Has not melted. I have not asked."],
	["A stamp, the corner", "From a letter to this address."],
	["Butterfly, peacock", "It came in by the elevator and left the same way. It dropped these."],
	["Salt and sugar", "Turn the light twice. Then you will know which is which."],
	["Bed linen", "Ward, bed 9. The hair is not on any chart."],
	["Yeast", "The Fitzgeralds. They are always expecting."],
	["Vitamin C", "Dull in the plain light. Do not be fooled by that."],
	["?", ""],
]
const POWERS: Array[int] = [40, 100, 400, 1000]
const FIELDS: Array[float] = [5.0, 2.0, 0.62, 0.2]
const DEPTHS: Array[float] = [0.028, 0.05, 0.1, 0.17] # How soft a whole turn of the knob makes it.
const BRIGHT: Array[float] = [1.0, 0.97, 0.92, 0.86]
const LIGHTS: Array[String] = ["Plain light", "Dark field", "Polarized light"]
const PIXELS := 960
const EDGE := 3.0
const UNLABELED := 9
const STAGE := Vector3(0, 0.127, 0.035)
const EYE := Vector3(0, 0.392, 0.135)
const BOX := Vector3(-0.3, 0.0, 0.07)
const BOARD := Vector3(0.42, 0.0, -0.1)
const PRINT := 144 # Pixels.
const HANGING := 4

var slide := 0
var power := 0
var light := 0
var focus := 0.0
var stage := Vector2.ZERO
var lit := true
## The photographs, newest first, each {"slide", "picture"}.
var prints: Array = []

var _best := 0.0
var _field := FIELDS[0]
var _light := 0.0
var _lamp_was := 1.0
var _idle := 0.0
var _awake := 0.0
var _clock := 0.0
var _station: PropStation
var _canvas: SubViewport
var _picture: ShaderMaterial
var _eye: ShaderMaterial
var _overlay: CanvasLayer
var _title: Label
var _under: Label
var _glasses: Array[Node3D] = []
var _turret: Node3D
var _knobs: Node3D
var _bulb: StandardMaterial3D
var _hanging: Array[MeshInstance3D] = []
var _hanging_words: Array[Label3D] = []
var _change: Interactable


func _ready() -> void:
	remember()
	_make_model()
	_make_box()
	_make_board()
	_station = station("Look into the microscope", "", Vector3(0.2, 0.42, 0.28), Vector3(0, 0.21, 0.02), EYE + Vector3(0, 0.05, 0.06), Vector3(0, 0.14, 0.0))
	_station.began.connect(_open)
	_station.finished.connect(_close)
	_station.pressed.connect(_on_pressed)
	_change = handle("", Vector3(0.32, 0.07, 0.13), BOX + Vector3(0, 0.03, 0), func(_player: Player) -> void: put_in(slide + 1))
	handle("Switch the lamp", Vector3(0.09, 0.1, 0.09), Vector3(-0.14, 0.05, -0.1), func(_player: Player) -> void: _set_lit(not lit))
	set_process(false)
	_lay_out()


func capture() -> Dictionary:
	return {"slide": slide, "power": power, "light": light, "lit": lit, "prints": prints}


func restore(state: Dictionary) -> void:
	slide = clampi(int(state.get("slide", 0)), 0, SLIDES.size() - 1)
	power = clampi(int(state.get("power", 0)), 0, POWERS.size() - 1)
	light = clampi(int(state.get("light", 0)), 0, LIGHTS.size() - 1)
	prints = (state.get("prints", []) as Array).duplicate(true)
	_set_lit(bool(state.get("lit", true)))
	_lay_out()
	_show_prints()


func put_in(which: int) -> void:
	slide = posmod(which, SLIDES.size())
	stage = Vector2.ZERO
	_idle = 0.0
	sound("greenhouse_slide", STAGE, -10.0, randf_range(0.95, 1.06))
	_knock()
	_lay_out()


func change_power(by := 1) -> void:
	power = posmod(power + by, POWERS.size())
	sound("greenhouse_lens", STAGE, -10.0, 0.9 + 0.08 * power)
	create_tween().set_trans(Tween.TRANS_BACK).tween_property(_turret, "rotation:y", TAU * power / 4.0, 0.3)
	_knock(0.45)
	_describe()


func change_light() -> void:
	light = (light + 1) % LIGHTS.size()
	sound("greenhouse_dial", STAGE, -10.0, 0.9 + 0.1 * light)
	_describe()


## Turns the knob to where this slide is sharp.
func sharpen() -> void:
	focus = _best


## How soft the view is, as a part of its width. 0 is sharp.
func softness() -> float:
	return maxf(absf(focus - _best) - 0.03, 0.0) * DEPTHS[power]


## Exposes a plate and hangs the print on the board.
func photograph() -> void:
	if _canvas == null:
		return
	sound("hospital_lab_shutter", EYE, -8.0)
	var picture := _canvas.get_texture().get_image()
	if picture == null or picture.is_empty():
		return
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(PRINT, PRINT, Image.INTERPOLATE_LANCZOS)
	prints.push_front({"slide": slide, "picture": Marshalls.raw_to_base64(picture.save_jpg_to_buffer(0.82))})
	prints.resize(mini(prints.size(), HANGING))
	_show_prints()
	Captions.say(self, "One more for the board.", 2.0)
	fact("hospital_lab_photograph")


func _knock(amount := 0.8) -> void:
	_best = 0.45 * sin(slide * 2.3 + power * 1.3)
	focus = clampf(_best + (amount if focus >= _best else -amount) * randf_range(0.75, 1.0), -1.3, 1.3)


func _set_lit(now: bool) -> void:
	if now != lit:
		sound("switch", Vector3(-0.14, 0.05, -0.1), -14.0, 1.2)
	lit = now
	_bulb.emission_energy_multiplier = 2.2 if lit else 0.03


func _open() -> void:
	if _overlay == null:
		_build()
	_field = FIELDS[power]
	_light = float(light)
	_knock(0.4)
	_lay_out()
	set_process(true)
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_overlay.show()
	_show_part(0.0)
	var tween := _overlay.create_tween()
	tween.tween_interval(Player.STATION_SECONDS * 0.7)
	tween.tween_method(_show_part, 0.0, 1.0, 0.25)
	_station.say_hint("[A] [D]  Slide    [W] [S]  Focus    [Mouse]  Move    [Space]  Lens    [Q]  Light    [E]  Lamp    [F]  Photograph")


func _show_part(part: float) -> void:
	_eye.set_shader_parameter(&"shown", part)
	_title.modulate.a = part
	_under.modulate.a = part


func _close() -> void:
	set_process(false)
	_overlay.hide()
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.0011 * Settings.mouse_sensitivity
		_move(by)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_turn(0.05 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else -0.05)
	elif (InputMap.has_action(Hands.USE) and event.is_action_pressed(Hands.USE)) or (event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_F):
		photograph()
	elif event.is_action_pressed(&"interact"):
		_set_lit(not lit)
		_idle = 0.0
	elif event.is_action_pressed(&"fire"):
		change_power()
	elif event.is_action_pressed(&"extra"):
		change_light()
	elif event.is_action_pressed(&"right"):
		put_in(slide + 1)
	elif event.is_action_pressed(&"left"):
		put_in(slide - 1)


func _move(by: Vector2) -> void:
	if by != Vector2.ZERO:
		stage = (stage + by * _field).limit_length(EDGE)
		_idle = 0.0


func _turn(by: float) -> void:
	focus = clampf(focus + by, -1.3, 1.3)
	_knobs.rotation.x += by * 3.0
	if by != 0.0:
		_idle = minf(_idle, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_turn(-_station.stick().y * delta * [0.8, 0.65, 0.5, 0.4][power])
	_move(Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * delta * 0.5)
	_field = lerpf(_field, FIELDS[power], 1.0 - exp(-7.0 * delta))
	_light = move_toward(_light, float(light), delta * 3.0)
	# In the unlabeled one somebody notices, if they are not moved about.
	_idle += delta
	var noticed := slide == UNLABELED and power >= 1 and softness() < 0.01 and _idle > 5.0
	_awake = move_toward(_awake, 1.0 if noticed else 0.0, delta * (0.5 if noticed else 2.5))
	_lamp_was = lerpf(_lamp_was, 1.0 if lit else 0.0, 1.0 - exp(-1.1 * delta)) # Their lamp follows yours.
	_picture.set_shader_parameter(&"slide", slide)
	_picture.set_shader_parameter(&"stage", stage)
	_picture.set_shader_parameter(&"field", _field)
	_picture.set_shader_parameter(&"clock", _clock)
	_picture.set_shader_parameter(&"lighting", _light)
	_picture.set_shader_parameter(&"depth", focus - _best)
	_picture.set_shader_parameter(&"awake", smoothstep(0.0, 1.0, _awake))
	_picture.set_shader_parameter(&"lamp", _lamp_was)
	_eye.set_shader_parameter(&"blur", softness())
	_eye.set_shader_parameter(&"bright", BRIGHT[power] * (1.0 if lit else 0.13))
	var window := get_viewport().get_visible_rect().size
	_eye.set_shader_parameter(&"aspect", window.x / window.y)


func _describe() -> void:
	if _title != null:
		_title.text = "%d.  %s" % [slide + 1, SLIDES[slide][0]]
		_under.text = "%s\n\n%dx\n%s" % [SLIDES[slide][1], POWERS[power], LIGHTS[light]]


func _build() -> void:
	_canvas = SubViewport.new()
	_canvas.size = Vector2i.ONE * PIXELS
	_canvas.disable_3d = true
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_canvas)
	var sheet := ColorRect.new()
	sheet.size = Vector2.ONE * PIXELS
	_picture = HospitalLab.shader("slides")
	sheet.material = _picture
	_canvas.add_child(sheet)
	_overlay = CanvasLayer.new()
	_overlay.layer = 0 # Behind the game's own words.
	_overlay.hide()
	add_child(_overlay)
	var window := ColorRect.new()
	window.set_anchors_preset(Control.PRESET_FULL_RECT)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eye = HospitalLab.shader("eyepiece")
	_eye.set_shader_parameter(&"seen", _canvas.get_texture())
	window.material = _eye
	_overlay.add_child(window)
	_title = Label.new()
	Lettering.apply(_title, "hand", 44, Color("e4d6b0"))
	_title.position = Vector2(32, 26)
	_overlay.add_child(_title)
	_under = Label.new()
	Lettering.apply(_under, "typed", 17, Color("b8ab88"))
	_under.position = Vector2(34, 88)
	_under.size = Vector2(230, 0)
	_under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(_under)


func _lay_out() -> void:
	for i: int in _glasses.size():
		if i == slide:
			_glasses[i].transform = Transform3D(Basis(Vector3.UP, PI / 2.0), STAGE)
		else:
			_glasses[i].transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.16), BOX + Vector3((i - 4.5) * 0.0262, 0.044, 0.004))
	_turret.rotation.y = TAU * power / 4.0
	if _change != null:
		_change.prompt = "Next slide: " + String(SLIDES[(slide + 1) % SLIDES.size()][0]).to_lower()
	_describe()


func _show_prints() -> void:
	for i: int in HANGING:
		_hanging[i].visible = i < prints.size()
		if i >= prints.size():
			continue
		var picture := Image.new()
		if picture.load_jpg_from_buffer(Marshalls.base64_to_raw(String(prints[i].get("picture", "")))) != OK:
			_hanging[i].hide()
			continue
		picture.generate_mipmaps()
		var look := StandardMaterial3D.new()
		look.roughness = 0.35
		look.albedo_texture = ImageTexture.create_from_image(picture)
		_hanging[i].material_override = look
		_hanging_words[i].text = String(SLIDES[clampi(int(prints[i].get("slide", 0)), 0, SLIDES.size() - 1)][0])


func _make_model() -> void:
	var enamel := "#15161a r0.18"
	var brass := HospitalLab.BRASS
	var arm: Array[Vector2] = [Vector2(-0.105, 0.0), Vector2(-0.045, 0.0), Vector2(-0.062, 0.09), Vector2(-0.066, 0.16), Vector2(-0.05, 0.215), Vector2(-0.018, 0.246), Vector2(0.02, 0.252), Vector2(0.02, 0.285), Vector2(-0.03, 0.284), Vector2(-0.078, 0.252), Vector2(-0.102, 0.2), Vector2(-0.112, 0.1)]
	var tilt := 0.42 # The tube leans toward whoever looks.
	var tube_at := Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 0.27, 0.03))
	var foot: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.15, 0.022, 0.05), 0.009, enamel), Vector3(0, 0.011, -0.075)],
		[Blocks.rounded_mesh(Vector3(0.04, 0.02, 0.19), 0.009, enamel), HospitalLab.turned(Vector3(-0.058, 0.01, 0.02), Vector3(0, -6, 0))],
		[Blocks.rounded_mesh(Vector3(0.04, 0.02, 0.19), 0.009, enamel), HospitalLab.turned(Vector3(0.058, 0.01, 0.02), Vector3(0, 6, 0))],
		[Shapes.prism(PackedVector2Array(arm), 0.034, Blocks.material(enamel)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0, 0.02, 0))],
		# Stage, clips, condenser and mirror
		[Blocks.rounded_mesh(Vector3(0.13, 0.01, 0.125), 0.004, enamel), Vector3(0, 0.12, 0.025)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.03, 0.04), 0.006, enamel), Vector3(0, 0.107, -0.045)],
		[Blocks.box_mesh(Vector3(0.007, 0.0014, 0.06), HospitalLab.STEEL), HospitalLab.turned(Vector3(-0.036, 0.129, 0.02), Vector3(0, 14, 0))],
		[Blocks.box_mesh(Vector3(0.007, 0.0014, 0.06), HospitalLab.STEEL), HospitalLab.turned(Vector3(0.036, 0.129, 0.02), Vector3(0, -14, 0))],
		[Blocks.cylinder_mesh(Vector3(0.04, 0.03, 0.04), brass), Vector3(0, 0.099, 0.035)],
		[Blocks.cylinder_mesh(Vector3(0.05, 0.007, 0.05), brass), Vector3(0, 0.083, 0.035)],
		[Blocks.cylinder_mesh(Vector3(0.006, 0.014, 0.006), brass), HospitalLab.turned(Vector3(0.028, 0.083, 0.035), Vector3(0, 0, 90))],
		# The body tube, prism and eyepiece
		[Shapes.sphere(Vector3(0.062, 0.05, 0.066), Blocks.material(enamel), 18), Vector3(0, 0.268, 0.03)],
		[Blocks.cylinder_mesh(Vector3(0.036, 0.1, 0.036), enamel), tube_at * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))],
		[Blocks.cylinder_mesh(Vector3(0.04, 0.008, 0.04), brass), tube_at * Transform3D(Basis.IDENTITY, Vector3(0, 0.098, 0))],
		[Blocks.cylinder_mesh(Vector3(0.028, 0.03, 0.028), brass), tube_at * Transform3D(Basis.IDENTITY, Vector3(0, 0.115, 0))],
		[Blocks.cylinder_mesh(Vector3(0.034, 0.01, 0.034), HospitalLab.BLACK), tube_at * Transform3D(Basis.IDENTITY, Vector3(0, 0.133, 0))],
		[Blocks.cylinder_mesh(Vector3(0.018, 0.001, 0.018), "#9fb4d8 r0.05"), tube_at * Transform3D(Basis.IDENTITY, Vector3(0, 0.1385, 0))],
		[Blocks.rounded_mesh(Vector3(0.05, 0.004, 0.02), 0.001, brass), Vector3(0, 0.0235, -0.075)],
	]
	part(HospitalLab.joined(foot), Vector3.ZERO)
	_knobs = pivot(Vector3(0, 0.085, -0.082))
	var dials: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		dials.append([Blocks.cylinder_mesh(Vector3(0.044, 0.014, 0.044), brass), HospitalLab.turned(Vector3(side * 0.032, 0, 0), Vector3(0, 0, 90))])
		dials.append([Blocks.cylinder_mesh(Vector3(0.024, 0.016, 0.024), brass), HospitalLab.turned(Vector3(side * 0.046, 0, 0), Vector3(0, 0, 90))])
	part(HospitalLab.joined(dials), Vector3.ZERO, _knobs)
	_turret = pivot(Vector3(0, 0.246, 0.026))
	var barrels: Array[Array] = [[Shapes.sphere(Vector3(0.056, 0.022, 0.056), Blocks.material(brass), 18), Vector3.ZERO]]
	for i: int in 4:
		var turn := Basis(Vector3.UP, -TAU * i / 4.0)
		var lean := turn * Basis(Vector3.RIGHT, -0.42)
		var long := 0.034 + 0.011 * i
		barrels.append([Blocks.cylinder_mesh(Vector3(0.019, long, 0.019), brass), Transform3D(lean, turn * Vector3(0, -0.006 - long * 0.5, 0.012 + long * 0.22))])
		barrels.append([Blocks.cylinder_mesh(Vector3(0.0115, 0.01, 0.0115), HospitalLab.STEEL), Transform3D(lean, turn * Vector3(0, -0.009 - long, 0.014 + long * 0.42))])
	part(HospitalLab.joined(barrels), Vector3.ZERO, _turret)
	# The lamp: a black house with a ground-glass window, on a post behind.
	part(HospitalLab.joined([
		[Blocks.cylinder_mesh(Vector3(0.08, 0.012, 0.08), HospitalLab.BLACK), Vector3(-0.14, 0.006, -0.1)],
		[Blocks.rounded_mesh(Vector3(0.062, 0.06, 0.08), 0.014, enamel), HospitalLab.turned(Vector3(-0.14, 0.058, -0.1), Vector3(0, 38, 0))],
		[Blocks.cylinder_mesh(Vector3(0.044, 0.014, 0.044), brass), Transform3D(Basis(Vector3.UP, 0.66) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.115, 0.056, -0.067))],
		[Shapes.tube(PackedVector3Array([Vector3(-0.17, 0.05, -0.13), Vector3(-0.2, 0.01, -0.16), Vector3(-0.26, 0.004, -0.2), Vector3(-0.36, 0.004, -0.24)]), 0.003, Blocks.material(HospitalLab.BLACK), 6), Vector3.ZERO],
	]), Vector3.ZERO)
	_bulb = (Blocks.material("#ffe9bc r0.4 g2.2") as StandardMaterial3D).duplicate() as StandardMaterial3D
	var pane := cylinder(0.017, 0.002, Vector3(-0.1105, 0.056, -0.0605), "#ffe9bc r0.4 g2.2")
	pane.material_override = _bulb
	pane.basis = Basis(Vector3.UP, 0.66) * Basis(Vector3.RIGHT, PI / 2.0)
	var under := cylinder(0.011, 0.0008, Vector3(0, 0.1254, 0.035), "#ffe9bc r0.4 g2.2")
	under.material_override = _bulb


func _make_box() -> void:
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.31, 0.012, 0.096), 0.004, "hospital_birch"), BOX + Vector3(0, 0.006, 0)],
		[Blocks.rounded_mesh(Vector3(0.31, 0.036, 0.009), 0.003, "hospital_birch"), BOX + Vector3(0, 0.018, 0.044)],
		[Blocks.rounded_mesh(Vector3(0.31, 0.036, 0.009), 0.003, "hospital_birch"), BOX + Vector3(0, 0.018, -0.044)],
		[Blocks.rounded_mesh(Vector3(0.009, 0.036, 0.096), 0.003, "hospital_birch"), BOX + Vector3(0.15, 0.018, 0)],
		[Blocks.rounded_mesh(Vector3(0.009, 0.036, 0.096), 0.003, "hospital_birch"), BOX + Vector3(-0.15, 0.018, 0)],
		[Blocks.box_mesh(Vector3(0.1, 0.018, 0.001), HospitalLab.PAPER), BOX + Vector3(0, 0.018, 0.049)],
	]), Vector3.ZERO)
	words("SLIDES. PLEASE WASH FIRST", 0.0068, BOX + Vector3(0, 0.018, 0.0502), HospitalLab.INK, "typed")
	const SPOTS: Array[String] = ["#5f9a4a", "#a02a20", "#cfe0f4", "#1c3a90", "#b8602a", "#f0f4f6", "#e8e0c8", "#d8c070", "#f2ead0", "#3a3a3a"]
	for i: int in SLIDES.size():
		var node := pivot(Vector3.ZERO)
		_glasses.append(node)
		var spot := Blocks.cylinder_mesh(Vector3(0.015, 0.0007, 0.015), SPOTS[i] + " r0.3")
		spot.radial_segments = 14
		var pieces: Array[Array] = [
			[Blocks.box_mesh(Vector3(0.022, 0.0012, 0.066), "#cfe4e2 r0.05 a0.45"), Vector3.ZERO],
			[spot, Vector3(0, 0.0008, 0.004)],
			[Blocks.box_mesh(Vector3(0.0216, 0.0006, 0.016), HospitalLab.PAPER), Vector3(0, 0.0009, -0.024)],
		]
		part(HospitalLab.joined(pieces), Vector3.ZERO, node)
		var number := words(str(i + 1) if i != UNLABELED else "?", 0.012, Vector3(0, 0.0014, -0.024), HospitalLab.INK, "hand", node)
		number.rotation.x = -PI / 2.0


func _make_board() -> void:
	var board := pivot(BOARD)
	board.rotation = Vector3(-0.16, -0.32, 0)
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.38, 0.42, 0.012), 0.004, "hospital_birch"), Vector3(0, 0.215, 0)],
		[Blocks.box_mesh(Vector3(0.352, 0.392, 0.003), "#b48c5c r0.95"), Vector3(0, 0.215, 0.006)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.36, 0.01), 0.003, "hospital_birch"), HospitalLab.turned(Vector3(0, 0.18, -0.07), Vector3(20, 0, 0))],
	]), Vector3.ZERO, board)
	words("SEEN LATELY", 0.018, Vector3(0, 0.391, 0.009), Color("17307f"), "sign", board)
	for i: int in HANGING:
		var at := Vector3(-0.084 + 0.168 * (i % 2), 0.292 - 0.172 * (i / 2), 0.0095)
		var sheet := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.128
		sheet.mesh = quad
		sheet.position = at
		sheet.rotation.z = [0.03, -0.04, -0.02, 0.05][i]
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		board.add_child(sheet)
		sheet.hide()
		_hanging.append(sheet)
		box(Vector3(0.146, 0.164, 0.0008), Vector3(0, -0.009, -0.0008), "#f2efe6 r0.6", sheet)
		_hanging_words.append(words("", 0.013, Vector3(0, -0.0765, 0.0003), HospitalLab.BLUE_INK, "hand", sheet))
		ball(0.0045, Vector3(0, 0.067, 0.002), "#17307f r0.3", sheet)
