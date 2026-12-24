extends RadioFoley
## A small door in a frame, going nowhere. It creaks, knocks, slams and locks.

const LEAF := Vector3(0.7, 1.52, 0.04)
const SILL := 0.24
const BRASS := "#b08a42 r0.3 m0.9"
const PAINT := "#275357 r0.5"

var is_open := false
var is_locked := false

var _hinge: Node3D
var _knocker: Node3D
var _bolt: Node3D
var _leaf: Interactable
var _slide: Interactable
var _swing: Tween


func effects() -> PackedStringArray:
	return ["door:knock", "door:creak", "door:slam", "door:bolt"]


func _ready() -> void:
	_hinge = pivot(Vector3(-LEAF.x / 2.0, SILL, 0.02))
	var middle := Vector3(LEAF.x / 2.0, LEAF.y / 2.0, 0)
	rounded(LEAF, 0.006, middle, PAINT, _hinge)
	for face: float in [-1.0, 1.0]:
		for panel: Rect2 in [Rect2(0.09, 0.12, 0.23, 0.52), Rect2(0.38, 0.12, 0.23, 0.52), Rect2(0.09, 0.78, 0.23, 0.62), Rect2(0.38, 0.78, 0.23, 0.62)]:
			var at := Vector3(panel.get_center().x, panel.get_center().y, face * 0.021)
			rounded(Vector3(panel.size.x, panel.size.y, 0.014), 0.006, at, "#1d4245 r0.5", _hinge)
			rounded(Vector3(panel.size.x - 0.05, panel.size.y - 0.05, 0.02), 0.009, at, PAINT, _hinge)
		cylinder(0.034, 0.008, Vector3(0.645, 0.71, face * 0.024), BRASS, _hinge).rotation.x = PI / 2.0
		cylinder(0.011, 0.05, Vector3(0.645, 0.71, face * 0.045), BRASS, _hinge).rotation.x = PI / 2.0
		ball(0.029, Vector3(0.645, 0.71, face * 0.078), BRASS, _hinge)
	rounded(Vector3(0.06, 0.09, 0.012), 0.005, Vector3(0.35, 1.2, 0.034), BRASS, _hinge)
	for height: float in [0.2, 1.3]:
		cylinder(0.012, 0.1, Vector3(0.0, height, 0.026), BRASS, _hinge)
	fuse(_hinge)
	_knocker = pivot(Vector3(0.35, 1.225, 0.045), _hinge)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.036
	ring.outer_radius = 0.05
	ring.rings = 24
	ring.ring_segments = 8
	ring.material = Blocks.material(BRASS)
	part(ring, Vector3(0, -0.05, 0.004), _knocker).rotation.x = PI / 2.0
	ball(0.013, Vector3(0, -0.095, 0.004), BRASS, _knocker)
	_bolt = pivot(Vector3(0.6, 0.5, 0.034), _hinge)
	cylinder(0.009, 0.13, Vector3.ZERO, "steel", _bolt).rotation.z = PI / 2.0
	cylinder(0.007, 0.035, Vector3(-0.03, 0.0, 0.016), "steel", _bolt).rotation.x = PI / 2.0
	for x: float in [0.555, 0.64]:
		rounded(Vector3(0.016, 0.034, 0.024), 0.004, Vector3(x, 0.5, 0.032), "metal_dark", _hinge)
	_leaf = handle("", Vector3(0.7, 1.5, 0.08), middle, func(_player: Player) -> void: _use_leaf(), _hinge)
	handle("Knock", Vector3(0.15, 0.2, 0.07), Vector3(0.35, 1.18, 0.085), func(_player: Player) -> void:
		try_out("door:knock"), _hinge)
	_slide = handle("", Vector3(0.2, 0.1, 0.07), Vector3(0.6, 0.5, 0.085), func(_player: Player) -> void:
		try_out("door:bolt"), _hinge)
	add_card(Vector3(0, 1.93, 0.05))
	_describe()


func perform(effect: String) -> void:
	super(effect)
	match effect:
		"door:knock":
			_rap()
		"door:creak":
			_lock(false)
			is_open = true
			sound("radio_hinge_creak", Vector3(-0.3, 1.0, 0), 0.0, randf_range(0.92, 1.06))
			_turn(1.25, 1.75)
		"door:slam":
			_slam()
		"door:bolt":
			sound("radio_bolt", Vector3(0.3, 0.8, 0), -2.0)
			_lock(not is_locked)
	_describe()


func _use_leaf() -> void:
	if is_locked:
		sound("radio_rattle", Vector3(0, 1.0, 0), -2.0)
		Captions.say(self, "Locked. You can see round it on both sides.")
		var tween := create_tween()
		for i: int in 5:
			tween.tween_property(_hinge, "rotation:y", -0.012 * (i % 2), 0.045)
		tween.tween_property(_hinge, "rotation:y", 0.0, 0.05)
	else:
		try_out("door:slam" if is_open else "door:creak")


func _rap() -> void:
	sound("radio_door_knock", _hinge.position + Vector3(0.35, 1.2, 0), 1.0, randf_range(0.95, 1.04))
	var tween := create_tween()
	for pause: float in [0.0, 0.12, 0.14]:
		tween.tween_interval(pause)
		tween.tween_property(_knocker, "rotation:x", -0.8, 0.06)
		tween.tween_property(_knocker, "rotation:x", 0.0, 0.05)


func _slam() -> void:
	_lock(false)
	var windup := 0.02 if _hinge.rotation.y < -0.5 else 0.16
	is_open = false
	_fresh_swing()
	if windup > 0.1:
		_swing.tween_property(_hinge, "rotation:y", -0.8, windup)
	_swing.tween_property(_hinge, "rotation:y", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing.tween_callback(sound.bind("radio_door_slam", Vector3(0, 1.0, 0), 3.0, randf_range(0.95, 1.04)))
	_swing.tween_property(_hinge, "rotation:y", -0.025, 0.06)
	_swing.tween_property(_hinge, "rotation:y", 0.0, 0.08)


func _turn(angle: float, seconds: float) -> void:
	_fresh_swing()
	_swing.tween_property(_hinge, "rotation:y", -angle, seconds).set_trans(Tween.TRANS_SINE)


func _fresh_swing() -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween()


func _lock(now: bool) -> void:
	is_locked = now
	create_tween().tween_property(_bolt, "position:x", 0.655 if now else 0.6, 0.12)


func _describe() -> void:
	_leaf.prompt = "Try the door" if is_locked else ("Slam the door" if is_open else "Open the door slowly")
	_slide.prompt = "Unbolt the door" if is_locked else "Bolt the door"
	_slide.enabled = not is_open
