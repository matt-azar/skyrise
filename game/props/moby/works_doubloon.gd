class_name MobyWorksDoubloon
extends Prop
## The gold ounce Ahab nailed to the mainmast, and everyone who read it (chapter 99).
## A and D turn from reader to reader. The last reader is whoever is looking.
##
## The origin is on the deck at the middle of the mast. The coin faces aft, -X, and a
## horse-shoe is nailed to the other side.

const RADIUS := 0.029
const AT := Vector3(-0.243, 1.53, 0)
const SKIPS := 0.35 # Seconds before the next line.

## Who reads, how many lines they have, where on the coin they look (its edge is at 1),
## how far off in coin's radiuses, and where the light falls from.
const READERS: Array[Dictionary] = [
	{"who": "Ahab", "id": "ahab", "lines": 4, "look": Vector2(0, 0.1), "far": 3.17, "light": Vector3(-0.8, 0.25, 0.5)},
	{"who": "Starbuck", "id": "starbuck", "lines": 4, "look": Vector2(0, -0.08), "far": 2.48, "light": Vector3(0.0, 0.9, 0.42)},
	{"who": "Stubb", "id": "stubb", "lines": 8, "look": Vector2(0, 0.45), "far": 2.28, "light": Vector3(0.5, 0.6, 0.6)},
	{"who": "Flask", "id": "flask", "lines": 3, "look": Vector2(0, 0), "far": 6.07, "light": Vector3(-0.2, 0.3, 0.95)},
	{"who": "The Manxman", "id": "manxman", "lines": 4, "look": Vector2(-0.3, 0.52), "far": 2.07, "light": Vector3(0.7, -0.55, 0.45)},
	{"who": "Queequeg, as Stubb tells it", "id": "queequeg", "lines": 3, "look": Vector2(0.45, 0.33), "far": 2.21, "light": Vector3(0.85, 0.4, 0.4)},
	{"who": "Fedallah, as Stubb tells it", "id": "fedallah", "lines": 1, "look": Vector2(0, 0.6), "far": 1.79, "light": Vector3(0, 0.25, 0.97)},
	{"who": "Pip", "id": "pip", "lines": 5, "look": Vector2(0.1, -0.1), "far": 7.73, "light": Vector3(-0.6, 0.7, 0.4)},
	{"who": "You", "id": "", "lines": 0, "look": Vector2(0, 0.24), "far": 1.86, "light": Vector3(-0.35, 0.3, 0.88)},
]

var reader := 0
var furthest := 0
var desk: PropStation

var _look: ShaderMaterial
var _voice: Voice
var _line := 0
var _eye := Vector3(0, 0, 6.0)
var _light := Vector3(-0.5, 0.6, 0.6)
var _wait := 0.0
var _you := 0.0
var _sway := Vector2.ZERO
var _told := false


func _ready() -> void:
	remember()
	var face := pivot(AT)
	face.name = "Coin"
	face.rotation.y = -PI / 2.0
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/moby/works_coin.gdshader") as Shader
	for id: String in ["", "_you"]:
		_look.set_shader_parameter("normals" + id, load("res://art/textures/moby_works_coin/normal%s.png" % id))
		_look.set_shader_parameter("tones" + id, load("res://art/textures/moby_works_coin/tone%s.png" % id))
	var disc := part(_disc(), Vector3.ZERO, face)
	disc.material_override = _look
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rest := MobyWorksMold.new()
	var edge: Array[Vector2] = [Vector2(0, -0.0024), Vector2(RADIUS, -0.0024), Vector2(RADIUS, -0.0001), Vector2(RADIUS * 0.96, -0.0001)]
	rest.lathe(edge, Vector3.ZERO, "#b9802c r0.3 m0.6", Vector3(90, 0, 0), 48)
	# A cut nail through the foot of it, in place of the star.
	rest.box(Vector3(0.0052, 0.0042, 0.002), Vector3(0.0002, -RADIUS * 0.8, 0.001), MobyWorksThings.IRON, Vector3(0, 0, 14))
	part(rest.mesh(), Vector3.ZERO, face)
	_make_horse_shoe()
	desk = station("Look at the doubloon", "", Vector3(0.12, 0.3, 0.3), AT + Vector3(-0.02, 0, 0), AT + Vector3(-0.2, 0, 0), AT)
	desk.field_of_view = 28.0
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, AT)
	_voice.said.connect(func(_id: String) -> void: _wait = SKIPS)
	handle("Touch the horse-shoe", Vector3(0.12, 0.26, 0.24), Vector3(0.27, 1.62, 0), func(_player: Player) -> void:
		sound("moby_works_clink", Vector3(0.27, 1.62, 0), -6.0)
		Captions.say(self, "Nailed right opposite the gold. The old Manxman does not like it."))


func _disc() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 64:
		for k: int in [-1, i + 1, i]: # Clockwise from the front.
			var at := Vector2.ZERO if k < 0 else Vector2.from_angle(TAU * k / 64.0)
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(at.x, -at.y) * 0.5 + Vector2(0.5, 0.5))
			tool.add_vertex(Vector3(at.x, at.y, 0) * RADIUS)
	return tool.commit()


func _make_horse_shoe() -> void:
	var shoe := MobyWorksMold.new()
	var bend: Array[Vector2] = []
	var inner: Array[Vector2] = []
	for i: int in 17:
		var angle := lerpf(-0.95, PI + 0.95, i / 16.0)
		bend.append(Vector2(cos(angle) * 0.062, sin(angle) * 0.07))
		inner.append(Vector2(cos(angle) * 0.04, sin(angle) * 0.047))
	inner.reverse()
	bend.append_array(inner)
	shoe.prism(bend, 0.01, Vector3.ZERO, "#3b3029 r0.7 m0.5")
	for i: int in 7:
		var angle := lerpf(-0.6, PI + 0.6, i / 6.0)
		shoe.box(Vector3(0.007, 0.007, 0.006), Vector3(cos(angle) * 0.051, sin(angle) * 0.0585, 0.006), "#17130f r0.8", Vector3(0, 0, rad_to_deg(angle)))
	var node := part(shoe.mesh(), Vector3(0.246, 1.62, 0))
	node.rotation.y = PI / 2.0


func _begin() -> void:
	_eye = Vector3(READERS[0].look.x, READERS[0].look.y, 9.0)
	_sway = Vector2.ZERO
	turn_to(0)


func _stop() -> void:
	if not _voice.is_inside_tree(): # The floor is going away.
		return
	_voice.quiet()
	_line = 0
	_wait = 0.0
	_you = 0.0
	_look.set_shader_parameter(&"you", 0.0) # It is only ever different while you look.
	_look.set_shader_parameter(&"light", Vector3(-0.5, 0.6, 0.6))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn_to(reader + 1)
	elif event.is_action_pressed(&"left"):
		turn_to(reader - 1)
	elif event.is_action_pressed(&"fire"):
		next_line()
	elif event is InputEventMouseMotion: # Tip your head, and the gold answers.
		_sway = (_sway + (event as InputEventMouseMotion).screen_relative * 0.002).limit_length(0.7)


func turn_to(who: int) -> void:
	if who < 0 or who >= READERS.size():
		return
	reader = who
	furthest = maxi(furthest, reader)
	_line = 0
	_wait = 0.0
	sound("moby_works_coin", AT, -16.0, randf_range(0.96, 1.05))
	var name_ := String(READERS[reader].who)
	desk.say_hint("%s     [A] [D]  %s     [Space]  Go on     [Esc]  Leave" % [name_, "Another reader" if reader < READERS.size() - 1 else "Back"])
	if reader == READERS.size() - 1:
		_voice.quiet()
		_told = false
	else:
		_say()


func next_line() -> void:
	if reader == READERS.size() - 1:
		return
	_line += 1
	if _line >= int(READERS[reader].lines):
		turn_to(reader + 1)
	else:
		_say()


func _say() -> void:
	_wait = 0.0
	_voice.speak("moby_works/%s_%d" % [READERS[reader].id, _line])


func _process(delta: float) -> void:
	if not desk.in_use():
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and _line + 1 < int(READERS[reader].lines):
			next_line()
	var aim: Dictionary = READERS[reader]
	var look: Vector2 = aim.look
	var wanted := Vector3(look.x, look.y, aim.far)
	if reader == 2: # Stubb goes along the zodiac, sign by sign.
		var angle := lerpf(2.75, 0.4, clampf((_line - 1.0) / 6.0, 0.0, 1.0))
		wanted = Vector3(cos(angle) * 0.5, sin(angle) * 0.5, 2.0)
	_eye = _eye.lerp(wanted, 1.0 - exp(-2.2 * delta))
	_light = _light.lerp(aim.light + Vector3(_sway.x, -_sway.y, 0), 1.0 - exp(-3.0 * delta))
	_look.set_shader_parameter(&"light", _light)
	if reader == READERS.size() - 1:
		_you = move_toward(_you, 1.0, delta * 0.4)
		if _you >= 1.0 and not _told:
			_told = true
			Captions.say(self, "You look. The tower has more floors than it did. A light is on in one of them.", 6.0)
			Pequod.enter(self, "doubloon")
	else:
		_you = move_toward(_you, 0.0, delta)
	_look.set_shader_parameter(&"you", smoothstep(0.0, 1.0, _you))
	var lean := Vector3(_sway.x * 0.35, -_sway.y * 0.35, 0)
	var eye := Vector3(_eye.x, _eye.y, 0) + lean + Vector3(0, 0, _eye.z)
	var there := AT + Basis(Vector3.UP, -PI / 2.0) * (eye * RADIUS)
	var focus := AT + Basis(Vector3.UP, -PI / 2.0) * (Vector3(_eye.x, _eye.y, 0) * RADIUS)
	desk.aim(global_transform * Transform3D(Basis.looking_at(focus - there), there))


func capture() -> Dictionary:
	return {"furthest": furthest}


func restore(state: Dictionary) -> void:
	furthest = int(state.get("furthest", furthest))
