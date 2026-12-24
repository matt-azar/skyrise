class_name GymHallClimbingRope
extends GymHallRig
## A thick rope to the ceiling. W climbs hand over hand, S comes down, Q slides.
## Those who get there have signed the beam.

const TOP := 7.55
const HIGHEST := 6.85

var height := EYES
var climbing := 0.0

var _rope: Node3D
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
var _pull := 0.0
var _hand := 0
var _slide := 0.0
var _reached := false


func _ready() -> void:
	_rope = pivot(Vector3(0, TOP, 0))
	var length := TOP - 0.35
	var strands := MultiMesh.new() # Three strands, laid round each other.
	strands.transform_format = MultiMesh.TRANSFORM_3D
	var path := PackedVector3Array()
	var steps := 110
	for i: int in steps + 1:
		var turned := TAU * i / 5.0
		path.append(Vector3(cos(turned) * 0.0095, -length * i / steps, sin(turned) * 0.0095))
	strands.mesh = Shapes.tube(path, 0.0135, Blocks.material("#c9a877 r0.95"), 6)
	strands.instance_count = 3
	for i: int in 3:
		strands.set_instance_transform(i, Transform3D(Basis(Vector3.UP, TAU * i / 3.0), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = strands
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_rope.add_child(node)
	lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.036, 0.03), Vector2(0.036, 0.13), Vector2(0.026, 0.17), Vector2(0, 0.17)], Vector3(0, -length - 0.08, 0), "#7fb9e0 r0.6", _rope)
	box(Vector3(0.7, 0.07, 0.12), Vector3(0, TOP + 0.05, 0), "#1c2b4a r0.5")
	# What the climbers wrote up there.
	var signed: Array[Array] = [["N. Fenn  '74", -0.2, 0.012, 0.02], ["Dell. Once.", 0.19, 0.014, -0.03], ["0064", -0.17, -0.02, 0.05], ["0064", 0.03, -0.018, -0.02], ["0064", 0.21, -0.018, 0.03]]
	for name_there: Array in signed:
		var label := words(name_there[0], 0.036, Vector3(name_there[1], TOP + 0.05 + name_there[2], 0.062), Color("f4f1ea"), "hand")
		label.rotation.z = name_there[3]
		label.visibility_range_end = 5.0
	open_desk("Climb the rope", "[W]  Climb     [S]  Come down     [Q]  Slide", Vector3(0.3, 1.8, 0.3), Vector3(0, 1.2, 0), Vector3(0, EYES, 0.4), Vector3(0, 1.8, 0))


func _mount() -> void:
	height = EYES
	climbing = 0.0
	_slide = 0.0
	_reached = false
	_sway_speed = Vector2(randf_range(-0.05, 0.05), 0.06)
	sound("gym_hall_grab", Vector3(0, 1.8, 0), -8.0)


func is_restless() -> bool:
	return _sway.length() > 0.002 or _sway_speed.length() > 0.004


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") or (_slide == 0.0 and height > 2.0 and event.is_action_pressed(&"fire")):
		_slide = 0.4
		sound("gym_hall_rope_slide", eyes().origin, -4.0)


func _ride(delta: float) -> void:
	_sway_speed += (-_sway * 9.8 / TOP * 1.4 - _sway_speed * (0.25 if riding() else 0.5)) * delta
	_sway += _sway_speed * delta
	_rope.rotation = Vector3(_sway.y, 0, _sway.x)
	if not riding():
		if not is_restless():
			set_process(false)
		return
	if _slide > 0.0:
		_slide = move_toward(_slide, 3.2, delta * 6.0)
		height -= _slide * delta
		if height <= EYES:
			sound("gym_hall_mat", Vector3(0, 0, 0.4), -8.0)
			desk.leave()
			return
	else:
		var way := -desk.stick().y
		if way > 0.1 and height < HIGHEST:
			_pull += delta / 0.62
		elif way < -0.1 and height > EYES:
			_pull -= delta / 0.45
		if absf(_pull) >= 1.0:
			_pull = 0.0
			_hand = 1 - _hand
			_sway_speed += Vector2(0.06 if _hand == 0 else -0.06, randf_range(-0.02, 0.02))
			sound("gym_hall_rope_hand", eyes().origin + Vector3(0, 0.2, -0.3), -10.0, randf_range(0.9, 1.1))
		# Each pull lifts quickly, then waits for the other hand.
		var rate := 0.0
		if way > 0.1:
			rate = 1.15 * maxf(sin(_pull * PI), 0.1)
		elif way < -0.1:
			rate = -1.0
		height = clampf(height + rate * delta, EYES - 0.02, HIGHEST)
		if height >= HIGHEST - 0.02 and not _reached:
			_reached = true
			fact("gym_rope_top")
			sound("gym_hall_knock", Vector3(0, TOP, 0), -4.0)
			desk.say_hint("The top.     [Q]  Slide down")
		elif height <= EYES - 0.01 and way < -0.1:
			desk.leave()
			return
	var down := TOP - height
	var out := 0.36 + 0.03 * sin(_pull * PI)
	var roll := (0.035 if _hand == 0 else -0.035) * sin(absf(_pull) * PI)
	var eye := _rope.transform * Vector3(0, -down, 0) + Vector3(roll * 0.6, 0, out)
	see(eye, Basis.from_euler(Vector3(0.06, 0, _sway.x + roll)))
