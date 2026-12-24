class_name HauntedFrontRaven
extends HauntedProp
## A stuffed raven that was taught one word, for use on builders. The origin is
## under its perch. Its body is data; the head turns.

const ASKED: Array[String] = ["You ask if the house is for sale.", "You ask if anybody is home.", "You ask if it is stuffed.", "You ask if you should have come.", "You ask if that is the only word it knows."]

@export var head_at := Vector3(0, 0.44, 0.045)

var asked := 0

var _head: Node3D
var _voice: Voice
var _busy := false


func _ready() -> void:
	var black := "#0c0d12 r0.42"
	_head = pivot(head_at)
	part(HauntedShapes.sphere(Vector3(0.075, 0.075, 0.09), Blocks.material(black)), Vector3(0, 0.02, 0.005), _head)
	part(HauntedShapes.sphere(Vector3(0.082, 0.09, 0.075), Blocks.material(black)), Vector3(0, -0.02, -0.012), _head)
	for half: float in [1.0, -1.0]:
		var beak := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0, 0.014 * half + 0.006), Vector2(0.045, 0.012 * half + 0.004), Vector2(0.078, -0.008)]), 0.017, Blocks.material("#17161a r0.3")), Vector3(0, 0.014, 0.038), _head)
		beak.rotation.y = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		ball(0.0068, Vector3(side * 0.031, 0.032, 0.026), "#c08a30 r0.1 g0.25", _head)
		ball(0.004, Vector3(side * 0.0357, 0.032, 0.0285), "#050505 r0.1", _head)
	_voice = Voice.add_to(self, head_at, -1.0)
	handle("Ask the raven", Vector3(0.24, 0.5, 0.36), Vector3(0, 0.34, 0), ask)
	set_process(false)
	HauntedHouse.behind_back(self, 7.0, head_at, func() -> void: _face(randf_range(-0.8, 0.8), 0.0))


func ask(by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	Captions.say(self, ASKED[asked % ASKED.size()])
	asked += 1
	if by != null:
		var away := to_local(by.global_position)
		_face(clampf(atan2(away.x, away.z), -1.4, 1.4), 0.12)
	await get_tree().create_timer(1.9).timeout
	var house := HauntedHouse.of(self)
	_voice.speak("haunted_front/raven_yes" if house != null and house.is_at_peace() else "haunted_front/raven_no")
	var tween := create_tween()
	tween.tween_property(_head, ^"rotation:x", -0.3, 0.12)
	tween.tween_property(_head, ^"rotation:x", 0.0, 0.3)
	_busy = false


func _face(turn: float, seconds: float) -> void:
	if seconds <= 0.0:
		_head.rotation.y = turn
	else:
		create_tween().tween_property(_head, ^"rotation:y", turn, seconds)
