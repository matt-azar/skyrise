class_name GymRingBag
extends GymRingProp
## A heavy bag on chains. It swings and dents, and can be leaned on. A bag with
## a `dial` weighs the punch. The others go with Rooster Kehoe's tape, which
## calls combinations after the bell.
##
## The origin is on the floor below it. The boxer stands at +Z.

const VOICE := "gym_ring/"
const HANG := 3.62 # Where the chain meets the beam.
const MIDDLE := 1.35
const EYE := Vector3(0, 1.62, 0.92)
const COMBOS: Dictionary[String, Array] = {"combo_12": [0, 1], "combo_11": [0, 0], "combo_112": [0, 0, 1], "combo_121": [0, 1, 0],
		"combo_212": [1, 0, 1], "combo_122": [0, 1, 1], "combo_1212": [0, 1, 0, 1]}
const CALLS := 10
const LIGHTEST := 90.0
const HARDEST := 700.0 ## Pounds, for a perfect punch at a still bag.

@export var radius := 0.19
@export var length := 1.15
@export var leather := "#23262d"
@export var band := "#e4572e"
@export var dial := false
@export var pear := false

## Which way the bag leans, east and south, in radians.
var lean := Vector2.ZERO
var speed := Vector2.ZERO
var last_pounds := 0.0
var right := 0
var calls := 0

var _bag: Node3D
var _skin: MeshInstance3D
var _station: PropStation
var _fists: GymRingFists
var _dent := 0.0
var _dent_at := Vector3.ZERO
var _jolt := 0.0
var _glance := Vector2.ZERO
var _needle: Node3D
var _pointer := 0.0
var _reading: Label3D
var _voice: Voice
var _combo: Array = []
var _thrown: Array[int] = []
var _wait := 0.0
var _calling := false


func _ready() -> void:
	_bag = pivot(Vector3(0, HANG, 0))
	_hang()
	_station = station("Hit the punch meter bag" if dial else "Put on gloves and hit the bag", _words(),
			Vector3(radius * 2.0 + 0.1, length, radius * 2.0 + 0.1), Vector3(0, MIDDLE, 0), EYE, Vector3(0, MIDDLE, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	if dial:
		_make_dial()
	else:
		_voice = Voice.add_to(self, Vector3(0, 2.6, -0.6), -2.0)
		_voice.said.connect(func(line: String) -> void:
			if line.ends_with("rooster_start"):
				_wait = 0.3)
	wake_within(4.5)


func is_busy() -> bool:
	return _station.in_use() or speed.length() > 0.02 or lean.length() > 0.01


## A punch from +Z, or from wherever `way` points.
func hit(power: float, height := MIDDLE, way := Vector2(0, -1)) -> void:
	var toward := maxf(-speed.dot(way), 0.0) # Meeting the bag as it comes back counts for more.
	last_pounds = LIGHTEST + (HARDEST - LIGHTEST) * power + toward * 90.0
	speed += way * power * 0.85
	_dent = 0.02 + power * 0.055
	_dent_at = Vector3(-way.x * radius, height - (MIDDLE - length / 2.0), -way.y * radius)
	set_process(true)
	if power > 0.75:
		sound(S + "punch_big", Vector3(0, height, 0), 1.0)
		sound(S + "chain", Vector3(0, 2.8, 0), -8.0, randf_range(0.9, 1.1))
	else:
		sound(S + "punch_%d" % randi_range(0, 2), Vector3(0, height, 0), -7.0 + power * 6.0, randf_range(0.94, 1.08))


func _process(delta: float) -> void:
	_swing(delta)
	_nudge(delta)
	_dent = move_toward(_dent, 0.0, delta * (0.25 if _dent > 0.02 else 0.03))
	_skin.set_instance_shader_parameter(&"dent", Vector4(_dent_at.x, _dent_at.y, _dent_at.z, _dent))
	if _station.in_use():
		_look(delta)
		if not dial:
			_coach(delta)
	if dial:
		_turn_needle(delta)


func _swing(delta: float) -> void:
	speed += (-lean * 4.6 - speed * 0.42) * delta
	lean += speed * delta
	lean = lean.limit_length(0.5)
	if lean.length() > 0.0005:
		_bag.basis = Basis(Vector3(-lean.y, 0, lean.x).normalized(), lean.length())


## Walking into the bag pushes it.
func _nudge(delta: float) -> void:
	var who := player()
	if who == null or who.station != null:
		return
	var at := to_local(who.global_position)
	var middle := lean * (HANG - MIDDLE)
	var gap := middle - Vector2(at.x, at.z)
	var deep := radius + 0.26 - gap.length()
	if deep > 0.0 and at.y < 1.0:
		speed += gap.normalized() * deep * delta * 26.0


func _look(delta: float) -> void:
	_jolt = move_toward(_jolt, 0.0, delta * 4.0)
	_glance = _glance.lerp(Vector2.ZERO, 1.0 - exp(-0.8 * delta))
	var eye := EYE + Vector3(0, -0.02 * _jolt, -0.05 * _jolt)
	var at := Vector3(0, 1.42, 0)
	var turn := Basis.looking_at(at - eye) * Basis.from_euler(Vector3(_glance.y - _jolt * 0.03, _glance.x, 0))
	_station.aim(global_transform * Transform3D(turn, eye))
	var middle := Vector3(lean.x, 0, lean.y) * (HANG - MIDDLE)
	_fists.target = _station.view.to_local(to_global(middle.limit_length(0.5) + Vector3(0, MIDDLE + 0.02, radius + 0.06)))


func _begin() -> void:
	_fists = GymRingFists.new()
	_station.view.add_child(_fists)
	Blocks.light_from_probes(_fists)
	_fists.landed.connect(_landed)
	_station.say_hint(_words())
	set_process(true)


func _finish() -> void:
	_fists.queue_free()
	_fists = null
	if _calling:
		_calling = false
		_voice.quiet()
	fact("gym_ring_bag")


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative
		_glance = (_glance - motion * 0.0012).clamp(Vector2(-0.35, -0.3), Vector2(0.35, 0.35))
	elif _fists.take(event):
		return
	elif event.is_action_pressed(&"forward") and not dial and not _calling:
		_start_calling()


func _landed(hand: int, power: float) -> void:
	if lean.y < -0.13: # Out of reach.
		if dial:
			tell("Too far away. Let it come back.", 1.4)
		return
	hit(power)
	_jolt = power
	if dial:
		_weigh()
	elif _calling and not _combo.is_empty():
		_check(hand)


func _words() -> String:
	var punches := "[A] [D] or the mouse  Left, right      Hold  Wind up"
	return punches + ("      [Esc]  Step away" if dial else "      [W]  Rooster's tape      [Esc]  Step away")


# The punch meter.

func _make_dial() -> void:
	var face := pivot(Vector3(0.56, 1.98, -0.42))
	face.rotation = Vector3(0.04, -0.3, 0)
	tube([Vector3(0.56, 2.25, -0.43), Vector3(0.56, 3.75, -0.43)], 0.014, "chrome")
	var plate := cylinder(0.29, 0.06, Vector3.ZERO, "#1c2b4a r0.5", face)
	plate.rotation.x = PI / 2.0
	var white := cylinder(0.262, 0.064, Vector3.ZERO, "#f1ece0 r0.6", face)
	white.rotation.x = PI / 2.0
	for i: int in 9:
		var angle := _angle_of(i * 100.0)
		var out := Vector3(-sin(angle), cos(angle), 0)
		var mark := box(Vector3(0.008, 0.03, 0.002), out * 0.235 + Vector3(0, 0, 0.033), "#1c2b4a r0.6" if i < 6 else "#e4572e r0.5", face)
		mark.rotation.z = angle
		words(str(i * 100), 0.036, out * 0.19 + Vector3(0, 0, 0.034), Color("1c2b4a"), "bold", face)
	words("POUNDS", 0.03, Vector3(0, 0.075, 0.034), Color("e4572e"), "bold", face)
	_reading = words("0", 0.085, Vector3(0, -0.12, 0.034), Color("1c2b4a"), "round", face)
	_needle = pivot(Vector3(0, 0, 0.037), face)
	box(Vector3(0.008, 0.2, 0.003), Vector3(0, 0.075, 0), "#e4572e r0.4", _needle)
	var hub := cylinder(0.02, 0.012, Vector3.ZERO, "chrome", _needle)
	hub.rotation.x = PI / 2.0
	_needle.rotation.z = _angle_of(0)


func _angle_of(pounds: float) -> float:
	return deg_to_rad(125.0 - pounds / 800.0 * 250.0)


func _weigh() -> void:
	_reading.text = str(roundi(last_pounds))
	_pointer = last_pounds
	if GymClub.post(self, "bag_punch", last_pounds):
		if GymClub.beats("bag_punch", last_pounds, GymClub.records()["bag_punch"].mark):
			sound(S + "bell", Vector3(0.5, 2.3, -0.4), -2.0)
			tell("%d pounds. That beats the board." % roundi(last_pounds))
	elif last_pounds > 600.0:
		tell("%d pounds. The bag felt that." % roundi(last_pounds), 1.8)


func _turn_needle(delta: float) -> void:
	var goal := _angle_of(minf(_pointer, 820.0))
	if _station.in_use() and _fists.power > 0.0: # It creeps up with the arm.
		goal = _angle_of(LIGHTEST + (HARDEST - LIGHTEST) * _fists.power)
		_needle.rotation.z = goal
		return
	_needle.rotation.z = lerp_angle(_needle.rotation.z, goal, 1.0 - exp(-18.0 * delta))


# Rooster's tape.

func _start_calling() -> void:
	_calling = true
	right = 0
	calls = 0
	_combo = []
	_wait = INF
	sound(S + "bell", Vector3(0, 2, -1), -4.0)
	_voice.speak(VOICE + "rooster_start")
	_station.say_hint("One is the left, two is the right      [Esc]  Step away")


func _coach(delta: float) -> void:
	if not _calling:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if not _combo.is_empty(): # Too slow.
		_answer(false)
		return
	if calls == CALLS:
		_calling = false
		sound(S + "bell", Vector3(0, 2, -1), -4.0)
		_voice.speak(VOICE + ("end_good" if right >= 8 else "end_fair"))
		_station.say_hint("%d of %d      " % [right, CALLS] + _words())
		return
	var names := COMBOS.keys()
	var pick: String = names[randi() % mini(2 + calls, names.size())]
	calls += 1
	_combo = COMBOS[pick]
	_thrown = []
	_wait = 2.4 + _combo.size() * 0.4
	_voice.speak(VOICE + pick)


func _check(hand: int) -> void:
	_thrown.append(hand)
	if _combo[_thrown.size() - 1] != hand:
		_answer(false)
	elif _thrown.size() == _combo.size():
		_answer(true)


func _answer(good: bool) -> void:
	_combo = []
	_wait = 0.7
	if good:
		right += 1
		if right % 3 == 0:
			_voice.speak(VOICE + "good_%d" % (right / 3))
			_wait = 2.2
	elif calls % 2 == 0:
		_voice.speak(VOICE + "miss_%d" % (1 + calls / 2 % 2))
		_wait = 2.4


func _hang() -> void:
	var bottom := MIDDLE - length / 2.0 - HANG
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(radius * 0.72, 0.004), Vector2(radius * 0.93, 0.02), Vector2(radius, 0.06)]
	if pear:
		outline = [Vector2(0, 0), Vector2(radius * 0.6, 0.012), Vector2(radius * 1.0, 0.09), Vector2(radius * 1.22, 0.2), Vector2(radius * 1.28, 0.32)]
	var top := radius * (0.62 if pear else 1.0)
	var low := outline[-1]
	for i: int in range(1, 25): # Enough rings to bend.
		var up := i / 24.0
		outline.append(Vector2(lerpf(low.x, top, smoothstep(0.0, 1.0, up)), lerpf(low.y, length - 0.03, up)))
	outline.append(Vector2(top * 0.9, length))
	outline.append(Vector2(0, length))
	var skin := ShaderMaterial.new()
	skin.shader = load("res://game/props/gym/ring_bag.gdshader") as Shader
	skin.set_shader_parameter(&"leather", Color(leather))
	skin.set_shader_parameter(&"band", Color(band))
	skin.set_shader_parameter(&"band_at", Vector2(length * 0.4, length * 0.68))
	_skin = part(Shapes.lathe(PackedVector2Array(outline), skin, 28), Vector3(0, bottom, 0), _bag)
	var neck := bottom + length
	var steel: Array[Array] = []
	var chrome := Blocks.material("chrome")
	var link := TorusMesh.new()
	link.inner_radius = 0.006
	link.outer_radius = 0.014
	link.rings = 10
	link.ring_segments = 5
	link.material = chrome
	for i: int in 4: # Four short chains meet at a ring.
		var foot := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * top * 0.86 + Vector3(0, neck, 0)
		var head := Vector3(0, neck + 0.3, 0)
		var way := (head - foot).normalized()
		var count := 16
		for k: int in count:
			var turn := Basis.looking_at(way, Vector3.RIGHT if absf(way.x) < 0.7 else Vector3.BACK) * Basis(Vector3.BACK, PI / 2.0 * (k % 2)) * Basis.from_scale(Vector3(1, 1, 1.35))
			steel.append([link, Transform3D(turn, foot.lerp(head, (k + 0.5) / count))])
	var y := neck + 0.32
	var k := 0
	while y < -0.03:
		steel.append([link, Transform3D(Basis(Vector3.UP, PI / 2.0 * (k % 2)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 1, 1.35)), Vector3(0, y, 0))])
		y += 0.026
		k += 1
	part(joined(steel), Vector3.ZERO, _bag)
