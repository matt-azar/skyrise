class_name MobyMastheadFlags
extends Prop
## The signal locker on the gallery. Type a word, hoist it in the Nantucket Telegraph, and
## after a while the ship answers on a halyard of her own. Words are in masthead_signals.json.

const WORDS := "res://data/moby_dick/masthead_signals.json"
const MOST := 8
const FLAG := Vector2(0.5, 0.34)
const EACH := 0.375 # Metres of halyard a flag takes.
const HEAD := Vector3(0, 4.62, 3.1) # Where the player's halyard is led, from the locker.
const SHIP_HEAD := Vector3(-3.9, 4.5, 6.2) # And the ship's.
const HINT := "[A-Z]  Bend on a flag      [Enter]  Hoist      [Backspace]  Take one off      [Esc]  Leave them flying"
const HOUSE := 27

var word := ""
var flying := ""
var answer := ""

var _station: PropStation
var _own: MultiMeshInstance3D
var _theirs: MultiMeshInstance3D
var _bent: MultiMeshInstance3D
var _up := 0.0
var _up_goal := 0.0
var _their_up := 0.0
var _their_goal := 0.0
var _wait := -1.0
var _tell := -1.0
var _signals: Dictionary = {}
var _asked := 0
var _pick := 0
var _flutter: AudioStreamPlayer3D
var _look := Vector2.ZERO


func _ready() -> void:
	remember()
	_signals = Building.read_json(WORDS)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moby/masthead_flag.gdshader") as Shader
	look.set_shader_parameter(&"sheet", load(MobyMastheadKit.FOLDER + "flags.png"))
	_own = _string(look, HEAD)
	_theirs = _string(look, SHIP_HEAD)
	_bent = _string(look, Vector3(-1.05, 1.02, 0.72))
	var lines := BowlingAssembly.new()
	var hemp := "#8f7a55 r0.95"
	for x: float in [0.0, 0.05]: # Up from the rail, over a little gaff that leans out, and back.
		lines.tube([Vector3(x, 1.02, 1.93), Vector3(x, 1.5, 3.0), HEAD + Vector3(x, 0, 0)], 0.005, hemp, 5)
	lines.tube([Vector3(0.025, 3.6, 1.95), HEAD + Vector3(0.025, 0.06, 0.06)], 0.03, "#4a3524 r0.75", 8)
	lines.tube([Vector3(0.025, 0.95, 1.95), Vector3(0.025, 4.98, 1.95)], 0.035, "#4a3524 r0.75", 8)
	lines.ball(Vector3(0.09, 0.09, 0.09), Vector3(0.025, 1.0, 1.95), "#9a7a3e r0.4 m0.85")
	lines.tube([SHIP_HEAD + Vector3(0, 0.4, 0), SHIP_HEAD + Vector3(0, -7.0, 0.1)], 0.005, hemp, 5)
	part(lines.build(), Vector3.ZERO)
	_station = station("Make a signal", HINT, Vector3(1.6, 0.8, 0.5), Vector3(0, 0.6, 0.05), Vector3(-0.35, 1.66, 0.62), Vector3(-0.6, 2.5, 4.0))
	_station.began.connect(_begin)
	_station.pressed.connect(_pressed)
	_flutter = loop("loop_moby_masthead_flutter", HEAD - Vector3(0, 1.4, 0), -20.0, 12.0)
	_set_flags(_own, "")
	_set_flags(_theirs, "")
	_set_flags(_bent, "")


func capture() -> Variant:
	return {"flying": flying, "asked": _asked}


func restore(state: Variant) -> void:
	flying = String((state as Dictionary).get("flying", ""))
	_asked = int((state as Dictionary).get("asked", 0))
	_set_flags(_own, flying)
	_up = 1.0 if not flying.is_empty() else 0.0
	_up_goal = _up
	_place()


func _string(look: Material, at: Vector3) -> MultiMeshInstance3D:
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = FLAG
	cloth.subdivide_width = 11
	cloth.subdivide_depth = 1
	cloth.center_offset = Vector3(FLAG.x / 2.0, 0, 0)
	cloth.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = cloth
	many.instance_count = MOST
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at
	node.custom_aabb = AABB(Vector3(-0.7, -4, -0.7), Vector3(1.4, 4.4, 1.4))
	add_child(node)
	return node


func _set_flags(on: MultiMeshInstance3D, letters: String) -> void:
	var many := on.multimesh
	many.visible_instance_count = mini(letters.length(), MOST)
	for i: int in many.visible_instance_count:
		var code := letters.unicode_at(i)
		var cell := HOUSE if letters[i] == "*" else code - 65
		# On the locker they lie in a heap to be read from. On a halyard they hang in line.
		var at := Transform3D(Basis.IDENTITY, Vector3(0, -EACH * (i + 0.5), 0))
		many.set_instance_transform(i, at)
		many.set_instance_custom_data(i, Color(float(maxi(cell, 0)), float(i) * 0.7, 1.0 if letters[i] != " " else 0.0, 0))
	on.visible = many.visible_instance_count > 0


func _begin() -> void:
	_look = Vector2.ZERO
	word = ""
	_say_word()


func _say_word() -> void:
	_set_flags(_bent, "")
	if word.is_empty():
		_station.say_hint(HINT)
	else:
		_station.say_hint(word.replace(" ", "·") + "      [Enter]  Hoist")


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look = (_look - (event as InputEventMouseMotion).screen_relative * 0.0016 * Settings.mouse_sensitivity).clamp(Vector2(-1.2, -0.7), Vector2(1.2, 0.6))
		var way := Vector3(-0.25, 0.84, 3.38).normalized()
		_station.view.basis = Basis(Vector3.UP, _look.x) * Basis.looking_at(way) * Basis(Vector3.RIGHT, _look.y)
		return
	if not event.is_pressed():
		return
	var key := event as InputEventKey
	if key != null:
		var code := key.physical_keycode if key.keycode == KEY_NONE else key.keycode
		if code >= KEY_A and code <= KEY_Z:
			if not key.is_echo() and _station._armed: # Not the key that opened the locker.
				_bend(char(code))
		elif code == KEY_SPACE:
			_bend(" ")
		elif code == KEY_BACKSPACE and not word.is_empty():
			word = word.left(-1)
			sound("moby_masthead_toggle", Vector3(0, 1, 0.5), -12.0, 0.8)
			_say_word()
		elif code == KEY_ENTER or code == KEY_KP_ENTER:
			hoist()
	elif event is InputEventJoypadButton: # Without a keyboard: left and right choose, the button bends on.
		if event.is_action_pressed(&"fire"):
			_bend(char(65 + _pick))
		elif event.is_action_pressed(&"extra"):
			hoist()
		elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
			_pick = posmod(_pick + (1 if event.is_action_pressed(&"right") else -1), 26)
			_station.say_hint(word + " [" + char(65 + _pick) + "]")


func _bend(letter: String) -> void:
	if word.length() >= MOST or (letter == " " and word.is_empty()):
		sound("moby_masthead_slip", Vector3(0, 1, 0.5), -16.0)
		return
	word += letter
	sound("moby_masthead_toggle", Vector3(0, 1, 0.5), -8.0, randf_range(0.9, 1.15))
	_say_word()


## Sends the word up. An empty one hauls down whatever is flying.
func hoist() -> void:
	word = word.strip_edges()
	flying = word
	word = ""
	sound("moby_masthead_hoist", Vector3(0, 2.4, 2.5), -4.0)
	_set_flags(_bent, "")
	_station.say_hint(HINT)
	_their_goal = 0.0
	_up = 0.0
	_set_flags(_own, flying)
	_up_goal = 0.0 if flying.is_empty() else 1.0
	_place()
	if not flying.is_empty():
		_flutter.play()
		answer = reply(flying)
		_wait = 4.5
		fact("moby_signal")
	else:
		_flutter.stop()


## What the ship says to a word.
func reply(to: String) -> String:
	var known: Dictionary = _signals.replies
	if known.has(to):
		return String(known[to])
	for part_of: String in to.split(" ", false):
		if known.has(part_of):
			return String(known[part_of])
	_asked += 1
	var others: Array = _signals.others
	return String(others[_asked % others.size()])


func _process(delta: float) -> void:
	if _up != _up_goal:
		_up = move_toward(_up, _up_goal, delta / 1.7)
		_place()
	if _their_up != _their_goal:
		_their_up = move_toward(_their_up, _their_goal, delta / 2.2)
		_place()
	if _wait >= 0.0 and _their_up <= 0.0:
		_wait -= delta
		if _wait < 0.0:
			if answer.is_empty():
				return
			_set_flags(_theirs, answer)
			_their_goal = 1.0
			_tell = 7.0
			sound("moby_masthead_hoist", SHIP_HEAD - Vector3(0, 2, 0), -6.0, 0.9)
			if _station.in_use():
				Captions.say(self, "The ship is hoisting an answer.", 3.0)
	if _tell > 0.0:
		_tell -= delta
		if _tell <= 0.0 and _station.in_use():
			Captions.say(self, "The ship’s answer: “" + answer.replace("*", "") + ".”" if answer != "*" else "The ship shows only her own flag.", 5.0)


func _place() -> void:
	for pair: Array in [[_own, HEAD, _up], [_theirs, SHIP_HEAD, _their_up]]:
		var flags := pair[0] as MultiMeshInstance3D
		var long := flags.multimesh.visible_instance_count * EACH
		var down := (1.0 - smoothstep(0.0, 1.0, float(pair[2]))) * (3.6 if flags == _own else 5.5)
		flags.position = (pair[1] as Vector3) - Vector3(0, down, down * 0.32 if flags == _own else 0.0)
		flags.visible = long > 0.0 and float(pair[2]) > 0.0
