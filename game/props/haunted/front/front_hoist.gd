class_name HauntedFrontHoist
extends HauntedProp
## The builders' hoist on the scaffold. The bucket goes down to the yard and
## never comes up the way it went. The origin is the planks beside the rail.

@export var out := Vector3(-0.62, 0, 0)

const HIGH := 0.55
const LOW := -3.4

var trips := 0

var _bucket: Node3D
var _rope: Node3D
var _crank: Node3D
var _busy := false


func _ready() -> void:
	_crank = pivot(Vector3(0.0, 1.05, 0.09))
	cylinder(0.012, 0.1, Vector3(0, 0, 0.03), "haunted_iron", _crank).rotation.x = PI / 2.0
	box(Vector3(0.022, 0.18, 0.012), Vector3(0, 0.08, 0.075), "haunted_iron", _crank)
	cylinder(0.014, 0.09, Vector3(0, 0.155, 0.12), "haunted_boards", _crank).rotation.x = PI / 2.0
	_rope = pivot(out + Vector3(0, 2.32, 0))
	cylinder(0.009, 1.0, Vector3(0, -0.5, 0), "#6b5a40 r1", _rope)
	_bucket = pivot(out)
	lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.13, 0.24), Vector2(0.136, 0.245), Vector2(0.126, 0.24), Vector2(0.096, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#5a5e60 r0.5 m0.7", _bucket)
	var bail: Array[Vector3] = []
	for i: int in 13:
		bail.append(Vector3(cos(PI * i / 12.0) * 0.13, 0.23 + sin(PI * i / 12.0) * 0.17, 0))
	tube(bail, 0.005, "haunted_iron", _bucket)
	handle("Send down the bucket", Vector3(0.4, 0.5, 0.34), Vector3(0, 1.08, 0.12), send)
	_hang(HIGH)


func send(_by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for goal: float in [LOW, HIGH]:
		tween.tween_callback(func() -> void: sound("haunted_front_windlass", Vector3(0, 1, 0), -7.0, 0.85))
		tween.tween_method(_hang, HIGH if goal == LOW else LOW, goal, 2.6)
		tween.parallel().tween_property(_crank, ^"rotation:z", TAU * (4.0 if goal == LOW else 0.0), 2.6)
		if goal == LOW:
			tween.tween_interval(1.6)
	tween.tween_callback(func() -> void:
		var notes: Array = HauntedFrontKit.data().hoist
		Captions.say(self, notes[trips % notes.size()])
		trips += 1
		_busy = false)


func _hang(y: float) -> void:
	_bucket.position.y = y
	_rope.scale.y = 2.32 - y - 0.4
