extends PenthouseRoom
## A stereoscope on a stand, with six cards. Each picture is four cut-out layers
## in a small world of its own, so it has real depth.

const TITLES: Array[String] = [
	"1.  The City, from the Terrace", "2.  The Car Arrives", "3.  The Arcade, Level 12",
	"4.  Dinner for Two", "5.  The Observatory. One Light.", "6.  The Guest Room, with Stereoscope",
]
const DEPTHS: Array[float] = [7.0, 4.4, 2.9, 1.9]
const FIELD := 40.0

var _station: PropStation
var _card := 0
var _layer: CanvasLayer
var _world: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _title: Label
var _look := Vector2.ZERO
var _time := 0.0
var _slide: Tween


func _ready() -> void:
	_station = station("Look into the stereoscope", "[A] [D]  Change the card      [Mouse]  Look round it      [Esc]  Step back", Vector3(0.3, 0.3, 0.34), Vector3(0, 1.2, 0.02), Vector3(0, 1.245, 0.2), Vector3(0, 1.23, -0.2))
	_station.began.connect(_open)
	_station.finished.connect(_shut)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look = (_look + (event as InputEventMouseMotion).screen_relative * 0.0016).limit_length(1.0)
			return
		var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"fire")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			_change(posmod(_card + step, TITLES.size()), step))
	set_process(false)


func _open() -> void:
	sound(S + "card_slide", Vector3(0, 1.2, 0), -10.0)
	if not await pause(0.4) or not _station.in_use() or _layer != null:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color("0b0806")
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(black)
	_world = SubViewport.new()
	_world.size = Vector2i(1280, 720)
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_2X
	_layer.add_child(_world)
	_camera = Camera3D.new()
	_camera.fov = FIELD
	_world.add_child(_camera)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color("2a1e14")
	_camera.environment = plain
	_stage = Node3D.new()
	_world.add_child(_stage)
	var frame := AspectRatioContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.ratio = 16.0 / 9.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame)
	var screen := TextureRect.new()
	screen.texture = _world.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new() # Two eyepieces that almost make one.
	mask.shader = Shader.new()
	mask.shader.code = "shader_type canvas_item;
void fragment() {
	vec2 at = (UV - 0.5) * vec2(1.7778, 1.0);
	float eye = min(length(at - vec2(0.2, 0.0)), length(at + vec2(0.2, 0.0)));
	vec3 seen = texture(TEXTURE, UV).rgb;
	float edge = smoothstep(0.47, 0.44, eye);
	seen *= mix(0.55, 1.0, smoothstep(0.46, 0.2, eye));
	float rim = smoothstep(0.445, 0.455, eye) * smoothstep(0.475, 0.462, eye);
	COLOR = vec4(mix(vec3(0.043, 0.031, 0.023), seen, edge) + rim * vec3(0.16, 0.11, 0.05), 1.0);
}"
	screen.material = mask
	frame.add_child(screen)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -96.0
	_title.offset_bottom = -56.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Lettering.apply(_title, "serif", 26, Color("d8c298"))
	_title.add_theme_color_override("font_outline_color", Color("0b0806"))
	_title.add_theme_constant_override("outline_size", 10)
	_layer.add_child(_title)
	set_process(true)
	_fill()


func _shut() -> void:
	set_process(false)
	if _slide != null:
		_slide.kill()
	if _layer != null:
		_layer.queue_free()
		_layer = null


func _change(next: int, way: int) -> void:
	if _layer == null or (_slide != null and _slide.is_running()):
		return
	_card = next
	sound(S + "card_slide", Vector3(0, 1.2, 0), -8.0, randf_range(0.95, 1.05))
	_slide = create_tween().set_trans(Tween.TRANS_SINE)
	_slide.tween_property(_stage, "position:x", -way * 9.0, 0.2).set_ease(Tween.EASE_IN)
	_slide.tween_callback(func() -> void:
		_fill()
		_stage.position.x = way * 9.0)
	_slide.tween_property(_stage, "position:x", 0.0, 0.26).set_ease(Tween.EASE_OUT)
	if _card == TITLES.size() - 1:
		Captions.say(self, "This room. That is you, in the doorway, taking the picture.", 4.5)


func _fill() -> void:
	_title.text = TITLES[_card]
	for old: Node in _stage.get_children():
		old.queue_free()
	var sheet := load(ART + "card_%d.png" % (_card + 1)) as Texture2D
	for i: int in 4:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_texture = sheet
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if i > 0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		paint.uv1_scale = Vector3(0.5, 0.5, 1)
		paint.uv1_offset = Vector3(i % 2 * 0.5, i / 2 * 0.5, 0)
		paint.texture_repeat = false
		var quad := QuadMesh.new()
		var tall := 2.0 * DEPTHS[i] * tan(deg_to_rad(FIELD / 2.0)) * (1.22 if i == 0 else 1.06)
		quad.size = Vector2(tall * 16.0 / 9.0, tall)
		quad.material = paint
		var one := MeshInstance3D.new()
		one.mesh = quad
		one.position.z = -DEPTHS[i]
		_stage.add_child(one)


func _process(delta: float) -> void:
	_time += delta
	# The head is never quite still, and that is what shows the depth.
	var sway := Vector2(sin(_time * 0.8), cos(_time * 0.55)) * 0.35 + _look
	_camera.position = _camera.position.lerp(Vector3(sway.x * 0.14, -sway.y * 0.05, 0), 1.0 - exp(-5.0 * delta))
	_camera.rotation.y = _camera.position.x * 0.2
