class_name LibChildrenJar
extends Prop
## How many marbles are in the jar? There really are that many in it. Whoever gets it
## right finds one more next time, so that nobody can tell. The origin is on the table.

const FIRST := 413
const RADIUS := 0.095
const BALL := 0.0098
const HINT := "[0]–[9]  Your guess      [Enter]  Write it down      [Backspace]  Rub it out      [Esc]  Leave"
const INKS: Array[String] = ["8e3b32", "27477f", "3f7a5a", "c39a4a", "6e4a8a", "e0d6c0", "3a8a96"]
const BEFORE: Array[String] = ["Ned: a million", "Priya: 412", "T. Wren: enough", "Edwin: 9"]

var count := FIRST
var guess := ""
var guesses: Array = [] ## The player's last few.

var _station: PropStation
var _slip: Label3D
var _list: Label3D
var _marbles: MultiMesh


func _ready() -> void:
	remember()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.86, 0.86, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.8
	var jar := Shapes.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.105, 0.012), Vector2(0.107, 0.17), Vector2(0.095, 0.205), Vector2(0.075, 0.22), Vector2(0.075, 0.245)]), glass, 32)
	part(jar, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lathe([Vector2(0.08, 0.24), Vector2(0.082, 0.262), Vector2(0.076, 0.268), Vector2(0.014, 0.27), Vector2(0.018, 0.285), Vector2(0, 0.292)], Vector3.ZERO, "lib_brass_loose")
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = BALL
	ball_mesh.height = BALL * 2
	ball_mesh.radial_segments = 10
	ball_mesh.rings = 5
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.12
	ball_mesh.material = paint
	_marbles = MultiMesh.new()
	_marbles.transform_format = MultiMesh.TRANSFORM_3D
	_marbles.use_colors = true
	_marbles.mesh = ball_mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = _marbles
	node.name = "Marbles"
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 12.0
	add_child(node)
	var card := box(Vector3(0.17, 0.14, 0.003), Vector3(0.22, 0.068, 0.02), "#e4d9bd r0.95")
	card.rotation.x = -0.22
	words("How many?", 0.024, Vector3(0, 0.05, 0.0025), Color("a33a2c"), "serif_bold", card)
	_list = words("", 0.0135, Vector3(0, 0.0, 0.0025), Color("2c211a"), "hand", card)
	_slip = words("", 0.028, Vector3(0, -0.053, 0.0025), Color("27477f"), "hand", card)
	_station = station("Guess the marbles", HINT, Vector3(0.44, 0.32, 0.26), Vector3(0.09, 0.15, 0), Vector3(0.1, 0.3, 0.52), Vector3(0.1, 0.12, 0))
	_station.field_of_view = 46.0
	_station.pressed.connect(_on_pressed)
	_fill()
	_show()


## Packs the marbles in layers, with the last one on top.
func _fill() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 413
	var places: Array[Vector3] = []
	var y := BALL + 0.008
	var layer := 0
	while places.size() < count:
		var offset := Vector2(BALL if layer % 2 else 0.0, BALL * 1.155 if layer % 2 else 0.0)
		for i: int in range(-6, 7):
			for k: int in range(-7, 8):
				var at := Vector2(k * BALL * 2.04 + (BALL if i % 2 else 0.0), i * BALL * 1.77) + offset
				if at.length() < RADIUS - BALL * 0.4 and places.size() < count:
					places.append(Vector3(at.x, y, at.y) + Vector3(dice.randf_range(-0.0006, 0.0006), dice.randf_range(-0.0008, 0.0008), dice.randf_range(-0.0006, 0.0006)))
		y += BALL * 1.68
		layer += 1
	_marbles.instance_count = count
	for i: int in count:
		_marbles.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
		_marbles.set_instance_color(i, Color(INKS[dice.randi() % INKS.size()]).lightened(dice.randf() * 0.2))


## How high the marbles stand, for tests.
func top() -> float:
	var high := 0.0
	for i: int in _marbles.instance_count:
		high = maxf(high, _marbles.get_instance_transform(i).origin.y)
	return high


func _on_pressed(event: InputEvent) -> void:
	if not (event is InputEventKey and event.is_pressed() and not event.is_echo()):
		return
	var code := (event as InputEventKey).physical_keycode
	if code >= KEY_0 and code <= KEY_9 and guess.length() < 7:
		guess += str(code - KEY_0)
		sound("lib_children_pencil", Vector3.ZERO, -16.0, 1.4)
	elif code >= KEY_KP_0 and code <= KEY_KP_9 and guess.length() < 7:
		guess += str(code - KEY_KP_0)
	elif code == KEY_BACKSPACE:
		guess = guess.left(-1)
	elif code in [KEY_ENTER, KEY_KP_ENTER] and not guess.is_empty():
		answer()
	_show()


func answer() -> void:
	var many := int(guess)
	guess = ""
	var away := absi(many - count)
	guesses.append(many)
	while guesses.size() > 3:
		guesses.pop_front()
	sound("lib_children_pencil", Vector3.ZERO, -8.0)
	if away == 0:
		Captions.say(self, "%d. Exactly. Another marble drops in, so that nobody can tell." % many, 5.0)
		sound("lib_children_right", Vector3.ZERO, -6.0)
		sound("lib_children_marble", Vector3(0, 0.2, 0), -6.0)
		count += 1
		_fill()
	elif away <= 5:
		Captions.say(self, "So near that it is rude to say which way.", 3.0)
	elif away <= 40:
		Captions.say(self, "Close. %s." % ("Too many" if many > count else "Too few"), 3.0)
	else:
		Captions.say(self, "%s." % ("Too many" if many > count else "Too few"), 2.5)
	_show()


func _show() -> void:
	var list: Array[String] = BEFORE.duplicate()
	for one: int in guesses:
		list.append("You: %d" % one)
	_list.text = "\n".join(list.slice(-4))
	_slip.text = guess if not guess.is_empty() else "…"


func capture() -> Variant:
	return {"count": count, "guesses": guesses}


func restore(state: Variant) -> void:
	count = clampi(int((state as Dictionary).get("count", FIRST)), FIRST, FIRST + 60)
	guesses = []
	for one: Variant in (state as Dictionary).get("guesses", []):
		guesses.append(int(one))
	_fill()
	_show()
