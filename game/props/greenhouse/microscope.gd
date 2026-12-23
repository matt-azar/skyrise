extends Prop
## A brass microscope with a tray of eight slides. Its lamp has to be lit to see
## much, and every slide has to be brought into focus.

## Name, what it is, and a line in the preparer's hand.
const SLIDES: Array[Array] = [
	["Onion skin", "Allium cepa, stained with iodine", "Where everyone begins."],
	["Breathing leaf", "Stomata of a dayflower", "They open and shut. Be patient."],
	["Moss leaf", "Mnium, one cell thick", "From the north side of the tree."],
	["Pollen", "Mallow, primrose, lily and pine", "Swept from the bench in one morning."],
	["Pond water", "One drop, from under the lilies", "Changed daily. I do not know by whom."],
	["Arranged diatoms", "Four hundred and six, laid by hand", "One was lost. We heard it land."],
	["Privet leaf", "Cut across and stained twice", "Skin, pillars, sponge, skin."],
	["", "", "Not one of ours."],
]
const TINTS: Array[String] = ["#c98a2e", "#6fa054", "#3f7a34", "#d8a03c", "#b9d0b0", "#d9dfe6", "#c25a72", "#dcb45a"]
const POWERS: Array[int] = [40, 100, 400]
## Micrometers across the view at each power.
const FIELDS: Array[float] = [1600.0, 640.0, 160.0]
## How quickly each power goes soft.
const DEPTHS: Array[float] = [0.05, 0.11, 0.24]
const PIXELS := 1000
const EYE := Vector3(0, 1.2, 0.045)
const STAGE := Vector3(0, 0.929, 0.05)
const TRAY := Vector3(-0.34, 0.788, 0.1)
const BULB := Vector3(0.33, 1.0, 0.03)
const REACH := 960.0
const WINDOW := Vector2(46, 34)
const UNLABELLED := 7

var slide := 0
var power := 0
## The knob. Sharp when it meets `_sharp`, which every slide has its own.
var focus := 0.0
var pan := Vector2.ZERO
var lit := true

var _station: PropStation
var _glasses: Array[Node3D] = []
var _change: Interactable
var _switch: Interactable
var _glow: StandardMaterial3D
var _light: OmniLight3D
var _overlay: CanvasLayer
var _picture: SubViewport
var _specimen: ShaderMaterial
var _lens: ShaderMaterial
var _label: SlideLabel
var _sharp := 0.0
var _field := 1600.0
var _bright := 1.0
var _time := 0.0
var _next_dark := 0.0
var _dark := PackedVector3Array()
var _ticks := 0


func _ready() -> void:
	remember()
	_dark.resize(32)
	_dark.fill(Vector3(9999, 9999, 0))
	for i: int in SLIDES.size():
		_glasses.append(_make_glass(i))
	_make_lamp()
	_station = station("Look into the microscope", "[A] [D]  Slide     [W] [S]  Focus     [Mouse]  Move     [E]  Closer     [Q]  Farther",
			Vector3(0.16, 0.42, 0.24), Vector3(0, 0.99, 0.02), EYE, EYE + Vector3.DOWN)
	_station.field_of_view = 60.0
	_station.began.connect(_look)
	_station.finished.connect(_look_away)
	_station.pressed.connect(_on_pressed)
	_change = handle("", Vector3(0.36, 0.05, 0.14), TRAY + Vector3(0, 0.02, 0), func(_player: Player) -> void: change(1))
	set_process(false)
	_lay_out()


func capture() -> Dictionary:
	return {"slide": slide, "power": power, "lit": lit}


func restore(state: Dictionary) -> void:
	slide = clampi(int(state.get("slide", 0)), 0, SLIDES.size() - 1)
	power = clampi(int(state.get("power", 0)), 0, POWERS.size() - 1)
	_set_lit(bool(state.get("lit", true)))
	_lay_out()


## Puts the next slide on the stage, or the one before.
func change(step: int) -> void:
	slide = posmod(slide + step, SLIDES.size())
	pan = Vector2.ZERO
	sound("greenhouse_slide", STAGE, -8.0, randf_range(0.95, 1.06))
	_knock()
	_lay_out()


func magnify(step: int) -> void:
	var next := clampi(power + step, 0, POWERS.size() - 1)
	if next == power:
		return
	power = next
	sound("greenhouse_lens", STAGE, -10.0, 0.9 + 0.1 * power)
	_knock(0.3)
	if _label != null:
		_label.power = POWERS[power]


## Turns the knob to where the view is sharp.
func sharpen() -> void:
	focus = _sharp


## How soft the view is now, from 0 for sharp.
func softness() -> float:
	return absf(focus - _sharp) * DEPTHS[power]


## A new slide or lens is never quite in focus.
func _knock(amount := 0.75) -> void:
	_sharp = 0.4 * sin(slide * 2.3 + power * 1.1)
	focus = clampf(_sharp + (amount if focus >= _sharp else -amount) * randf_range(0.7, 1.0), -1.2, 1.2)


func _look() -> void:
	if _overlay == null:
		_make_view()
	_field = FIELDS[power]
	_knock(0.5)
	_lay_out()
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_overlay.show()
	_lens.set_shader_parameter(&"shown", 0.0)
	_label.modulate.a = 0.0
	var tween := _overlay.create_tween()
	tween.tween_interval(Player.STATION_SECONDS * 0.7)
	tween.tween_method(func(part: float) -> void:
		_lens.set_shader_parameter(&"shown", part)
		_label.modulate.a = part, 0.0, 1.0, 0.25)
	set_process(true)


func _look_away() -> void:
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_overlay.hide()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative * 0.0011 * Settings.mouse_sensitivity)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_turn_knob(0.05 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else -0.05)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		magnify(1)
	elif event.is_action_pressed(&"extra"):
		magnify(-1)
	elif not _is_arrow(event):
		if event.is_action_pressed(&"right"):
			change(1)
		elif event.is_action_pressed(&"left"):
			change(-1)


## The arrow keys count as walking keys elsewhere, but move the slide here.
func _is_arrow(event: InputEvent) -> bool:
	return event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]


func _process(delta: float) -> void:
	_time += delta
	var arrows := Vector2(
			float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_move((arrows + stick).limit_length() * delta * 0.55)
	if arrows.y == 0.0:
		_turn_knob(Input.get_axis(&"back", &"forward") * delta * [0.7, 0.55, 0.4][power])
	_field = lerpf(_field, FIELDS[power], 1.0 - exp(-7.0 * delta))
	_bright = lerpf(_bright, 1.0 if lit else 0.2, 1.0 - exp(-6.0 * delta))
	if slide == UNLABELLED:
		_put_out(delta)
	_specimen.set_shader_parameter(&"slide", slide)
	_specimen.set_shader_parameter(&"pan", pan)
	_specimen.set_shader_parameter(&"field", _field)
	_specimen.set_shader_parameter(&"seconds", _time)
	_specimen.set_shader_parameter(&"dark", _dark)
	_lens.set_shader_parameter(&"blur", softness())
	_lens.set_shader_parameter(&"brightness", _bright)
	_lens.set_shader_parameter(&"lamp", Color("fff4dc") if lit else Color("93b4e6"))
	var screen := _overlay.get_viewport().get_visible_rect().size
	_lens.set_shader_parameter(&"aspect", screen.x / screen.y)
	_label.fit(screen)


func _move(by: Vector2) -> void:
	pan = (pan + by * _field).limit_length(REACH)


func _turn_knob(by: float) -> void:
	focus = clampf(focus + by, -1.3, 1.3)
	var tick := floori(focus * 12.0)
	if by != 0.0 and tick != _ticks:
		sound("click", STAGE, -34.0, 1.7)
	_ticks = tick


## Somebody goes home, now and then, in the slide nobody labeled.
func _put_out(delta: float) -> void:
	for i: int in _dark.size():
		if _dark[i].z > 0.0:
			_dark[i].z = minf(_dark[i].z + delta * 9.0, 1.0)
	if power < 2 or softness() > 0.03:
		_next_dark = maxf(_next_dark, _time + 2.5)
	elif _time > _next_dark:
		_next_dark = _time + randf_range(2.5, 7.0)
		var spot := pan + Vector2.from_angle(randf() * TAU) * randf_range(8.0, 55.0)
		var window := (spot / WINDOW).floor()
		if not is_lit(window):
			return
		for i: int in _dark.size():
			if _dark[i].z == 0.0:
				_dark[i] = Vector3(window.x, window.y, 0.01)
				sound("click", STAGE, -30.0, 0.7)
				return


## Whether the light in one window is on. The shader does the same sum.
func is_lit(window: Vector2) -> bool:
	var x := int(window.x)
	var y := int(window.y)
	if posmod(x * x * 3 + y * 5 + x * y * 7, 9) == 0:
		return false
	for gone: Vector3 in _dark:
		if gone.x == window.x and gone.y == window.y:
			return false
	return true


func _lay_out() -> void:
	for i: int in _glasses.size():
		if i == slide:
			_glasses[i].position = STAGE
			_glasses[i].rotation.y = PI / 2.0
		else:
			_glasses[i].position = TRAY + Vector3((i - 3.5) * 0.041, 0.006, 0)
			_glasses[i].rotation.y = 0.0
	var next := String(SLIDES[(slide + 1) % SLIDES.size()][0])
	if _change != null:
		_change.prompt = "Put in the next slide: " + (next.to_lower() if not next.is_empty() else "no label")
	if _label != null:
		_label.show_slide(slide, POWERS[power])


func _make_glass(i: int) -> Node3D:
	var glass := pivot(Vector3.ZERO)
	box(Vector3(0.026, 0.0012, 0.076), Vector3.ZERO, "#cfe4e2 r0.05 a0.35", glass)
	var spot := cylinder(0.0085, 0.0006, Vector3(0, 0.001, 0), TINTS[i], glass)
	(spot.mesh as CylinderMesh).radial_segments = 14
	if i != UNLABELLED:
		box(Vector3(0.0255, 0.0006, 0.019), Vector3(0, 0.0009, 0.027), "#e9dfc4 r0.9", glass)
		var number := words(str(i + 1), 0.013, Vector3(0, 0.0014, 0.027), Color("3a2c1c"), "serif_bold", glass)
		number.rotation.x = -PI / 2.0
	return glass


func _make_lamp() -> void:
	_glow = Blocks.paint("#ffdca4 g3").duplicate() as StandardMaterial3D
	part(Shapes.sphere(Vector3(0.045, 0.06, 0.045), _glow, 14), BULB)
	_light = lamp(BULB + Vector3(-0.02, -0.05, 0.05), Color("ffd9a0"), 0.55, 1.5)
	_switch = handle("Turn off the lamp", Vector3(0.2, 0.36, 0.2), Vector3(0.36, 0.94, 0.03), func(_player: Player) -> void:
		sound("click", BULB, -8.0)
		_set_lit(not lit))


func _set_lit(now: bool) -> void:
	lit = now
	_glow.emission_energy_multiplier = 3.0 if lit else 0.0
	_glow.albedo_color = Color("ffdca4") if lit else Color("8a867c")
	_light.visible = lit
	_switch.prompt = "Turn off the lamp" if lit else "Turn on the lamp"


func _make_view() -> void:
	_picture = SubViewport.new()
	_picture.size = Vector2i.ONE * PIXELS
	_picture.disable_3d = true
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	var sheet := ColorRect.new()
	sheet.size = Vector2.ONE * PIXELS
	_specimen = ShaderMaterial.new()
	_specimen.shader = load("res://game/props/greenhouse/specimen.gdshader") as Shader
	sheet.material = _specimen
	_picture.add_child(sheet)
	_overlay = CanvasLayer.new()
	_overlay.layer = 0 # Under the hints.
	add_child(_overlay)
	var view := ColorRect.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens = ShaderMaterial.new()
	_lens.shader = load("res://game/props/greenhouse/eyepiece.gdshader") as Shader
	_lens.set_shader_parameter(&"picture", _picture.get_texture())
	view.material = _lens
	_overlay.add_child(view)
	_label = SlideLabel.new()
	_overlay.add_child(_label)


## The paper label of the slide in view, printed the way instrument makers did.
class SlideLabel extends Control:
	const SHAPE := Vector2(400, 236)
	const PAPER := Color("e6dcc0")
	const INK := Color("2c2418")

	var power := 40:
		set(value):
			power = value
			queue_redraw()
	var _slide := 0
	var _fonts: Dictionary[String, FontVariation] = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = SHAPE

	func show_slide(slide: int, new_power: int) -> void:
		_slide = slide
		power = new_power

	## Stands in the corner beside the round view, whatever the screen's shape.
	func fit(screen: Vector2) -> void:
		var room := (screen.x - screen.y * 0.92) / 2.0
		scale = Vector2.ONE * clampf(room * 1.08 / SHAPE.x, screen.y * 0.0007, screen.y * 0.0009)
		position = Vector2(screen.y * 0.035, screen.y * 0.965 - SHAPE.y * scale.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, SHAPE), PAPER)
		draw_rect(Rect2(Vector2(9, 9), SHAPE - Vector2(18, 18)), INK, false, 3.0, true)
		draw_rect(Rect2(Vector2(15, 15), SHAPE - Vector2(30, 30)), INK, false, 1.0, true)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at := Vector2(9, 9) + corner * (SHAPE - Vector2(18, 18))
			var inward := Vector2.ONE - corner * 2.0
			draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), PAPER)
			for turn: int in 3:
				draw_arc(at + inward * (8.0 + turn * 5.0), 8.0 + turn * 5.0, 0, TAU, 30, INK, 1.0, true)
		var words: Array = SLIDES[_slide]
		_line("VERDIGRIS BOTANICAL SOCIETY", "serif", 15, 48, 2.0)
		draw_line(Vector2(60, 58), Vector2(SHAPE.x - 60, 58), INK, 1.0, true)
		if String(words[0]).is_empty():
			draw_line(Vector2(110, 112), Vector2(SHAPE.x - 110, 112), INK, 1.0, true)
			draw_line(Vector2(80, 136), Vector2(SHAPE.x - 80, 136), INK, 1.0, true)
		else:
			_line(String(words[0]).to_upper(), "serif_bold", 27, 98, 1.0)
			_line(words[1], "serif", 18, 126, 0.0)
		_line(words[2], "hand", 25, 164, 0.0, Color("3c4a78"))
		_line("No. %s     × %d" % [str(_slide + 1) if _slide != UNLABELLED else "—", power], "serif_bold", 21, 204, 0.0)

	## A centered line, made smaller if it is too long.
	func _line(text: String, font_id: String, points: int, y: float, spread: float, color := INK) -> void:
		var key := font_id + str(spread)
		if not _fonts.has(key): # Drawing needs them to stay alive.
			_fonts[key] = FontVariation.new()
			_fonts[key].base_font = Lettering.font(font_id)
			_fonts[key].spacing_glyph = int(spread)
		var font := _fonts[key]
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		while wide > SHAPE.x - 52 and points > 9:
			points -= 1
			wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(font, Vector2((SHAPE.x - wide) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
