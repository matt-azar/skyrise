class_name LabLifeMicroscope
extends LabLife
## Dr. Okafor's microscope and its tray of eight slides. The origin is on the bench
## and the eyepiece leans toward +Z.

const EYE := Vector3(0, 0.37, 0.1)
const AWAY := 0.34
## Name, what she wrote about it, and how it moves (see life_eyepiece.gdshader).
const SLIDES: Array[Array] = [
	["Freckle, No. 9", "Freely given. It lights up when you find it.", 1],
	["Dust, from the ramp", "Every grain has seven sides. Every grain is the same grain.", 0],
	["Pie crust, Sgt. Dell", "For comparison.", 0],
	["Tap water, canteen", "Perfectly ordinary. Do look all the way over to the right.", 2],
	["Moss, Specimen 3", "Kind.", 0],
	["Thread, from the seat", "The weave has no beginning. It minds being stared at.", 3],
	["Snow, July 1947", "Has not melted. Has not been told to.", 0],
	["Blank", "There is nothing on this one. Strongest lens, please.", 0],
]

var slide := 0
var focus := 0.0
var zoom := 1.0
var at := Vector2(0.5, 0.5)
var seen: Array[int] = []

var _best := 0.0
var _station: PropStation
var _view: MeshInstance3D
var _look: ShaderMaterial
var _on_stage: MeshInstance3D
var _tray: Array[MeshInstance3D] = []


func _ready() -> void:
	set_process(false)
	remember()
	_look = ShaderMaterial.new()
	_look.shader = preload("life_eyepiece.gdshader")
	_look.set_shader_parameter(&"slides", load(SHEETS + "slides.webp"))
	_look.render_priority = 100
	for i: int in SLIDES.size():
		var glass_ := card(Vector2(0.018, 0.018), Rect2(i % 4 / 4.0, floori(i / 4.0) / 2.0, 0.25, 0.5), paper("slides.webp"), true)
		var node := part(glass_, Vector3(0.2, 0.0145, -0.06 + i * 0.026))
		node.rotation.x = -PI / 2.0
		box(Vector3(0.072, 0.0015, 0.021), Vector3(0.2, 0.0125, -0.06 + i * 0.026), "#cfe0e2 r0.08")
		box(Vector3(0.018, 0.0018, 0.021), Vector3(0.175, 0.0127, -0.06 + i * 0.026), "#e6dfc9 r0.9")
		_tray.append(node)
	_on_stage = box(Vector3(0.072, 0.0015, 0.021), Vector3(0, 0.157, 0.0), "#dcebec r0.08 g0.3")
	_station = station("Look into the microscope", "", Vector3(0.22, 0.42, 0.3), Vector3(0, 0.21, 0), EYE + Vector3(0, 0.12, 0.12), EYE)
	_station.field_of_view = 60.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		set_process(false)
		_view.queue_free())
	_station.pressed.connect(_on_pressed)


func capture() -> Variant:
	return {"slide": slide, "seen": seen}


func restore(state: Variant) -> void:
	slide = int((state as Dictionary).get("slide", 0)) % SLIDES.size()
	seen.assign(((state as Dictionary).get("seen", []) as Array).map(func(i: Variant) -> int: return int(i)))


func _begin() -> void:
	_view = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * AWAY * 1.1
	quad.material = _look
	_view.mesh = quad
	_view.position.z = -AWAY
	_station.view.add_child(_view)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color.BLACK
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.no_depth_test = true
	dark.render_priority = 99
	var wall := QuadMesh.new()
	wall.size = Vector2(3, 2)
	wall.material = dark
	var black := MeshInstance3D.new()
	black.mesh = wall
	black.position.z = -0.01
	_view.add_child(black)
	set_process(true)
	put_in(slide)


func put_in(which: int) -> void:
	slide = posmod(which, SLIDES.size())
	_best = sin(slide * 2.9 + 0.8) * 0.5
	focus = clampf(_best + (0.5 if slide % 2 == 1 else -0.5), -1.0, 1.0)
	zoom = 1.0
	at = Vector2(0.5, 0.5)
	_look.set_shader_parameter(&"cell", Vector4(slide % 4 / 4.0, floori(slide / 4.0) / 2.0, 0.25, 0.5))
	_look.set_shader_parameter(&"life", SLIDES[slide][2])
	sound("click", EYE, -12.0, 1.6)
	Captions.say(self, "%s. %s" % [SLIDES[slide][0], SLIDES[slide][1]], 5.0)
	_station.say_hint("[A] [D]  Slides      [W] [S]  Focus      [Space]  Stronger lens      [Mouse]  Move the slide      [Esc]  Step back")


func sharpness() -> float:
	return clampf(1.0 - absf(focus - _best) * 1.6, 0.0, 1.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		put_in(slide - 1)
	elif event.is_action_pressed(&"right"):
		put_in(slide + 1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		zoom = 1.0 if zoom > 4.0 else zoom * 2.3
		sound("click", EYE, -10.0, 0.9)
	elif event is InputEventMouseMotion:
		at -= (event as InputEventMouseMotion).screen_relative * 0.0009 / zoom
	at = at.clamp(Vector2.ONE * 0.5 / zoom, Vector2.ONE * (1.0 - 0.5 / zoom))


func _process(delta: float) -> void:
	focus = clampf(focus - _station.stick().y * delta * 0.45, -1.0, 1.0)
	_look.set_shader_parameter(&"at", at)
	_look.set_shader_parameter(&"zoom", zoom)
	_look.set_shader_parameter(&"blur", absf(focus - _best) * 7.5)
	if sharpness() > 0.9 and slide not in seen:
		seen.append(slide)
		if seen.size() == SLIDES.size():
			Captions.say(self, "That is all eight. Dr. Okafor would like to know what you thought.", 5.0)
