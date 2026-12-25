class_name LullGalleryStereoscope
extends Prop
## A stereoscope on a stand, with eight real cards of old New York. Moving the head
## from one eye to the other shows the depth in them.

const TITLES: Array[String] = [
	"Election Night, Times Square, 1907", "The Plaza from Central Park at Midnight, 1909", "Luna Park, Coney Island, 1904", "The Ball Room at Night, Dreamland, 1904",
	"Fireworks for the New Bridge, 1904", "The Metropolitan Tower at Night, 1909", "The Flatiron Building, 1904", "The Dogtown Dancing School, 1906",
]
const SHEET := "res://art/textures/jazz_gallery/stereo.webp"

var card := 0

var _station: PropStation
var _layer: CanvasLayer
var _glass: ShaderMaterial
var _title: Label
var _look := 0.0
var _time := 0.0
var _slide: Tween


func _ready() -> void:
	_station = station("Look into the stereoscope", "[A] [D]  Change the card     [Mouse]  Move your head     [Esc]  Step back", Vector3(0.3, 0.32, 0.42),
			Vector3(0, 1.25, 0.02), Vector3(0, 1.3, 0.34), Vector3(0, 1.27, -0.2))
	_station.began.connect(_open)
	_station.finished.connect(_shut)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look = clampf(_look + (event as InputEventMouseMotion).screen_relative.x * 0.004, -0.5, 0.5)
			return
		change(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))))
	set_process(false)


func change(step: int) -> void:
	if step == 0 or _layer == null or (_slide != null and _slide.is_running()):
		return
	sound("penthouse_bedroom_card_slide", Vector3(0, 1.25, 0), -10.0)
	_slide = create_tween().set_trans(Tween.TRANS_SINE)
	_slide.tween_property(_glass, ^"shader_parameter/slide", Vector2(step * 1.1, 0), 0.18)
	_slide.tween_callback(func() -> void:
		card = posmod(card + step, TITLES.size())
		_fill()
		_glass.set_shader_parameter(&"slide", Vector2(-step * 1.1, 0)))
	_slide.tween_property(_glass, ^"shader_parameter/slide", Vector2.ZERO, 0.24)


func _open() -> void:
	fact("jazz_stereoscope")
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color("080605")
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(black)
	var frame := AspectRatioContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.ratio = 16.0 / 9.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame)
	var screen := TextureRect.new()
	screen.texture = load(SHEET) as Texture2D
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/jazz_club/gallery/stereo.gdshader") as Shader
	_glass.set_shader_parameter(&"slide", Vector2.ZERO)
	screen.material = _glass
	frame.add_child(screen)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -134.0
	_title.offset_bottom = -94.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Lettering.apply(_title, "typed", 24, Color("d8c298"))
	_title.add_theme_color_override("font_outline_color", Color("080605"))
	_title.add_theme_constant_override("outline_size", 10)
	_layer.add_child(_title)
	_fill()
	set_process(true)


func _fill() -> void:
	@warning_ignore("integer_division")
	_glass.set_shader_parameter(&"card", Vector2(card % 2, card / 2))
	_title.text = "%d.  %s" % [card + 1, TITLES[card]]


func _shut() -> void:
	set_process(false)
	if _slide != null:
		_slide.kill()
	if _layer != null:
		_layer.queue_free()
		_layer = null


func _process(delta: float) -> void:
	_time += delta
	_glass.set_shader_parameter(&"eye", clampf(0.5 + _look + sin(_time * 1.7) * 0.42, 0.0, 1.0))
