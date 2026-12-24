extends Prop
## A microscope and a box of six slides. The model is in the prop's data. The
## origin is on the table, and the eyepiece leans toward +Z.

const SLIDES: Array[String] = ["slide_onion", "slide_pond", "slide_hair", "slide_chalk", "slide_wax", "slide_snow"]
const TITLES: Array[String] = ["Onion", "Pond", "Hair", "Chalk", "Floor wax", "Snow"]
const LENS := Vector3(0, 0.36, 0.09)
const AWAY := 0.34

var slide := 0
var focus := 0.7
var zoom := 1.0
var at := Vector2(0.5, 0.5)

var _best := 0.0 # Where this slide is sharp.
var _station: PropStation
var _view: MeshInstance3D
var _look: ShaderMaterial


func _ready() -> void:
	set_process(false)
	_look = ShaderMaterial.new()
	_look.shader = preload("eyepiece.gdshader")
	_look.set_shader_parameter(&"slides", load(SchoolKit.FOLDER + "slides.webp"))
	_station = station("Look into the microscope", "", Vector3(0.24, 0.42, 0.3), Vector3(0, 0.21, 0), LENS + Vector3(0, 0.12, 0.12), LENS)
	_station.field_of_view = 60.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		set_process(false)
		_view.queue_free())
	_station.pressed.connect(_on_pressed)


func _begin() -> void:
	_view = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * AWAY * 1.1
	quad.material = _look
	_view.mesh = quad
	_view.position.z = -AWAY
	_look.render_priority = 100
	_station.view.add_child(_view)
	var black := MeshInstance3D.new()
	var wall := QuadMesh.new()
	wall.size = Vector2(3, 2)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color.BLACK
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.no_depth_test = true
	dark.render_priority = 99
	wall.material = dark
	black.mesh = wall
	black.position.z = -0.01
	_view.add_child(black)
	set_process(true)
	put_in(slide)


func put_in(which: int) -> void:
	slide = posmod(which, SLIDES.size())
	_best = sin(slide * 2.3) * 0.5
	focus = clampf(_best + (0.55 if slide % 2 == 0 else -0.55), -1.0, 1.0)
	zoom = 1.0
	at = Vector2(0.5, 0.5)
	var cell := SchoolKit.cell(SLIDES[slide])
	_look.set_shader_parameter(&"cell", Vector4(cell.position.x, cell.position.y, cell.size.x, cell.size.y))
	sound("click", LENS, -12.0, 1.6)
	Captions.say(self, SchoolKit.says(SLIDES[slide]))
	_station.say_hint("%s      [A] [D]  Slides      [W] [S]  Focus      [Space]  Stronger lens      [Mouse]  Move the slide      [Esc]  Step back" % TITLES[slide])


func sharpness() -> float:
	return clampf(1.0 - absf(focus - _best) * 1.6, 0.0, 1.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		put_in(slide - 1)
	elif event.is_action_pressed(&"right"):
		put_in(slide + 1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		zoom = 1.0 if zoom > 4.0 else zoom * 2.2
		sound("click", LENS, -10.0, 0.9)
	elif event is InputEventMouseMotion:
		at -= (event as InputEventMouseMotion).screen_relative * 0.0009 / zoom
	at = at.clamp(Vector2.ONE * 0.5 / zoom, Vector2.ONE * (1.0 - 0.5 / zoom))


func _process(delta: float) -> void:
	focus = clampf(focus - _station.stick().y * delta * 0.45, -1.0, 1.0)
	_look.set_shader_parameter(&"at", at)
	_look.set_shader_parameter(&"zoom", zoom)
	_look.set_shader_parameter(&"blur", absf(focus - _best) * 7.0)
