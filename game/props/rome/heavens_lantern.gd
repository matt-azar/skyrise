class_name RomeHeavensLantern
extends Prop
## The star machine: a copper globe pricked with the real stars, leaning at Rome's own
## latitude, with a lamp inside. The wheel turns the whole sky about one star. A brass
## sight names whatever it is pointed at.

const REMARKS := "res://data/julius_caesar/heavens_remarks.json"
const EYE := Vector3(0, 1.68, 1.2)
const FASTEST := 1.5 # Hours of sky a second.

var named: Dictionary = {}

var _globe: Node3D
var _wheel: Node3D
var _gear: Node3D
var _hand: Node3D
var _sight: Node3D
var _station: PropStation
var _voice: Voice
var _sound: AudioStreamPlayer3D
var _heavens: RomeHeavens
var _look := Vector2.ZERO
var _remarks: Dictionary = {}
var _asked := 0


func _ready() -> void:
	_remarks = Building.read_json(REMARKS)
	_build_globe()
	_wheel = RomeHeavensKit.wheel(self, 0.4, Vector3(0.78, 0.92, 0.46), self)
	_gear = pivot(Vector3(0.78, 0.92, 0.2))
	_teeth(_gear, 0.2, 14)
	_hand = pivot(Vector3(-0.78, 1.18, 0.38))
	box(Vector3(0.014, 0.19, 0.008), Vector3(0, 0.075, 0), "#1b1613 r0.9", _hand)
	_station = station("Turn the heavens", "A and D turn the sky     Mouse looks through the sight     Space names a star     Q draws the figures",
			Vector3(1.1, 1.2, 0.7), Vector3(0, 1.1, 0.35), EYE, EYE + Vector3(0, 0.42, -1.0))
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		_look = Vector2(0.0, 0.5)
		_sight.show())
	_station.finished.connect(func() -> void:
		_sight.hide()
		if _heavens != null:
			_heavens.spin = 0.0
		_sound.stop())
	_sight = pivot(Vector3(0, 0, -0.42), _station.view)
	var ring: Array[Vector3] = []
	for i: int in 33:
		ring.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * 0.034)
	tube(ring, 0.0016, "#d8b25a r0.4 g0.5", _sight)
	for angle: float in [0.0, PI / 2.0]:
		for side: float in [-1.0, 1.0]:
			var wire := box(Vector3(0.024, 0.0007, 0.0007), Vector3(cos(angle), sin(angle), 0) * 0.022 * side, "#d8b25a r0.4 g0.5", _sight)
			wire.rotation.z = angle
	_sight.hide()
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	_sound = loop("loop_rome_heavens_winch", Vector3(0.7, 0.9, 0.4), -12.0)
	remember()
	FloorManager.when_complete(_find)


func _find() -> void:
	_heavens = RomeHeavens.of(self)


func _process(delta: float) -> void:
	if _heavens == null or not RomeHeavensKit.is_near(self):
		return
	if _station.in_use():
		var turn := _station.stick().x
		_heavens.spin = move_toward(_heavens.spin, turn * FASTEST, delta * (1.6 if turn != 0.0 else 1.1))
		var pad := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		_aim(pad * pad.length() * Player.STICK_RADIANS * delta)
		var fast := absf(_heavens.spin) > 0.05
		if fast != _sound.playing:
			_sound.playing = fast
		_sound.pitch_scale = 0.6 + 0.5 * absf(_heavens.spin) / FASTEST
	_globe.basis = _heavens.turned()
	var angle := TAU * _heavens.hour / 24.0
	_wheel.rotation.z = -angle * 5.0
	_gear.rotation.z = -angle * 5.0
	_hand.rotation.z = -TAU * (_heavens.hour - RomeHeavens.IDES + 9.0) / 12.0


func _pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_aim(-motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"fire"):
		_name_star()
	elif event.is_action_pressed(&"extra") and _heavens != null:
		_heavens.draw_figures(not _heavens.figures)
		sound("rome_heavens_rope", Vector3.UP, -12.0)


func _aim(by: Vector2) -> void:
	_look = Vector2(wrapf(_look.x + by.x, -PI, PI), clampf(_look.y + by.y, -0.6, 1.5))
	_station.view.rotation = Vector3(_look.y, _look.x, 0)


## Says what the sight is pointed at.
func _name_star() -> void:
	if _heavens == null:
		return
	var eye := _station.view.global_transform
	var way := -eye.basis.z
	if _heavens.looks_at_comet(eye.origin, way):
		_say("Caesar’s comet, by the machinist, in tin and gauze.")
		return
	if _heavens.looks_at_moon(eye.origin, way):
		_say("That is the painted moon.")
		return
	var index := _heavens.star_at(eye.origin, way)
	if index < 0:
		_asked += 1
		_say(String((_remarks.nothing as Array)[_asked % (_remarks.nothing as Array).size()]))
		return
	var star: Array = _heavens.stars[index]
	var id := String(star[0])
	named[id] = true
	if index == 0:
		sound("rome_heavens_pole", Vector3(0, 1.6, 0), -5.0)
		_heavens.find_pole()
		_voice.speak("rome_heavens/caesar_star")
		return
	sound("rome_heavens_name", Vector3(0, 1.6, 0), -9.0, randf_range(0.9, 1.15))
	var figure := int(star[5])
	if figure >= 0:
		_heavens.show_figure(figure)
	var text := id
	if (_remarks.stars as Dictionary).has(id):
		text += ". " + String(_remarks.stars[id])
	elif figure >= 0:
		var home := _heavens.figure_names[figure]
		text += ", in " + home + "." if not id.contains(home.left(4)) else "."
		if not _heavens.found and not named.has("Polaris") and named.size() % 3 == 1:
			text += " " + String((_remarks.moving as Array)[named.size() % (_remarks.moving as Array).size()])
	else:
		text += "."
	_say(text)


func _say(text: String) -> void:
	Captions.say(self, text, 4.5)


func capture() -> Dictionary:
	return {"named": named.keys()}


func restore(state: Dictionary) -> void:
	named.clear()
	for id: String in state.get("named", []):
		named[id] = true


func _build_globe() -> void:
	_globe = pivot(RomeHeavens.LAMP)
	ball(0.36, Vector3.ZERO, "#8a4a26 r0.34 m0.85", _globe)
	for i: int in 3: # Straps where the two halves and the gores are joined.
		var ring: Array[Vector3] = []
		for step: int in 33:
			var angle := TAU * step / 32.0
			ring.append([Vector3(cos(angle), sin(angle), 0), Vector3(cos(angle), 0, sin(angle)), Vector3(0, cos(angle), sin(angle))][i] * 0.362)
		tube(ring, 0.006, "#b8923f r0.35 m0.9", _globe)
	var axle := cylinder(0.022, 1.06, Vector3.ZERO, "#34322f r0.6 m0.6", _globe)
	axle.rotation.x = PI / 2.0
	RomeHeavensKit.merge(_globe)
	var data := Building.read_json(RomeHeavens.STARS)
	var hole := SphereMesh.new() # Light comes out where a star is.
	hole.radius = 0.5
	hole.height = 0.35
	hole.radial_segments = 6
	hole.rings = 2
	hole.material = Blocks.material("#ffdca0 g3")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = hole
	many.instance_count = (data.stars as Array).size()
	for i: int in many.instance_count:
		var star: Array = data.stars[i]
		var way := RomeHeavens._place(Vector2(star[1], star[2]))
		var size := 0.006 + 0.012 * pow(2.0, -0.5 * (float(star[3]) + 1.5))
		many.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3.ONE * size), way * 0.36))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_globe.add_child(node)
	lamp(RomeHeavens.LAMP + Vector3(0, 0.55, 0), Color("cfd8ff"), 0.5, 5.0)


func _teeth(node: Node3D, radius: float, count: int) -> void:
	var disc := cylinder(radius, 0.035, Vector3.ZERO, "#b8923f r0.35 m0.9", node)
	disc.rotation.x = PI / 2.0
	for i: int in count:
		var angle := TAU * i / count
		var tooth := box(Vector3(0.035, 0.028, 0.035), Vector3(cos(angle), sin(angle), 0) * (radius + 0.012), "#b8923f r0.35 m0.9", node)
		tooth.rotation.z = angle
	RomeHeavensKit.merge(node)
