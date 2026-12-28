extends Prop
## A brass microscope with a box of slides. In use, the window becomes the view
## down the eyepiece: pick a slide, focus, move the stage and change the power.

const SLIDES: Array[String] = [
	"Pond water, Central Park", "Diatoms, arranged by hand", "Snow crystal, a cast in resin",
	"Wing scales, Blue Morpho", "Onion skin, stained", "Foraminifera, deep-sea sand", "Dust, level 6",
]
const POWERS: Array[int] = [40, 100, 400]
const FIELDS: Array[float] = [5.0, 1.8, 0.42]
const DEPTHS: Array[float] = [0.6, 1.4, 3.2] # How touchy the focus is at each power.
const PIXELS := 960
const EDGE := 3.2 # How far the stage moves from the middle.

var slide := 0
var power := 0
var stage := Vector2.ZERO
var focus := 0.7

var _best := 0.0 # Where this slide is sharp.
var _station: PropStation
var _canvas: SubViewport
var _picture: ShaderMaterial
var _eye: ShaderMaterial
var _overlay: CanvasLayer
var _words: Label
var _turret: Node3D
var _knob: Node3D
var _clock := 0.0
var _lamp: OmniLight3D


func _ready() -> void:
	remember()
	_turret = pivot(Vector3(0, 1.12, -0.02))
	for i: int in 3:
		var barrel := pivot(Vector3.ZERO, _turret)
		barrel.rotation.y = TAU * i / 3.0
		var tip := cylinder(0.011, 0.05 + 0.012 * i, Vector3(0, -0.03, 0.022), "museum_brass", barrel)
		tip.rotation.x = -0.45
	_knob = pivot(Vector3(0.058, 1.0, -0.1))
	cylinder(0.026, 0.02, Vector3.ZERO, "museum_brass", _knob).rotation.z = PI / 2.0
	box(Vector3(0.022, 0.006, 0.05), Vector3.ZERO, "#15130f", _knob)
	_lamp = lamp(Vector3(0, 0.93, 0.03), Color("ffe6bc"), 0.5, 0.8)
	_station = station("Look into the microscope", "[1] - [7]  Slide     [WASD]  Move     [Q] [E]  Focus     [Space]  Power",
			Vector3(0.4, 0.55, 0.4), Vector3(0, 1.1, 0), Vector3(0, 1.43, 0.17), Vector3(0, 1.2, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_open)
	_station.finished.connect(_close)
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	var moved := _station.stick() * FIELDS[power] * 0.42 * delta
	if moved != Vector2.ZERO:
		stage = (stage + moved).limit_length(EDGE)
	var turned := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	if turned != 0.0:
		focus = clampf(focus + turned * delta * (0.55 if power < 2 else 0.3), -1.0, 1.0)
		_knob.rotation.x += turned * delta * 3.0
	_draw_view()


func pick(new_slide: int) -> void:
	slide = clampi(new_slide, 0, SLIDES.size() - 1)
	stage = Vector2.ZERO
	# Every slide is a little thicker or thinner than the last.
	_best = [0.1, -0.35, 0.4, -0.15, 0.3, -0.45, 0.05][slide]
	focus = clampf(_best + (0.45 if slide % 2 == 0 else -0.45), -1.0, 1.0)
	sound("museum_small_tap", Vector3(0, 1.0, 0), -16.0, 1.4)
	_describe()


func change_power() -> void:
	power = (power + 1) % POWERS.size()
	sound("museum_small_objective", Vector3(0, 1.1, 0), -8.0)
	create_tween().set_trans(Tween.TRANS_BACK).tween_property(_turret, "rotation:y", _turret.rotation.y + TAU / 3.0, 0.3)
	_describe()


## How blurred the view is, from 0 to 1.
func blur() -> float:
	return clampf(absf(focus - _best) * DEPTHS[power] - 0.02, 0.0, 1.0)


func capture() -> Dictionary:
	return {"slide": slide, "power": power}


func restore(state: Dictionary) -> void:
	slide = int(state.slide)
	power = int(state.power)


func _open() -> void:
	if _overlay == null:
		_build()
	pick(slide)
	focus = _best + 0.25
	set_process(true)
	await get_tree().create_timer(Player.STATION_SECONDS * 0.9).timeout
	if _station.in_use():
		_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_overlay.show()


func _close() -> void:
	set_process(false)
	if _overlay != null:
		_overlay.hide()
		_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _build() -> void:
	_canvas = SubViewport.new()
	_canvas.size = Vector2i.ONE * PIXELS
	_canvas.disable_3d = true
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_canvas)
	add_child(_canvas)
	var sheet := ColorRect.new()
	sheet.size = Vector2.ONE * PIXELS
	_picture = ShaderMaterial.new()
	_picture.shader = load("res://game/props/museum/small/slides.gdshader") as Shader
	sheet.material = _picture
	_canvas.add_child(sheet)
	_overlay = CanvasLayer.new()
	_overlay.layer = 0 # Behind the game's own words.
	_overlay.hide()
	add_child(_overlay)
	var window := ColorRect.new()
	window.set_anchors_preset(Control.PRESET_FULL_RECT)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eye = ShaderMaterial.new()
	_eye.shader = load("res://game/props/museum/small/eyepiece.gdshader") as Shader
	_eye.set_shader_parameter("seen", _canvas.get_texture())
	window.material = _eye
	_overlay.add_child(window)
	_words = Label.new()
	Lettering.apply(_words, "serif", 24, Color("c8b88e"))
	_words.position = Vector2(48, 40)
	_overlay.add_child(_words)


func _draw_view() -> void:
	_picture.set_shader_parameter("slide", slide)
	_picture.set_shader_parameter("stage", stage)
	_picture.set_shader_parameter("field", FIELDS[power])
	_picture.set_shader_parameter("clock", _clock)
	_eye.set_shader_parameter("blur", blur())
	_eye.set_shader_parameter("bright", [1.0, 0.95, 0.88][power])
	var window := get_viewport().get_visible_rect().size
	_eye.set_shader_parameter("shape", Vector2(window.x / window.y, 1.0))


func _describe() -> void:
	if _words != null:
		_words.text = "%d.  %s\n%dx" % [slide + 1, SLIDES[slide], POWERS[power]]


func _on_pressed(event: InputEvent) -> void:
	var chosen := Captions.picked(event)
	if chosen >= 0 and chosen < SLIDES.size():
		pick(chosen)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_ENTER]:
		change_power()
